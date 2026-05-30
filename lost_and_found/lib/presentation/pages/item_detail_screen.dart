import 'package:flutter/material.dart';
import 'package:http/http.dart' as http; 
import 'package:flutter_map/flutter_map.dart'; 
import 'package:latlong2/latlong.dart'; 
import 'package:shared_preferences/shared_preferences.dart'; 
import 'chat_screen.dart'; // <--- TAMBAHAN IMPORT UNTUK HALAMAN CHAT

class ItemDetailScreen extends StatefulWidget {
  final Map<String, dynamic> item;

  const ItemDetailScreen({super.key, required this.item});

  @override
  State<ItemDetailScreen> createState() => _ItemDetailScreenState();
}

class _ItemDetailScreenState extends State<ItemDetailScreen> {
  bool _isDeleting = false;
  int? _currentUserId; 

  @override
  void initState() {
    super.initState();
    _loadUserId(); 
  }

  Future<void> _loadUserId() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _currentUserId = prefs.getInt('user_id');
    });
  }

  Future<void> _deleteItem() async {
    bool? confirm = await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Laporan?'),
        content: const Text('Apakah kamu yakin laporan ini sudah selesai dan ingin dihapus?'),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false), 
            child: const Text('Batal', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true), 
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Hapus', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    setState(() => _isDeleting = true);

    final url = Uri.parse('https://reptilian-value-penknife.ngrok-free.dev/api/items/${widget.item['id']}');

    try {
      final response = await http.delete(
        url,
        headers: {
          'Accept': 'application/json',
          'ngrok-skip-browser-warning': 'true', 
        },
      );

      if (response.statusCode == 200) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Laporan berhasil dihapus!'), backgroundColor: Colors.green),
        );
        Navigator.pop(context, true); 
      } else {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Gagal menghapus laporan'), backgroundColor: Colors.red),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error jaringan: $e'), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => _isDeleting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    const Color primaryBlue = Color(0xFF0074D9);
    
    final bool isLost = widget.item['status'] == 'hilang';
    final Color statusColor = isLost ? Colors.red : Colors.green;
    final String statusText = isLost ? 'Hilang' : 'Ditemukan';
    final String imageUrl = widget.item['photo_url'] ?? 'https://via.placeholder.com/400';
    final String itemName = widget.item['name'] ?? 'Nama Barang';
    final String description = widget.item['description'] ?? 'Tidak ada deskripsi tambahan.';

    final String reporterName = widget.item['user'] != null 
        ? widget.item['user']['name'] 
        : 'Pengguna Anonim';

    // Cek apakah laporan ini milik pengguna yang sedang login
    final int itemOwnerId = int.tryParse(widget.item['user_id'].toString()) ?? -1;
    final bool isMyReport = _currentUserId == itemOwnerId;

    final double lat = double.tryParse(widget.item['latitude'].toString()) ?? -7.747033;
    final double lng = double.tryParse(widget.item['longitude'].toString()) ?? 110.355398;
    final LatLng itemLocation = LatLng(lat, lng);

    return Scaffold(
      backgroundColor: primaryBlue,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.white, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          Row(
            children: [
              const CircleAvatar(
                radius: 14,
                backgroundColor: Colors.white30,
                child: Icon(Icons.person, size: 16, color: Colors.white),
              ),
              const SizedBox(width: 8),
              Text(
                reporterName, 
                style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold)
              ),
              const SizedBox(width: 15),

              // Tombol hapus hanya muncul jika laporan milik sendiri
              if (isMyReport) ...[
                _isDeleting
                    ? const Padding(
                        padding: EdgeInsets.only(right: 20),
                        child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)),
                      )
                    : IconButton(
                        icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                        onPressed: _deleteItem, 
                      ),
              ],
              const SizedBox(width: 5),
            ],
          )
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              height: 250,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(15),
              ),
              child: Stack(
                children: [
                  Center(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(15),
                      child: Image.network(
                        imageUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) => const Icon(Icons.image_not_supported, size: 80, color: Colors.grey),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 15,
                    left: 15,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 6),
                      decoration: BoxDecoration(
                        color: statusColor,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        statusText,
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Text(
              itemName,
              style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold),
            ),
            
            const SizedBox(height: 25), 
            
            const Text(
              'Deskripsi barang',
              style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              description,
              style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 14, height: 1.5),
            ),
            const SizedBox(height: 25),

            // LOGIKA TERNARY UNTUK MENGUBAH TEKS BERDASARKAN STATUS
            Text(
              isLost ? 'Perkiraan Titik Hilang' : 'Titik Temu',
              style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.location_on, color: Colors.redAccent, size: 20),
                const SizedBox(width: 5),
                Text(
                  '${lat.toStringAsFixed(5)}, ${lng.toStringAsFixed(5)}',
                  style: TextStyle(color: Colors.white.withOpacity(0.9), fontSize: 14),
                ),
              ],
            ),
            const SizedBox(height: 15),
            
            Container(
              height: 180, 
              width: double.infinity,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(15),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(15),
                child: FlutterMap(
                  options: MapOptions(
                    initialCenter: itemLocation,
                    initialZoom: 16.0,
                  ),
                  children: [
                    TileLayer(
                      urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.example.lost_and_found',
                    ),
                    MarkerLayer(
                      markers: [
                        Marker(
                          point: itemLocation,
                          width: 50,
                          height: 50,
                          child: Icon(Icons.location_on, color: statusColor, size: 45),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 40),

            // ==========================================
            // TOMBOL HUBUNGI (HANYA MUNCUL JIKA BUKAN LAPORAN SENDIRI)
            // ==========================================
            if (!isMyReport)
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: () {
                    // Pindah ke Halaman Chat dan bawa Nama, ID Pelapor, dan Data Barang!
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => ChatScreen(
                          receiverName: reporterName,
                          receiverId: itemOwnerId, 
                          itemName: itemName, // <--- TAMBAHAN: Kirim Nama Barang
                          itemImage: imageUrl, // <--- TAMBAHAN: Kirim Gambar
                          itemStatus: widget.item['status'], // <--- TAMBAHAN: Kirim Status
                        ),
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFE8F0FE),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                  ),
                  child: const Text(
                    'Hubungi',
                    style: TextStyle(color: Color(0xFF0074D9), fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}