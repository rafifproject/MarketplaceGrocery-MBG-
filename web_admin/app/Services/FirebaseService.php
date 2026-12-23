<?php

namespace App\Services;

use App\Models\Notification;
use App\Models\User;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Log;

class FirebaseService
{
    /**
     * Verifikasi Google / Firebase ID Token menggunakan endpoint tokeninfo Google.
     * Tidak membutuhkan package eksternal saat development.
     *
     * @return array{sub: string, email: string, name?: string, picture?: string}|null
     */
    public function verifyGoogleIdToken(string $idToken): ?array
    {
        try {
            $response = Http::timeout(10)->get('https://oauth2.googleapis.com/tokeninfo', [
                'id_token' => $idToken,
            ]);

            if (! $response->successful()) {
                return null;
            }

            $payload = $response->json();

            if (empty($payload['sub']) || empty($payload['email'])) {
                return null;
            }

            return $payload;
        } catch (\Throwable $e) {
            Log::warning('Gagal verifikasi Google ID token: '.$e->getMessage());

            return null;
        }
    }

    public function verifyGoogleAccessToken(string $accessToken): ?array
    {
        try {
            $response = Http::withToken($accessToken)
                ->timeout(10)
                ->get('https://www.googleapis.com/oauth2/v3/userinfo');

            if (! $response->successful()) {
                return null;
            }

            $payload = $response->json();

            if (empty($payload['sub']) || empty($payload['email'])) {
                return null;
            }

            return $payload;
        } catch (\Throwable $e) {
            Log::warning('Gagal verifikasi Google access token: '.$e->getMessage());

            return null;
        }
    }

    /**
     * Simpan notifikasi ke database & kirim push notification ke FCM jika sudah dikonfigurasi.
     */
    public function notifyUser(
        User $user,
        string $type,
        string $title,
        string $message,
        array $data = []
    ): Notification {
        $notification = Notification::create([
            'user_id' => $user->id,
            'type' => $type,
            'title' => $title,
            'message' => $message,
            'data' => $data,
        ]);

        if (! empty($user->fcm_token)) {
            $this->sendFcmPush($user->fcm_token, $title, $message, $data);
        }

        return $notification;
    }

    /**
     * Kirim push notification via FCM (siap dipakai setelah FIREBASE_CREDENTIALS / FCM diisi).
     */
    protected function sendFcmPush(string $fcmToken, string $title, string $body, array $data = []): void
    {
        $credentialsPath = config('services.firebase.credentials');

        if (empty($credentialsPath) || ! file_exists($credentialsPath)) {
            // Credentials Firebase belum dipasang; notifikasi tetap tersimpan di tabel notifications.
            return;
        }

        try {
            $credentials = json_decode(file_get_contents($credentialsPath), true);
            $projectId = $credentials['project_id'] ?? null;

            if (! $projectId) {
                return;
            }

            $accessToken = $this->getGoogleAccessToken($credentials);
            if (! $accessToken) {
                return;
            }

            $messagePayload = [
                'token' => $fcmToken,
                'notification' => [
                    'title' => $title,
                    'body' => $body,
                ],
                'android' => [
                    'priority' => 'high',
                    'notification' => [
                        'channel_id' => 'mbg_high_importance_channel',
                        'sound' => 'default',
                        'default_sound' => true,
                        'notification_priority' => 'PRIORITY_HIGH',
                    ],
                ],
            ];

            if (! empty($data)) {
                $messagePayload['data'] = array_map('strval', $data);
            }

            $fcmResponse = Http::withToken($accessToken)
                ->timeout(10)
                ->post("https://fcm.googleapis.com/v1/projects/{$projectId}/messages:send", [
                    'message' => $messagePayload,
                ]);

            if (! $fcmResponse->successful()) {
                Log::warning('FCM v1 response error: '.$fcmResponse->status().' '.$fcmResponse->body());
            }
        } catch (\Throwable $e) {
            Log::warning('Gagal mengirim FCM push notification: '.$e->getMessage());
        }
    }

    protected function getGoogleAccessToken(array $credentials): ?string
    {
        $now = time();
        $header = base64_encode(json_encode(['alg' => 'RS256', 'typ' => 'JWT']));
        $claim = base64_encode(json_encode([
            'iss' => $credentials['client_email'],
            'scope' => 'https://www.googleapis.com/auth/firebase.messaging',
            'aud' => 'https://oauth2.googleapis.com/token',
            'exp' => $now + 3600,
            'iat' => $now,
        ]));

        $signatureInput = str_replace(['+', '/', '='], ['-', '_', ''], $header)
            .'.'.str_replace(['+', '/', '='], ['-', '_', ''], $claim);

        $signature = '';
        $ok = openssl_sign($signatureInput, $signature, $credentials['private_key'], OPENSSL_ALGO_SHA256);
        if (! $ok) {
            return null;
        }

        $jwt = $signatureInput.'.'.str_replace(['+', '/', '='], ['-', '_', ''], base64_encode($signature));

        $response = Http::asForm()->timeout(10)->post('https://oauth2.googleapis.com/token', [
            'grant_type' => 'urn:ietf:params:oauth:grant-type:jwt-bearer',
            'assertion' => $jwt,
        ]);

        return $response->successful() ? $response->json('access_token') : null;
    }
}
