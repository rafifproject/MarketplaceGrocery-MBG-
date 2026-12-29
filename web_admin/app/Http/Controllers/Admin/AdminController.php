<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Models\Category;
use App\Models\Notification;
use App\Models\Order;
use App\Models\Product;
use App\Models\Promo;
use App\Models\Review;
use App\Models\Store;
use App\Models\User;
use App\Models\Wallet;
use App\Models\Withdrawal;
use App\Services\FirebaseService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Auth;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;
use Illuminate\View\View;

class AdminController extends Controller
{
    public function __construct(
        private readonly FirebaseService $firebase
    ) {}

    public function showLogin(): View|RedirectResponse
    {
        if (Auth::check() && Auth::user()->role === 'admin') {
            return redirect()->route('admin.dashboard');
        }

        return view('admin.login');
    }

    public function login(Request $request): RedirectResponse
    {
        $credentials = $request->validate([
            'email' => ['required', 'email'],
            'password' => ['required', 'string'],
        ]);

        if (! Auth::attempt($credentials, $request->boolean('remember'))) {
            return back()->withErrors(['email' => 'Email atau password salah.'])->onlyInput('email');
        }

        if (Auth::user()->role !== 'admin') {
            Auth::logout();

            return back()->withErrors(['email' => 'Halaman ini khusus untuk Admin.'])->onlyInput('email');
        }

        $request->session()->regenerate();

        return redirect()->intended(route('admin.dashboard'));
    }

    public function logout(Request $request): RedirectResponse
    {
        Auth::logout();
        $request->session()->invalidate();
        $request->session()->regenerateToken();

        return redirect()->route('admin.login');
    }

    public function dashboard(): View
    {
        $stats = [
            'buyers' => User::where('role', 'pembeli')->count(),
            'sellers' => User::where('role', 'penjual')->count(),
            'stores' => Store::count(),
            'products' => Product::count(),
            'orders' => Order::count(),
            'revenue' => Order::where('status', 'selesai')->sum('total_price'),
            'pending_withdrawals' => Withdrawal::where('status', 'pending')->count(),
        ];

        $recentOrders = Order::with(['buyer:id,name', 'store:id,name'])
            ->latest()
            ->limit(10)
            ->get();

        return view('admin.dashboard', compact('stats', 'recentOrders'));
    }

    public function users(Request $request): View
    {
        $query = User::latest();
        if ($request->filled('role')) {
            $query->where('role', $request->string('role'));
        }
        $users = $query->paginate(20)->withQueryString();

        return view('admin.users', compact('users'));
    }

    public function toggleUserActive(int $id): RedirectResponse
    {
        $user = User::findOrFail($id);
        if ($user->id === Auth::id()) {
            return back()->with('error', 'Tidak dapat menonaktifkan akun sendiri.');
        }

        $user->update(['is_active' => ! $user->is_active]);

        return back()->with('success', 'Status user diperbarui.');
    }

    public function deleteUser(int $id): RedirectResponse
    {
        $user = User::findOrFail($id);
        if ($user->id === Auth::id()) {
            return back()->with('error', 'Tidak dapat menghapus akun sendiri.');
        }

        $user->delete();

        return back()->with('success', 'Akun berhasil dihapus permanen.');
    }

    public function stores(): View
    {
        $stores = Store::with('owner:id,name,email,phone,transaction_pin,plain_pin,google_id')
            ->withAvg('products', 'rating')
            ->withCount('products')
            ->latest()
            ->paginate(20);

        return view('admin.stores', compact('stores'));
    }

    public function toggleStoreVerify(int $id): RedirectResponse
    {
        $store = Store::findOrFail($id);
        $store->update(['is_verified' => ! $store->is_verified]);

        return back()->with('success', 'Status verifikasi toko diperbarui.');
    }

    public function categories(): View
    {
        $categories = Category::withCount('products')->orderBy('id')->get();

        return view('admin.categories', compact('categories'));
    }

    public function storeCategory(Request $request): RedirectResponse
    {
        $validated = $request->validate([
            'name' => ['required', 'string', 'max:100'],
        ]);

        Category::create([
            'name' => $validated['name'],
            'slug' => Str::slug($validated['name']),
        ]);

        return back()->with('success', 'Kategori berhasil ditambahkan.');
    }

