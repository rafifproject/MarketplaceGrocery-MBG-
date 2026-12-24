<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\DB;

return new class extends Migration
{
    public function up(): void
    {
        if (DB::getDriverName() === 'pgsql') {
            DB::statement('ALTER TABLE orders DROP CONSTRAINT IF EXISTS orders_payment_method_check');
            DB::statement("ALTER TABLE orders ADD CONSTRAINT orders_payment_method_check CHECK (payment_method IN ('qris', 'transfer', 'cod'))");
        } else {
            DB::statement("ALTER TABLE orders MODIFY COLUMN payment_method ENUM('qris', 'transfer', 'cod') NOT NULL");
        }
    }

    public function down(): void
    {
        if (DB::getDriverName() === 'pgsql') {
            DB::statement('ALTER TABLE orders DROP CONSTRAINT IF EXISTS orders_payment_method_check');
            DB::statement("ALTER TABLE orders ADD CONSTRAINT orders_payment_method_check CHECK (payment_method IN ('qris', 'transfer'))");
        } else {
            DB::statement("ALTER TABLE orders MODIFY COLUMN payment_method ENUM('qris', 'transfer') NOT NULL");
        }
    }
};
