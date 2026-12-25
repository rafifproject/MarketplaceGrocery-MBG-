<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\BankAccount;
use App\Models\Chat;
use App\Models\ChatMessage;
use App\Models\Notification;
use App\Models\Order;
use App\Models\Product;
use App\Models\Review;
use App\Models\Store;
use App\Models\Wallet;
use App\Models\Withdrawal;
use App\Services\FirebaseService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Str;
use Illuminate\Validation\Rule;

class SellerController extends Controller
{
    public function __construct(
        private readonly FirebaseService $firebase
    ) {}

    protected function getSellerStore(Request $request): Store
    {
        return $request->user()->store ?? Store::firstOrCreate(
            ['user_id' => $request->user()->id],
            [
                'name' => 'Toko '.$request->user()->name,
                'handle' => Str::slug($request->user()->name).'-'.$request->user()->id,
                'payment_methods' => ['qris' => true, 'transfer' => true],
            ]
        );
    }

    public function dashboard(Request $request): JsonResponse
    {
        $store = $this->getSellerStore($request);
        Order::autoCompleteExpired(storeId: $store->id);
        $wallet = Wallet::firstOrCreate(['store_id' => $store->id], ['balance' => 0]);

        $now = now();

        $totalRevenue = Order::where('store_id', $store->id)
            ->where('status', 'selesai')
            ->sum('total_price');

        $monthlyRevenue = Order::where('store_id', $store->id)
            ->where('status', 'selesai')
            ->whereYear('created_at', $now->year)
            ->whereMonth('created_at', $now->month)
            ->sum('total_price');

        $pendingOrdersCount = Order::where('store_id', $store->id)
            ->whereIn('status', ['belum_diproses', 'dikemas'])
            ->count();

        $topProducts = Product::where('store_id', $store->id)
            ->orderByDesc('sold_count')
            ->limit(5)
            ->get();

        // --- Grafik Penjualan: Harian (Minggu ini Sen-Min), Bulanan (7 bulan terakhir), Tahunan (5 tahun terakhir) ---
        $weekStart = $now->copy()->startOfWeek(\Carbon\CarbonInterface::MONDAY);
        $weekEnd = $weekStart->copy()->endOfWeek(\Carbon\CarbonInterface::SUNDAY);
        $dayLabels = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
        $dayFullNames = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'];

        $harianBars = [];
        for ($i = 0; $i < 7; $i++) {
            $d = $weekStart->copy()->addDays($i);
            $dayQuery = Order::where('store_id', $store->id)
                ->where('status', 'selesai')
                ->whereDate('created_at', $d->toDateString());
            $harianBars[] = [
                'label' => $dayLabels[$i],
                'full_label' => $dayFullNames[$i],
                'amount' => (int) (clone $dayQuery)->sum('total_price'),
                'orders_count' => (int) (clone $dayQuery)->count(),
            ];
        }

        $prevWeekStart = $weekStart->copy()->subWeek();
        $prevWeekEnd = $weekEnd->copy()->subWeek();
        $prevWeekTotal = (int) Order::where('store_id', $store->id)
            ->where('status', 'selesai')
            ->whereBetween('created_at', [$prevWeekStart, $prevWeekEnd])
            ->sum('total_price');

        $monthNamesShort = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];
        $bulananBars = [];
        for ($i = 6; $i >= 0; $i--) {
            $m = $now->copy()->subMonths($i);
            $mQuery = Order::where('store_id', $store->id)
                ->where('status', 'selesai')
                ->whereYear('created_at', $m->year)
                ->whereMonth('created_at', $m->month);
            $bulananBars[] = [
                'label' => $monthNamesShort[$m->month - 1],
                'full_label' => $monthNamesShort[$m->month - 1].' '.$m->year,
                'amount' => (int) (clone $mQuery)->sum('total_price'),
                'orders_count' => (int) (clone $mQuery)->count(),
            ];
        }

        $prevMonth = $now->copy()->subMonth();
        $prevMonthTotal = (int) Order::where('store_id', $store->id)
            ->where('status', 'selesai')
            ->whereYear('created_at', $prevMonth->year)
            ->whereMonth('created_at', $prevMonth->month)
            ->sum('total_price');

