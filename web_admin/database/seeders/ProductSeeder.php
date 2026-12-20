<?php

namespace Database\Seeders;

use App\Models\Category;
use App\Models\Product;
use App\Models\Store;
use App\Models\User;
use App\Models\Wallet;
use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Str;

class ProductSeeder extends Seeder
{
    public function run(): void
    {
        $storesData = [
            'daging' => ['name' => 'Toko Mas Rusdi', 'email' => 'masrusdi@marketplace.test', 'phone' => '081345678901', 'address' => 'Blang Pulo'],
            'frozen' => ['name' => 'Saji Cepat Frozen', 'email' => 'sajicepat@marketplace.test', 'phone' => '081345678902', 'address' => 'Blang Pulo'],
            'sayur-buah' => ['name' => 'FreshOasis Market', 'email' => 'freshoasis@marketplace.test', 'phone' => '081345678903', 'address' => 'Batuphat'],
            'seafood' => ['name' => 'Dapur Sejahtera Store', 'email' => 'dapursejahtera@marketplace.test', 'phone' => '081345678904', 'address' => 'Batuphat'],
            'sembako' => ['name' => 'Warung Sembako Lestari', 'email' => 'sembakolestari@marketplace.test', 'phone' => '081345678905', 'address' => 'Krueng Geukueh'],
        ];

        $stores = [];
        foreach ($storesData as $slug => $info) {
            $seller = User::updateOrCreate(
                ['email' => $info['email']],
                [
                    'name' => $info['name'],
                    'phone' => $info['phone'],
                    'password' => Hash::make('password'),
                    'transaction_pin' => Hash::make('666666'),
                    'role' => 'penjual',
                    'is_active' => true,
                ]
            );

            $store = Store::updateOrCreate(
                ['user_id' => $seller->id],
                [
                    'name' => $info['name'],
                    'handle' => Str::slug($info['name']),
                    'phone' => $info['phone'],
                    'address' => $info['address'],
                    'is_open' => true,
                    'is_verified' => true,
                    'payment_methods' => ['qris' => true, 'transfer' => true],
                ]
            );

            Wallet::firstOrCreate(['store_id' => $store->id], ['balance' => 0]);
            $stores[$slug] = $store;
        }

        $catalog = [
            'daging' => [
                ['name' => 'Daging Sapi Wagyu A5 250gr', 'price' => 289900, 'rating' => 5.0, 'sold_count' => 10, 'location' => 'Blang Pulo', 'image' => 'assets/images/daging_wagyu.png'],
                ['name' => 'Ayam Boiler Negeri', 'price' => 45000, 'rating' => 4.7, 'sold_count' => 25, 'location' => 'Batuphat', 'image' => 'assets/images/daging_ayam_boiler.png'],
                ['name' => 'Paha Ayam Atas Bawah 500gr', 'price' => 49000, 'rating' => 4.7, 'sold_count' => 6, 'location' => 'Krueng Geukueh', 'image' => 'assets/images/daging_paha_atas_bawah.png'],
                ['name' => 'Fresh Beef Ribeye Steak', 'price' => 145000, 'rating' => 4.7, 'sold_count' => 9, 'location' => 'Banda Sakti', 'image' => 'assets/images/daging_ribeye_steak.png'],
                ['name' => 'Paha Ayam (Pentung) 250gr', 'price' => 20000, 'rating' => 5.0, 'sold_count' => 34, 'location' => 'Blang Pulo', 'image' => 'assets/images/daging_paha_pentung.png'],
                ['name' => 'Iga Sapi Brackribs 500gr', 'price' => 75000, 'rating' => 5.0, 'sold_count' => 25, 'location' => 'Batuphat', 'image' => 'assets/images/daging_iga_sapi.png'],
            ],
            'frozen' => [
                ['name' => 'Bakso Ikan Besar Go 500gr', 'price' => 28000, 'rating' => 5.0, 'sold_count' => 10, 'location' => 'Blang Pulo', 'image' => 'assets/images/frozen_bakso_ikan_go.png'],
                ['name' => 'Kanzler Chicken Nugget Original 450gr', 'price' => 43000, 'rating' => 4.7, 'sold_count' => 25, 'location' => 'Batuphat', 'image' => 'assets/images/frozen_kanzler_nugget.png'],
                ['name' => 'Fish Dumpling Cheese 200gr', 'price' => 28000, 'rating' => 4.7, 'sold_count' => 6, 'location' => 'Krueng Geukueh', 'image' => 'assets/images/frozen_fish_dumpling.png'],
                ['name' => 'Dumpling Ayam Shrimp 200gr', 'price' => 34000, 'rating' => 4.7, 'sold_count' => 9, 'location' => 'Banda Sakti', 'image' => 'assets/images/frozen_dumpling_shrimp.png'],
                ['name' => 'Dimsum Keju Frozen (4 pcs)', 'price' => 20000, 'rating' => 5.0, 'sold_count' => 34, 'location' => 'Blang Pulo', 'image' => 'assets/images/frozen_dimsum_keju.png'],
                ['name' => 'Baso Ikan Sakifudo 500gr', 'price' => 32000, 'rating' => 5.0, 'sold_count' => 25, 'location' => 'Batuphat', 'image' => 'assets/images/frozen_sakifudo_baso.png'],
            ],
            'sayur-buah' => [
                ['name' => 'Apel Fuji Lokal 1 Kg', 'price' => 35900, 'rating' => 5.0, 'sold_count' => 10, 'location' => 'Blang Pulo', 'image' => 'assets/images/sayur_apel_fuji.png'],
                ['name' => 'Baby Pak Choi 1 Ikat', 'price' => 7000, 'rating' => 4.7, 'sold_count' => 25, 'location' => 'Batuphat', 'image' => 'assets/images/sayur_pak_choi.png'],
                ['name' => 'Jeruk Sunkist 600gr', 'price' => 58000, 'rating' => 4.7, 'sold_count' => 6, 'location' => 'Krueng Geukueh', 'image' => 'assets/images/sayur_jeruk_sunkist.png'],
                ['name' => 'Kangkung 1 Ikat', 'price' => 2000, 'rating' => 4.7, 'sold_count' => 9, 'location' => 'Banda Sakti', 'image' => 'assets/images/sayur_kangkung.png'],
                ['name' => 'Wortel Segar 500 gr', 'price' => 18000, 'rating' => 5.0, 'sold_count' => 34, 'location' => 'Blang Pulo', 'image' => 'assets/images/sayur_wortel.png'],
                ['name' => 'Salak Pondoh 1 kg', 'price' => 36000, 'rating' => 5.0, 'sold_count' => 25, 'location' => 'Batuphat', 'image' => 'assets/images/sayur_salak.png'],
            ],
            'seafood' => [
                ['name' => 'Kerang Hijau 500gr', 'price' => 289900, 'rating' => 5.0, 'sold_count' => 10, 'location' => 'Blang Pulo', 'image' => 'assets/images/seafood_kerang_hijau.png'],
                ['name' => 'Cumi Asin 250 gr', 'price' => 7000, 'rating' => 4.7, 'sold_count' => 25, 'location' => 'Batuphat', 'image' => 'assets/images/seafood_cumi_asin.png'],
                ['name' => 'Octopus Fresh', 'price' => 21000, 'rating' => 4.7, 'sold_count' => 6, 'location' => 'Krueng Geukueh', 'image' => 'assets/images/seafood_octopus.png'],
                ['name' => 'Fresh Udang', 'price' => 34000, 'rating' => 4.7, 'sold_count' => 9, 'location' => 'Banda Sakti', 'image' => 'assets/images/seafood_udang.png'],
                ['name' => 'Kepiting Fresh', 'price' => 20000, 'rating' => 5.0, 'sold_count' => 34, 'location' => 'Blang Pulo', 'image' => 'assets/images/seafood_kepiting.png'],
                ['name' => 'Norwegian Salmon 500gr', 'price' => 152000, 'rating' => 5.0, 'sold_count' => 25, 'location' => 'Batuphat', 'image' => 'assets/images/seafood_salmon.png'],
            ],
            'sembako' => [
                ['name' => 'Tepung Terigu Segitiga Biru', 'price' => 289900, 'rating' => 5.0, 'sold_count' => 10, 'location' => 'Blang Pulo', 'image' => 'assets/images/sembako_tepung.png'],
                ['name' => 'Teh Celup Sariwangi', 'price' => 7000, 'rating' => 4.7, 'sold_count' => 25, 'location' => 'Batuphat', 'image' => 'assets/images/sembako_teh.png'],
                ['name' => 'Minyak Goreng Bimoli 1 L', 'price' => 21000, 'rating' => 4.7, 'sold_count' => 6, 'location' => 'Krueng Geukueh', 'image' => 'assets/images/sembako_minyak.png'],
                ['name' => 'Kecap Bango Botol', 'price' => 34000, 'rating' => 4.7, 'sold_count' => 9, 'location' => 'Banda Sakti', 'image' => 'assets/images/sembako_kecap.png'],
                ['name' => 'Gulaku Gula Pasir', 'price' => 20000, 'rating' => 5.0, 'sold_count' => 34, 'location' => 'Blang Pulo', 'image' => 'assets/images/sembako_gulaku.png'],
                ['name' => 'Beras Sania', 'price' => 152000, 'rating' => 5.0, 'sold_count' => 25, 'location' => 'Batuphat', 'image' => 'assets/images/sembako_beras.png'],
            ],
        ];

        foreach ($catalog as $slug => $items) {
            $category = Category::where('slug', $slug)->first();
            $store = $stores[$slug];

            if (! $category) {
                continue;
            }

            foreach ($items as $item) {
                $productSlug = Str::slug($item['name']);
                Product::updateOrCreate(
                    ['slug' => $productSlug, 'store_id' => $store->id],
                    [
                        'category_id' => $category->id,
                        'name' => $item['name'],
                        'price' => $item['price'],
                        'stock' => 50,
                        'sold_count' => $item['sold_count'],
                        'rating' => $item['rating'],
                        'image' => $item['image'],
                        'location' => $item['location'],
                        'has_gratis_ongkir' => true,
                        'is_terlaris' => $item['sold_count'] >= 25,
                        'is_active' => true,
                    ]
                );
            }
        }
    }
}
