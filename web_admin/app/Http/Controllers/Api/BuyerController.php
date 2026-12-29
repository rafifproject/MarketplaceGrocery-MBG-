<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Address;
use App\Models\CartItem;
use App\Models\Category;
use App\Models\Chat;
use App\Models\ChatMessage;
use App\Models\Notification;
use App\Models\Order;
use App\Models\OrderItem;
use App\Models\Product;
use App\Models\Promo;
use App\Models\Review;
use App\Models\Store;
use App\Services\FirebaseService;
use App\Services\MidtransService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;
use Illuminate\Validation\Rule;

class BuyerController extends Controller
{
    public function __construct(
        private readonly FirebaseService $firebase
    ) {}

    public function home(): JsonResponse
    {
        $categories = Category::orderBy('id')->get();
        $terlaris = Product::with(['store:id,name,is_open', 'category:id,name,slug'])
            ->where('is_active', true)
            ->where('is_terlaris', true)
            ->limit(10)
            ->get();

        $products = Product::with(['store:id,name,is_open', 'category:id,name,slug'])
            ->where('is_active', true)
            ->latest()
            ->limit(20)
            ->get();

        return response()->json([
            'categories' => $categories,
            'terlaris' => $terlaris,
            'products' => $products,
        ]);
    }

    public function products(Request $request): JsonResponse
    {
        $query = Product::with(['store:id,name,avatar,is_open', 'category:id,name,slug'])
            ->where('is_active', true);

        if ($request->filled('category_id')) {
            $query->where('category_id', $request->integer('category_id'));
        }

        if ($request->filled('category_slug')) {
            $query->whereHas('category', fn ($q) => $q->where('slug', $request->string('category_slug')));
        }

        if ($request->filled('store_id')) {
            $query->where('store_id', $request->integer('store_id'));
        }

        if ($request->filled('search')) {
            $search = '%'.$request->string('search').'%';
            $query->where('name', 'like', $search);
        }

        $perPage = min(max($request->integer('per_page', 20), 1), 100);

        return response()->json($query->latest()->paginate($perPage));
    }

    public function productDetail(int $id): JsonResponse
    {
        $product = Product::with([
            'store:id,name,handle,avatar,is_open,followers_count,address',
            'category:id,name,slug',
            'reviews.buyer:id,name,avatar',
        ])->findOrFail($id);

        return response()->json(['product' => $product]);
    }

    public function storeDetail(int $id): JsonResponse
    {
        $store = Store::with([
            'products' => fn ($q) => $q->where('is_active', true)->latest(),
        ])->findOrFail($id);

        return response()->json(['store' => $store]);
    }

    // --- Addresses ---
    public function addresses(Request $request): JsonResponse
    {
        $addresses = $request->user()->addresses()->orderByDesc('is_utama')->latest()->get();

        return response()->json(['addresses' => $addresses]);
    }

