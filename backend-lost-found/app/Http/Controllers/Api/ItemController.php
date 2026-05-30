<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Item;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Validator;
use App\Models\Message;

class ItemController extends Controller
{
    // ==========================================
    // FUNGSI PENCARIAN BARANG TERDEKAT & PENCARIAN TEKS
    // ==========================================
    public function searchNearby(Request $request)
    {
        $userLat = $request->input('latitude');
        $userLon = $request->input('longitude');
        $radius = $request->input('radius', 500);
        
        // TAMBAHAN: Tangkap input keyword dari Flutter
        $keyword = $request->input('keyword'); 

        if (!$userLat || !$userLon) {
            return response()->json(['success' => false, 'message' => 'Koordinat latitude dan longitude wajib dikirim.'], 400);
        }

        // Rumus Haversine dalam satuan Meter (6371000)
        $haversineFormula = "(6371000 * acos(least(1.0, cos(radians($userLat)) * cos(radians(latitude)) * cos(radians(longitude) - radians($userLon)) + sin(radians($userLat)) * sin(radians(latitude)))))";

        // Inisiasi Query Builder
        $query = Item::with('user')->select('*', DB::raw("$haversineFormula AS d"));

        // LOGIKA PENYARINGAN (FILTER)
        if (!empty($keyword)) {
            // Jika pengguna mengetik sesuatu di Search Bar:
            // Cari nama atau deskripsi yang mirip, ABAIKAN batas radius
            $query->where(function($q) use ($keyword) {
                $q->where('name', 'LIKE', '%' . $keyword . '%')
                  ->orWhere('description', 'LIKE', '%' . $keyword . '%');
            });
        } else {
            // Jika Search Bar kosong:
            // Tampilkan semua barang HANYA yang masuk dalam radius
            $query->having('d', '<=', $radius);
        }

        // Urutkan dari jarak yang paling dekat
        $items = $query->orderBy('d', 'asc')->get();

        return response()->json(['success' => true, 'data' => $items], 200);
    }

    public function store(Request $request)
    {
        $validator = Validator::make($request->all(), [
            'name' => 'required|string|max:255',
            'description' => 'nullable|string',
            'status' => 'required|in:hilang,ditemukan',
            'latitude' => 'required|numeric',
            'longitude' => 'required|numeric',
            'user_id' => 'required', 
            'photo' => 'nullable|image|mimes:jpeg,png,jpg|max:5120', 
        ]);

        if ($validator->fails()) {
            return response()->json(['success' => false, 'errors' => $validator->errors()], 422);
        }

        $photoUrl = null;
        if ($request->hasFile('photo')) {
            $path = $request->file('photo')->store('items', 'public');
            $photoUrl = url('storage/' . $path);
        }

        $item = Item::create([
            'name' => $request->name,
            'description' => $request->description,
            'status' => $request->status,
            'latitude' => $request->latitude,
            'longitude' => $request->longitude,
            // Proteksi: Jika user_id dari Flutter kosong, gunakan ID 1 agar tidak error
            'user_id' => $request->input('user_id') ?? 1, 
            'category' => 'Lainnya',
            'photo_url' => $photoUrl, 
        ]);

        return response()->json(['success' => true, 'message' => 'Laporan berhasil disimpan!', 'data' => $item], 201);
    }

    public function destroy($id)
    {
        $item = Item::find($id);
        if (!$item) return response()->json(['success' => false, 'message' => 'Barang tidak ditemukan'], 404);
        
        $item->delete();
        return response()->json(['success' => true, 'message' => 'Laporan berhasil dihapus'], 200);
    }

    public function myReports(Request $request)
    {
        $userId = $request->query('user_id'); 

        $items = Item::with('user')
                ->where('user_id', $userId)
                ->orderBy('created_at', 'desc') 
                ->get();

        return response()->json(['success' => true, 'data' => $items], 200);
    }

