import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'login_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  // Variabel untuk mengatur sembunyikan/lihat password
  bool _isPasswordHidden = true;
  bool _isConfirmPasswordHidden = true;
  bool _isLoading = false;

  // Controller untuk menangkap input dari keyboard
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController = TextEditingController();

  // Fungsi untuk mengirim data ke Laravel
  Future<void> _register() async {
    // 1. Validasi sederhana di sisi Flutter
    if (_nameController.text.isEmpty ||
        _emailController.text.isEmpty ||
        _phoneController.text.isEmpty ||
        _passwordController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Semua kolom wajib diisi!'), backgroundColor: Colors.red),
      );
      return;
    }

    if (_passwordController.text != _confirmPasswordController.text) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Konfirmasi password tidak cocok!'), backgroundColor: Colors.red),
      );
      return;
    }

    setState(() => _isLoading = true);

    final url = Uri.parse('https://reptilian-value-penknife.ngrok-free.dev/api/register'); 

    try {
      final response = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json', 
          'ngrok-skip-browser-warning': 'true', 
        },
        body: json.encode({
          'name': _nameController.text,
          'email': _emailController.text,
          'phone_number': _phoneController.text,
          'password': _passwordController.text,
          'password_confirmation': _confirmPasswordController.text, 
        }),
      );

      final responseData = json.decode(response.body);

      // 3. Cek hasil dari Laravel
      if (response.statusCode == 201) {
        if (!mounted) return;
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const SuccessScreen()),
        );
      } else {
        String errorMessage = responseData['message'] ?? 'Gagal mendaftar';
        
        if (responseData['errors'] != null) {
           var firstError = responseData['errors'].values.first;
           errorMessage = firstError[0].toString();
        }

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorMessage), 
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Terjadi kesalahan jaringan: $e'), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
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
          padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 20),
              const Text(
                'Buat Akun',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: primaryBlue),
              ),
              const SizedBox(height: 30),

              // Form Input yang sudah disambungkan ke Controller
              _buildTextField('Nama', fieldBgColor, primaryBlue, _nameController),
              const SizedBox(height: 15),
              _buildTextField('Email', fieldBgColor, primaryBlue, _emailController),
              const SizedBox(height: 15),
              _buildTextField('No Handphone', fieldBgColor, primaryBlue, _phoneController, isNumber: true),
              const SizedBox(height: 15),
              
              _buildPasswordField(
                'Password', 
                fieldBgColor, 
                primaryBlue, 
                _passwordController,
                _isPasswordHidden, 
                () => setState(() => _isPasswordHidden = !_isPasswordHidden)
              ),
              const SizedBox(height: 15),
              
              _buildPasswordField(
                'Konfirm Password', 
                fieldBgColor, 
                primaryBlue, 
                _confirmPasswordController,
                _isConfirmPasswordHidden, 
                () => setState(() => _isConfirmPasswordHidden = !_isConfirmPasswordHidden)
              ),
              const SizedBox(height: 40),

              // Tombol Buat Akun
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _register,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryBlue,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
                  ),
                  child: _isLoading 
                    ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : const Text('Buat Akun', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              ),
              // Bagian Row Google dan Facebook sudah dihapus bersih dari sini
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTextField(String label, Color bgColor, Color textColor, TextEditingController controller, {bool isNumber = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(color: textColor, fontWeight: FontWeight.w500)),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          keyboardType: isNumber ? TextInputType.phone : TextInputType.text,
          decoration: InputDecoration(
            filled: true,
            fillColor: bgColor,
            contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(25), borderSide: BorderSide.none),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(25), borderSide: BorderSide(color: textColor, width: 2)),
          ),
        ),
      ],
    );
  }

  Widget _buildPasswordField(String label, Color bgColor, Color textColor, TextEditingController controller, bool isHidden, VoidCallback toggleVisibility) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(color: textColor, fontWeight: FontWeight.w500)),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          obscureText: isHidden,
          decoration: InputDecoration(
            filled: true,
            fillColor: bgColor,
            contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(25), borderSide: BorderSide.none),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(25), borderSide: BorderSide(color: textColor, width: 2)),
            suffixIcon: IconButton(
              icon: Icon(isHidden ? Icons.visibility_off : Icons.visibility, color: textColor.withOpacity(0.6), size: 20),
              onPressed: toggleVisibility,
            ),
          ),
        ),
      ],
    );
  }
}

class SuccessScreen extends StatelessWidget {
  const SuccessScreen({super.key});

  @override
  Widget build(BuildContext context) {
    const Color primaryBlue = Color(0xFF0074D9);
    const Color bgColor = Color(0xFFE8F0FE);

    return Scaffold(
      backgroundColor: bgColor,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(color: primaryBlue.withOpacity(0.5), shape: BoxShape.circle),
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: const BoxDecoration(color: Color(0xFF2C3E50), shape: BoxShape.circle),
                child: const Icon(Icons.check, color: Colors.white, size: 40),
              ),
            ),
            const SizedBox(height: 30),
            const Text('Akun sukses', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: primaryBlue)),
            const SizedBox(height: 10),
            GestureDetector(
              onTap: () {
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (context) => const LoginScreen()),
                );
              },
              child: const Text('Sudah Memiliki Akun? Silahkan Login', style: TextStyle(color: primaryBlue, fontSize: 14)),
            ),
          ],
        ),
      ),
    );
  }
}