<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Models\Category;
use App\Models\Notification;
use App\Models\Order;
use App\Models\Product;
use App\Models\Review;
use App\Models\Store;
use App\Models\User;
use App\Models\Wallet;
use App\Models\Withdrawal;
use App\Services\FirebaseService;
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
}
