import 'package:flutter/material.dart';
// KODE YANG BERUBAH: Update jalur import ke dalam folder presentation/pages
import 'presentation/pages/welcome_screen.dart'; 

void main() {
  // Fungsi utama yang menjalankan aplikasi
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Lost and Found UTY',
      debugShowCheckedModeBanner: false, 
      
      // Pengaturan Tema Global 
      theme: ThemeData(
        primaryColor: const Color(0xFF0074D9), 
        scaffoldBackgroundColor: Colors.white, 
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF0074D9),
          primary: const Color(0xFF0074D9),
        ),
        useMaterial3: true, 
      ),
      
      // Menentukan halaman pertama yang muncul saat aplikasi dibuka
      home: const WelcomeScreen(), 
    );
  }
}