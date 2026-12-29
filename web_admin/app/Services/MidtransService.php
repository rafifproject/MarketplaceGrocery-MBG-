<?php

namespace App\Services;

use App\Models\Order;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Log;
use RuntimeException;

class MidtransService
{
    private string $serverKey;

    private string $baseUrl;

    public function __construct(private FirebaseService $firebase)
    {
        $this->serverKey = (string) config('services.midtrans.server_key', '');
        $isProd = (bool) config('services.midtrans.is_production', false);
        $this->baseUrl = $isProd
            ? 'https://api.midtrans.com/v2'
            : 'https://api.sandbox.midtrans.com/v2';
    }

    public function isConfigured(): bool
    {
        return trim($this->serverKey) !== '';
    }

    private function authHeader(): string
    {
        return 'Basic '.base64_encode($this->serverKey.':');
    }

    /**
     * Charge an order via Midtrans Core API (QRIS or Bank Transfer VA).
     *
     * @return array<string, mixed>
     */
    public function chargeOrder(Order $order, ?string $channel = null): array
    {
        if (! $this->isConfigured()) {
            throw new RuntimeException('MIDTRANS_SERVER_KEY belum dikonfigurasi di server.');
        }

        $order->loadMissing('buyer', 'items');
        $channelNorm = strtolower(trim((string) $channel));

        $isEwalletChannel = in_array($channelNorm, ['gopay', 'dana', 'ovo', 'shopeepay'], true);

        // Reuse existing Midtrans charge if already generated for the same payment method/channel
        if (($order->payment_method === 'qris' || $isEwalletChannel) && ! empty($order->midtrans_qr_url) && ! empty($order->midtrans_order_id)) {
            return [
                'midtrans_order_id' => $order->midtrans_order_id,
                'payment_type' => $order->midtrans_payment_type ?? ($isEwalletChannel ? 'gopay' : 'qris'),
                'qr_url' => $order->midtrans_qr_url,
                'va_number' => null,
                'bank' => $order->midtrans_bank,
            ];
        }

        if ($order->payment_method === 'transfer' && ! empty($order->midtrans_va_number) && ! empty($order->midtrans_order_id)) {
            $mappedBank = $this->mapBankChannel($channelNorm);
            if ($channelNorm === '' || $order->midtrans_bank === $mappedBank) {
                return [
                    'midtrans_order_id' => $order->midtrans_order_id,
                    'payment_type' => $order->midtrans_payment_type ?? 'bank_transfer',
                    'qr_url' => null,
                    'va_number' => $order->midtrans_va_number,
                    'bank' => $order->midtrans_bank,
                ];
            }
        }

        $midtransOrderId = $order->order_code.'-'.time();
        $grossAmount = max((int) $order->total_price, 1);

        $customer = [
            'first_name' => $order->buyer?->name ?? 'Pembeli MBG',
            'email' => $order->buyer?->email ?? 'buyer@mybiggrocery.app',
            'phone' => $order->buyer?->phone ?? '081234567890',
        ];

        if ($order->payment_method === 'qris' || $isEwalletChannel) {
            $paymentType = match ($channelNorm) {
                'gopay' => 'gopay',
                'shopeepay' => 'shopeepay',
                default => 'qris',
            };

            $payload = [
                'payment_type' => $paymentType,
                'transaction_details' => [
                    'order_id' => $midtransOrderId,
                    'gross_amount' => $grossAmount,
                ],
                'customer_details' => $customer,
            ];

            $res = $this->postCharge($payload);

            // Fallback to gopay if qris is not enabled in this merchant sandbox
            if ($paymentType === 'qris' && ($res['status_code'] ?? '') !== '201' && empty($res['actions'])) {
                $midtransOrderId = $order->order_code.'-G'.time();
                $payload['payment_type'] = 'gopay';
                $payload['transaction_details']['order_id'] = $midtransOrderId;
                $res = $this->postCharge($payload);
            }

            $actions = collect($res['actions'] ?? []);
            $qrUrl = $actions->firstWhere('name', 'generate-qr-code')['url']
                ?? $actions->firstWhere('name', 'deeplink-redirect')['url']
                ?? null;
            if (! $qrUrl) {
                throw new RuntimeException($res['status_message'] ?? 'Gagal membuat pembayaran Midtrans.');
            }

            $order->update([
                'midtrans_order_id' => $midtransOrderId,
                'midtrans_transaction_id' => $res['transaction_id'] ?? null,
                'midtrans_payment_type' => $res['payment_type'] ?? $paymentType,
                'midtrans_bank' => $isEwalletChannel ? $channelNorm : null,
                'midtrans_qr_url' => $qrUrl,
            ]);

            if ($order->buyer) {
                $channelLabel = strtoupper($order->midtrans_payment_type);
                $this->firebase->notifyUser(
                    $order->buyer,
                    'payment_pending',
                    'Selesaikan Pembayaran',
                    "Pesanan {$order->order_code} siap dibayar via {$channelLabel}. Buka halaman pembayaran untuk menyelesaikan.",
                    [
                        'order_id' => $order->id,
                        'payment_url' => 'https://simulator.sandbox.midtrans.com',
                        'qr_url' => $qrUrl,
                    ]
                );
            }

            return [
                'midtrans_order_id' => $midtransOrderId,
                'payment_type' => $order->midtrans_payment_type,
                'qr_url' => $qrUrl,
                'va_number' => null,
                'bank' => $order->midtrans_bank,
            ];
        }

        // Bank Transfer Virtual Account
        $bank = $this->mapBankChannel($channelNorm);
        $payload = [
            'payment_type' => 'bank_transfer',
            'transaction_details' => [
                'order_id' => $midtransOrderId,
                'gross_amount' => $grossAmount,
            ],
            'customer_details' => $customer,
            'bank_transfer' => [
                'bank' => $bank,
            ],
        ];

        $res = $this->postCharge($payload);
        $vaNumber = $res['va_numbers'][0]['va_number']
            ?? $res['permata_va_number']
            ?? null;

        // Fallback to BCA VA if selected bank (e.g. bsi) is not enabled in this Sandbox merchant
        if (! $vaNumber && $bank !== 'bca') {
            $bank = 'bca';
            $midtransOrderId = $order->order_code.'-B'.time();
            $payload['transaction_details']['order_id'] = $midtransOrderId;
            $payload['bank_transfer']['bank'] = 'bca';
            $res = $this->postCharge($payload);
            $vaNumber = $res['va_numbers'][0]['va_number']
                ?? $res['permata_va_number']
                ?? null;
        }

        if (! $vaNumber) {
            throw new RuntimeException($res['status_message'] ?? 'Gagal membuat Virtual Account Midtrans.');
        }

        $order->update([
            'midtrans_order_id' => $midtransOrderId,
            'midtrans_transaction_id' => $res['transaction_id'] ?? null,
            'midtrans_payment_type' => 'bank_transfer',
            'midtrans_bank' => $bank,
            'midtrans_va_number' => $vaNumber,
        ]);

        if ($order->buyer) {
            $bankLabel = strtoupper($bank);
            $this->firebase->notifyUser(
                $order->buyer,
                'payment_pending',
                'Selesaikan Pembayaran',
                "Pesanan {$order->order_code} siap dibayar via {$bankLabel} VA ({$vaNumber}).",
                [
                    'order_id' => $order->id,
                    'payment_url' => 'https://simulator.sandbox.midtrans.com',
                    'va_number' => $vaNumber,
                    'bank' => $bank,
                ]
            );
        }

        return [
            'midtrans_order_id' => $midtransOrderId,
            'payment_type' => 'bank_transfer',
            'qr_url' => null,
            'va_number' => $vaNumber,
            'bank' => $bank,
        ];
    }

