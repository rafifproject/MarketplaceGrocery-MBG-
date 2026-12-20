<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('users', function (Blueprint $table) {
            $table->string('password')->nullable()->change();
            $table->enum('role', ['admin', 'penjual', 'pembeli'])->default('pembeli')->after('email');
            $table->string('phone', 25)->nullable()->after('role');
            $table->string('avatar')->nullable()->after('phone');
            $table->string('google_id')->nullable()->unique()->after('avatar');
            $table->text('fcm_token')->nullable()->after('google_id');
            $table->string('transaction_pin')->nullable()->after('fcm_token');
            $table->string('language', 5)->default('id')->after('transaction_pin');
            $table->boolean('is_active')->default(true)->after('language');
        });
    }

    public function down(): void
    {
        Schema::table('users', function (Blueprint $table) {
            $table->dropUnique(['google_id']);
            $table->dropColumn([
                'role',
                'phone',
                'avatar',
                'google_id',
                'fcm_token',
                'transaction_pin',
                'language',
                'is_active',
            ]);
            $table->string('password')->nullable(false)->change();
        });
    }
};
