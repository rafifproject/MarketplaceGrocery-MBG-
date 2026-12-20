<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

class Order extends Model
{
    protected $fillable = [
        'order_code',
        'buyer_id',
        'store_id',
        'address_snapshot',
        'payment_method',
        'payment_status',
        'payment_proof',
        'status',
        'total_price',
        'delivery_estimate',
        'delivery_note',
        'cancellation_reason',
        'paid_at',
        'completed_at',
    ];

    protected function casts(): array
    {
        return [
            'address_snapshot' => 'array',
            'total_price' => 'integer',
            'paid_at' => 'datetime',
            'completed_at' => 'datetime',
        ];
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