    /**
     * @return array<string, mixed>
     */
    private function postCharge(array $payload): array
    {
        $response = Http::withHeaders([
            'Authorization' => $this->authHeader(),
            'Accept' => 'application/json',
            'Content-Type' => 'application/json',
        ])->timeout(20)->post("{$this->baseUrl}/charge", $payload);

        $json = $response->json();
        if (! is_array($json)) {
            throw new RuntimeException('Respon Midtrans tidak valid.');
        }

        return $json;
    }

    private function mapBankChannel(string $channel): string
    {
        return match (true) {
            str_contains($channel, 'bsi') => 'bsi',
            str_contains($channel, 'bni') => 'bni',
            str_contains($channel, 'bri') => 'bri',
            str_contains($channel, 'cimb') => 'cimb',
            str_contains($channel, 'permata') => 'permata',
            default => 'bca',
        };
    }

    /**
     * @return array<string, mixed>
     */
    public function checkStatus(string $midtransOrderId): array
    {
        $response = Http::withHeaders([
            'Authorization' => $this->authHeader(),
            'Accept' => 'application/json',
        ])->timeout(15)->get("{$this->baseUrl}/{$midtransOrderId}/status");

        return $response->json() ?? [];
    }

    public function isValidSignature(array $payload): bool
    {
        if (! $this->isConfigured()) {
            return false;
        }
        $orderId = (string) ($payload['order_id'] ?? '');
        $statusCode = (string) ($payload['status_code'] ?? '');
        $grossAmount = (string) ($payload['gross_amount'] ?? '');
        $signatureKey = (string) ($payload['signature_key'] ?? '');

        if ($orderId === '' || $statusCode === '' || $grossAmount === '' || $signatureKey === '') {
            return false;
        }

        $expected = hash('sha512', $orderId.$statusCode.$grossAmount.$this->serverKey);

        return hash_equals($expected, $signatureKey);
    }