        $tahunanBars = [];
        for ($y = $now->year - 4; $y <= $now->year; $y++) {
            $yQuery = Order::where('store_id', $store->id)
                ->where('status', 'selesai')
                ->whereYear('created_at', $y);
            $tahunanBars[] = [
                'label' => (string) $y,
                'full_label' => (string) $y,
                'amount' => (int) (clone $yQuery)->sum('total_price'),
                'orders_count' => (int) (clone $yQuery)->count(),
            ];
        }

        $prevYearTotal = (int) Order::where('store_id', $store->id)
            ->where('status', 'selesai')
            ->whereYear('created_at', $now->year - 1)
            ->sum('total_price');

        $buildChartMeta = function (array $bars, string $unit, string $subtitle, int $prevTotal, int $currCompare): array {
            $total = array_sum(array_column($bars, 'amount'));
            $count = count($bars);
            $avg = $count > 0 ? (int) round($total / $count) : 0;
            $peak = $bars[0] ?? ['label' => '-', 'full_label' => '-', 'amount' => 0, 'orders_count' => 0];
            foreach ($bars as $b) {
                if ($b['amount'] > $peak['amount'] || ($b['amount'] === $peak['amount'] && $b['orders_count'] > $peak['orders_count'])) {
                    $peak = $b;
                }
            }
            $growthPct = $prevTotal > 0
                ? round((($currCompare - $prevTotal) / $prevTotal) * 100, 1)
                : ($currCompare > 0 ? 100.0 : 0.0);

            return [
                'bars' => $bars,
                'total' => $total,
                'avg' => $avg,
                'unit' => $unit,
                'subtitle' => $subtitle,
                'peak_label' => $peak['full_label'],
                'peak_short' => $peak['label'],
                'peak_amount' => $peak['amount'],
                'peak_orders' => $peak['orders_count'],
                'growth_pct' => $growthPct,
            ];
        };

        $weekSubtitle = sprintf(
            'Total Penjualan Minggu Ini (%d - %d %s)',
            $weekStart->day,
            $weekEnd->day,
            $monthNamesShort[$weekEnd->month - 1]
        );
        $harianTotal = array_sum(array_column($harianBars, 'amount'));

