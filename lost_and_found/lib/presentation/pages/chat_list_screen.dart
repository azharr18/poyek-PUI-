import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'chat_screen.dart';

class ChatListScreen extends StatefulWidget {
  const ChatListScreen({super.key});

  @override
  State<ChatListScreen> createState() => _ChatListScreenState();
}

class _ChatListScreenState extends State<ChatListScreen> {
  List<dynamic> _chatList = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchChatList();
  }

  Future<void> _fetchChatList() async {
    final prefs = await SharedPreferences.getInstance();
    final int userId = prefs.getInt('user_id') ?? 1;

    final url = Uri.parse('https://reptilian-value-penknife.ngrok-free.dev/api/chat-list?user_id=$userId');
    
    try {
      final response = await http.get(url, headers: {'Accept': 'application/json', 'ngrok-skip-browser-warning': 'true'});
      if (response.statusCode == 200) {
        if (mounted) {
          setState(() {
            _chatList = json.decode(response.body)['data'];
            _isLoading = false;
          });
        }
      } else {
        if (mounted) setState(() => _isLoading = false);
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // ==========================================
  // FUNGSI MENGHAPUS CHAT
  // ==========================================
  Future<void> _confirmDeleteChat(int otherUserId, String otherUserName) async {
    bool? confirm = await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Obrolan?'),
        content: Text('Apakah kamu yakin ingin menghapus semua riwayat chat dengan $otherUserName?'),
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

    if (confirm == true) {
      _deleteChat(otherUserId);
    }
  }

  Future<void> _deleteChat(int otherUserId) async {
    setState(() => _isLoading = true);
    final prefs = await SharedPreferences.getInstance();
    final int myUserId = prefs.getInt('user_id') ?? 1;

    final url = Uri.parse('https://reptilian-value-penknife.ngrok-free.dev/api/chat/delete');

    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json', 'Accept': 'application/json', 'ngrok-skip-browser-warning': 'true'},
        body: json.encode({
          'user_id_1': myUserId,
          'user_id_2': otherUserId,
        }),
      );

      if (response.statusCode == 200) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Chat berhasil dihapus!'), backgroundColor: Colors.green));
        _fetchChatList(); // Tarik data ulang setelah dihapus
      } else {
        if (mounted) {
          setState(() => _isLoading = false);
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Gagal menghapus chat'), backgroundColor: Colors.red));
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    const Color primaryBlue = Color(0xFF0074D9);

    return Scaffold(
      backgroundColor: const Color(0xFFE8F0FE),
      appBar: AppBar(
        backgroundColor: primaryBlue,
        elevation: 0,
        title: const Text('Kotak Masuk', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        leading: IconButton(icon: const Icon(Icons.arrow_back, color: Colors.white), onPressed: () => Navigator.pop(context)),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _chatList.isEmpty
              ? const Center(child: Text('Belum ada pesan obrolan.', style: TextStyle(color: Colors.grey)))
              : ListView.builder(
                  itemCount: _chatList.length,
                  itemBuilder: (context, index) {
                    final chat = _chatList[index];
                    
                    // ==========================================
                    // CEK FORMAT RAHASIA AGAR TIDAK BOCOR DI INBOX
                    // ==========================================
                    String displayMessage = chat['last_message'] ?? '';
                    if (displayMessage.startsWith('___ITEM___|')) {
                      final parts = displayMessage.split('|');
                      if (parts.length >= 5) {
                        displayMessage = "📷 Mengirim kartu barang..."; // Teks pengganti yang lebih rapi
                      }
                    }

                    return Card(
                      margin: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
                        leading: const CircleAvatar(backgroundColor: primaryBlue, child: Icon(Icons.person, color: Colors.white)),
                        title: Text(chat['user_name'], style: const TextStyle(fontWeight: FontWeight.bold, color: primaryBlue)),
                        subtitle: Text(displayMessage, maxLines: 1, overflow: TextOverflow.ellipsis),
                        trailing: const Icon(Icons.arrow_forward_ios, size: 14, color: Colors.grey),
                        // AKSI KLIK BIASA (Membuka Chat)
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => ChatScreen(
                                receiverName: chat['user_name'],
                                receiverId: chat['user_id'],
                              ),
                            ),
                          ).then((_) => _fetchChatList()); 
                        },
                        // AKSI DITAHAN / LONG PRESS (Mengahapus Chat)
                        onLongPress: () {
                          _confirmDeleteChat(chat['user_id'], chat['user_name']);
                        },
                      ),
                    );
                  },
                ),
    );
  }
}