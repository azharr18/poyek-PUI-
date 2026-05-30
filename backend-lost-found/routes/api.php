<?php

use Illuminate\Http\Request;
use Illuminate\Support\Facades\Route;
use App\Http\Controllers\Api\AuthController;
use App\Http\Controllers\Api\ItemController;

// Endpoint Publik (Tidak butuh token)
Route::post('/register', [AuthController::class, 'register']);
Route::post('/login', [AuthController::class, 'login']);

// Endpoint Terlindungi (Wajib mengirimkan Bearer Token dari hasil Login)
Route::middleware('auth:sanctum')->group(function () {
    Route::post('/logout', [AuthController::class, 'logout']);
    
    // Nanti endpoint LBS Haversine dan fitur lapor barang ditaruh di dalam sini
    // Route::get('/items/nearby', [ItemController::class, 'getNearbyItems']); 
});

// ==========================================================
// ENDPOINT BARANG & LAPORAN
// ==========================================================
Route::post('/items/nearby', [ItemController::class, 'searchNearby']);
Route::post('/items', [ItemController::class, 'store']);
Route::delete('/items/{id}', [ItemController::class, 'destroy']);

// ---> INI DIA TAMBAHAN UNTUK RIWAYAT LAPORAN SAYA <---
Route::get('/my-reports', [ItemController::class, 'myReports']);

Route::get('/chat', [ItemController::class, 'getMessages']);
Route::post('/chat', [ItemController::class, 'sendMessage']);

Route::get('/chat-list', [\App\Http\Controllers\Api\ItemController::class, 'getChatList']);

Route::post('/chat/delete', [\App\Http\Controllers\Api\ItemController::class, 'deleteChat']);

Route::post('/reset-password', [\App\Http\Controllers\Api\ItemController::class, 'resetPassword']);