import 'dart:io';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:http/http.dart' as http;

class ChatRoomScreen extends StatefulWidget {
  final String chatId;
  final String chatName;
  final bool isGroup;
  final String? receiverId;

  const ChatRoomScreen({
    Key? key,
    required this.chatId,
    required this.chatName,
    this.isGroup = false,
    this.receiverId,
  }) : super(key: key);

  @override
  State<ChatRoomScreen> createState() => _ChatRoomScreenState();
}

class _ChatRoomScreenState extends State<ChatRoomScreen> {
  final String cloudName = 'dsjnwbwii';
  final String uploadPreset = 'ml_default';

  final TextEditingController _msgController = TextEditingController();
  final String currentUserId = FirebaseAuth.instance.currentUser!.uid;
  bool _isUploading = false;

  void _sendMessage({String? fileUrl, String? fileType, String? fileName}) async {
    if (_msgController.text.trim().isEmpty && fileUrl == null) return;

    String msgText = _msgController.text.trim();
    _msgController.clear();

    await FirebaseFirestore.instance
        .collection(widget.isGroup ? 'groups' : 'chats')
        .doc(widget.chatId)
        .collection('messages')
        .add({
      'senderId': currentUserId,
      'text': msgText,
      'fileUrl': fileUrl ?? '',
      'fileType': fileType ?? 'text',
      'fileName': fileName ?? '',
      'isRead': false,
      'timestamp': FieldValue.serverTimestamp(),
    });

    String lastMsg = msgText.isNotEmpty ? msgText : (fileType == 'image' ? '📷 Image' : '📄 Document');

    // 🔥 Unread Counts Update Logic
    Map<String, dynamic> updateData = {
      'lastMessage': lastMsg,
      'lastMessageTime': FieldValue.serverTimestamp(),
    };

    if (!widget.isGroup && widget.receiverId != null) {
      updateData['unread_${widget.receiverId}'] = FieldValue.increment(1);
    } else if (widget.isGroup) {
      // Group එකේ ඉන්න අනිත් හැමෝගෙම Unread ගාණ වැඩි කරනවා
      DocumentSnapshot groupDoc = await FirebaseFirestore.instance.collection('groups').doc(widget.chatId).get();
      if (groupDoc.exists) {
        List members = groupDoc['members'] ?? [];
        for (String memberId in members) {
          if (memberId != currentUserId) {
            updateData['unread_$memberId'] = FieldValue.increment(1);
          }
        }
      }
    }

    await FirebaseFirestore.instance.collection(widget.isGroup ? 'groups' : 'chats').doc(widget.chatId).set(updateData, SetOptions(merge: true));
  }

  void _markMessagesAsRead(List<QueryDocumentSnapshot> docs) {
    bool needsUpdate = false;
    WriteBatch batch = FirebaseFirestore.instance.batch();

    for (var doc in docs) {
      var data = doc.data() as Map<String, dynamic>;
      if (data['senderId'] != currentUserId && (data['isRead'] == false || data['isRead'] == null)) {
        batch.update(doc.reference, {'isRead': true});
        needsUpdate = true;
      }
    }

    if (needsUpdate) {
      batch.commit();
      FirebaseFirestore.instance.collection(widget.isGroup ? 'groups' : 'chats').doc(widget.chatId).set({
        'unread_$currentUserId': 0,
      }, SetOptions(merge: true));
    }
  }

