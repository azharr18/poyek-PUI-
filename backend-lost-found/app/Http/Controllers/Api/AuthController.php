<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\User;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Validator;

class AuthController extends Controller
{
    // ==========================================
    // FUNGSI REGISTER
    // ==========================================
    public function register(Request $request)
    {
        // 1. Validasi Input dari Flutter
        $validator = Validator::make($request->all(), [
            'name' => 'required|string|max:255',
            'email' => 'required|string|email|max:255|unique:users',
            'phone_number' => 'required|string|max:15|unique:users',
            'password' => 'required|string|min:8|confirmed', // confirmed akan mengecek parameter 'password_confirmation'
        ]);

        if ($validator->fails()) {
            return response()->json([
                'success' => false,
                'message' => 'Terdapat kesalahan pada input Anda',
                'errors' => $validator->errors()
            ], 422); // 422 Unprocessable Entity
        }

        // 2. Simpan Data User ke Database
        $user = User::create([
            'name' => $request->name,
            'email' => $request->email,
            'phone_number' => $request->phone_number,
            'password' => Hash::make($request->password), // Password di-hash demi keamanan
        ]);

        // 3. Buat Token Sanctum
        $token = $user->createToken('auth_token')->plainTextToken;

        // 4. Kembalikan Response Sukses ke Flutter
        return response()->json([
            'success' => true,
            'message' => 'Registrasi Berhasil',
            'data' => $user,
            'access_token' => $token,
            'token_type' => 'Bearer'
        ], 201);
    }

    // ==========================================
    // FUNGSI LOGIN
    // ==========================================
    public function login(Request $request)
    {
        // Karena di UI Flutter tulisannya "Email / No Handphone",
        // kita buat logika agar user bisa login pakai salah satunya.
        $loginField = filter_var($request->email, FILTER_VALIDATE_EMAIL) ? 'email' : 'phone_number';

        $validator = Validator::make($request->all(), [
            'email' => 'required', // Bisa berisi email atau no HP dari Flutter
            'password' => 'required'
        ]);

        if ($validator->fails()) {
            return response()->json(['success' => false, 'errors' => $validator->errors()], 422);
        }

        // Cek apakah user ada di database
        $user = User::where($loginField, $request->email)->first();

        // Cek kecocokan password
        if (!$user || !Hash::check($request->password, $user->password)) {
            return response()->json([
                'success' => false,
                'message' => 'Kredensial tidak valid (Email/No HP atau Password salah)'
            ], 401); // 401 Unauthorized
        }

        // Jika berhasil, buat Token
        $token = $user->createToken('auth_token')->plainTextToken;

        return response()->json([
            'success' => true,
            'message' => 'Login Berhasil',
            'data' => $user,
            'access_token' => $token,
            'token_type' => 'Bearer'
        ], 200);
    }

    // ==========================================
    // FUNGSI LOGOUT (Opsional tapi penting)
    // ==========================================
    public function logout(Request $request)
    {
        // Hapus token yang sedang digunakan
        $request->user()->currentAccessToken()->delete();

        return response()->json([
            'success' => true,
            'message' => 'Berhasil Logout dan Token dihapus'
        ], 200);
    }
}