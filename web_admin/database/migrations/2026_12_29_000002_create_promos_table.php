<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('promos', function (Blueprint $table) {
            $table->id();
            $table->string('title');
            $table->string('description')->nullable();
            $table->text('image');
            $table->integer('sort_order')->default(0);
            $table->boolean('is_active')->default(true);
            $table->timestamps();
        });

        DB::table('promos')->insert([
            [
                'title' => 'Promo Pengguna Baru - Diskon s.d. 50%',
                'description' => 'Gratis Ongkir Tanpa Min. Belanja',
                'image' => 'assets/images/banner_promo_green.png',
                'sort_order' => 1,
                'is_active' => true,
                'created_at' => now(),
                'updated_at' => now(),
            ],
            [
                'title' => 'Cashback s.d. 25%',
                'description' => 'Promo spesial belanja kebutuhan harian',
                'image' => 'assets/images/banner_promo_blue.png',
                'sort_order' => 2,
                'is_active' => true,
                'created_at' => now(),
                'updated_at' => now(),
            ],
        ]);
    }

    public function down(): void
    {
        Schema::dropIfExists('promos');
    }
};
