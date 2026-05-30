import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart'; 
import 'home_screen.dart';
import 'forgot_password_screen.dart'; // <--- TAMBAHAN IMPORT HALAMAN LUPA PASSWORD

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool _isPasswordHidden = true;
  bool _isLoading = false; 

  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  Future<void> _login() async {
    if (_emailController.text.isEmpty || _passwordController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Email dan Password tidak boleh kosong!')));
      return;
    }

    setState(() => _isLoading = true);

    final url = Uri.parse('https://reptilian-value-penknife.ngrok-free.dev/api/login');

    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json', 'ngrok-skip-browser-warning': 'true'},
        body: json.encode({'email': _emailController.text, 'password': _passwordController.text}),
      );

      final responseData = json.decode(response.body);

      if (response.statusCode == 200 && responseData['success'] == true) {
        
        String userName = 'Pengguna';
        int userId = 1; 
        String userEmail = _emailController.text; // Ambil dari inputan sebagai cadangan
        String userPhone = 'Belum diatur';
        
        // ==========================================
        // MENGAMBIL DATA FULL DARI DATABASE LARAVEL
        // ==========================================
        if (responseData['user'] != null) {
          userName = responseData['user']['name'] ?? 'Pengguna';
          userId = responseData['user']['id'] ?? 1; 
          userEmail = responseData['user']['email'] ?? userEmail;
          userPhone = responseData['user']['phone'] ?? 'Belum diatur'; // Jika ada kolom phone
        } else if (responseData['data'] != null) {
          userName = responseData['data']['name'] ?? 'Pengguna';
          userId = responseData['data']['id'] ?? 1; 
          userEmail = responseData['data']['email'] ?? userEmail;
          userPhone = responseData['data']['phone'] ?? 'Belum diatur';
        }

        // SIMPAN KE MEMORI HP
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('user_name', userName);
        await prefs.setInt('user_id', userId); 
        await prefs.setString('user_email', userEmail);
        await prefs.setString('user_phone', userPhone);

        if (!mounted) return;
        Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => const HomeScreen()));
      } else {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(responseData['message'] ?? 'Login gagal.'), backgroundColor: Colors.red));
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error jaringan: $e'), backgroundColor: Colors.red));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    const Color primaryBlue = Color(0xFF0074D9);
    const Color bgColor = Color(0xFFE8F0FE);
    const Color fieldBgColor = Color(0xFFD0DCE8);

    return Scaffold(
      backgroundColor: bgColor,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 50),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Login', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: primaryBlue)),
              const SizedBox(height: 40),
              _buildTextField('Email', fieldBgColor, primaryBlue, _emailController),
              const SizedBox(height: 20),
              _buildPasswordField('Password', fieldBgColor, primaryBlue, _passwordController, _isPasswordHidden, () {
                setState(() => _isPasswordHidden = !_isPasswordHidden);
              }),
              
              // ==========================================
              // TOMBOL LUPA PASSWORD
              // ==========================================
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => const ForgotPasswordScreen()),
                    );
                  },
                  child: const Text('Lupa Password?', style: TextStyle(color: primaryBlue, fontWeight: FontWeight.bold)),
                ),
              ),
              const SizedBox(height: 20),
              
              SizedBox(
                width: double.infinity, height: 50,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _login,
                  style: ElevatedButton.styleFrom(backgroundColor: primaryBlue, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25))),
                  child: _isLoading ? const CircularProgressIndicator(color: Colors.white) : const Text('Login', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTextField(String label, Color bgColor, Color textColor, TextEditingController controller) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(color: textColor, fontWeight: FontWeight.w500)),
        const SizedBox(height: 8),
        TextField(controller: controller, decoration: InputDecoration(filled: true, fillColor: bgColor, border: OutlineInputBorder(borderRadius: BorderRadius.circular(25), borderSide: BorderSide.none))),
      ],
    );
  }

  Widget _buildPasswordField(String label, Color bgColor, Color textColor, TextEditingController controller, bool isHidden, VoidCallback toggleVisibility) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(color: textColor, fontWeight: FontWeight.w500)),
        const SizedBox(height: 8),
        TextField(controller: controller, obscureText: isHidden, decoration: InputDecoration(filled: true, fillColor: bgColor, border: OutlineInputBorder(borderRadius: BorderRadius.circular(25), borderSide: BorderSide.none), suffixIcon: IconButton(icon: Icon(isHidden ? Icons.visibility_off : Icons.visibility), onPressed: toggleVisibility))),
      ],
    );
  }
}