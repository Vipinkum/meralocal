<?php

use App\Http\Controllers\Admin\AdminController;
use App\Http\Middleware\EnsureAdmin;
use Illuminate\Support\Facades\Route;

Route::get('/', fn () => redirect()->route('admin.dashboard'));

Route::get('/admin/login', [AdminController::class, 'showLogin'])->name('login');
Route::post('/admin/login', [AdminController::class, 'login'])->middleware('throttle:6,1')->name('admin.login.post');

Route::middleware(['auth', EnsureAdmin::class])->prefix('admin')->name('admin.')->group(function () {
    Route::post('logout', [AdminController::class, 'logout'])->name('logout');
    Route::get('/', [AdminController::class, 'dashboard'])->name('dashboard');
    Route::get('workers', [AdminController::class, 'workers'])->name('workers');
    Route::post('workers/{profile}/verify', [AdminController::class, 'verifyWorker'])->name('workers.verify');
    Route::post('workers/{profile}/reject', [AdminController::class, 'rejectWorker'])->name('workers.reject');
    Route::get('bookings', [AdminController::class, 'bookings'])->name('bookings');
    Route::get('catalog', [AdminController::class, 'catalog'])->name('catalog');
    Route::put('categories/{category}', [AdminController::class, 'updateCategory'])->name('categories.update');
    Route::post('villages', [AdminController::class, 'storeVillage'])->name('villages.store');
});
