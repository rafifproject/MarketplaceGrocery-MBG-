<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\DB;

return new class extends Migration
{
    public function up(): void
    {
        $items = [
            [
                'title' => 'Diskon Akhir Bulan 50%',
                'description' => 'Gratis Ongkir Tanpa Minimal Belanja',
                'image' => 'https://mybiggrocery.up.railway.app/images/promos/diskon_akhir_bulan.jpg',
                'sort_order' => 3,
                'is_active' => true,
            ],
            [
                'title' => 'Gratis Ongkir',
                'description' => 'Gratis Ongkir Tanpa Minimal Belanja',
                'image' => 'https://mybiggrocery.up.railway.app/images/promos/gratis_ongkir.jpg',
                'sort_order' => 4,
                'is_active' => true,
            ],
            [
                'title' => 'Diskon Rumah Tangga',
                'description' => 'Diskon kebutuhan rumah tangga',
                'image' => 'https://mybiggrocery.up.railway.app/images/promos/diskon_rumah_tangga.jpg',
                'sort_order' => 5,
                'is_active' => true,
            ],
        ];

        foreach ($items as $item) {
            $exists = DB::table('promos')->where('title', $item['title'])->exists();
            if (! $exists) {
                DB::table('promos')->insert(array_merge($item, [
                    'created_at' => now(),
                    'updated_at' => now(),
                ]));
            }
        }
    }

    public function down(): void
    {
        DB::table('promos')->whereIn('title', [
            'Diskon Akhir Bulan 50%',
            'Gratis Ongkir',
            'Diskon Rumah Tangga',
        ])->delete();
    }
};
