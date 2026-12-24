<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('order_items', function (Blueprint $table) {
            $table->text('product_image')->nullable()->change();
        });

        Schema::table('reviews', function (Blueprint $table) {
            $table->text('image')->nullable()->change();
        });
    }

    public function down(): void
    {
        Schema::table('order_items', function (Blueprint $table) {
            $table->string('product_image', 255)->nullable()->change();
        });

        Schema::table('reviews', function (Blueprint $table) {
            $table->string('image', 255)->nullable()->change();
        });
    }
};
