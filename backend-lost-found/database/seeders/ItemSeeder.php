<?php

namespace Database\Seeders;

use Illuminate\Database\Seeder;
use App\Models\User;
use App\Models\Item;
use Illuminate\Support\Facades\Hash;

class ItemSeeder extends Seeder
{
    public function run(): void
    {
        // 1. Buat 1 User dummy agar kolom user_id di tabel items bisa terisi
        $user = User::create([
            'name' => 'Azhar (Tester)',
            'email' => 'azhar@tester.com',
            'phone_number' => '081234567890',
            'password' => Hash::make('password123'),
        ]);

        // 2. Buat data barang 1: Sangat dekat (Misal: Area Parkir Kampus)
        Item::create([
            'user_id' => $user->id,
            'name' => 'Kunci Motor Vario',
            'category' => 'Kunci',
            'status' => 'hilang',
            'description' => 'Ada gantungan kunci logo UTY',
            'latitude' => -7.747200, 
            'longitude' => 110.355500,
        ]);

        // 3. Buat data barang 2: Lumayan dekat (Misal: Kos-kosan di belakang kampus)
        Item::create([
            'user_id' => $user->id,
            'name' => 'STNK Motor',
            'category' => 'Dokumen',
            'status' => 'ditemukan',
            'description' => 'Ditemukan di jalan raya depan kampus',
            'latitude' => -7.748500, 
            'longitude' => 110.356200,
        ]);

        // 4. Buat data barang 3: Sangat Jauh (Misal: Di area Malioboro)
        // Barang ini seharusnya TIDAK MUNCUL jika kita mencari dengan radius 500 meter
        Item::create([
            'user_id' => $user->id,
            'name' => 'Dompet Hitam',
            'category' => 'Dompet',
            'status' => 'hilang',
            'description' => 'Jatuh saat jalan-jalan',
            'latitude' => -7.792500, 
            'longitude' => 110.365800,
        ]);
    }
}