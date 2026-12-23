<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Store;
use App\Models\User;
use App\Models\Wallet;
use App\Services\FirebaseService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Str;
use Illuminate\Validation\Rule;

class AuthController extends Controller
{
    public function __construct(
        private readonly FirebaseService $firebase
    ) {}

    public function register(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'name' => ['required', 'string', 'max:255'],
            'email' => ['required', 'email', 'max:255', 'unique:users,email'],
            'password' => ['required', 'string', 'min:6'],
            'phone' => ['nullable', 'string', 'max:25'],
            'role' => ['required', Rule::in(['pembeli', 'penjual'])],
            'store_name' => ['required_if:role,penjual', 'nullable', 'string', 'max:255'],
            'fcm_token' => ['nullable', 'string'],
        ]);

        $user = DB::transaction(function () use ($validated) {
            $user = User::create([
                'name' => $validated['name'],
                'email' => $validated['email'],
                'password' => $validated['password'],
                'phone' => $validated['phone'] ?? null,
                'role' => $validated['role'],
                'fcm_token' => $validated['fcm_token'] ?? null,
                'is_active' => true,
            ]);

            if ($user->role === 'penjual') {
                $storeName = $validated['store_name'] ?? ('Toko '.$user->name);
                $store = Store::create([
                    'user_id' => $user->id,
                    'name' => $storeName,
                    'handle' => Str::slug($storeName).'-'.$user->id,
                    'phone' => $user->phone,
                    'payment_methods' => ['qris' => true, 'transfer' => true],
                ]);
                Wallet::create(['store_id' => $store->id, 'balance' => 0]);
            }

            return $user;
        });

        $token = $user->createToken('mobile-app')->plainTextToken;

        return response()->json([
            'message' => 'Registrasi berhasil.',
            'token' => $token,
            'user' => $user->load('store'),
        ], 201);
    }

    public function login(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'email' => ['required', 'email'],
            'password' => ['required', 'string'],
            'role' => ['nullable', Rule::in(['pembeli', 'penjual'])],
            'fcm_token' => ['nullable', 'string'],
        ]);

        $user = User::where('email', $validated['email'])->first();

        if (! $user || ! $user->password || ! Hash::check($validated['password'], $user->password)) {
            return response()->json(['message' => 'Email atau password salah.'], 401);
        }

        if (isset($validated['role']) && $user->role !== $validated['role']) {
            return response()->json(['message' => 'Akun ini bukan akun '.$validated['role'].'.'], 403);
        }

        if (! $user->is_active) {
            return response()->json(['message' => 'Akun Anda dinonaktifkan oleh admin.'], 403);
        }

        if (! empty($validated['fcm_token'])) {
            $user->update(['fcm_token' => $validated['fcm_token']]);
        }

        $token = $user->createToken('mobile-app')->plainTextToken;

        return response()->json([
            'message' => 'Login berhasil.',
            'token' => $token,
            'user' => $user->load('store'),
        ]);
    }

    public function googleLogin(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'id_token' => ['nullable', 'string'],
            'access_token' => ['nullable', 'string'],
            'role' => ['required', Rule::in(['pembeli', 'penjual'])],
            'fcm_token' => ['nullable', 'string'],
        ]);

        $payload = null;
        if (! empty($validated['id_token'])) {
            $payload = $this->firebase->verifyGoogleIdToken($validated['id_token']);
        } elseif (! empty($validated['access_token'])) {
            $payload = $this->firebase->verifyGoogleAccessToken($validated['access_token']);
        }

        if (! $payload) {
            return response()->json(['message' => 'Token Google tidak valid atau kedaluwarsa.'], 401);
        }

        $user = DB::transaction(function () use ($payload, $validated) {
            $user = User::where('google_id', $payload['sub'])
                ->orWhere('email', $payload['email'])
                ->first();

            if (! $user) {
                $user = User::create([
                    'name' => $payload['name'] ?? explode('@', $payload['email'])[0],
                    'email' => $payload['email'],
                    'google_id' => $payload['sub'],
                    'avatar' => $payload['picture'] ?? null,
                    'role' => $validated['role'],
                    'fcm_token' => $validated['fcm_token'] ?? null,
                    'email_verified_at' => now(),
                    'is_active' => true,
                ]);

                if ($user->role === 'penjual') {
                    $store = Store::create([
                        'user_id' => $user->id,
                        'name' => 'Toko '.$user->name,
                        'handle' => Str::slug($user->name).'-'.$user->id,
                        'payment_methods' => ['qris' => true, 'transfer' => true],
                    ]);
                    Wallet::create(['store_id' => $store->id, 'balance' => 0]);
                }
            } else {
                $updates = ['google_id' => $payload['sub']];
                if (! empty($validated['fcm_token'])) {
                    $updates['fcm_token'] = $validated['fcm_token'];
                }
                $user->update($updates);
            }

            return $user;
        });

        if ($user->role !== $validated['role']) {
            return response()->json(['message' => 'Akun Google ini terdaftar sebagai '.$user->role.'.'], 403);
        }

        if (! $user->is_active) {
            return response()->json(['message' => 'Akun Anda dinonaktifkan oleh admin.'], 403);
        }

        $token = $user->createToken('mobile-app')->plainTextToken;

        return response()->json([
            'message' => 'Login Google berhasil.',
            'token' => $token,
            'user' => $user->load('store'),
        ]);
    }

    public function me(Request $request): JsonResponse
    {
        return response()->json([
            'user' => $request->user()->load('store'),
        ]);
    }

    public function updateProfile(Request $request): JsonResponse
    {
        $user = $request->user();
        $validated = $request->validate([
            'name' => ['sometimes', 'string', 'max:255'],
            'username' => ['nullable', 'string', 'max:100', Rule::unique('users', 'username')->ignore($user->id)],
            'phone' => ['nullable', 'string', 'max:25'],
            'transaction_pin' => ['nullable', 'digits:6'],
            'language' => ['sometimes', Rule::in(['id', 'en'])],
            'avatar' => ['nullable', 'string', 'max:1048576'],
        ]);

        if (! empty($validated['transaction_pin'])) {
            $validated['plain_pin'] = $validated['transaction_pin'];
        }

        $user->update($validated);

        if (array_key_exists('avatar', $validated) && $user->role === 'penjual' && $user->store) {
            $user->store->update(['avatar' => $validated['avatar']]);
        }

        return response()->json([
            'message' => 'Profil berhasil diperbarui.',
            'user' => $user->fresh()->load('store'),
        ]);
    }

    public function updateFcmToken(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'fcm_token' => ['required', 'string'],
        ]);

        $request->user()->update(['fcm_token' => $validated['fcm_token']]);

        return response()->json(['message' => 'FCM token berhasil disimpan.']);
    }

    public function changePassword(Request $request): JsonResponse
    {
        $user = $request->user();
        $validated = $request->validate([
            'current_password' => ['required', 'string'],
            'new_password' => ['required', 'string', 'min:6', 'confirmed'],
        ]);

        if ($user->password && ! Hash::check($validated['current_password'], $user->password)) {
            return response()->json(['message' => 'Password saat ini salah.'], 422);
        }

        $user->update(['password' => $validated['new_password']]);

        return response()->json(['message' => 'Password berhasil diubah.']);
    }

    public function verifyResetPin(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'identifier' => ['required', 'string', 'max:255'],
            'pin' => ['required', 'digits:6'],
        ]);

        $id = trim($validated['identifier']);
        $user = User::where('email', $id)->orWhere('phone', $id)->first();

        if (! $user) {
            return response()->json(['message' => 'Akun dengan email/no. HP tersebut tidak ditemukan.'], 404);
        }

        if (! $user->transaction_pin) {
            return response()->json(['message' => 'Akun ini belum mengatur PIN. Silakan atur PIN di halaman Profil.'], 422);
        }

        if (! Hash::check($validated['pin'], $user->transaction_pin)) {
            return response()->json(['message' => 'PIN salah! Pastikan sesuai dengan PIN yang terdaftar.'], 422);
        }

        return response()->json(['message' => 'PIN sesuai.']);
    }

    public function resetPasswordByPin(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'identifier' => ['required', 'string', 'max:255'],
            'pin' => ['required', 'digits:6'],
            'password' => ['required', 'string', 'min:6'],
        ]);

        $id = trim($validated['identifier']);
        $user = User::where('email', $id)->orWhere('phone', $id)->first();

        if (! $user || ! $user->transaction_pin || ! Hash::check($validated['pin'], $user->transaction_pin)) {
            return response()->json(['message' => 'Verifikasi PIN gagal.'], 422);
        }

        $user->update(['password' => $validated['password']]);

        return response()->json(['message' => 'Password berhasil diperbarui. Silakan login kembali.']);
    }

    public function verifyPin(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'pin' => ['required', 'digits:6'],
        ]);

        $user = $request->user();

        if (! $user->transaction_pin) {
            return response()->json(['message' => 'PIN transaksi belum diatur. Silakan atur PIN terlebih dahulu.'], 422);
        }

        if (! Hash::check($validated['pin'], $user->transaction_pin)) {
            return response()->json(['message' => 'PIN salah! Masukkan 6 digit PIN yang sesuai.'], 422);
        }

        return response()->json(['message' => 'PIN terverifikasi.']);
    }

    public function logout(Request $request): JsonResponse
    {
        $request->user()->currentAccessToken()?->delete();

        return response()->json(['message' => 'Logout berhasil.']);
    }
}