    public function deleteCategory(int $id): RedirectResponse
    {
        Category::findOrFail($id)->delete();

        return back()->with('success', 'Kategori dihapus.');
    }

    public function products(Request $request): View
    {
        $query = Product::with(['store:id,name', 'category:id,name'])->latest();

        if ($request->filled('store_id')) {
            $query->where('store_id', $request->integer('store_id'));
        }

        if ($request->filled('category_id')) {
            $query->where('category_id', $request->integer('category_id'));
        }

        $products = $query->paginate(20)->withQueryString();
        $stores = Store::orderBy('name')->get(['id', 'name']);
        $categories = Category::orderBy('name')->get(['id', 'name']);

        return view('admin.products', compact('products', 'stores', 'categories'));
    }

    public function toggleProductActive(int $id): RedirectResponse
    {
        $product = Product::findOrFail($id);
        $product->update(['is_active' => ! $product->is_active]);

        return back()->with('success', 'Status produk diperbarui.');
    }

    public function orders(Request $request): View
    {
        $query = Order::with(['buyer:id,name', 'store:id,name'])->latest();

        if ($request->filled('status')) {
            $query->where('status', $request->string('status'));
        }

        $orders = $query->paginate(20)->withQueryString();

        return view('admin.orders', compact('orders'));
    }

    public function deleteOrder(int $id): RedirectResponse
    {
        Order::findOrFail($id)->delete();

        return back()->with('success', 'Pesanan berhasil dihapus.');
    }

    public function withdrawals(): View
    {
        $withdrawals = Withdrawal::with(['store.owner', 'bankAccount'])->latest()->paginate(20);

        return view('admin.withdrawals', compact('withdrawals'));
    }

    public function processWithdrawal(Request $request, int $id): RedirectResponse
    {
        $validated = $request->validate([
            'action' => ['required', 'in:approved,rejected'],
            'admin_note' => ['nullable', 'string'],
        ]);

        $withdrawal = Withdrawal::with('store.owner')->findOrFail($id);
        if ($withdrawal->status !== 'pending') {
            return back()->with('error', 'Penarikan dana ini sudah diproses.');
        }

        DB::transaction(function () use ($withdrawal, $validated) {
            if ($validated['action'] === 'rejected') {
                Wallet::where('store_id', $withdrawal->store_id)->increment('balance', $withdrawal->amount);
            }

            $withdrawal->update([
                'status' => $validated['action'],
                'admin_note' => $validated['admin_note'] ?? null,
                'processed_at' => now(),
            ]);
        });

        if ($withdrawal->store?->owner) {
            $statusText = $validated['action'] === 'approved' ? 'disetujui' : 'ditolak (saldo dikembalikan)';
            $this->firebase->notifyUser(
                $withdrawal->store->owner,
                'finance',
                'Status Penarikan Dana',
                'Penarikan dana sebesar Rp '.number_format($withdrawal->amount, 0, ',', '.')." {$statusText}.",
                ['withdrawal_id' => $withdrawal->id]
            );
        }

        return back()->with('success', 'Penarikan dana berhasil diproses.');
    }

    public function notifications(): View
    {
        $buyers = User::where('role', 'pembeli')->orderBy('name')->get(['id', 'name', 'email']);
        $sellers = User::where('role', 'penjual')->with('store:id,user_id,name')->orderBy('name')->get(['id', 'name', 'email']);
        $recentNotifications = Notification::with('user:id,name,role')->latest()->limit(20)->get();

        return view('admin.notifications', compact('buyers', 'sellers', 'recentNotifications'));
    }

    public function sendNotification(Request $request): RedirectResponse
    {
        $validated = $request->validate([
            'target' => ['required', 'string'],
            'title' => ['required', 'string', 'max:150'],
            'message' => ['required', 'string', 'max:500'],
        ]);

        $recipients = match ($validated['target']) {
            'all_buyers' => User::where('role', 'pembeli')->where('is_active', true)->get(),
            'all_sellers' => User::where('role', 'penjual')->where('is_active', true)->get(),
            default => User::where('id', (int) $validated['target'])->get(),
        };

        foreach ($recipients as $user) {
            $this->firebase->notifyUser($user, 'system', $validated['title'], $validated['message']);
        }

        return back()->with('success', 'Notifikasi berhasil dikirim ke '.$recipients->count().' pengguna.');
    }