    // ==========================================
    // FUNGSI MENGAMBIL PESAN CHAT
    // ==========================================
    public function getMessages(Request $request)
    {
        $senderId = $request->query('sender_id');
        $receiverId = $request->query('receiver_id');

        $messages = Message::where(function($q) use ($senderId, $receiverId) {
            $q->where('sender_id', $senderId)->where('receiver_id', $receiverId);
        })->orWhere(function($q) use ($senderId, $receiverId) {
            $q->where('sender_id', $receiverId)->where('receiver_id', $senderId);
        })->orderBy('created_at', 'asc')->get();

        return response()->json(['success' => true, 'data' => $messages], 200);
    }

    // ==========================================
    // FUNGSI MENGIRIM PESAN CHAT
    // ==========================================
    public function sendMessage(Request $request)
    {
        $msg = Message::create([
            'sender_id' => $request->sender_id,
            'receiver_id' => $request->receiver_id,
            'message' => $request->message
        ]);

        return response()->json(['success' => true, 'data' => $msg], 201);
    }

    // ==========================================
    // FUNGSI MENGAMBIL DAFTAR KOTAK MASUK (INBOX)
    // ==========================================
    public function getChatList(Request $request)
    {
        $userId = $request->query('user_id');

        // Ambil semua pesan yang melibatkan user ini
        $messages = Message::with(['sender', 'receiver'])
            ->where('sender_id', $userId)
            ->orWhere('receiver_id', $userId)
            ->orderBy('created_at', 'desc')
            ->get();

        $chatList = [];
        $processedUsers = [];

        foreach ($messages as $msg) {
            // Tentukan siapa lawan bicaranya (bukan diri sendiri)
            $otherUser = $msg->sender_id == $userId ? $msg->receiver : $msg->sender;
            
            // Masukkan ke daftar jika user valid & belum dimasukkan sebelumnya
            if ($otherUser && !in_array($otherUser->id, $processedUsers)) {
                $chatList[] = [
                    'user_id' => $otherUser->id,
                    'user_name' => $otherUser->name,
                    'last_message' => $msg->message,
                    'last_sender_id' => $msg->sender_id, // <--- TAMBAHAN KRUSIAL UNTUK NOTIFIKASI ANGKA
                    'time' => $msg->created_at,
                ];
                $processedUsers[] = $otherUser->id; 
            }
        }

        return response()->json(['success' => true, 'data' => $chatList], 200);
    }

    // ==========================================
    // FUNGSI MENGHAPUS SELURUH CHAT DENGAN SATU USER
    // ==========================================
    public function deleteChat(Request $request)
    {
        $userId1 = $request->input('user_id_1');
        $userId2 = $request->input('user_id_2');

        Message::where(function($q) use ($userId1, $userId2) {
            $q->where('sender_id', $userId1)->where('receiver_id', $userId2);
        })->orWhere(function($q) use ($userId1, $userId2) {
            $q->where('sender_id', $userId2)->where('receiver_id', $userId1);
        })->delete();

        return response()->json(['success' => true, 'message' => 'Chat berhasil dihapus'], 200);
    }

    // ==========================================
    // FUNGSI RESET PASSWORD (LUPA PASSWORD)
    // ==========================================
    public function resetPassword(Request $request)
    {
        // Validasi input dari Flutter
        $validator = Validator::make($request->all(), [
            'email' => 'required|email',
            'no_telepon' => 'required',
            'new_password' => 'required|min:6'
        ]);

        if ($validator->fails()) {
            return response()->json(['success' => false, 'message' => 'Format data tidak valid'], 400);
        }

        // Cari user yang email DAN nomor teleponnya cocok
        $user = \App\Models\User::where('email', $request->email)
                    ->where('no_telepon', $request->no_telepon)
                    ->first();

        // Jika tidak ditemukan, tolak
        if (!$user) {
            return response()->json(['success' => false, 'message' => 'Email atau Nomor Telepon tidak terdaftar/cocok.'], 404);
        }

        // Jika cocok, timpa password lama dengan yang baru
        $user->password = bcrypt($request->new_password);
        $user->save();

        return response()->json(['success' => true, 'message' => 'Password berhasil direset! Silakan Login.'], 200);
    }
}