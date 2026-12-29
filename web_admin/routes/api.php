<?php

use App\Http\Controllers\Api\AuthController;
use App\Http\Controllers\Api\BuyerController;
use App\Http\Controllers\Api\MidtransController;
use App\Http\Controllers\Api\SellerController;
use Illuminate\Support\Facades\Route;

// Webhook Publik Midtrans
Route::post('midtrans/notification', [MidtransController::class, 'notification']);

// Auth Publik (Pembeli & Penjual)
Route::prefix('auth')->group(function () {
    Route::post('register', [AuthController::class, 'register']);
    Route::post('login', [AuthController::class, 'login']);
    Route::post('google', [AuthController::class, 'googleLogin']);
    Route::post('verify-reset-pin', [AuthController::class, 'verifyResetPin']);
    Route::post('reset-password-by-pin', [AuthController::class, 'resetPasswordByPin']);
});

// Katalog Publik (bisa diakses sebelum login)
Route::get('promos', [BuyerController::class, 'promos']);
Route::get('buyer/home', [BuyerController::class, 'home']);
Route::get('buyer/products', [BuyerController::class, 'products']);
Route::get('buyer/products/{id}', [BuyerController::class, 'productDetail']);
Route::get('buyer/stores/{id}', [BuyerController::class, 'storeDetail']);

// Authenticated Routes (Pembeli & Penjual)
Route::middleware('auth:sanctum')->group(function () {
    Route::prefix('auth')->group(function () {
        Route::get('me', [AuthController::class, 'me']);
        Route::put('profile', [AuthController::class, 'updateProfile']);
        Route::put('fcm-token', [AuthController::class, 'updateFcmToken']);
        Route::put('change-password', [AuthController::class, 'changePassword']);
        Route::post('verify-pin', [AuthController::class, 'verifyPin']);
        Route::post('logout', [AuthController::class, 'logout']);
    });

    // Endpoint Khusus Pembeli (pembeli_mbg)
    Route::middleware('role:pembeli')->prefix('buyer')->group(function () {
        Route::get('addresses', [BuyerController::class, 'addresses']);
        Route::post('addresses', [BuyerController::class, 'storeAddress']);
        Route::put('addresses/{id}', [BuyerController::class, 'updateAddress']);
        Route::delete('addresses/{id}', [BuyerController::class, 'deleteAddress']);

        Route::get('cart', [BuyerController::class, 'cart']);
        Route::post('cart', [BuyerController::class, 'addToCart']);
        Route::put('cart/{id}', [BuyerController::class, 'updateCartItem']);
        Route::delete('cart/{id}', [BuyerController::class, 'removeCartItem']);

        Route::post('checkout', [BuyerController::class, 'checkout']);
        Route::get('orders', [BuyerController::class, 'orders']);
        Route::get('orders/{id}', [BuyerController::class, 'orderDetail']);
        Route::post('orders/{id}/confirm-payment', [BuyerController::class, 'confirmPayment']);
        Route::post('orders/{id}/midtrans-charge', [BuyerController::class, 'chargeMidtrans']);
        Route::get('orders/{id}/payment-status', [BuyerController::class, 'checkMidtransStatus']);
        Route::post('orders/{id}/confirm-received', [BuyerController::class, 'confirmReceived']);
        Route::post('orders/{id}/cancel', [BuyerController::class, 'cancelOrder']);
        Route::post('orders/{orderId}/reviews', [BuyerController::class, 'submitReview']);
        Route::post('reviews', [BuyerController::class, 'submitDirectReview']);

        Route::get('chats', [BuyerController::class, 'chats']);
        Route::get('chats/{storeId}', [BuyerController::class, 'chatMessages']);
        Route::post('chats/{storeId}', [BuyerController::class, 'sendMessage']);

        Route::get('notifications', [BuyerController::class, 'notifications']);
        Route::post('notifications/{id}/read', [BuyerController::class, 'markNotificationRead']);
    });

    // Endpoint Khusus Penjual (penjual_mbg)
    Route::middleware('role:penjual')->prefix('seller')->group(function () {
        Route::get('dashboard', [SellerController::class, 'dashboard']);
        Route::get('revenue-summary', [SellerController::class, 'revenueSummary']);
        Route::put('store', [SellerController::class, 'updateStore']);

        Route::get('products', [SellerController::class, 'products']);
        Route::post('products', [SellerController::class, 'storeProduct']);
        Route::put('products/{id}', [SellerController::class, 'updateProduct']);
        Route::delete('products/{id}', [SellerController::class, 'deleteProduct']);

        Route::get('orders', [SellerController::class, 'orders']);
        Route::put('orders/{id}/status', [SellerController::class, 'updateOrderStatus']);

        Route::get('reviews', [SellerController::class, 'reviews']);
        Route::post('reviews/{id}/reply', [SellerController::class, 'replyReview']);

        Route::get('chats', [SellerController::class, 'chats']);
        Route::get('chats/{chatId}', [SellerController::class, 'chatMessages']);
        Route::post('chats/{chatId}', [SellerController::class, 'sendMessage']);

        Route::get('wallet', [SellerController::class, 'wallet']);
        Route::post('pin', [SellerController::class, 'setTransactionPin']);
        Route::post('bank-accounts', [SellerController::class, 'storeBankAccount']);
        Route::put('bank-accounts/{id}', [SellerController::class, 'updateBankAccount']);
        Route::delete('bank-accounts/{id}', [SellerController::class, 'deleteBankAccount']);
        Route::post('withdrawals', [SellerController::class, 'requestWithdrawal']);

        Route::get('notifications', [SellerController::class, 'notifications']);
    });
});
