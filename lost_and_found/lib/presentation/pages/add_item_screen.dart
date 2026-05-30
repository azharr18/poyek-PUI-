import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:io'; 
import 'package:image_picker/image_picker.dart'; 
import 'package:latlong2/latlong.dart'; 
import 'package:shared_preferences/shared_preferences.dart'; 
import 'location_picker_screen.dart'; 
import 'item_detail_screen.dart'; 

class AddItemScreen extends StatefulWidget {
  const AddItemScreen({super.key});

  @override
  State<AddItemScreen> createState() => _AddItemScreenState();
}

class _AddItemScreenState extends State<AddItemScreen> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _descController = TextEditingController();
  String _selectedStatus = 'hilang';
  
  bool _isLoading = false;
  bool _isLoadingHistory = true; 
  
  LatLng? _pickedLocation;
  File? _selectedImage; 
  List<dynamic> _myReports = []; 
  
  int _currentUserId = 1;

  @override
  void initState() {
    super.initState();
    _loadUserIdAndHistory(); 
  }

  Future<void> _loadUserIdAndHistory() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      // Pastikan mengambil user_id yang disimpan saat login
      _currentUserId = prefs.getInt('user_id') ?? 1;
    });
    _fetchMyHistory(); 
  }

  Future<void> _fetchMyHistory() async {
    if (!mounted) return;
    setState(() => _isLoadingHistory = true);
    
    final url = Uri.parse('https://reptilian-value-penknife.ngrok-free.dev/api/my-reports?user_id=$_currentUserId');
    
    try {
      final response = await http.get(url, headers: {
        'Accept': 'application/json',
        'ngrok-skip-browser-warning': 'true'
      });

      if (response.statusCode == 200) {
        if (mounted) setState(() { 
          _myReports = json.decode(response.body)['data']; 
          _isLoadingHistory = false; 
        });
      } else {
        if (mounted) setState(() => _isLoadingHistory = false);
      }
    } catch (e) {
      if (mounted) setState(() => _isLoadingHistory = false);
    }
  }

  Future<void> _pickImage() async {
    final pickedFile = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 70);
    if (pickedFile != null) setState(() => _selectedImage = File(pickedFile.path));
  }

  Future<void> _submitData() async {
    // 1. Validasi Input
    if (_nameController.text.isEmpty || _pickedLocation == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nama barang dan Lokasi wajib diisi!'), backgroundColor: Colors.orange)
      );
      return;
    }

    setState(() => _isLoading = true);
    final url = Uri.parse('https://reptilian-value-penknife.ngrok-free.dev/api/items');

    try {
      var request = http.MultipartRequest('POST', url);
      request.headers['Accept'] = 'application/json';
      request.headers['ngrok-skip-browser-warning'] = 'true'; 

      // Tambahkan field teks
      request.fields['name'] = _nameController.text;
      request.fields['description'] = _descController.text;
      request.fields['status'] = _selectedStatus;
      request.fields['latitude'] = _pickedLocation!.latitude.toString();
      request.fields['longitude'] = _pickedLocation!.longitude.toString();
      request.fields['user_id'] = _currentUserId.toString(); 

      // Tambahkan foto jika ada
      if (_selectedImage != null) {
        request.files.add(await http.MultipartFile.fromPath('photo', _selectedImage!.path));
      }

      // Kirim data
      var streamedResponse = await request.send();
      var response = await http.Response.fromStream(streamedResponse);

      // DEBUG: Cek balasan dari server di VS Code Terminal
      print("Status Code: ${response.statusCode}");
      print("Server Response: ${response.body}");

      if (response.statusCode == 201 || response.statusCode == 200) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Laporan berhasil disimpan!'), backgroundColor: Colors.green)
        );
        
        // Reset Form
        _nameController.clear(); 
        _descController.clear();
        setState(() { _selectedImage = null; _pickedLocation = null; });
        
        _fetchMyHistory(); // Refresh riwayat
      } else {
        // Jika server menolak (error 422, 500, dll)
        final errorData = json.decode(response.body);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal: ${errorData['message'] ?? 'Kesalahan Server'}'), backgroundColor: Colors.red)
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Koneksi Error: $e'), backgroundColor: Colors.red)
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    const Color primaryBlue = Color(0xFF0074D9);
    const Color bgColor = Color(0xFFE8F0FE);

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: primaryBlue, 
        elevation: 0,
        title: const Text('Lapor Barang', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)), 
        leading: IconButton(icon: const Icon(Icons.arrow_back, color: Colors.white), onPressed: () => Navigator.pop(context))
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Informasi Barang', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: primaryBlue)),
            const SizedBox(height: 20),
            _buildTextField('Nama Barang', _nameController, 'Contoh: Kunci Motor Vario'),
            const SizedBox(height: 15),
            const Text('Status', style: TextStyle(color: primaryBlue, fontWeight: FontWeight.w500)),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(15)),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: _selectedStatus, isExpanded: true,
                  items: const [
                    DropdownMenuItem(value: 'hilang', child: Text('Saya Kehilangan Barang')), 
                    DropdownMenuItem(value: 'ditemukan', child: Text('Saya Menemukan Barang'))
                  ],
                  onChanged: (value) { setState(() { if (value != null) _selectedStatus = value; }); },
                ),
              ),
            ),
            const SizedBox(height: 15),
            _buildTextField('Deskripsi Tambahan', _descController, 'Ciri-ciri khusus, warna, lokasi...', maxLines: 3),
            const SizedBox(height: 25),
            const Text('Foto Barang', style: TextStyle(color: primaryBlue, fontWeight: FontWeight.w500)),
            const SizedBox(height: 8),
            GestureDetector(
              onTap: _pickImage, 
              child: Container(
                height: 150, width: double.infinity,
                decoration: BoxDecoration(color: Colors.blue.withOpacity(0.1), borderRadius: BorderRadius.circular(15), border: Border.all(color: primaryBlue), image: _selectedImage != null ? DecorationImage(image: FileImage(_selectedImage!), fit: BoxFit.cover) : null),
                child: _selectedImage == null ? const Column(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.camera_alt, color: primaryBlue, size: 40), SizedBox(height: 10), Text('Klik untuk Upload Foto', style: TextStyle(color: primaryBlue, fontWeight: FontWeight.bold))]) : const SizedBox(), 
              ),
            ),
            const SizedBox(height: 25),
            const Text('Lokasi Barang', style: TextStyle(color: primaryBlue, fontWeight: FontWeight.w500)),
            const SizedBox(height: 8),
            InkWell(
              onTap: () async {
                final LatLng? result = await Navigator.push(context, MaterialPageRoute(builder: (context) => const LocationPickerScreen()));
                if (result != null) setState(() => _pickedLocation = result);
              },
              child: Container(
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(color: _pickedLocation == null ? Colors.white : Colors.blue.withOpacity(0.1), borderRadius: BorderRadius.circular(15), border: Border.all(color: primaryBlue)),
                child: Row(
                  children: [
                    const Icon(Icons.map, color: primaryBlue), const SizedBox(width: 15),
                    Expanded(child: Text(_pickedLocation == null ? 'Klik untuk Tandai Lokasi di Peta' : 'Lokasi Berhasil Ditandai ✅', style: const TextStyle(color: primaryBlue, fontWeight: FontWeight.bold))),
                    if (_pickedLocation != null) const Icon(Icons.check_circle, color: Colors.green),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 40),
            SizedBox(
              width: double.infinity, height: 50,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _submitData,
                style: ElevatedButton.styleFrom(backgroundColor: primaryBlue, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25))),
                child: _isLoading ? const CircularProgressIndicator(color: Colors.white) : const Text('Simpan Laporan', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
              ),
            ),
            const SizedBox(height: 40),
            const Divider(thickness: 2, color: Colors.white),
            const SizedBox(height: 20),
            const Text('Laporan Saya', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: primaryBlue)),
            const SizedBox(height: 15),
            _isLoadingHistory 
              ? const Center(child: CircularProgressIndicator())
              : _myReports.isEmpty
                  ? const Center(child: Padding(padding: EdgeInsets.all(20.0), child: Text('Kamu belum membuat laporan apapun.', style: TextStyle(color: Colors.grey, fontStyle: FontStyle.italic))))
                  : ListView.builder(
                      shrinkWrap: true, 
                      physics: const NeverScrollableScrollPhysics(), 
                      itemCount: _myReports.length,
                      itemBuilder: (context, index) {
                        final item = _myReports[index];
                        final isLost = item['status'] == 'hilang';
                        return Card(
                          elevation: 0, margin: const EdgeInsets.only(bottom: 10), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                          child: ListTile(
                            contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
                            leading: ClipRRect(borderRadius: BorderRadius.circular(10), child: Image.network(item['photo_url'] ?? 'https://via.placeholder.com/100', width: 60, height: 60, fit: BoxFit.cover, errorBuilder: (ctx, err, stack) => const Icon(Icons.image_not_supported, color: Colors.grey))),
                            title: Text(item['name'] ?? 'Barang', style: const TextStyle(fontWeight: FontWeight.bold, color: primaryBlue)),
                            subtitle: Text(isLost ? 'Status: Kehilangan' : 'Status: Menemukan', style: TextStyle(color: isLost ? Colors.red : Colors.green, fontWeight: FontWeight.w500)),
                            trailing: const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey),
                            onTap: () {
                              Navigator.push(context, MaterialPageRoute(builder: (_) => ItemDetailScreen(item: item))).then((shouldRefresh) {
                                if (shouldRefresh == true) _fetchMyHistory();
                              });
                            },
                          ),
                        );
                      },
                    ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildTextField(String label, TextEditingController controller, String hint, {int maxLines = 1}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: Color(0xFF0074D9), fontWeight: FontWeight.w500)),
        const SizedBox(height: 8),
        TextField(controller: controller, maxLines: maxLines, decoration: InputDecoration(hintText: hint, hintStyle: TextStyle(color: Colors.grey.shade400), filled: true, fillColor: Colors.white, border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none))),
      ],
    );
  }
}