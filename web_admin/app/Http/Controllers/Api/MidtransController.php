<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Order;
use App\Services\MidtransService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Log;

class MidtransController extends Controller
{
    public function __construct(private MidtransService $midtrans) {}

    /**
     * Public webhook endpoint for Midtrans Sandbox/Production HTTP notifications.
     */
    public function notification(Request $request): JsonResponse
    {
        $payload = $request->all();

        // Midtrans "Test notification URL" sends sample/ping payloads
        if (empty($payload['order_id']) || str_starts_with((string) $payload['order_id'], 'payment_notif_test_')) {
            return response()->json(['message' => 'OK (Midtrans webhook reachable)']);
        }

        if (! $this->midtrans->isValidSignature($payload)) {
            Log::warning('Midtrans invalid signature', ['order_id' => $payload['order_id'] ?? null]);

            return response()->json(['message' => 'Invalid signature'], 403);
        }

        $midtransOrderId = (string) $payload['order_id'];
        $order = Order::where('midtrans_order_id', $midtransOrderId)
            ->orWhere('order_code', $midtransOrderId)
            ->first();

        if (! $order) {
            return response()->json(['message' => 'Order not found, ignored'], 200);
        }

        $this->midtrans->applyTransactionStatus($order, $payload);

        return response()->json(['message' => 'Notification processed']);
    }
}
