import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:async'; 
import 'package:geolocator/geolocator.dart'; 
import 'package:shared_preferences/shared_preferences.dart'; 
import 'add_item_screen.dart'; 
import 'item_detail_screen.dart'; 
import 'map_screen.dart'; 
import 'profile_screen.dart'; 
import 'chat_list_screen.dart'; 

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;
  List<dynamic> _nearbyItems = [];
  bool _isLoading = true;
  String _userName = '...'; 
  
  int _unreadChatCount = 0; 
  Timer? _chatTimer; 

  // ==========================================
  // TAMBAHAN: Variabel untuk Fitur Pencarian
  // ==========================================
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _loadUserName(); 
    _fetchNearbyItems(); 
    _startChatNotificationChecker(); 
  }

  void _startChatNotificationChecker() {
    _checkNewChats();
    _chatTimer = Timer.periodic(const Duration(seconds: 3), (timer) {
      _checkNewChats();
    });
  }

  Future<void> _checkNewChats() async {
    final prefs = await SharedPreferences.getInstance();
    final int userId = prefs.getInt('user_id') ?? 1;

    final url = Uri.parse('https://reptilian-value-penknife.ngrok-free.dev/api/chat-list?user_id=$userId');
    try {
      final response = await http.get(url, headers: {'Accept': 'application/json', 'ngrok-skip-browser-warning': 'true'});
      if (response.statusCode == 200) {
        final List<dynamic> chats = json.decode(response.body)['data'];
        
        int unreadCount = 0;
        for (var chat in chats) {
          if (chat['last_sender_id'] != userId) {
            String lastReadTime = prefs.getString('read_chat_${chat['user_id']}') ?? '';
            if (lastReadTime != chat['time']) {
              unreadCount++;
            }
          }
        }

        if (mounted) {
          setState(() {
            _unreadChatCount = unreadCount;
          });
        }
      }
    } catch (e) {
      // Abaikan error
    }
  }

  @override
  void dispose() {
    _chatTimer?.cancel(); 
    _searchController.dispose(); // <-- Jangan lupa dibuang saat layar ditutup
    super.dispose();
  }

  Future<void> _loadUserName() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _userName = prefs.getString('user_name') ?? 'Pengguna';
    });
  }

  Future<Position> _determinePosition() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return Future.error('GPS mati');

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) return Future.error('Izin ditolak');
    }
    return await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.best);
  }

  Future<void> _fetchNearbyItems() async {
    setState(() => _isLoading = true);
    try {
      Position position = await _determinePosition();
      final prefs = await SharedPreferences.getInstance();
      double savedRadius = prefs.getDouble('saved_radius') ?? 5000.0; 

      final url = Uri.parse('https://reptilian-value-penknife.ngrok-free.dev/api/items/nearby');
      
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json', 'Accept': 'application/json', 'ngrok-skip-browser-warning': 'true'},
        body: json.encode({
          'latitude': position.latitude, 
          'longitude': position.longitude, 
          'radius': savedRadius,
          'keyword': _searchQuery // <--- TAMBAHAN: Kirim kata kunci pencarian ke Laravel
        }),
      ).timeout(const Duration(seconds: 10)); 

      if (response.statusCode == 200) {
        if (mounted) setState(() { _nearbyItems = json.decode(response.body)['data']; _isLoading = false; });
      } else {
        if (mounted) setState(() => _isLoading = false);
      }
    } catch (error) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    const Color primaryBlue = Color(0xFF0074D9);

    return Scaffold(
      backgroundColor: primaryBlue,
      body: _selectedIndex == 0 ? _buildHomeContent() : _selectedIndex == 1 ? const MapScreen() : _selectedIndex == 3 ? const ProfileScreen() : const Center(child: Text('Layar Kosong')),
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        backgroundColor: primaryBlue,
        selectedItemColor: Colors.white,
        unselectedItemColor: Colors.white.withOpacity(0.5),
        currentIndex: _selectedIndex,
        onTap: (index) {
          if (index == 2) {
            Navigator.push(context, MaterialPageRoute(builder: (context) => const AddItemScreen())).then((_) => _fetchNearbyItems());
          } else {
            setState(() => _selectedIndex = index);
            if (index == 0) _fetchNearbyItems(); 
          }
        },
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
          BottomNavigationBarItem(icon: Icon(Icons.location_on_outlined), label: 'Peta'),
          BottomNavigationBarItem(icon: Icon(Icons.add), label: 'Lapor'),
          BottomNavigationBarItem(icon: Icon(Icons.person_outline), label: 'My profile'),
        ],
      ),
    );
  }

  Widget _buildHomeContent() {
    const Color primaryBlue = Color(0xFF0074D9);
    const Color bgColor = Color(0xFFE8F0FE);

    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(backgroundColor: Colors.white.withOpacity(0.3), radius: 20, child: const Icon(Icons.person, color: Colors.white)),
                        const SizedBox(width: 15),
                        Text('Hii $_userName', style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                      ],
                    ),
                    Row(
                      children: [
                        Stack(
                          clipBehavior: Clip.none,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.chat_bubble_outline, color: Colors.white),
                              onPressed: () {
                                Navigator.push(context, MaterialPageRoute(builder: (context) => const ChatListScreen())).then((_) => _checkNewChats());
                              },
                            ),
                            if (_unreadChatCount > 0) 
                              Positioned(
                                right: 6,
                                top: 6,
                                child: Container(
                                  padding: const EdgeInsets.all(4),
                                  constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
                                  decoration: const BoxDecoration(
                                    color: Colors.redAccent,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Center(
                                    child: Text(
                                      _unreadChatCount > 99 ? '99+' : _unreadChatCount.toString(),
                                      style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                        IconButton(onPressed: () {}, icon: const Icon(Icons.notifications_none, color: Colors.white)),
                      ],
                    )
                  ],
                ),
                const SizedBox(height: 20),
                
                // ==========================================
                // TAMBAHAN: Modifikasi Search Bar
                // ==========================================
                Container(
                  decoration: BoxDecoration(color: Colors.white.withOpacity(0.15), borderRadius: BorderRadius.circular(15)),
                  child: TextField(
                    controller: _searchController,
                    style: const TextStyle(color: Colors.white),
                    textInputAction: TextInputAction.search, // Ubah tombol enter keyboard jadi tombol cari
                    onSubmitted: (value) {
                      setState(() {
                        _searchQuery = value;
                      });
                      _fetchNearbyItems(); // Panggil API saat user menekan enter/cari
                    },
                    decoration: InputDecoration(
                      hintText: 'Cari Barang Hilang atau Temuan', 
                      hintStyle: TextStyle(color: Colors.white.withOpacity(0.7)), 
                      prefixIcon: const Icon(Icons.search, color: Colors.white), 
                      
                      // Jika ada teks, munculkan tombol X (Clear)
                      suffixIcon: _searchQuery.isNotEmpty 
                          ? IconButton(
                              icon: const Icon(Icons.clear, color: Colors.white),
                              onPressed: () {
                                _searchController.clear();
                                setState(() {
                                  _searchQuery = '';
                                });
                                _fetchNearbyItems(); // Refresh ulang menampilkan semua barang
                              },
                            )
                          : const Icon(Icons.tune, color: Colors.white), 
                      border: InputBorder.none, 
                      contentPadding: const EdgeInsets.symmetric(vertical: 15)
                    ),
                  ),
                ),
                // ==========================================
                
                const SizedBox(height: 30),
                const Text('Ditemukan di Sekitarmu', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 15),
                SizedBox(
                  height: 220,
                  child: _isLoading 
                    ? const Center(child: CircularProgressIndicator(color: Colors.white))
                    : _nearbyItems.isEmpty
                        ? const Center(child: Text('Tidak ada barang ditemukan', style: TextStyle(color: Colors.white)))
                        : ListView.builder(
                            scrollDirection: Axis.horizontal, itemCount: _nearbyItems.length,
                            itemBuilder: (context, index) {
                              final item = _nearbyItems[index];
                              final int distance = (item['d'] != null ? double.parse(item['d'].toString()) : 0.0).round(); 
                              final isLost = item['status'] == 'hilang';
                              return GestureDetector(
                                onTap: () {
                                  Navigator.push(context, MaterialPageRoute(builder: (context) => ItemDetailScreen(item: item))).then((shouldRefresh) {
                                    if (shouldRefresh == true) _fetchNearbyItems();
                                  });
                                },
                                child: _buildHorizontalCard(item['name'], _searchQuery.isNotEmpty ? 'Hasil Pencarian' : 'Estimasi $distance meter', isLost ? 'Hilang' : 'Ditemukan', isLost ? Colors.red : Colors.green, item['photo_url'] ?? 'https://via.placeholder.com/100'),
                              );
                            },
                          ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Container(
              width: double.infinity, padding: const EdgeInsets.all(20), decoration: const BoxDecoration(color: bgColor, borderRadius: BorderRadius.only(topLeft: Radius.circular(40))),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_searchQuery.isNotEmpty ? 'Hasil Pencarian Laporan' : 'Laporan Terbaru', style: const TextStyle(color: primaryBlue, fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 15),
                  Expanded(
                    child: _isLoading
                      ? const Center(child: CircularProgressIndicator())
                      : _nearbyItems.isEmpty 
                          ? Center(child: Text(_searchQuery.isNotEmpty ? 'Barang tidak ditemukan.' : 'Belum ada laporan terbaru.', style: const TextStyle(color: Colors.grey, fontStyle: FontStyle.italic)))
                          : ListView.builder(
                              itemCount: _nearbyItems.length,
                              itemBuilder: (context, index) {
                                final item = _nearbyItems[index];
                                final isLost = item['status'] == 'hilang';
                                return GestureDetector(
                                  onTap: () {
                                    Navigator.push(context, MaterialPageRoute(builder: (context) => ItemDetailScreen(item: item))).then((shouldRefresh) {
                                      if (shouldRefresh == true) _fetchNearbyItems();
                                    });
                                  },
                                  child: _buildVerticalCard(
                                    item['name'], 'Baru saja', isLost ? 'Hilang' : 'Ditemukan', isLost ? Colors.red : Colors.green, item['photo_url'] ?? 'https://via.placeholder.com/100',
                                    () { 
                                      Navigator.push(context, MaterialPageRoute(builder: (context) => ItemDetailScreen(item: item))).then((shouldRefresh) {
                                        if (shouldRefresh == true) _fetchNearbyItems();
                                      });
                                    }
                                  ),
                                );
                              },
                            ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHorizontalCard(String title, String distance, String status, Color statusColor, String imageUrl) {
    return Container(
      width: 160, margin: const EdgeInsets.only(right: 15), padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: const Color(0xFFE8F0FE), borderRadius: BorderRadius.circular(20)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4), decoration: BoxDecoration(color: statusColor, borderRadius: BorderRadius.circular(10)), child: Text(status, style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold))),
          const SizedBox(height: 10),
          Center(child: Image.network(imageUrl, height: 80, fit: BoxFit.cover, errorBuilder: (context, error, stackTrace) => const Icon(Icons.image_not_supported, color: Colors.grey, size: 40))), 
          const Spacer(),
          Text(title, style: const TextStyle(color: Color(0xFF0074D9), fontWeight: FontWeight.bold), maxLines: 1, overflow: TextOverflow.ellipsis), const SizedBox(height: 5),
          Row(children: [const Icon(Icons.location_on_outlined, size: 14, color: Color(0xFF0074D9)), const SizedBox(width: 4), Expanded(child: Text(distance, style: const TextStyle(fontSize: 10, color: Color(0xFF0074D9)), maxLines: 1, overflow: TextOverflow.ellipsis))]),
        ],
      ),
    );
  }

  Widget _buildVerticalCard(String title, String time, String status, Color statusColor, String imageUrl, VoidCallback onDetailTap) {
    return Container(
      margin: const EdgeInsets.only(bottom: 15),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 120, height: 90, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(15)),
            child: Stack(
              children: [
                ClipRRect(borderRadius: BorderRadius.circular(15), child: Image.network(imageUrl, width: 120, height: 90, fit: BoxFit.cover, errorBuilder: (context, error, stackTrace) => const Center(child: Icon(Icons.image_not_supported, color: Colors.grey)))),
                Container(margin: const EdgeInsets.all(5), padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2), decoration: BoxDecoration(color: statusColor, borderRadius: BorderRadius.circular(10)), child: Text(status, style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold))),
              ],
            ),
          ),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(color: Color(0xFF0074D9), fontWeight: FontWeight.bold, fontSize: 16), maxLines: 1, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 5), Text(time, style: const TextStyle(color: Color(0xFF0074D9), fontSize: 12)), const SizedBox(height: 10),
                ElevatedButton(onPressed: onDetailTap, style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0074D9), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)), minimumSize: const Size(120, 30)), child: const Text('Lihat Detail', style: TextStyle(color: Colors.white, fontSize: 12)))
              ],
            ),
          )
        ],
      ),
    );
  }
}