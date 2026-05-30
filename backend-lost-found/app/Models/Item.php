<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class Item extends Model
{
    // ==========================================
    // INI DAFTAR KOLOM YANG DIIZINKAN UNTUK DIISI
    // ==========================================
    protected $fillable = [
        'name',
        'description',
        'status',
        'latitude',
        'longitude',
        'photo_url', 
        'user_id',
        'category',
    ];

    // ==========================================
    // RELASI KE TABEL USERS (AGAR BISA TAMPIL NAMA PELAPOR)
    // ==========================================
    public function user()
    {
        // Menyatakan bahwa 1 barang dimiliki oleh 1 user
        return $this->belongsTo(User::class);
    }
}