    public function reviews(): View
    {
        $reviews = Review::with(['buyer:id,name', 'product:id,name,store_id,rating', 'product.store:id,name'])
            ->latest()
            ->paginate(20);

        return view('admin.reviews', compact('reviews'));
    }

    public function deleteReview(int $id): RedirectResponse
    {
        $review = Review::findOrFail($id);
        $productId = $review->product_id;
        $review->delete();

        $avg = Review::where('product_id', $productId)->avg('rating') ?? 0;
        Product::where('id', $productId)->update(['rating' => round($avg, 2)]);

        return back()->with('success', 'Ulasan berhasil dihapus dan rating produk diperbarui.');
    }

    public function promos(): View
    {
        $promos = Promo::orderBy('sort_order')->orderBy('id')->get();

        return view('admin.promos', compact('promos'));
    }

    public function storePromo(Request $request): RedirectResponse
    {
        $validated = $request->validate([
            'title' => ['required', 'string', 'max:150'],
            'description' => ['nullable', 'string', 'max:255'],
            'image_file' => ['nullable', 'image', 'mimes:jpg,jpeg,png,webp', 'max:5120'],
            'image_url' => ['nullable', 'string', 'max:1000'],
            'sort_order' => ['nullable', 'integer', 'min:0'],
            'is_active' => ['nullable', 'boolean'],
        ]);

        $image = null;
        if ($request->hasFile('image_file')) {
            $image = $this->processPromoImageUpload($request->file('image_file'));
        } elseif (! empty($validated['image_url'])) {
            $image = trim($validated['image_url']);
        }

        if (! $image) {
            return back()->withInput()->with('error', 'Silakan upload file gambar banner atau isi URL/path asset gambar.');
        }

        $sortOrder = isset($validated['sort_order']) ? (int) $validated['sort_order'] : ((int) Promo::max('sort_order') + 1);
        if ($sortOrder === 0) {
            $sortOrder = (int) Promo::max('sort_order') + 1;
        }

        Promo::create([
            'title' => $validated['title'],
            'description' => $validated['description'] ?? null,
            'image' => $image,
            'sort_order' => $sortOrder,
            'is_active' => $request->boolean('is_active'),
        ]);

        return back()->with('success', 'Banner promo berhasil ditambahkan dan langsung tampil di Pembeli & Penjual.');
    }

    public function updatePromo(Request $request, int $id): RedirectResponse
    {
        $promo = Promo::findOrFail($id);

        $validated = $request->validate([
            'title' => ['required', 'string', 'max:150'],
            'description' => ['nullable', 'string', 'max:255'],
            'image_file' => ['nullable', 'image', 'mimes:jpg,jpeg,png,webp', 'max:5120'],
            'image_url' => ['nullable', 'string', 'max:1000'],
            'sort_order' => ['nullable', 'integer', 'min:0'],
            'is_active' => ['nullable', 'boolean'],
        ]);

        $image = $promo->image;
        if ($request->hasFile('image_file')) {
            $image = $this->processPromoImageUpload($request->file('image_file'));
        } elseif (! empty($validated['image_url'])) {
            $image = trim($validated['image_url']);
        }

        $promo->update([
            'title' => $validated['title'],
            'description' => $validated['description'] ?? null,
            'image' => $image,
            'sort_order' => (int) ($validated['sort_order'] ?? $promo->sort_order),
            'is_active' => $request->boolean('is_active'),
        ]);

        return back()->with('success', 'Banner promo berhasil diperbarui.');
    }

    public function deletePromo(int $id): RedirectResponse
    {
        Promo::findOrFail($id)->delete();

        return back()->with('success', 'Banner promo berhasil dihapus.');
    }