    public function applyTransactionStatus(Order $order, array $payload): Order
    {
        $txStatus = (string) ($payload['transaction_status'] ?? '');
        $fraudStatus = (string) ($payload['fraud_status'] ?? 'accept');
        $txId = $payload['transaction_id'] ?? $order->midtrans_transaction_id;

        $isPaid = $txStatus === 'settlement'
            || ($txStatus === 'capture' && $fraudStatus === 'accept');

        if ($isPaid) {
            $wasUnpaid = $order->payment_status !== 'paid';

            $order->update([
                'midtrans_transaction_id' => $txId,
                'payment_status' => 'paid',
                'status' => $order->status === 'belum_bayar' ? 'belum_diproses' : $order->status,
                'paid_at' => $order->paid_at ?? now(),
            ]);

            if ($wasUnpaid) {
                $order->loadMissing('store.owner', 'buyer');
                $storeOwner = $order->store?->owner;
                if ($storeOwner) {
                    $this->firebase->notifyUser(
                        $storeOwner,
                        'order',
                        'Pembayaran Midtrans Diterima',
                        "Pesanan {$order->order_code} telah dibayar via Midtrans dan siap dikemas.",
                        ['order_id' => $order->id]
                    );
                }
                if ($order->buyer) {
                    $this->firebase->notifyUser(
                        $order->buyer,
                        'order',
                        'Pembayaran Berhasil',
                        "Pembayaran pesanan {$order->order_code} telah terverifikasi. Pesanan sedang diproses penjual.",
                        ['order_id' => $order->id]
                    );
                }
            }
        } elseif (in_array($txStatus, ['expire', 'cancel', 'deny'], true)) {
            $order->update([
                'midtrans_transaction_id' => $txId,
                'payment_status' => 'failed',
            ]);
            Log::info('Midtrans transaction failed/expired', ['order_code' => $order->order_code, 'status' => $txStatus]);
        }

        return $order->fresh();
    }
}
