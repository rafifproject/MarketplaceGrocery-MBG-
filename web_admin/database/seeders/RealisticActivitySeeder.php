<?php

namespace Database\Seeders;

use App\Models\Address;
use App\Models\BankAccount;
use App\Models\Order;
use App\Models\OrderItem;
use App\Models\Product;
use App\Models\Review;
use App\Models\Store;
use App\Models\User;
use App\Models\Wallet;
use App\Models\Withdrawal;
use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\DB;

class RealisticActivitySeeder extends Seeder
{
    public function run(): void
    {
        if (Order::where('order_code', 'like', 'ORD-SEED-%')->exists()) {
            $this->command?->info('RealisticActivitySeeder already seeded. Skipping duplicate insert.');

            return;
        }

        $buyers = User::where('role', 'pembeli')->get();
        $stores = Store::with('products')->get();

        if ($buyers->isEmpty() || $stores->isEmpty()) {
            $this->command?->warn('No buyers or stores found.');

            return;
        }

        // 1. Ensure each buyer has at least one saved address
        $defaultAddresses = [
            ['area' => 'Blang Pulo, Lhokseumawe', 'street' => 'Jl. Merdeka No. 14', 'detail' => 'Rumah pagar hijau'],
            ['area' => 'Banda Sakti, Lhokseumawe', 'street' => 'Jl. Sudirman No. 88', 'detail' => 'Sebelah apotek'],
            ['area' => 'Bukit Indah, Lhokseumawe', 'street' => 'Jl. Kampus Unimal No. 7', 'detail' => 'Kos mahasiswa'],
        ];

        foreach ($buyers as $idx => $buyer) {
            if ($buyer->addresses()->count() === 0) {
                $addr = $defaultAddresses[$idx % count($defaultAddresses)];
                Address::create([
                    'user_id' => $buyer->id,
                    'nama_penerima' => $buyer->name,
                    'phone' => $buyer->phone ?: '081234567890',
                    'area' => $addr['area'],
                    'street' => $addr['street'],
                    'detail' => $addr['detail'],
                    'is_utama' => true,
                ]);
            }
        }

        $now = now();
        $weekStart = $now->copy()->startOfWeek(\Carbon\CarbonInterface::MONDAY);

        $comments = [
            'Produk segar dan sesuai deskripsi, pengiriman sangat cepat!',
            'Kualitas bagus banget, pengemasan rapi dan aman.',
            'Harga terjangkau, toko sangat responsif. Langganan terus!',
            'Mantap, barang datang dalam kondisi segar dan timbangan pas.',
            'Sudah beberapa kali belanja di sini, selalu puas.',
        ];

        $paymentMethods = ['qris', 'transfer'];
        $seq = 1;

        DB::transaction(function () use ($stores, $buyers, $now, $weekStart, $comments, $paymentMethods, &$seq) {
            foreach ($stores as $sIdx => $store) {
                $products = $store->products;
                if ($products->isEmpty()) {
                    continue;
                }

                // A. Completed orders across current week (Sen..today)
                $daysIntoWeek = min(6, $now->dayOfWeekIso - 1);
                for ($d = 0; $d <= $daysIntoWeek; $d++) {
                    $orderTime = $weekStart->copy()->addDays($d)->setTime(10 + ($d % 6), 15);
                    $ordersPerDay = ($d === $daysIntoWeek || $d === 2 || $d === 4) ? 2 : 1;

                    for ($k = 0; $k < $ordersPerDay; $k++) {
                        $buyer = $buyers[($seq + $k) % $buyers->count()];
                        $prod = $products[($d + $k) % $products->count()];
                        $qty = 1 + (($d + $k + $sIdx) % 3);
                        $subtotal = $prod->price * $qty;

                        $order = Order::create([
                            'order_code' => sprintf('ORD-SEED-%04d', $seq++),
                            'buyer_id' => $buyer->id,
                            'store_id' => $store->id,
                            'address_snapshot' => [
                                'recipient_name' => $buyer->name,
                                'phone' => $buyer->phone ?: '081234567890',
                                'street' => 'Jl. Merdeka No. 14, Blang Pulo, Lhokseumawe',
                            ],
                            'payment_method' => $paymentMethods[$seq % 2],
                            'payment_status' => 'paid',
                            'status' => 'selesai',
                            'total_price' => $subtotal,
                            'delivery_estimate' => 'Estimasi tiba 30-45 menit',
                            'paid_at' => $orderTime,
                            'completed_at' => $orderTime->copy()->addMinutes(40),
                            'created_at' => $orderTime,
                            'updated_at' => $orderTime->copy()->addMinutes(40),
                        ]);

                        OrderItem::create([
                            'order_id' => $order->id,
                            'product_id' => $prod->id,
                            'product_name' => $prod->name,
                            'product_image' => $prod->image,
                            'price' => $prod->price,
                            'quantity' => $qty,
                            'subtotal' => $subtotal,
                            'created_at' => $orderTime,
                            'updated_at' => $orderTime,
                        ]);

                        Review::create([
                            'order_id' => $order->id,
                            'product_id' => $prod->id,
                            'buyer_id' => $buyer->id,
                            'rating' => ($seq % 5 === 0) ? 4 : 5,
                            'comment' => $comments[$seq % count($comments)],
                            'seller_reply' => ($seq % 2 === 0) ? 'Terima kasih sudah berbelanja di toko kami!' : null,
                            'replied_at' => ($seq % 2 === 0) ? $orderTime->copy()->addHours(2) : null,
                            'created_at' => $orderTime->copy()->addHour(),
                            'updated_at' => $orderTime->copy()->addHour(),
                        ]);
                    }
                }

                // B. Historical monthly orders (1..5 months ago) for Bulanan & Tahunan chart
                for ($m = 1; $m <= 5; $m++) {
                    $mTime = $now->copy()->subMonths($m)->day(12)->setTime(14, 0);
                    $buyer = $buyers[($m + $sIdx) % $buyers->count()];
                    $prod = $products[($m + 1) % $products->count()];
                    $qty = 2 + ($m % 3);
                    $subtotal = $prod->price * $qty;

                    $order = Order::create([
                        'order_code' => sprintf('ORD-SEED-%04d', $seq++),
                        'buyer_id' => $buyer->id,
                        'store_id' => $store->id,
                        'address_snapshot' => [
                            'recipient_name' => $buyer->name,
                            'phone' => $buyer->phone ?: '081234567890',
                            'street' => 'Jl. Sudirman No. 88, Banda Sakti, Lhokseumawe',
                        ],
                        'payment_method' => 'qris',
                        'payment_status' => 'paid',
                        'status' => 'selesai',
                        'total_price' => $subtotal,
                        'delivery_estimate' => 'Estimasi tiba 30-45 menit',
                        'paid_at' => $mTime,
                        'completed_at' => $mTime->copy()->addHour(),
                        'created_at' => $mTime,
                        'updated_at' => $mTime->copy()->addHour(),
                    ]);

                    OrderItem::create([
                        'order_id' => $order->id,
                        'product_id' => $prod->id,
                        'product_name' => $prod->name,
                        'product_image' => $prod->image,
                        'price' => $prod->price,
                        'quantity' => $qty,
                        'subtotal' => $subtotal,
                        'created_at' => $mTime,
                        'updated_at' => $mTime,
                    ]);
                }

                // C. Active incoming orders (belum_diproses & dikemas) for Pesanan Masuk & Dana diproses
                foreach (['belum_diproses', 'dikemas'] as $aIdx => $activeStatus) {
                    $buyer = $buyers[($aIdx + $sIdx) % $buyers->count()];
                    $prod = $products[$aIdx % $products->count()];
                    $qty = 1 + $aIdx;
                    $subtotal = $prod->price * $qty;
                    $aTime = $now->copy()->subMinutes(20 * ($aIdx + 1));

                    $order = Order::create([
                        'order_code' => sprintf('ORD-SEED-%04d', $seq++),
                        'buyer_id' => $buyer->id,
                        'store_id' => $store->id,
                        'address_snapshot' => [
                            'recipient_name' => $buyer->name,
                            'phone' => $buyer->phone ?: '081234567890',
                            'street' => 'Jl. Kampus Unimal No. 7, Bukit Indah',
                        ],
                        'payment_method' => 'qris',
                        'payment_status' => 'paid',
                        'status' => $activeStatus,
                        'total_price' => $subtotal,
                        'delivery_estimate' => 'Estimasi tiba 30-45 menit',
                        'paid_at' => $aTime,
                        'created_at' => $aTime,
                        'updated_at' => $aTime,
                    ]);

                    OrderItem::create([
                        'order_id' => $order->id,
                        'product_id' => $prod->id,
                        'product_name' => $prod->name,
                        'product_image' => $prod->image,
                        'price' => $prod->price,
                        'quantity' => $qty,
                        'subtotal' => $subtotal,
                        'created_at' => $aTime,
                        'updated_at' => $aTime,
                    ]);
                }

                // D. Bank account + 1 approved withdrawal + sync wallet balance
                $bank = BankAccount::firstOrCreate(
                    ['store_id' => $store->id, 'bank_name' => 'BSI'],
                    [
                        'account_number' => '7100'.str_pad((string) ($store->id * 12345), 6, '0', STR_PAD_LEFT),
                        'account_holder' => $store->name,
                        'is_primary' => true,
                    ]
                );

                $totalCompletedRevenue = (int) Order::where('store_id', $store->id)
                    ->where('status', 'selesai')
                    ->sum('total_price');

                $withdrawAmount = $totalCompletedRevenue >= 150000 ? 100000 : (int) floor($totalCompletedRevenue / 2);
                if ($withdrawAmount >= 10000) {
                    Withdrawal::create([
                        'store_id' => $store->id,
                        'bank_account_id' => $bank->id,
                        'amount' => $withdrawAmount,
                        'status' => 'approved',
                        'processed_at' => $now->copy()->subDays(2),
                        'created_at' => $now->copy()->subDays(2),
                        'updated_at' => $now->copy()->subDays(2),
                    ]);
                } else {
                    $withdrawAmount = 0;
                }

                $wallet = Wallet::firstOrCreate(['store_id' => $store->id], ['balance' => 0]);
                $wallet->update(['balance' => max(0, $totalCompletedRevenue - $withdrawAmount)]);
            }

            // E. Recalculate Product sold_count, rating, reviews_count & Store rating from real DB rows
            foreach (Product::all() as $product) {
                $soldSum = (int) OrderItem::where('product_id', $product->id)
                    ->whereHas('order', fn ($q) => $q->where('status', 'selesai'))
                    ->sum('quantity');

                $reviewsCount = Review::where('product_id', $product->id)->count();
                $avgRating = $reviewsCount > 0
                    ? round((float) Review::where('product_id', $product->id)->avg('rating'), 1)
                    : 5.0;

                $product->update([
                    'sold_count' => $soldSum,
                    'rating' => $avgRating,
                ]);
            }
        });

        $this->command?->info('RealisticActivitySeeder completed successfully!');
    }
}
