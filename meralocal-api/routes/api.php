<?php

use App\Http\Controllers\Api\V1\AuthController;
use App\Http\Controllers\Api\V1\BookingController;
use App\Http\Controllers\Api\V1\CatalogController;
use App\Http\Controllers\Api\V1\WorkerController;
use Illuminate\Support\Facades\Route;

Route::prefix('v1')->group(function () {
    // Public
    Route::get('categories', [CatalogController::class, 'categories']);
    Route::get('villages', [CatalogController::class, 'villages']);
    Route::post('auth/otp/request', [AuthController::class, 'requestOtp'])->middleware('throttle:5,1');
    Route::post('auth/otp/verify', [AuthController::class, 'verifyOtp'])->middleware('throttle:10,1');

    Route::middleware('auth:sanctum')->group(function () {
        Route::post('auth/logout', [AuthController::class, 'logout']);
        Route::get('me', [AuthController::class, 'me']);
        Route::put('me', [AuthController::class, 'updateMe']);

        // Customer: find workers
        Route::get('workers', [WorkerController::class, 'index']);
        Route::get('workers/{userId}', [WorkerController::class, 'show'])->whereNumber('userId');

        // Worker area
        Route::prefix('worker')->group(function () {
            Route::get('profile', [WorkerController::class, 'profile']);
            Route::put('profile', [WorkerController::class, 'updateProfile']);
            Route::post('availability', [WorkerController::class, 'setAvailability']);
            Route::get('jobs', [WorkerController::class, 'jobs']);
            Route::get('earnings', [WorkerController::class, 'earnings']);
        });

        // Bookings (both roles)
        Route::get('bookings', [BookingController::class, 'index']);
        Route::post('bookings', [BookingController::class, 'store']);
        Route::get('bookings/{booking}', [BookingController::class, 'show']);
        Route::post('bookings/{booking}/accept', [BookingController::class, 'accept']);
        Route::post('bookings/{booking}/decline', [BookingController::class, 'decline']);
        Route::post('bookings/{booking}/start', [BookingController::class, 'start']);
        Route::post('bookings/{booking}/complete', [BookingController::class, 'complete']);
        Route::post('bookings/{booking}/cancel', [BookingController::class, 'cancel']);
        Route::post('bookings/{booking}/paid', [BookingController::class, 'markPaid']);
        Route::post('bookings/{booking}/review', [BookingController::class, 'review']);
    });
});