  Future<void> _uploadToCloudinary({Uint8List? fileBytes, String? filePath, required String fileType, required String fileName}) async {
    setState(() => _isUploading = true);
    try {
      var request = http.MultipartRequest('POST', Uri.parse('https://api.cloudinary.com/v1_1/$cloudName/auto/upload'));
      request.fields['upload_preset'] = uploadPreset;

      if (kIsWeb && fileBytes != null) {
        request.files.add(http.MultipartFile.fromBytes('file', fileBytes, filename: fileName));
      } else if (!kIsWeb && filePath != null) {
        request.files.add(await http.MultipartFile.fromPath('file', filePath));
      } else {
        throw Exception('Invalid file data provided');
      }

      var response = await request.send();
      var responseData = await response.stream.bytesToString();
      var jsonMap = jsonDecode(responseData);

      if (response.statusCode == 200) {
        String downloadUrl = jsonMap['secure_url'];
        _sendMessage(fileUrl: downloadUrl, fileType: fileType, fileName: fileName);
      } else {
        throw Exception(jsonMap['error']['message']);
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed to upload: $e')));
    } finally {
      setState(() => _isUploading = false);
    }
  }

  Future<void> _uploadImage() async {
    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: ImageSource.gallery, imageQuality: 70);

    if (image != null) {
      String fileName = 'img_${DateTime.now().millisecondsSinceEpoch}.jpg';
      if (kIsWeb) {
        Uint8List bytes = await image.readAsBytes();
        await _uploadToCloudinary(fileBytes: bytes, fileType: 'image', fileName: fileName);
      } else {
        await _uploadToCloudinary(filePath: image.path, fileType: 'image', fileName: fileName);
      }
    }
  }

