import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart'; 

class LocationPickerScreen extends StatefulWidget {
  const LocationPickerScreen({super.key});

  @override
  State<LocationPickerScreen> createState() => _LocationPickerScreenState();
}

class _LocationPickerScreenState extends State<LocationPickerScreen> {
  // Lokasi default sementara (akan diganti otomatis oleh GPS)
  LatLng _pickedLocation = const LatLng(-7.747033, 110.355398);
  bool _isGettingLocation = true;

  @override
  void initState() {
    super.initState();
    _getCurrentGPS();
  }

  Future<void> _getCurrentGPS() async {
    try {
      // 1. Cek apakah GPS menyala dan diizinkan
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) throw Exception('GPS mati');

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) throw Exception('Izin ditolak');
      }

      // 2. Dapatkan lokasi dengan AKURASI TERTINGGI
      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.best, // <--- TAMBAHAN AKURASI TINGGI
      );
      
      // ==========================================
      // PENGAMAN 1: Cek apakah layar masih terbuka
      // ==========================================
      if (!mounted) return; 

      setState(() {
        _pickedLocation = LatLng(position.latitude, position.longitude);
        _isGettingLocation = false;
      });
    } catch (e) {
      // ==========================================
      // PENGAMAN 2: Cek apakah layar masih terbuka saat terjadi error
      // ==========================================
      if (!mounted) return; 
      
      setState(() => _isGettingLocation = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pilih Titik Lokasi', style: TextStyle(color: Colors.white)),
        backgroundColor: const Color(0xFF0074D9),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: _isGettingLocation 
        ? const Center(child: CircularProgressIndicator())
        : FlutterMap(
            options: MapOptions(
              initialCenter: _pickedLocation,
              initialZoom: 17.0,
              onTap: (tapPosition, point) => setState(() => _pickedLocation = point),
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.lost_and_found',
              ),
              MarkerLayer(
                markers: [
                  Marker(
                    point: _pickedLocation,
                    width: 80, height: 80,
                    child: const Icon(Icons.location_on, color: Colors.red, size: 50),
                  ),
                ],
              ),
            ],
          ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.pop(context, _pickedLocation),
        label: const Text('Konfirmasi Lokasi'),
        icon: const Icon(Icons.check),
        backgroundColor: const Color(0xFF0074D9),
        foregroundColor: Colors.white,
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
    );
  }
}