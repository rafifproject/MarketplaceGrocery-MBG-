<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('orders', function (Blueprint $table) {
            $table->id();
            $table->string('order_code')->unique();
            $table->foreignId('buyer_id')->constrained('users')->cascadeOnDelete();
            $table->foreignId('store_id')->constrained()->cascadeOnDelete();
            $table->json('address_snapshot');
            $table->enum('payment_method', ['qris', 'transfer']);
            $table->enum('payment_status', ['unpaid', 'paid', 'failed', 'refunded'])->default('unpaid');
            $table->string('payment_proof')->nullable();
            $table->enum('status', [
                'belum_bayar',
                'belum_diproses',
                'dikemas',
                'dikirim',
                'selesai',
                'dibatalkan',
            ])->default('belum_bayar');
            $table->unsignedBigInteger('total_price');
            $table->string('delivery_estimate')->nullable();
            $table->text('delivery_note')->nullable();
            $table->text('cancellation_reason')->nullable();
            $table->timestamp('paid_at')->nullable();
            $table->timestamp('completed_at')->nullable();
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('orders');
    }
};
