import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:geolocator/geolocator.dart'; 
import 'package:shared_preferences/shared_preferences.dart'; // <-- TAMBAHAN 1: Import SharedPreferences
import 'item_detail_screen.dart';

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  List<dynamic> _mapItems = [];
  bool _isLoading = true;

  final MapController _mapController = MapController();
  LatLng _currentCenter = const LatLng(-7.747033, 110.355398);
  LatLng? _myActualLocation;

  // ==========================================
  // VARIABEL UNTUK RADIUS YANG BISA DIUBAH
  // ==========================================
  double _selectedRadius = 5000; // Default 5 KM

  @override
  void initState() {
    super.initState();
    _loadSavedRadius(); // <-- TAMBAHAN 2: Muat radius yang tersimpan sebelum memuat peta
  }

  // Fungsi untuk memuat radius dari memori lokal
  Future<void> _loadSavedRadius() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      // Baca radius, jika tidak ada, jadikan 5000 (5KM) sebagai default
      _selectedRadius = prefs.getDouble('saved_radius') ?? 5000.0;
    });
    
    // Panggil inisialisasi peta setelah radius berhasil dimuat
    _initPeta();
  }

  // Fungsi pintar untuk menyesuaikan Zoom Peta berdasarkan Radius
  double _getZoomLevel(double radius) {
    if (radius <= 500) return 16.0;   // 500 Meter (Sangat dekat)
    if (radius <= 1000) return 15.0;  // 1 KM (Sedang)
    if (radius <= 5000) return 13.0;  // 5 KM (Jauh)
    return 12.0;                      // 10 KM (Sangat Jauh, melihat satu kota)
  }

  Future<void> _initPeta() async {
    setState(() => _isLoading = true);
    try {
      Position position = await _determinePosition();
      LatLng myLoc = LatLng(position.latitude, position.longitude);

      if (!mounted) return; // <-- PENGAMAN
      setState(() {
        _myActualLocation = myLoc;
        _currentCenter = myLoc; 
      });

      await _fetchMapData(myLoc);

      if (mounted) {
        // Gerakkan kamera dan atur zoom sesuai radius
        _mapController.move(myLoc, _getZoomLevel(_selectedRadius)); 
      }
    } catch (e) {
      await _fetchMapData(_currentCenter);
    }
  }

  Future<Position> _determinePosition() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return Future.error('GPS mati');

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) return Future.error('Izin ditolak');
    }
    
    return await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.best,
    );
  }

  Future<void> _fetchMapData(LatLng location) async {
    setState(() => _isLoading = true); // Munculkan loading setiap radius diubah
    
    final url = Uri.parse('https://reptilian-value-penknife.ngrok-free.dev/api/items/nearby');
    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json', 'Accept': 'application/json'},
        body: json.encode({
          'latitude': location.latitude,
          'longitude': location.longitude,
          'radius': _selectedRadius // MENGGUNAKAN RADIUS DARI FILTER
        }),
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> responseData = json.decode(response.body);
        if (!mounted) return; // <-- PENGAMAN SEBELUM SETSTATE
        setState(() {
          _mapItems = responseData['data'];
          _isLoading = false;
        });
      } else {
        if (!mounted) return; // <-- PENGAMAN SEBELUM SETSTATE
        setState(() => _isLoading = false);
      }
    } catch (e) {
      if (!mounted) return; // <-- PENGAMAN SEBELUM SETSTATE
      setState(() => _isLoading = false);
    }
  }

  Future<void> _moveToMyLocation() async {
    try {
      Position position = await _determinePosition();
      LatLng myLoc = LatLng(position.latitude, position.longitude);

      if (!mounted) return; // <-- PENGAMAN SEBELUM SETSTATE
      setState(() {
        _myActualLocation = myLoc;
      });

      _mapController.move(myLoc, _getZoomLevel(_selectedRadius));
    } catch (e) {
      if (!mounted) return; // <-- PENGAMAN
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gagal mendapatkan lokasi GPS')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Kita gunakan Stack agar Menu Filter dan Peta bisa menumpuk
      body: Stack(
        children: [
          // 1. LAPISAN PALING BAWAH: PETA UTAMA
          FlutterMap(
            mapController: _mapController, 
            options: MapOptions(
              initialCenter: _currentCenter,
              initialZoom: _getZoomLevel(_selectedRadius),
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.lost_and_found',
              ),

              // Lingkaran Radar Biru
              if (_myActualLocation != null)
                CircleLayer(
                  circles: [
                    CircleMarker(
                      point: _myActualLocation!,
                      color: Colors.blue.withOpacity(0.15), 
                      borderStrokeWidth: 2,
                      borderColor: Colors.blueAccent, 
                      useRadiusInMeter: true, 
                      radius: _selectedRadius, // UKURAN LINGKARAN MENYESUAIKAN FILTER
                    ),
                  ],
                ),

              MarkerLayer(
                markers: [
                  if (_myActualLocation != null)
                    Marker(
                      point: _myActualLocation!,
                      width: 60,
                      height: 60,
                      child: const Stack(
                        alignment: Alignment.center,
                        children: [
                          Icon(Icons.circle, color: Colors.blueAccent, size: 25),
                          Icon(Icons.circle, color: Colors.white, size: 12),
                        ],
                      ),
                    ),
                  
                  ..._mapItems.map((item) {
                    final double lat = double.tryParse(item['latitude'].toString()) ?? _currentCenter.latitude;
                    final double lng = double.tryParse(item['longitude'].toString()) ?? _currentCenter.longitude;
                    final bool isLost = item['status'] == 'hilang';

                    return Marker(
                      point: LatLng(lat, lng),
                      width: 50,
                      height: 50,
                      child: GestureDetector(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (context) => ItemDetailScreen(item: item)),
                          ).then((shouldRefresh) {
                            if (shouldRefresh == true) _initPeta();
                          });
                        },
                        child: Icon(
                          Icons.location_on,
                          color: isLost ? Colors.red : Colors.green,
                          size: 45,
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ],
          ),

          // 2. LAPISAN ATAS: MENU FILTER MENGAMBANG
          Positioned(
            top: 50, // Jarak dari atas layar
            right: 20, // Jarak dari kanan layar
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 5),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(25),
                boxShadow: [
                  BoxShadow(color: Colors.black.withOpacity(0.15), blurRadius: 10, offset: const Offset(0, 4))
                ],
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<double>(
                  value: _selectedRadius,
                  icon: const Padding(
                    padding: EdgeInsets.only(left: 8),
                    child: Icon(Icons.radar, color: Color(0xFF0074D9)),
                  ),
                  style: const TextStyle(color: Color(0xFF0074D9), fontWeight: FontWeight.bold, fontSize: 16),
                  items: const [
                    DropdownMenuItem(value: 500, child: Text('500 Meter')),
                    DropdownMenuItem(value: 1000, child: Text('1 KM')),
                    DropdownMenuItem(value: 5000, child: Text('5 KM')),
                    DropdownMenuItem(value: 10000, child: Text('10 KM')),
                  ],
                  onChanged: (value) async { // <-- TAMBAHAN 3: Simpan nilai saat diubah
                    if (value != null && value != _selectedRadius) {
                      
                      // Simpan radius ke memori lokal
                      final prefs = await SharedPreferences.getInstance();
                      await prefs.setDouble('saved_radius', value);

                      setState(() {
                        _selectedRadius = value;
                      });
                      
                      // Saat radius diubah, sesuaikan zoom kamera dan ambil data baru
                      if (_myActualLocation != null) {
                        _mapController.move(_myActualLocation!, _getZoomLevel(value));
                        _fetchMapData(_myActualLocation!);
                      } else {
                        _mapController.move(_currentCenter, _getZoomLevel(value));
                        _fetchMapData(_currentCenter);
                      }
                    }
                  },
                ),
              ),
            ),
          ),

          // 3. LAPISAN ATAS KETIGA: EFEK LOADING
          if (_isLoading)
            Container(
              color: Colors.white.withOpacity(0.4), // Overlay putih transparan
              child: const Center(
                child: CircularProgressIndicator(color: Color(0xFF0074D9)),
              ),
            ),
        ],
      ),
      
      floatingActionButton: FloatingActionButton(
        onPressed: _moveToMyLocation,
        backgroundColor: const Color(0xFF0074D9),
        foregroundColor: Colors.white,
        elevation: 4,
        child: const Icon(Icons.my_location, size: 28),
      ),
    );
  }
}