        return response()->json([
            'store' => $store,
            'wallet_balance' => (int) $wallet->balance,
            'total_revenue' => (int) $totalRevenue,
            'monthly_revenue' => (int) $monthlyRevenue,
            'pending_orders_count' => $pendingOrdersCount,
            'top_products' => $topProducts,
            'sales_chart' => [
                'harian' => $buildChartMeta($harianBars, 'hari', $weekSubtitle, $prevWeekTotal, $harianTotal),
                'bulanan' => $buildChartMeta($bulananBars, 'bulan', 'Total Penjualan 7 Bulan Terakhir', $prevMonthTotal, (int) $monthlyRevenue),
                'tahunan' => $buildChartMeta($tahunanBars, 'tahun', 'Total Penjualan 5 Tahun Terakhir', $prevYearTotal, (int) ($tahunanBars[count($tahunanBars) - 1]['amount'] ?? 0)),
            ],
        ]);
    }

    public function revenueSummary(Request $request): JsonResponse
    {
        $store = $this->getSellerStore($request);
        $wallet = Wallet::firstOrCreate(['store_id' => $store->id], ['balance' => 0]);

        $period = $request->query('period', 'harian');
        $dateStr = $request->query('date', now()->toDateString());
        $month = (int) $request->query('month', now()->month);
        $year = (int) $request->query('year', now()->year);

        $query = Order::where('store_id', $store->id)->where('status', 'selesai');

        if ($period === 'harian') {
            $query->whereDate('created_at', $dateStr);
        } elseif ($period === 'bulanan') {
            $query->whereYear('created_at', $year)->whereMonth('created_at', $month);
        } elseif ($period === 'tahunan') {
            $query->whereYear('created_at', $year);
        }

        $amount = (int) (clone $query)->sum('total_price');
        $completedCount = (int) (clone $query)->count();

        $withdrawalQuery = Withdrawal::where('store_id', $store->id)
            ->where('status', '!=', 'rejected');
        $totalWithdrawn = (int) (clone $withdrawalQuery)->sum('amount');
        $withdrawalCount = (int) (clone $withdrawalQuery)->count();

        $activeQuery = Order::where('store_id', $store->id)
            ->whereIn('status', ['belum_diproses', 'dikemas', 'dikirim']);
        $processingAmount = (int) (clone $activeQuery)->sum('total_price');
        $activeOrdersCount = (int) (clone $activeQuery)->count();

        return response()->json([
            'wallet_balance' => (int) $wallet->balance,
            'period' => $period,
            'amount' => $amount,
            'completed_orders_count' => $completedCount,
            'total_withdrawn' => $totalWithdrawn,
            'withdrawal_count' => $withdrawalCount,
            'processing_amount' => $processingAmount,
            'active_orders_count' => $activeOrdersCount,
        ]);
    }

    public function updateStore(Request $request): JsonResponse
    {
        $store = $this->getSellerStore($request);

        $validated = $request->validate([
            'name' => ['sometimes', 'string', 'max:255'],
            'description' => ['nullable', 'string'],
            'phone' => ['nullable', 'string', 'max:25'],
            'address' => ['nullable', 'string'],
            'avatar' => ['nullable', 'string', 'max:500'],
            'is_open' => ['sometimes', 'boolean'],
            'payment_methods' => ['sometimes', 'array'],
        ]);

        $store->update($validated);

        return response()->json(['message' => 'Informasi toko diperbarui.', 'store' => $store->fresh()]);
    }

    // --- Products ---
    public function products(Request $request): JsonResponse
    {
        $store = $this->getSellerStore($request);
        $products = $store->products()->with('category:id,name,slug')->latest()->get();

        return response()->json(['products' => $products]);
    }

    public function storeProduct(Request $request): JsonResponse
    {
        $store = $this->getSellerStore($request);

        $validated = $request->validate([
            'category_id' => ['required', 'exists:categories,id'],
            'name' => ['required', 'string', 'max:255'],
            'description' => ['nullable', 'string'],
            'price' => ['required', 'integer', 'min:0'],
            'stock' => ['required', 'integer', 'min:0'],
            'image' => ['nullable', 'string'],
            'location' => ['nullable', 'string', 'max:255'],
            'has_gratis_ongkir' => ['boolean'],
        ]);

        $product = $store->products()->create([
            ...$validated,
            'slug' => Str::slug($validated['name']).'-'.Str::random(5),
            'location' => $validated['location'] ?? $store->address,
        ]);

        return response()->json(['message' => 'Produk berhasil ditambahkan.', 'product' => $product], 201);
    }

    public function updateProduct(Request $request, int $id): JsonResponse
    {
        $store = $this->getSellerStore($request);
        $product = $store->products()->findOrFail($id);

        $validated = $request->validate([
            'category_id' => ['sometimes', 'exists:categories,id'],
            'name' => ['sometimes', 'string', 'max:255'],
            'description' => ['nullable', 'string'],
            'price' => ['sometimes', 'integer', 'min:0'],
            'stock' => ['sometimes', 'integer', 'min:0'],
            'image' => ['nullable', 'string'],
            'location' => ['nullable', 'string', 'max:255'],
            'has_gratis_ongkir' => ['sometimes', 'boolean'],
            'is_active' => ['sometimes', 'boolean'],
        ]);

        $product->update($validated);

        return response()->json(['message' => 'Produk berhasil diperbarui.', 'product' => $product->fresh()]);
    }

    public function deleteProduct(Request $request, int $id): JsonResponse
    {
        $store = $this->getSellerStore($request);
        $store->products()->findOrFail($id)->delete();

        return response()->json(['message' => 'Produk dihapus.']);
    }

    // --- Orders ---
    public function orders(Request $request): JsonResponse
    {
        $store = $this->getSellerStore($request);
        Order::autoCompleteExpired(storeId: $store->id);
        $query = $store->orders()
            ->where('status', '!=', 'belum_bayar')
            ->with(['items.product:id,image', 'buyer:id,name,phone,avatar'])
            ->latest();

        if ($request->filled('status')) {
            $query->where('status', $request->string('status'));
        }

        return response()->json(['orders' => $query->get()]);
    }

    public function updateOrderStatus(Request $request, int $id): JsonResponse
    {
        $store = $this->getSellerStore($request);
        $order = $store->orders()->with('buyer', 'items')->findOrFail($id);

        if ($order->status === 'belum_bayar') {
            return response()->json([
                'message' => 'Pesanan belum dibayar oleh pembeli. Tidak dapat diproses.',
            ], 422);
        }

        $validated = $request->validate([
            'status' => ['required', Rule::in(['dikemas', 'dikirim', 'dibatalkan'])],
            'delivery_estimate' => ['nullable', 'string', 'max:255'],
            'cancellation_reason' => ['required_if:status,dibatalkan', 'nullable', 'string'],
        ]);

        $wasPaid = $order->payment_status === 'paid';

        DB::transaction(function () use ($order, $validated, $wasPaid) {
            if ($validated['status'] === 'dibatalkan' && $order->status !== 'dibatalkan') {
                foreach ($order->items as $item) {
                    if ($item->product_id) {
                        Product::where('id', $item->product_id)->increment('stock', $item->quantity);
                    }
                }
            }

            $order->update([
                'status' => $validated['status'],
                'payment_status' => ($validated['status'] === 'dibatalkan' && $wasPaid)
                    ? 'refunded'
                    : $order->payment_status,
                'delivery_estimate' => $validated['delivery_estimate'] ?? $order->delivery_estimate,
                'cancellation_reason' => $validated['cancellation_reason'] ?? $order->cancellation_reason,
                'shipped_at' => $validated['status'] === 'dikirim'
                    ? ($order->shipped_at ?? now())
                    : $order->shipped_at,
            ]);
        });

        if ($order->buyer) {
            $statusLabel = match ($validated['status']) {
                'dikemas' => 'sedang dikemas',
                'dikirim' => 'sedang dikirim',
                'dibatalkan' => 'dibatalkan oleh penjual',
            };

            $this->firebase->notifyUser(
                $order->buyer,
                'order',
                'Update Status Pesanan',
                "Pesanan {$order->order_code} {$statusLabel}.",
                ['order_id' => $order->id, 'status' => $validated['status']]
            );

            if ($validated['status'] === 'dibatalkan' && $wasPaid) {
                $formattedRefund = 'Rp '.number_format($order->total_price, 0, ',', '.');
                $this->firebase->notifyUser(
                    $order->buyer,
                    'finance',
                    'Pengembalian Dana Pembatalan',
                    "Pesanan {$order->order_code} dibatalkan. Saldo {$formattedRefund} telah dikembalikan ke rekening/e-wallet Anda.",
                    ['order_id' => $order->id, 'status' => 'dibatalkan', 'refund_amount' => $order->total_price]
                );
            }
        }

        return response()->json(['message' => 'Status pesanan diperbarui.', 'order' => $order->fresh()]);
    }

    // --- Reviews ---
    public function reviews(Request $request): JsonResponse
    {
        $store = $this->getSellerStore($request);
        $reviews = Review::with(['product:id,name,image', 'buyer:id,name,avatar'])
            ->whereHas('product', fn ($q) => $q->where('store_id', $store->id))
            ->latest()
            ->get();

        return response()->json(['reviews' => $reviews]);
    }

    public function replyReview(Request $request, int $id): JsonResponse
    {
        $store = $this->getSellerStore($request);
        $review = Review::whereHas('product', fn ($q) => $q->where('store_id', $store->id))
            ->findOrFail($id);

        $validated = $request->validate([
            'seller_reply' => ['required', 'string'],
        ]);

        $review->update([
            'seller_reply' => $validated['seller_reply'],
            'replied_at' => now(),
        ]);

        return response()->json(['message' => 'Balasan ulasan terkirim.', 'review' => $review->fresh()]);
    }

    // --- Chats ---
    public function chats(Request $request): JsonResponse
    {
        $store = $this->getSellerStore($request);
        $chats = $store->chats()
            ->with(['buyer:id,name,username,avatar', 'messages' => fn ($q) => $q->latest()->limit(1)])
            ->orderByDesc('last_message_at')
            ->get();

        return response()->json(['chats' => $chats]);
    }

    public function chatMessages(Request $request, int $chatId): JsonResponse
    {
        $store = $this->getSellerStore($request);
        $chat = $store->chats()->with('buyer:id,name,username,avatar')->findOrFail($chatId);

        $chat->messages()
            ->where('sender_id', '!=', $request->user()->id)
            ->where('is_read', false)
            ->update(['is_read' => true]);

        return response()->json([
            'chat' => $chat,
            'messages' => $chat->messages()->orderBy('id')->get(),
        ]);
    }

    public function sendMessage(Request $request, int $chatId): JsonResponse
    {
        $store = $this->getSellerStore($request);
        $chat = $store->chats()->with('buyer')->findOrFail($chatId);

        $validated = $request->validate([
            'message' => ['required', 'string'],
        ]);

        $message = ChatMessage::create([
            'chat_id' => $chat->id,
            'sender_id' => $request->user()->id,
            'message' => $validated['message'],
        ]);

        $chat->update(['last_message_at' => now()]);

        if ($chat->buyer) {
            $this->firebase->notifyUser(
                $chat->buyer,
                'system',
                'Pesan dari '.$store->name,
                Str::limit($validated['message'], 80),
                ['chat_id' => $chat->id]
            );
        }

        return response()->json(['message' => $message], 201);
    }

    // --- Finance & Security PIN ---
    public function wallet(Request $request): JsonResponse
    {
        $store = $this->getSellerStore($request);
        Order::autoCompleteExpired(storeId: $store->id);
        $wallet = Wallet::firstOrCreate(['store_id' => $store->id], ['balance' => 0]);

        return response()->json([
            'balance' => $wallet->balance,
            'bank_accounts' => $store->bankAccounts()->get(),
            'withdrawals' => $store->withdrawals()->with('bankAccount')->latest()->get(),
            'has_pin' => ! empty($request->user()->transaction_pin),
        ]);
    }

    public function setTransactionPin(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'pin' => ['required', 'digits:6'],
        ]);

        $request->user()->update([
            'transaction_pin' => $validated['pin'],
            'plain_pin' => $validated['pin'],
        ]);

        return response()->json(['message' => 'PIN transaksi 6 digit berhasil disimpan.']);
    }

    public function storeBankAccount(Request $request): JsonResponse
    {
        $store = $this->getSellerStore($request);
        $validated = $request->validate([
            'bank_name' => ['required', 'string', 'max:100'],
            'account_number' => ['required', 'string', 'max:50'],
            'account_holder' => ['required', 'string', 'max:255'],
            'is_primary' => ['boolean'],
        ]);

        if (! empty($validated['is_primary'])) {
            $store->bankAccounts()->update(['is_primary' => false]);
        }

        $account = $store->bankAccounts()->create($validated);

        return response()->json(['message' => 'Rekening berhasil ditambahkan.', 'bank_account' => $account], 201);
    }

    public function updateBankAccount(Request $request, int $id): JsonResponse
    {
        $store = $this->getSellerStore($request);
        $account = $store->bankAccounts()->findOrFail($id);

        $validated = $request->validate([
            'bank_name' => ['sometimes', 'string', 'max:100'],
            'account_number' => ['sometimes', 'string', 'max:50'],
            'account_holder' => ['sometimes', 'string', 'max:255'],
            'is_primary' => ['sometimes', 'boolean'],
        ]);

        if (! empty($validated['is_primary'])) {
            $store->bankAccounts()->where('id', '!=', $account->id)->update(['is_primary' => false]);
        }

        $account->update($validated);

        return response()->json(['message' => 'Rekening berhasil diperbarui.', 'bank_account' => $account->fresh()]);
    }

    public function deleteBankAccount(Request $request, int $id): JsonResponse
    {
        $store = $this->getSellerStore($request);
        $store->bankAccounts()->findOrFail($id)->delete();

        return response()->json(['message' => 'Rekening berhasil dihapus.']);
    }

    public function requestWithdrawal(Request $request): JsonResponse
    {
        $store = $this->getSellerStore($request);
        $user = $request->user();

        $validated = $request->validate([
            'bank_account_id' => ['nullable', 'exists:bank_accounts,id'],
            'bank_name' => ['required_without:bank_account_id', 'nullable', 'string', 'max:100'],
            'account_number' => ['required_without:bank_account_id', 'nullable', 'string', 'max:50'],
            'account_holder' => ['nullable', 'string', 'max:255'],
            'amount' => ['required', 'integer', 'min:10000'],
            'pin' => ['required', 'digits:6'],
        ]);

        if (! $user->transaction_pin || ! Hash::check($validated['pin'], $user->transaction_pin)) {
            return response()->json(['message' => 'PIN transaksi salah.'], 422);
        }

        $bankAccount = ! empty($validated['bank_account_id'])
            ? $store->bankAccounts()->findOrFail($validated['bank_account_id'])
            : $store->bankAccounts()->firstOrCreate(
                [
                    'bank_name' => $validated['bank_name'],
                    'account_number' => $validated['account_number'],
                ],
                [
                    'account_holder' => $validated['account_holder'] ?? $user->name,
                    'is_primary' => false,
                ]
            );

        $formattedAmount = 'Rp '.number_format($validated['amount'], 0, ',', '.');

        $result = DB::transaction(function () use ($store, $bankAccount, $validated) {
            Wallet::firstOrCreate(['store_id' => $store->id], ['balance' => 0]);
            $wallet = Wallet::where('store_id', $store->id)->lockForUpdate()->firstOrFail();

            if ($wallet->balance < $validated['amount']) {
                $failed = Withdrawal::create([
                    'store_id' => $store->id,
                    'bank_account_id' => $bankAccount->id,
                    'amount' => $validated['amount'],
                    'status' => 'rejected',
                    'admin_note' => 'Saldo dompet tidak mencukupi.',
                    'processed_at' => now(),
                ]);

                return ['ok' => false, 'withdrawal' => $failed, 'balance' => $wallet->balance];
            }

            $wallet->decrement('balance', $validated['amount']);

            $withdrawal = Withdrawal::create([
                'store_id' => $store->id,
                'bank_account_id' => $bankAccount->id,
                'amount' => $validated['amount'],
                'status' => 'approved',
                'processed_at' => now(),
            ]);

            return ['ok' => true, 'withdrawal' => $withdrawal, 'balance' => $wallet->fresh()->balance];
        });

        if (! $result['ok']) {
            $this->firebase->notifyUser(
                $user,
                'finance',
                'Penarikan Dana Gagal',
                "Penarikan {$formattedAmount} ke {$bankAccount->bank_name} gagal karena saldo dompet tidak mencukupi.",
                ['withdrawal_id' => $result['withdrawal']->id, 'status' => 'rejected']
            );

            return response()->json([
                'message' => 'Saldo dompet tidak mencukupi.',
                'withdrawal' => $result['withdrawal']->load('bankAccount'),
                'balance' => $result['balance'],
            ], 422);
        }

        $formattedBalance = 'Rp '.number_format($result['balance'], 0, ',', '.');
        $this->firebase->notifyUser(
            $user,
            'finance',
            'Penarikan Dana Berhasil',
            "Penarikan {$formattedAmount} ke {$bankAccount->bank_name} ({$bankAccount->account_number}) berhasil. Sisa saldo: {$formattedBalance}.",
            ['withdrawal_id' => $result['withdrawal']->id, 'status' => 'approved']
        );

        return response()->json([
            'message' => 'Penarikan dana berhasil diproses.',
            'withdrawal' => $result['withdrawal']->load('bankAccount'),
            'balance' => $result['balance'],
        ], 201);
    }

    public function notifications(Request $request): JsonResponse
    {
        $notifications = Notification::where('user_id', $request->user()->id)
            ->latest()
            ->limit(50)
            ->get();

        return response()->json(['notifications' => $notifications]);
    }
}