    public function storeAddress(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'nama_penerima' => ['required', 'string', 'max:255'],
            'phone' => ['required', 'string', 'max:25'],
            'area' => ['required', 'string', 'max:255'],
            'street' => ['required', 'string', 'max:255'],
            'detail' => ['nullable', 'string'],
            'is_utama' => ['boolean'],
        ]);

        $address = DB::transaction(function () use ($request, $validated) {
            if (! empty($validated['is_utama'])) {
                $request->user()->addresses()->update(['is_utama' => false]);
            }

            return $request->user()->addresses()->create($validated);
        });

        return response()->json(['message' => 'Alamat ditambahkan.', 'address' => $address], 201);
    }

    public function updateAddress(Request $request, int $id): JsonResponse
    {
        $address = $request->user()->addresses()->findOrFail($id);

        $validated = $request->validate([
            'nama_penerima' => ['sometimes', 'string', 'max:255'],
            'phone' => ['sometimes', 'string', 'max:25'],
            'area' => ['sometimes', 'string', 'max:255'],
            'street' => ['sometimes', 'string', 'max:255'],
            'detail' => ['nullable', 'string'],
            'is_utama' => ['boolean'],
        ]);

        DB::transaction(function () use ($request, $address, $validated) {
            if (! empty($validated['is_utama'])) {
                $request->user()->addresses()->where('id', '!=', $address->id)->update(['is_utama' => false]);
            }
            $address->update($validated);
        });

        return response()->json(['message' => 'Alamat diperbarui.', 'address' => $address->fresh()]);
    }

    public function deleteAddress(Request $request, int $id): JsonResponse
    {
        $address = $request->user()->addresses()->findOrFail($id);
        $address->delete();

        return response()->json(['message' => 'Alamat dihapus.']);
    }

    // --- Cart ---
    public function cart(Request $request): JsonResponse
    {
        $items = $request->user()
            ->cartItems()
            ->with(['product.store:id,name,is_open'])
            ->get();

        return response()->json(['items' => $items]);
    }

    public function addToCart(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'product_id' => ['required', 'exists:products,id'],
            'quantity' => ['required', 'integer', 'min:1'],
        ]);

        $product = Product::findOrFail($validated['product_id']);
        if (! $product->is_active || $product->stock < $validated['quantity']) {
            return response()->json(['message' => 'Stok produk tidak mencukupi.'], 422);
        }

        $item = CartItem::where('user_id', $request->user()->id)
            ->where('product_id', $product->id)
            ->first();

        if ($item) {
            $item->increment('quantity', $validated['quantity']);
        } else {
            $item = CartItem::create([
                'user_id' => $request->user()->id,
                'product_id' => $product->id,
                'quantity' => $validated['quantity'],
            ]);
        }

        return response()->json(['message' => 'Produk ditambahkan ke keranjang.', 'item' => $item->load('product')], 201);
    }

    public function updateCartItem(Request $request, int $id): JsonResponse
    {
        $item = $request->user()->cartItems()->findOrFail($id);
        $validated = $request->validate([
            'quantity' => ['required', 'integer', 'min:1'],
        ]);

        if ($item->product && $item->product->stock < $validated['quantity']) {
            return response()->json(['message' => 'Stok produk tidak mencukupi.'], 422);
        }

        $item->update(['quantity' => $validated['quantity']]);

        return response()->json(['message' => 'Keranjang diperbarui.', 'item' => $item]);
    }

    public function removeCartItem(Request $request, int $id): JsonResponse
    {
        $request->user()->cartItems()->findOrFail($id)->delete();

        return response()->json(['message' => 'Item dihapus dari keranjang.']);
    }

    // --- Checkout & Orders ---
    public function checkout(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'address_id' => ['nullable', 'exists:addresses,id'],
            'payment_method' => ['required', Rule::in(['qris', 'transfer', 'cod'])],
            'delivery_note' => ['nullable', 'string'],
            'total_price' => ['nullable', 'integer', 'min:0'],
            'items' => ['required', 'array', 'min:1'],
            'items.*.product_id' => ['nullable', 'exists:products,id'],
            'items.*.product_name' => ['nullable', 'string'],
            'items.*.quantity' => ['required', 'integer', 'min:1'],
        ]);

        $buyer = $request->user();
        $address = ! empty($validated['address_id'])
            ? $buyer->addresses()->find($validated['address_id'])
            : $buyer->addresses()->orderByDesc('is_utama')->first();

        $createdOrders = DB::transaction(function () use ($buyer, $address, $validated) {
            $groupedByStore = [];

            foreach ($validated['items'] as $row) {
                $product = ! empty($row['product_id'])
                    ? Product::lockForUpdate()->findOrFail($row['product_id'])
                    : Product::lockForUpdate()->where('name', 'like', '%'.($row['product_name'] ?? '').'%')->first();

                if (! $product && ! empty($row['product_name'])) {
                    $firstWord = explode(' ', trim($row['product_name']))[0];
                    $product = Product::lockForUpdate()->where('name', 'like', '%'.$firstWord.'%')->first();
                }

                $product ??= Product::lockForUpdate()->firstOrFail();

                if (! $product->is_active || $product->stock < $row['quantity']) {
                    abort(422, "Stok {$product->name} tidak mencukupi.");
                }

                $groupedByStore[$product->store_id][] = [
                    'product' => $product,
                    'quantity' => $row['quantity'],
                ];
            }

            $orders = [];

            foreach ($groupedByStore as $storeId => $entries) {
                $totalPrice = 0;
                foreach ($entries as $entry) {
                    $totalPrice += $entry['product']->price * $entry['quantity'];
                }

                $finalTotal = $validated['total_price'] ?? $totalPrice;

                $isCod = $validated['payment_method'] === 'cod';

                $existingPending = Order::where('buyer_id', $buyer->id)
                    ->where('store_id', $storeId)
                    ->where('payment_method', $validated['payment_method'])
                    ->where('status', $isCod ? 'belum_diproses' : 'belum_bayar')
                    ->where('total_price', $finalTotal)
                    ->where('created_at', '>=', now()->subMinutes(2))
                    ->first();

                if ($existingPending) {
                    $orders[] = $existingPending->load(['items', 'store:id,name']);
                    continue;
                }

                $order = Order::create([
                    'order_code' => 'ORD-'.strtoupper(Str::random(8)),
                    'buyer_id' => $buyer->id,
                    'store_id' => $storeId,
                    'address_snapshot' => $address ? [
                        'nama_penerima' => $address->nama_penerima,
                        'phone' => $address->phone,
                        'area' => $address->area,
                        'street' => $address->street,
                        'detail' => $address->detail,
                    ] : [
                        'nama_penerima' => $buyer->name,
                        'phone' => $buyer->phone ?? '-',
                        'area' => 'Lhokseumawe',
                        'street' => 'Alamat Pembeli',
                        'detail' => '-',
                    ],
                    'payment_method' => $validated['payment_method'],
                    'payment_status' => 'unpaid',
                    'status' => $isCod ? 'belum_diproses' : 'belum_bayar',
                    'total_price' => $finalTotal,
                    'delivery_note' => $validated['delivery_note'] ?? ($isCod ? 'Bayar di tempat (COD)' : null),
                ]);

                foreach ($entries as $entry) {
                    $product = $entry['product'];
                    $qty = $entry['quantity'];

                    OrderItem::create([
                        'order_id' => $order->id,
                        'product_id' => $product->id,
                        'product_name' => $product->name,
                        'product_image' => $product->image,
                        'price' => $product->price,
                        'quantity' => $qty,
                        'subtotal' => $product->price * $qty,
                    ]);

                    $product->decrement('stock', $qty);
                }

                // Hapus dari keranjang jika ada
                $productIds = collect($entries)->pluck('product.id')->all();
                $buyer->cartItems()->whereIn('product_id', $productIds)->delete();

                if ($isCod) {
                    $store = Store::with('owner')->find($storeId);
                    if ($store?->owner) {
                        $this->firebase->notifyUser(
                            $store->owner,
                            'order',
                            'Pesanan COD Baru Masuk',
                            "Pesanan {$order->order_code} (COD) dari {$buyer->name} senilai Rp ".number_format($order->total_price, 0, ',', '.').' siap diproses.',
                            ['order_id' => $order->id, 'order_code' => $order->order_code]
                        );
                    }
                }

                $orders[] = $order->load(['items', 'store:id,name']);
            }

            return $orders;
        });

        return response()->json([
            'message' => 'Pesanan berhasil dibuat.',
            'orders' => $createdOrders,
        ], 201);
    }

    public function orders(Request $request): JsonResponse
    {
        Order::autoCompleteExpired(buyerId: $request->user()->id);

        $query = $request->user()
            ->orders()
            ->with(['items.product:id,image', 'store:id,name,avatar', 'reviews'])
            ->latest();

        if ($request->filled('status')) {
            $query->where('status', $request->string('status'));
        }

        return response()->json(['orders' => $query->get()]);
    }

    public function orderDetail(Request $request, int $id): JsonResponse
    {
        Order::autoCompleteExpired(buyerId: $request->user()->id);

        $order = $request->user()
            ->orders()
            ->with(['items', 'store:id,name,avatar,phone', 'reviews'])
            ->findOrFail($id);

        return response()->json(['order' => $order]);
    }

    public function confirmPayment(Request $request, int $id): JsonResponse
    {
        $order = $request->user()->orders()->findOrFail($id);

        if ($order->status !== 'belum_bayar') {
            return response()->json(['message' => 'Pesanan sudah dibayar atau diproses.'], 422);
        }

        $validated = $request->validate([
            'payment_proof' => ['nullable', 'string', 'max:500'],
        ]);

        $order->update([
            'payment_status' => 'paid',
            'payment_proof' => $validated['payment_proof'] ?? $order->payment_proof,
            'status' => 'belum_diproses',
            'paid_at' => now(),
        ]);

        $storeOwner = $order->store?->owner;
        if ($storeOwner) {
            $this->firebase->notifyUser(
                $storeOwner,
                'order',
                'Pembayaran Diterima',
                "Pesanan {$order->order_code} sudah dibayar dan siap diproses.",
                ['order_id' => $order->id]
            );
        }

        return response()->json(['message' => 'Pembayaran dikonfirmasi.', 'order' => $order->fresh()]);
    }

    public function chargeMidtrans(Request $request, int $id): JsonResponse
    {
        $order = $request->user()->orders()->findOrFail($id);

        if ($order->payment_status === 'paid') {
            return response()->json([
                'paid' => true,
                'midtrans' => [
                    'midtrans_order_id' => $order->midtrans_order_id,
                    'payment_type' => $order->midtrans_payment_type,
                    'qr_url' => $order->midtrans_qr_url,
                    'va_number' => $order->midtrans_va_number,
                    'bank' => $order->midtrans_bank,
                ],
                'order' => $order,
            ]);
        }

        $validated = $request->validate([
            'channel' => ['nullable', 'string', 'max:50'],
        ]);

        try {
            $midtransData = app(MidtransService::class)->chargeOrder($order, $validated['channel'] ?? null);

            return response()->json([
                'paid' => false,
                'midtrans' => $midtransData,
                'order' => $order->fresh(),
            ]);
        } catch (\Throwable $e) {
            return response()->json([
                'message' => $e->getMessage(),
            ], 422);
        }
    }

    public function checkMidtransStatus(Request $request, int $id): JsonResponse
    {
        $order = $request->user()->orders()->findOrFail($id);

        if ($order->payment_status === 'paid') {
            return response()->json([
                'paid' => true,
                'transaction_status' => 'settlement',
                'order' => $order,
            ]);
        }

        if (! $order->midtrans_order_id) {
            return response()->json([
                'paid' => false,
                'transaction_status' => 'pending',
                'order' => $order,
            ]);
        }

        $midtrans = app(MidtransService::class);
        $statusPayload = $midtrans->checkStatus($order->midtrans_order_id);
        $fresh = $midtrans->applyTransactionStatus($order, $statusPayload);

        return response()->json([
            'paid' => $fresh->payment_status === 'paid',
            'transaction_status' => $statusPayload['transaction_status'] ?? 'pending',
            'order' => $fresh,
        ]);
    }

    public function confirmReceived(Request $request, int $id): JsonResponse
    {
        $order = $request->user()->orders()->findOrFail($id);

        if ($order->status !== 'dikirim') {
            return response()->json(['message' => 'Pesanan belum berstatus dikirim.'], 422);
        }

        $order->markAsCompleted($this->firebase, false);

        return response()->json(['message' => 'Pesanan selesai.', 'order' => $order->fresh()]);
    }

    public function cancelOrder(Request $request, int $id): JsonResponse
    {
        $order = $request->user()->orders()->with(['items', 'store.owner'])->findOrFail($id);

        if (! in_array($order->status, ['belum_bayar', 'belum_diproses', 'dikemas'], true)) {
            return response()->json([
                'message' => 'Pesanan yang sudah dikirim atau selesai tidak dapat dibatalkan.',
            ], 422);
        }

        $validated = $request->validate([
            'cancellation_reason' => ['nullable', 'string', 'max:500'],
        ]);

        $wasPaid = $order->payment_status === 'paid';

        DB::transaction(function () use ($order, $validated, $wasPaid) {
            foreach ($order->items as $item) {
                if ($item->product_id) {
                    Product::where('id', $item->product_id)->increment('stock', $item->quantity);
                }
            }

            $order->update([
                'status' => 'dibatalkan',
                'payment_status' => $wasPaid ? 'refunded' : $order->payment_status,
                'cancellation_reason' => $validated['cancellation_reason'] ?: 'Dibatalkan oleh pembeli',
            ]);
        });

        $refundMessage = null;
        if ($wasPaid) {
            $formattedRefund = 'Rp '.number_format($order->total_price, 0, ',', '.');
            $refundMessage = "Saldo {$formattedRefund} telah dikembalikan ke rekening/e-wallet Anda.";

            $this->firebase->notifyUser(
                $request->user(),
                'finance',
                'Pengembalian Dana Pembatalan',
                "Pesanan {$order->order_code} dibatalkan. {$refundMessage}",
                ['order_id' => $order->id, 'status' => 'dibatalkan', 'refund_amount' => $order->total_price]
            );
        }

        if ($order->store?->owner) {
            $this->firebase->notifyUser(
                $order->store->owner,
                'order',
                'Pesanan Dibatalkan Pembeli',
                "Pesanan {$order->order_code} telah dibatalkan oleh pembeli.",
                ['order_id' => $order->id, 'status' => 'dibatalkan']
            );
        }

        return response()->json([
            'message' => 'Pesanan berhasil dibatalkan.',
            'refunded' => $wasPaid,
            'refund_message' => $refundMessage,
            'order' => $order->fresh(),
        ]);
    }

    public function submitReview(Request $request, int $orderId): JsonResponse
    {
        $order = $request->user()->orders()->findOrFail($orderId);

        if ($order->status !== 'selesai') {
            return response()->json(['message' => 'Ulasan hanya bisa diberikan setelah pesanan selesai.'], 422);
        }

        $validated = $request->validate([
            'product_id' => ['required', 'exists:products,id'],
            'rating' => ['required', 'integer', 'min:1', 'max:5'],
            'comment' => ['nullable', 'string'],
            'image' => ['nullable', 'string'],
        ]);

        $review = DB::transaction(function () use ($request, $order, $validated) {
            $review = Review::updateOrCreate(
                [
                    'order_id' => $order->id,
                    'product_id' => $validated['product_id'],
                    'buyer_id' => $request->user()->id,
                ],
                [
                    'rating' => $validated['rating'],
                    'comment' => $validated['comment'] ?? null,
                    'image' => $validated['image'] ?? null,
                ]
            );

            $avgRating = Review::where('product_id', $validated['product_id'])->avg('rating') ?? 0;
            Product::where('id', $validated['product_id'])->update(['rating' => round($avgRating, 2)]);

            return $review;
        });

        return response()->json(['message' => 'Ulasan berhasil dikirim.', 'review' => $review], 201);
    }

    public function submitDirectReview(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'product_id' => ['nullable', 'exists:products,id'],
            'product_name' => ['nullable', 'string'],
            'order_id' => ['nullable', 'exists:orders,id'],
            'rating' => ['required', 'integer', 'min:1', 'max:5'],
            'comment' => ['nullable', 'string'],
            'image' => ['nullable', 'string'],
        ]);

        $product = ! empty($validated['product_id'])
            ? Product::findOrFail($validated['product_id'])
            : Product::where('name', 'like', '%'.($validated['product_name'] ?? '').'%')->first();

        if (! $product && ! empty($validated['product_name'])) {
            $firstWord = explode(' ', trim($validated['product_name']))[0];
            $product = Product::where('name', 'like', '%'.$firstWord.'%')->first();
        }
        $product ??= Product::firstOrFail();

        $buyer = $request->user();
        $orderId = $validated['order_id']
            ?? $buyer->orders()->where('store_id', $product->store_id)->latest()->value('id')
            ?? $buyer->orders()->latest()->value('id');

        if (! $orderId) {
            $order = Order::create([
                'order_code' => 'ORD-'.strtoupper(Str::random(8)),
                'buyer_id' => $buyer->id,
                'store_id' => $product->store_id,
                'address_snapshot' => ['nama_penerima' => $buyer->name, 'phone' => $buyer->phone ?? '-', 'area' => '-', 'street' => '-', 'detail' => '-'],
                'payment_method' => 'qris',
                'payment_status' => 'paid',
                'status' => 'selesai',
                'total_price' => $product->price,
                'completed_at' => now(),
            ]);
            $orderId = $order->id;
        }

        $review = DB::transaction(function () use ($buyer, $orderId, $product, $validated) {
            $review = Review::updateOrCreate(
                [
                    'order_id' => $orderId,
                    'product_id' => $product->id,
                    'buyer_id' => $buyer->id,
                ],
                [
                    'rating' => $validated['rating'],
                    'comment' => $validated['comment'] ?? null,
                    'image' => $validated['image'] ?? null,
                ]
            );

            $avgRating = Review::where('product_id', $product->id)->avg('rating') ?? 0;
            $product->update(['rating' => round($avgRating, 2)]);

            return $review;
        });

        return response()->json([
            'message' => 'Ulasan berhasil dikirim.',
            'review' => $review,
            'product_rating' => $product->fresh()->rating,
        ], 201);
    }

    // --- Chats ---
    public function chats(Request $request): JsonResponse
    {
        $chats = $request->user()
            ->chats()
            ->with(['store:id,name,avatar,is_open', 'messages' => fn ($q) => $q->latest()->limit(1)])
            ->orderByDesc('last_message_at')
            ->get();

        return response()->json(['chats' => $chats]);
    }

    public function chatMessages(Request $request, int $storeId): JsonResponse
    {
        $chat = Chat::firstOrCreate([
            'buyer_id' => $request->user()->id,
            'store_id' => $storeId,
        ]);

        $chat->messages()
            ->where('sender_id', '!=', $request->user()->id)
            ->where('is_read', false)
            ->update(['is_read' => true]);

        return response()->json([
            'chat' => $chat->load('store:id,name,avatar'),
            'messages' => $chat->messages()->orderBy('id')->get(),
        ]);
    }

    public function sendMessage(Request $request, int $storeId): JsonResponse
    {
        $validated = $request->validate([
            'message' => ['required', 'string'],
        ]);

        $store = Store::with('owner')->findOrFail($storeId);
        $chat = Chat::firstOrCreate([
            'buyer_id' => $request->user()->id,
            'store_id' => $store->id,
        ]);

        $message = ChatMessage::create([
            'chat_id' => $chat->id,
            'sender_id' => $request->user()->id,
            'message' => $validated['message'],
        ]);

        $chat->update(['last_message_at' => now()]);

        if ($store->owner) {
            $this->firebase->notifyUser(
                $store->owner,
                'system',
                'Pesan Baru dari '.$request->user()->name,
                Str::limit($validated['message'], 80),
                ['chat_id' => $chat->id]
            );
        }

        return response()->json(['message' => $message], 201);
    }

    // --- Notifications ---
    public function notifications(Request $request): JsonResponse
    {
        $notifications = Notification::where('user_id', $request->user()->id)
            ->latest()
            ->limit(50)
            ->get();

        return response()->json(['notifications' => $notifications]);
    }

    public function markNotificationRead(Request $request, int $id): JsonResponse
    {
        $notification = Notification::where('user_id', $request->user()->id)->findOrFail($id);
        $notification->update(['is_read' => true]);

        return response()->json(['message' => 'Notifikasi ditandai sudah dibaca.']);
    }

    // --- Banner Promo (Publik untuk Pembeli & Penjual) ---
    public function promos(): JsonResponse
    {
        $promos = Promo::where('is_active', true)
            ->orderBy('sort_order')
            ->orderBy('id')
            ->get(['id', 'title', 'description', 'image', 'sort_order', 'is_active', 'updated_at']);

        return response()->json(['promos' => $promos]);
    }
}