    private function processPromoImageUpload(\Illuminate\Http\UploadedFile $file): string
    {
        $raw = file_get_contents($file->getRealPath());
        $mime = $file->getMimeType() ?: 'image/jpeg';

        if (function_exists('imagecreatefromstring') && function_exists('imagejpeg')) {
            $src = @imagecreatefromstring($raw);
            if ($src !== false) {
                $srcW = imagesx($src);
                $srcH = imagesy($src);
                $maxW = 1008; // 3x ratio 336x106
                if ($srcW > $maxW) {
                    $newW = $maxW;
                    $newH = (int) round(($srcH / $srcW) * $maxW);
                    $dst = imagecreatetruecolor($newW, $newH);
                    imagecopyresampled($dst, $src, 0, 0, 0, 0, $newW, $newH, $srcW, $srcH);
                    imagedestroy($src);
                    $src = $dst;
                }
                ob_start();
                imagejpeg($src, null, 82);
                $compressed = ob_get_clean();
                imagedestroy($src);

                if ($compressed !== false && strlen($compressed) > 0) {
                    return 'data:image/jpeg;base64,'.base64_encode($compressed);
                }
            }
        }

        return 'data:'.$mime.';base64,'.base64_encode($raw);
    }

    public function storeRevenue(Request $request): View
    {
        $period = in_array($request->query('period'), ['daily', 'monthly', 'yearly'], true)
            ? (string) $request->query('period')
            : 'daily';
        $storeId = $request->filled('store_id') ? (int) $request->query('store_id') : null;

        $payload = $this->buildStoreRevenuePayload($period, $storeId);

        return view('admin.store-revenue', [
            'initialData' => $payload,
            'period' => $period,
            'selectedStoreId' => $storeId,
        ]);
    }

    public function storeRevenueData(Request $request): JsonResponse
    {
        $period = in_array($request->query('period'), ['daily', 'monthly', 'yearly'], true)
            ? (string) $request->query('period')
            : 'daily';
        $storeId = $request->filled('store_id') ? (int) $request->query('store_id') : null;

        return response()->json($this->buildStoreRevenuePayload($period, $storeId));
    }

