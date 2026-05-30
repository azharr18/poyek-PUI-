import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:async';
import 'package:shared_preferences/shared_preferences.dart';

class ChatScreen extends StatefulWidget {
  final String receiverName;
  final int receiverId;
  
  final String? itemName;
  final String? itemImage;
  final String? itemStatus;

  const ChatScreen({
    super.key, 
    required this.receiverName, 
    required this.receiverId,
    this.itemName,
    this.itemImage,
    this.itemStatus,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  
  List<dynamic> _messages = [];
  int _currentUserId = 1;
  Timer? _timer;
  
  bool _isItemCardAttached = false; 

  @override
  void initState() {
    super.initState();
    if (widget.itemName != null) _isItemCardAttached = true;
    _loadUserAndFetchMessages();
  }

  Future<void> _loadUserAndFetchMessages() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _currentUserId = prefs.getInt('user_id') ?? 1;
    });

    _fetchMessages();
    _timer = Timer.periodic(const Duration(seconds: 2), (timer) {
      _fetchMessages();
    });
  }

  Future<void> _fetchMessages() async {
    final url = Uri.parse('https://reptilian-value-penknife.ngrok-free.dev/api/chat?sender_id=$_currentUserId&receiver_id=${widget.receiverId}');
    
    try {
      final response = await http.get(url, headers: {'Accept': 'application/json', 'ngrok-skip-browser-warning': 'true'});
      if (response.statusCode == 200) {
        final List<dynamic> fetchedMessages = json.decode(response.body)['data'];
        
        if (mounted) {
          if (fetchedMessages.length != _messages.length) {
            setState(() {
              _messages = fetchedMessages;
            });
            _scrollToBottom();
          }
          
          // ==========================================
          // TANDAI CHAT SEBAGAI DIBACA SAAT LAYAR DIBUKA
          // ==========================================
          if (fetchedMessages.isNotEmpty) {
             final prefs = await SharedPreferences.getInstance();
             String lastTime = fetchedMessages.last['created_at'];
             await prefs.setString('read_chat_${widget.receiverId}', lastTime);
          }
        }
      }
    } catch (e) {
      // Abaikan error saat polling
    }
  }

  Future<void> _sendMessage() async {
    if (_messageController.text.trim().isEmpty) return;

    String textToSend = _messageController.text;
    _messageController.clear(); 

    String finalMessage = textToSend;
    if (widget.itemName != null && _isItemCardAttached) {
      finalMessage = "___ITEM___|${widget.itemName}|${widget.itemStatus}|${widget.itemImage}|$textToSend";
      setState(() => _isItemCardAttached = false);
    }

    setState(() {
      _messages.add({
        'sender_id': _currentUserId,
        'message': finalMessage, 
        'created_at': DateTime.now().toIso8601String(),
      });
    });
    _scrollToBottom();
    
    final url = Uri.parse('https://reptilian-value-penknife.ngrok-free.dev/api/chat');

    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json', 'Accept': 'application/json', 'ngrok-skip-browser-warning': 'true'},
        body: json.encode({
          'sender_id': _currentUserId,
          'receiver_id': widget.receiverId,
          'message': finalMessage, 
        }),
      );
      
      if (response.statusCode == 201 || response.statusCode == 200) {
         _fetchMessages(); 
      }
    } catch (e) { }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  String _formatTime(String? rawTime) {
    if (rawTime == null) return '';
    try {
      DateTime dt = DateTime.parse(rawTime).toLocal();
      return "${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}";
    } catch (e) { return ''; }
  }

  @override
  void dispose() {
    _timer?.cancel(); 
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const Color primaryBlue = Color(0xFF0074D9);

    return Scaffold(
      backgroundColor: const Color(0xFFE8F0FE),
      appBar: AppBar(
        backgroundColor: primaryBlue,
        elevation: 1,
        leading: IconButton(icon: const Icon(Icons.arrow_back, color: Colors.white), onPressed: () => Navigator.pop(context)),
        title: Row(
          children: [
            const CircleAvatar(radius: 18, backgroundColor: Colors.white30, child: Icon(Icons.person, color: Colors.white)),
            const SizedBox(width: 10),
            Text(widget.receiverName, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: _messages.isEmpty
                ? const Center(child: Text("Belum ada pesan. Mulai percakapan!", style: TextStyle(color: Colors.grey)))
                : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.all(15),
                    itemCount: _messages.length,
                    itemBuilder: (context, index) {
                      final msg = _messages[index];
                      final bool isMe = msg['sender_id'].toString() == _currentUserId.toString();
                      
                      String rawMsg = msg['message'] ?? '';
                      bool hasCard = rawMsg.startsWith('___ITEM___|');
                      String displayText = rawMsg;
                      String? cName, cStatus, cImage;

                      if (hasCard) {
                        final parts = rawMsg.split('|');
                        if (parts.length >= 5) {
                          cName = parts[1];
                          cStatus = parts[2];
                          cImage = parts[3];
                          displayText = parts.sublist(4).join('|'); 
                        } else {
                          hasCard = false;
                        }
                      }

                      return Align(
                        alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
                          constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
                          decoration: BoxDecoration(
                            color: isMe ? primaryBlue : Colors.white,
                            borderRadius: BorderRadius.only(
                              topLeft: const Radius.circular(15),
                              topRight: const Radius.circular(15),
                              bottomLeft: isMe ? const Radius.circular(15) : const Radius.circular(0),
                              bottomRight: isMe ? const Radius.circular(0) : const Radius.circular(15),
                            ),
                            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 5, offset: const Offset(0, 2))],
                          ),
                          child: Column(
                            crossAxisAlignment: isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                            children: [
                              if (hasCard)
                                Container(
                                  margin: const EdgeInsets.only(bottom: 8),
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: isMe ? Colors.white.withOpacity(0.2) : Colors.grey.shade100,
                                    borderRadius: BorderRadius.circular(8)
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(5),
                                        child: Image.network(
                                          cImage ?? '', width: 40, height: 40, fit: BoxFit.cover, 
                                          errorBuilder: (ctx, err, stack) => Container(width: 40, height: 40, color: Colors.white54, child: const Icon(Icons.image_not_supported, size: 20)),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Flexible(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(cName ?? '', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: isMe ? Colors.white : Colors.black87), maxLines: 1, overflow: TextOverflow.ellipsis),
                                            const SizedBox(height: 2),
                                            Text(
                                              cStatus == 'hilang' ? 'Status: Hilang' : 'Status: Ditemukan', 
                                              style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: cStatus == 'hilang' ? (isMe ? Colors.red.shade200 : Colors.red) : (isMe ? Colors.green.shade200 : Colors.green))
                                            ),
                                          ],
                                        ),
                                      )
                                    ],
                                  ),
                                ),
                              Text(displayText, style: TextStyle(color: isMe ? Colors.white : Colors.black87, fontSize: 14)),
                              const SizedBox(height: 5),
                              Text(_formatTime(msg['created_at']), style: TextStyle(color: isMe ? Colors.white70 : Colors.black38, fontSize: 10)),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
          
          if (widget.itemName != null && _isItemCardAttached)
            Container(
              margin: const EdgeInsets.only(left: 15, right: 15, bottom: 10),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(15),
                border: Border.all(color: Colors.grey.shade300),
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 5)],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Akan dikirim bersama pesan ini:', style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
                      GestureDetector(
                        onTap: () => setState(() => _isItemCardAttached = false),
                        child: Icon(Icons.close, size: 16, color: Colors.grey.shade400),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.network(
                          widget.itemImage ?? 'https://via.placeholder.com/50',
                          width: 50, height: 50, fit: BoxFit.cover,
                          errorBuilder: (ctx, err, stack) => Container(width: 50, height: 50, color: Colors.grey.shade200, child: const Icon(Icons.image_not_supported, color: Colors.grey)),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(widget.itemName!, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14), maxLines: 1, overflow: TextOverflow.ellipsis),
                            const SizedBox(height: 4),
                            Text(
                              widget.itemStatus == 'hilang' ? 'Status: Hilang' : 'Status: Ditemukan',
                              style: TextStyle(color: widget.itemStatus == 'hilang' ? Colors.red : Colors.green, fontSize: 12, fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            decoration: const BoxDecoration(color: Colors.white, boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 5, offset: Offset(0, -2))]),
            child: SafeArea(
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _messageController,
                      decoration: InputDecoration(
                        hintText: 'Ketik pesan...',
                        contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
                        filled: true, fillColor: const Color(0xFFE8F0FE),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(25), borderSide: BorderSide.none),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  CircleAvatar(
                    backgroundColor: primaryBlue,
                    child: IconButton(icon: const Icon(Icons.send, color: Colors.white, size: 20), onPressed: _sendMessage),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}