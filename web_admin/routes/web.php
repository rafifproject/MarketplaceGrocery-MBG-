<?php

use App\Http\Controllers\Admin\AdminController;
use Illuminate\Support\Facades\Route;

Route::get('/', fn () => redirect()->route('admin.dashboard'));

Route::get('/login', [AdminController::class, 'showLogin'])->name('admin.login');
Route::post('/login', [AdminController::class, 'login'])->name('admin.login.post');
Route::post('/logout', [AdminController::class, 'logout'])->name('admin.logout');

Route::middleware(['auth', 'role:admin'])->prefix('admin')->name('admin.')->group(function () {
    Route::get('/', [AdminController::class, 'dashboard'])->name('dashboard');

    Route::get('/users', [AdminController::class, 'users'])->name('users');
    Route::post('/users/{id}/toggle-active', [AdminController::class, 'toggleUserActive'])->name('users.toggle');
    Route::delete('/users/{id}', [AdminController::class, 'deleteUser'])->name('users.delete');

    Route::get('/stores', [AdminController::class, 'stores'])->name('stores');
    Route::post('/stores/{id}/toggle-verify', [AdminController::class, 'toggleStoreVerify'])->name('stores.verify');
    Route::get('/store-revenue', [AdminController::class, 'storeRevenue'])->name('store-revenue');
    Route::get('/store-revenue/data', [AdminController::class, 'storeRevenueData'])->name('store-revenue.data');

    Route::get('/categories', [AdminController::class, 'categories'])->name('categories');
    Route::post('/categories', [AdminController::class, 'storeCategory'])->name('categories.store');
    Route::delete('/categories/{id}', [AdminController::class, 'deleteCategory'])->name('categories.delete');

    Route::get('/promos', [AdminController::class, 'promos'])->name('promos');
    Route::post('/promos', [AdminController::class, 'storePromo'])->name('promos.store');
    Route::put('/promos/{id}', [AdminController::class, 'updatePromo'])->name('promos.update');
    Route::delete('/promos/{id}', [AdminController::class, 'deletePromo'])->name('promos.delete');

    Route::get('/products', [AdminController::class, 'products'])->name('products');
    Route::post('/products/{id}/toggle-active', [AdminController::class, 'toggleProductActive'])->name('products.toggle');

    Route::get('/orders', [AdminController::class, 'orders'])->name('orders');
    Route::delete('/orders/{id}', [AdminController::class, 'deleteOrder'])->name('orders.delete');

    Route::get('/withdrawals', [AdminController::class, 'withdrawals'])->name('withdrawals');
    Route::post('/withdrawals/{id}/process', [AdminController::class, 'processWithdrawal'])->name('withdrawals.process');

    Route::get('/notifications', [AdminController::class, 'notifications'])->name('notifications');
    Route::post('/notifications/send', [AdminController::class, 'sendNotification'])->name('notifications.send');

    Route::get('/reviews', [AdminController::class, 'reviews'])->name('reviews');
    Route::delete('/reviews/{id}', [AdminController::class, 'deleteReview'])->name('reviews.delete');
});