    /**
     * @return array<string, mixed>
     */
    private function buildStoreRevenuePayload(string $period, ?int $storeId): array
    {
        $tz = 'Asia/Jakarta';
        $nowWib = now($tz);
        $monthsId = [
            1 => 'Jan', 2 => 'Feb', 3 => 'Mar', 4 => 'Apr',
            5 => 'Mei', 6 => 'Jun', 7 => 'Jul', 8 => 'Agu',
            9 => 'Sep', 10 => 'Okt', 11 => 'Nov', 12 => 'Des',
        ];
        $palette = ['#8B5CF6', '#EC4899', '#10B981', '#F59E0B', '#06B6D4', '#3B82F6', '#EF4444', '#6366F1'];

        $stores = Store::with(['owner:id,name,email', 'wallet:id,store_id,balance'])
            ->orderBy('id')
            ->get();

        $completedOrders = Order::where('status', 'selesai')
            ->get(['id', 'store_id', 'total_price', 'completed_at', 'updated_at', 'created_at']);

        $activeCounts = Order::whereIn('status', ['belum_bayar', 'belum_diproses', 'dikemas', 'dikirim'])
            ->select('store_id', DB::raw('COUNT(*) as total'))
            ->groupBy('store_id')
            ->pluck('total', 'store_id');

        $ordersByStore = $completedOrders->groupBy('store_id');

        $allStoreRows = $stores->map(function (Store $store, int $idx) use ($ordersByStore, $activeCounts, $nowWib, $tz, $palette) {
            $storeOrders = $ordersByStore->get($store->id, collect());
            $totalRev = (int) $storeOrders->sum('total_price');
            $monthRev = (int) $storeOrders->filter(function (Order $order) use ($nowWib, $tz) {
                $dt = ($order->completed_at ?? $order->updated_at ?? $order->created_at)?->copy()->setTimezone($tz);

                return $dt && $dt->year === $nowWib->year && $dt->month === $nowWib->month;
            })->sum('total_price');
            $todayRev = (int) $storeOrders->filter(function (Order $order) use ($nowWib, $tz) {
                $dt = ($order->completed_at ?? $order->updated_at ?? $order->created_at)?->copy()->setTimezone($tz);

                return $dt && $dt->isSameDay($nowWib);
            })->sum('total_price');

            return [
                'id' => $store->id,
                'name' => $store->name,
                'email' => $store->owner?->email ?? '-',
                'is_verified' => (bool) $store->is_verified,
                'completed_orders' => $storeOrders->count(),
                'active_orders' => (int) ($activeCounts[$store->id] ?? 0),
                'month_revenue' => $monthRev,
                'today_revenue' => $todayRev,
                'wallet_balance' => (int) ($store->wallet?->balance ?? 0),
                'total_revenue' => $totalRev,
                'color' => $palette[$idx % count($palette)],
            ];
        })->sort(function (array $a, array $b) {
            return [$b['total_revenue'], $b['completed_orders'], $a['name']]
                <=> [$a['total_revenue'], $a['completed_orders'], $b['name']];
        })->values();

        $grandTotalRevenue = (int) $allStoreRows->sum('total_revenue');

        $allStoreRows = $allStoreRows->map(function (array $row, int $rank) use ($grandTotalRevenue) {
            $row['rank'] = $rank + 1;
            $row['contribution'] = $grandTotalRevenue > 0
                ? round(($row['total_revenue'] / $grandTotalRevenue) * 100, 1)
                : 0.0;

            return $row;
        });

        $filteredRows = $storeId
            ? $allStoreRows->where('id', $storeId)->values()
            : $allStoreRows;

        $selectedStoreName = $storeId
            ? ($allStoreRows->firstWhere('id', $storeId)['name'] ?? 'Semua Toko')
            : 'Semua Toko';

        $topStore = $allStoreRows->first();

        // Build time buckets
        $buckets = [];
        if ($period === 'monthly') {
            for ($i = 11; $i >= 0; $i--) {
                $dt = $nowWib->copy()->startOfMonth()->subMonths($i);
                $buckets[] = [
                    'key' => $dt->format('Y-m'),
                    'label' => $monthsId[$dt->month].' '.$dt->format('y'),
                ];
            }
        } elseif ($period === 'yearly') {
            for ($i = 4; $i >= 0; $i--) {
                $year = $nowWib->year - $i;
                $buckets[] = [
                    'key' => (string) $year,
                    'label' => (string) $year,
                ];
            }
        } else {
            for ($i = 6; $i >= 0; $i--) {
                $dt = $nowWib->copy()->subDays($i);
                $buckets[] = [
                    'key' => $dt->format('Y-m-d'),
                    'label' => $dt->day.' '.$monthsId[$dt->month],
                ];
            }
        }

        $series = $filteredRows->map(function (array $row) use ($ordersByStore, $buckets, $period, $tz) {
            $storeOrders = $ordersByStore->get($row['id'], collect());
            $grouped = [];
            foreach ($storeOrders as $order) {
                $dt = ($order->completed_at ?? $order->updated_at ?? $order->created_at)?->copy()->setTimezone($tz);
                if (! $dt) {
                    continue;
                }
                $key = match ($period) {
                    'monthly' => $dt->format('Y-m'),
                    'yearly' => (string) $dt->year,
                    default => $dt->format('Y-m-d'),
                };
                $grouped[$key] = ($grouped[$key] ?? 0) + (int) $order->total_price;
            }

            $data = array_map(fn (array $b) => (int) ($grouped[$b['key']] ?? 0), $buckets);

            return [
                'store_id' => $row['id'],
                'label' => $row['name'],
                'color' => $row['color'],
                'data' => $data,
            ];
        })->values();

        return [
            'updated_at' => $nowWib->format('d/m/Y H:i:s').' WIB',
            'period' => $period,
            'selected_store_id' => $storeId,
            'selected_store_name' => $selectedStoreName,
            'summary' => [
                'total_revenue' => (int) $filteredRows->sum('total_revenue'),
                'today_revenue' => (int) $filteredRows->sum('today_revenue'),
                'completed_orders' => (int) $filteredRows->sum('completed_orders'),
                'total_stores' => $stores->count(),
                'top_store_name' => $topStore['name'] ?? '-',
                'top_store_revenue' => (int) ($topStore['total_revenue'] ?? 0),
            ],
            'labels' => array_column($buckets, 'label'),
            'series' => $series,
            'comparison' => $allStoreRows->map(fn (array $r) => [
                'name' => $r['name'],
                'revenue' => $r['total_revenue'],
                'color' => $r['color'],
            ])->values(),
            'stores_dropdown' => $stores->map(fn (Store $s) => [
                'id' => $s->id,
                'name' => $s->name,
            ])->values(),
            'table' => $filteredRows->values(),
        ];
    }
}