  Future<void> _uploadDocument() async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'doc', 'docx', 'xls', 'xlsx', 'txt'],
      withData: kIsWeb,
    );

    if (result != null && result.files.isNotEmpty) {
      String fileName = result.files.first.name;

      if (kIsWeb && result.files.first.bytes != null) {
        await _uploadToCloudinary(fileBytes: result.files.first.bytes, fileType: 'document', fileName: fileName);
      } else if (!kIsWeb && result.files.first.path != null) {
        await _uploadToCloudinary(filePath: result.files.first.path, fileType: 'document', fileName: fileName);
      }
    }
  }

  Future<void> _launchURL(String url) async {
    final Uri uri = Uri.parse(url);
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not open file')));
    }
  }

  void _showAttachmentOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).cardColor,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text("Share Attachment", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _buildAttachmentIcon(Icons.image, Colors.purpleAccent, "Gallery", () {
                    Navigator.pop(context);
                    _uploadImage();
                  }),
                  _buildAttachmentIcon(Icons.insert_drive_file, Colors.blueAccent, "Document", () {
                    Navigator.pop(context);
                    _uploadDocument();
                  }),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildAttachmentIcon(IconData icon, Color color, String label, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: Column(
        children: [
          CircleAvatar(radius: 30, backgroundColor: color.withOpacity(0.1), child: Icon(icon, color: color, size: 28)),
          const SizedBox(height: 8),
          Text(label, style: const TextStyle(fontSize: 12)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    bool isDark = Theme.of(context).brightness == Brightness.dark;
    Color primaryText = isDark ? Colors.white : Colors.black;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.chatName, style: TextStyle(color: primaryText, fontSize: 16)),
        elevation: 1,
        centerTitle: true,
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: Container(
            decoration: BoxDecoration(
              border: Border(
                left: BorderSide(color: isDark ? Colors.white10 : Colors.black12, width: kIsWeb ? 1 : 0),
                right: BorderSide(color: isDark ? Colors.white10 : Colors.black12, width: kIsWeb ? 1 : 0),
              ),
            ),
            child: Column(
              children: [
                Expanded(
                  child: StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection(widget.isGroup ? 'groups' : 'chats')
                        .doc(widget.chatId)
                        .collection('messages')
                        .orderBy('timestamp', descending: true)
                        .snapshots(),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
                      if (!snapshot.hasData || snapshot.data!.docs.isEmpty) return const Center(child: Text("Say hi! 👋", style: TextStyle(color: Colors.grey)));

                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (mounted) _markMessagesAsRead(snapshot.data!.docs);
                      });

                      return ListView.builder(
                        reverse: true,
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
                        itemCount: snapshot.data!.docs.length,
                        itemBuilder: (context, index) {
                          var data = snapshot.data!.docs[index].data() as Map<String, dynamic>;
                          bool isMe = data['senderId'] == currentUserId;

                          Timestamp? time = data['timestamp'] as Timestamp?;
                          String timeStr = time != null ? DateFormat('hh:mm a').format(time.toDate()) : '';

                          return _buildMessageBubble(data, isMe, timeStr, isDark);
                        },
                      );
                    },
                  ),
                ),
                if (_isUploading) const Padding(padding: EdgeInsets.all(8.0), child: LinearProgressIndicator(color: Color(0xFF4A72FF))),
                _buildMessageInputArea(isDark),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMessageBubble(Map<String, dynamic> data, bool isMe, String time, bool isDark) {
    String text = data['text'] ?? '';
    String fileType = data['fileType'] ?? 'text';
    String fileUrl = data['fileUrl'] ?? '';
    String fileName = data['fileName'] ?? 'Document';
    bool isRead = data['isRead'] ?? false;

    double maxWidth = kIsWeb ? 400 : MediaQuery.of(context).size.width * 0.75;

    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        constraints: BoxConstraints(maxWidth: maxWidth),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: isMe ? const Color(0xFF4A72FF) : (isDark ? const Color(0xFF2A2A3D) : Colors.grey.shade200),
          borderRadius: BorderRadius.circular(16).copyWith(
            bottomRight: isMe ? const Radius.circular(0) : const Radius.circular(16),
            bottomLeft: isMe ? const Radius.circular(16) : const Radius.circular(0),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            if (fileType == 'text') Text(text, style: TextStyle(color: isMe ? Colors.white : (isDark ? Colors.white : Colors.black87), fontSize: 15)),
            if (fileType == 'image')
              GestureDetector(
                onTap: () => _launchURL(fileUrl),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.network(fileUrl, width: 250, height: 250, fit: BoxFit.cover,
                    loadingBuilder: (context, child, loadingProgress) {
                      if (loadingProgress == null) return child;
                      return const SizedBox(width: 250, height: 250, child: Center(child: CircularProgressIndicator(color: Colors.white)));
                    },
                  ),
                ),
              ),
            if (fileType == 'document')
              InkWell(
                onTap: () => _launchURL(fileUrl),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: Colors.black12, borderRadius: BorderRadius.circular(12)),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.insert_drive_file, color: Colors.white, size: 24),
                      const SizedBox(width: 8),
                      Flexible(child: Text(fileName, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold), overflow: TextOverflow.ellipsis)),
                    ],
                  ),
                ),
              ),
            if (fileType != 'text' && text.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(text, style: TextStyle(color: isMe ? Colors.white : (isDark ? Colors.white : Colors.black87))),
            ],
            const SizedBox(height: 6),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(time, style: TextStyle(fontSize: 10, color: isMe ? Colors.white70 : Colors.grey)),
                if (isMe && !widget.isGroup) const SizedBox(width: 6),
                if (isMe && !widget.isGroup) Icon(Icons.done_all, size: 14, color: isRead ? Colors.lightBlueAccent : Colors.white60),
              ],
            )
          ],
        ),
      ),
    );
  }

  Widget _buildMessageInputArea(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: Theme.of(context).cardColor, boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)]),
      child: Row(
        children: [
          IconButton(icon: const Icon(Icons.attach_file, color: Colors.grey), onPressed: _showAttachmentOptions),
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(color: isDark ? const Color(0xFF1E1E2C) : Colors.grey.shade200, borderRadius: BorderRadius.circular(24)),
              child: TextField(controller: _msgController, decoration: const InputDecoration(hintText: 'Type a message...', border: InputBorder.none), maxLines: null, onSubmitted: (_) => _sendMessage()),
            ),
          ),
          const SizedBox(width: 8),
          InkWell(
            onTap: () => _sendMessage(),
            child: Container(padding: const EdgeInsets.all(12), decoration: const BoxDecoration(color: Color(0xFF4A72FF), shape: BoxShape.circle), child: const Icon(Icons.send, color: Colors.white, size: 20)),
          ),
        ],
      ),
    );
  }
}