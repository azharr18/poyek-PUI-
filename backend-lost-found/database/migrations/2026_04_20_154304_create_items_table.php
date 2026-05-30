<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    /**
     * Run the migrations.
     */
    public function up(): void
{
    Schema::create('items', function (Blueprint $table) {
        $table->id();
        
        // Relasi ke tabel users: Untuk melacak siapa yang melapor
        $table->foreignId('user_id')->constrained()->onDelete('cascade'); 
        
        // Informasi Dasar Barang
        $table->string('name'); 
        $table->string('category'); 
        $table->enum('status', ['hilang', 'ditemukan']); 
        $table->text('description')->nullable(); 
        $table->string('photo_url')->nullable(); 
        
        // ==========================================
        // TITIK KOORDINAT UNTUK HAVERSINE FORMULA
        // ==========================================
        // Kita menggunakan tipe data 'double' dengan presisi tinggi (10,8 dan 11,8)
        // agar akurasi GPS di area kampus bisa tepat hingga hitungan meter.
        $table->double('latitude', 10, 8); 
        $table->double('longitude', 11, 8); 
        
        $table->timestamps(); 
    });
}
};
