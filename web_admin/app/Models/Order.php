<?php

namespace App\Models;

use App\Services\FirebaseService;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Support\Facades\DB;

class Order extends Model
{
    public const AUTO_COMPLETE_HOURS = 48;

    protected $fillable = [
        'order_code',
        'buyer_id',
        'store_id',
        'address_snapshot',
        'payment_method',
        'payment_status',
        'payment_proof',
        'midtrans_order_id',
        'midtrans_transaction_id',
        'midtrans_payment_type',
        'midtrans_bank',
        'midtrans_va_number',
        'midtrans_qr_url',
        'status',
        'total_price',
        'delivery_estimate',
        'delivery_note',
        'cancellation_reason',
        'paid_at',
        'shipped_at',
        'completed_at',
    ];

    protected $appends = [
        'auto_complete_deadline',
    ];

    protected function casts(): array
    {
        return [
            'address_snapshot' => 'array',
            'total_price' => 'integer',
            'paid_at' => 'datetime',
            'shipped_at' => 'datetime',
            'completed_at' => 'datetime',
        ];
    }

    public function getAutoCompleteDeadlineAttribute(): ?string
    {
        if ($this->status !== 'dikirim') {
            return null;
        }

        $shippedAt = $this->shipped_at ?? $this->updated_at;

        return $shippedAt?->copy()->addHours(self::AUTO_COMPLETE_HOURS)->toIso8601String();
    }

    /**
     * Complete a shipped order atomically: update status, increment sold_count,
     * credit the seller's wallet, and send notifications.
     */
    public function markAsCompleted(?FirebaseService $firebase = null, bool $isAuto = false): bool
    {
        $completed = DB::transaction(function () {
            $locked = self::with(['items', 'store.wallet', 'store.owner', 'buyer'])
                ->lockForUpdate()
                ->find($this->id);

            if (! $locked || $locked->status !== 'dikirim') {
                return null;
            }

            $locked->update([
                'status' => 'selesai',
                'completed_at' => now(),
            ]);

            foreach ($locked->items as $item) {
                if ($item->product_id) {
                    Product::where('id', $item->product_id)->increment('sold_count', $item->quantity);
                }
            }

            if ($locked->store) {
                $wallet = $locked->store->wallet ?? Wallet::firstOrCreate(
                    ['store_id' => $locked->store->id],
                    ['balance' => 0]
                );
                $wallet->increment('balance', $locked->total_price);
            }

            return $locked;
        });

        if (! $completed) {
            return false;
        }

        $this->refresh();
        $firebase ??= app(FirebaseService::class);
        $formattedTotal = 'Rp '.number_format($completed->total_price, 0, ',', '.');

        if ($completed->store?->owner) {
            $sellerBody = $isAuto
                ? "Pesanan {$completed->order_code} selesai otomatis karena melewati batas waktu konfirmasi. Saldo {$formattedTotal} masuk ke dompet."
                : "Pesanan {$completed->order_code} telah diterima pembeli. Saldo {$formattedTotal} masuk ke dompet.";

            $firebase->notifyUser(
                $completed->store->owner,
                'completed',
                'Pesanan Selesai',
                $sellerBody,
                ['order_id' => $completed->id]
            );
        }

        if ($isAuto && $completed->buyer) {
            $firebase->notifyUser(
                $completed->buyer,
                'completed',
                'Pesanan Selesai Otomatis',
                "Pesanan {$completed->order_code} otomatis diselesaikan karena melewati batas waktu konfirmasi.",
                ['order_id' => $completed->id]
            );
        }

        return true;
    }

    /**
     * Auto-complete all shipped orders whose confirmation window has expired.
     */
    public static function autoCompleteExpired(?int $buyerId = null, ?int $storeId = null): int
    {
        $cutoff = now()->subHours(self::AUTO_COMPLETE_HOURS);

        $query = self::query()
            ->where('status', 'dikirim')
            ->whereRaw('COALESCE(shipped_at, updated_at) <= ?', [$cutoff]);

        if ($buyerId !== null) {
            $query->where('buyer_id', $buyerId);
        }

        if ($storeId !== null) {
            $query->where('store_id', $storeId);
        }

        $expiredOrders = $query->get();
        if ($expiredOrders->isEmpty()) {
            return 0;
        }

        $firebase = app(FirebaseService::class);
        $count = 0;

        foreach ($expiredOrders as $order) {
            if ($order->markAsCompleted($firebase, true)) {
                $count++;
            }
        }

        return $count;
    }

    public function buyer(): BelongsTo
    {
        return $this->belongsTo(User::class, 'buyer_id');
    }

    public function store(): BelongsTo
    {
        return $this->belongsTo(Store::class);
    }

    public function items(): HasMany
    {
        return $this->hasMany(OrderItem::class);
    }

    public function reviews(): HasMany
    {
        return $this->hasMany(Review::class);
    }
}
