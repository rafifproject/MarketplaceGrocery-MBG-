<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('orders', function (Blueprint $table) {
            $table->string('midtrans_order_id')->nullable()->index()->after('payment_proof');
            $table->string('midtrans_transaction_id')->nullable()->after('midtrans_order_id');
            $table->string('midtrans_payment_type')->nullable()->after('midtrans_transaction_id');
            $table->string('midtrans_bank')->nullable()->after('midtrans_payment_type');
            $table->string('midtrans_va_number')->nullable()->after('midtrans_bank');
            $table->text('midtrans_qr_url')->nullable()->after('midtrans_va_number');
        });
    }

    public function down(): void
    {
        Schema::table('orders', function (Blueprint $table) {
            $table->dropColumn([
                'midtrans_order_id',
                'midtrans_transaction_id',
                'midtrans_payment_type',
                'midtrans_bank',
                'midtrans_va_number',
                'midtrans_qr_url',
            ]);
        });
    }
};
