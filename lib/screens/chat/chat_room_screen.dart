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

  Set<String> selectedMessages = {};

  void _deleteSelectedMessages() async {
    bool? confirm = await showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text("Delete Messages", style: TextStyle(color: Colors.red)),
          content: Text("Are you sure you want to delete ${selectedMessages.length} message(s)?"),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("Cancel")),
            ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                onPressed: () => Navigator.pop(context, true),
                child: const Text("Delete", style: TextStyle(color: Colors.white))
            ),
          ],
        )
    );

    if (confirm == true) {
      WriteBatch batch = FirebaseFirestore.instance.batch();
      for (String id in selectedMessages) {
        batch.delete(
            FirebaseFirestore.instance
                .collection(widget.isGroup ? 'groups' : 'chats')
                .doc(widget.chatId)
                .collection('messages')
                .doc(id)
        );
      }
      await batch.commit();
      setState(() {
        selectedMessages.clear();
      });
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Messages deleted successfully.')));
    }
  }

  void _toggleSelection(String messageId, bool isSelected) {
    setState(() {
      if (isSelected) {
        selectedMessages.remove(messageId);
      } else {
        selectedMessages.add(messageId);
      }
    });
  }

  void _showGroupInfoDialog() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).cardColor,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return StreamBuilder<DocumentSnapshot>(
                stream: FirebaseFirestore.instance.collection('groups').doc(widget.chatId).snapshots(),
                builder: (context, snapshot) {
                  if (!snapshot.hasData || !snapshot.data!.exists) {
                    return const SizedBox(height: 200, child: Center(child: Text("Group not found or deleted.")));
                  }

                  var groupData = snapshot.data!.data() as Map<String, dynamic>;
                  String adminId = groupData['adminId'] ?? '';
                  List<dynamic> members = groupData['members'] ?? [];
                  bool isAdmin = currentUserId == adminId;

                  return DraggableScrollableSheet(
                    initialChildSize: 0.8,
                    minChildSize: 0.5,
                    maxChildSize: 0.9,
                    expand: false,
                    builder: (context, scrollController) {
                      return Padding(
                        padding: const EdgeInsets.all(20.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            CircleAvatar(
                              radius: 40,
                              backgroundColor: Colors.orangeAccent.withOpacity(0.2),
                              child: const Icon(Icons.group, size: 40, color: Colors.orangeAccent),
                            ),
                            const SizedBox(height: 12),
                            Text(widget.chatName, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                            Text("${members.length} Participants", style: const TextStyle(color: Colors.grey)),
                            const SizedBox(height: 24),

                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                              children: [
                                if (isAdmin)
                                  _buildActionBtn(Icons.person_add, "Add Member", Colors.blue, () => _showAddMemberDialog(members)),
                                if (isAdmin)
                                  _buildActionBtn(Icons.delete_forever, "Delete Group", Colors.red, () => _deleteGroupConfirmed()),
                                if (!isAdmin)
                                  _buildActionBtn(Icons.exit_to_app, "Leave Group", Colors.red, () => _leaveGroup(members)),
                              ],
                            ),
                            const Divider(height: 40),

                            const Align(
                              alignment: Alignment.centerLeft,
                              child: Text("Group Members", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                            ),
                            const SizedBox(height: 10),

                            Expanded(
                              child: StreamBuilder<QuerySnapshot>(
                                stream: FirebaseFirestore.instance.collection('users').where(FieldPath.documentId, whereIn: members.isNotEmpty ? members : ['dummy']).snapshots(),
                                builder: (context, userSnap) {
                                  if (!userSnap.hasData) return const Center(child: CircularProgressIndicator());

                                  var userDocs = userSnap.data!.docs;

                                  return ListView.builder(
                                    controller: scrollController,
                                    itemCount: userDocs.length,
                                    itemBuilder: (context, index) {
                                      var uData = userDocs[index].data() as Map<String, dynamic>;
                                      String uId = userDocs[index].id;
                                      String uName = uData['name'] ?? 'Unknown';
                                      String uRole = uData['role'] ?? 'Employee';

                                      // Profile Image Decode
                                      ImageProvider? profileImage;
                                      String? base64String = uData['profileImageBase64'];
                                      if (base64String != null && base64String.isNotEmpty) {
                                        try {
                                          profileImage = MemoryImage(base64Decode(base64String));
                                        } catch (e) {}
                                      }

                                      bool isThisUserAdmin = uId == adminId;
                                      bool isMe = uId == currentUserId;

                                      return ListTile(
                                        leading: CircleAvatar(
                                          backgroundColor: const Color(0xFF4A72FF).withOpacity(0.2),
                                          backgroundImage: profileImage,
                                          child: profileImage == null ? const Icon(Icons.person, color: Color(0xFF4A72FF)) : null,
                                        ),
                                        title: Row(
                                          children: [
                                            Text(isMe ? "You" : uName, style: const TextStyle(fontWeight: FontWeight.bold)),
                                            if (isThisUserAdmin) ...[
                                              const SizedBox(width: 8),
                                              Container(
                                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                                decoration: BoxDecoration(color: Colors.orange.withOpacity(0.2), borderRadius: BorderRadius.circular(4)),
                                                child: const Text("Admin", style: TextStyle(fontSize: 10, color: Colors.orange, fontWeight: FontWeight.bold)),
                                              )
                                            ]
                                          ],
                                        ),
                                        subtitle: Text(uRole, style: const TextStyle(fontSize: 12, color: Colors.grey)),
                                        trailing: (isAdmin && !isThisUserAdmin) ? IconButton(
                                          icon: const Icon(Icons.remove_circle_outline, color: Colors.redAccent),
                                          onPressed: () => _removeMember(uId, members),
                                        ) : null,
                                      );
                                    },
                                  );
                                },
                              ),
                            )
                          ],
                        ),
                      );
                    },
                  );
                }
            );
          },
        );
      },
    );
  }

  Widget _buildActionBtn(IconData icon, String label, Color color, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Column(
          children: [
            CircleAvatar(radius: 24, backgroundColor: color.withOpacity(0.1), child: Icon(icon, color: color)),
            const SizedBox(height: 8),
            Text(label, style: TextStyle(fontSize: 12, color: color, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }

  void _showAddMemberDialog(List<dynamic> currentMembers) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).cardColor,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text("Add Members", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              Expanded(
                child: StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance.collection('users').snapshots(),
                  builder: (context, snapshot) {
                    if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

                    var availableUsers = snapshot.data!.docs.where((doc) => !currentMembers.contains(doc.id)).toList();

                    if (availableUsers.isEmpty) return const Center(child: Text("All users are already in this group."));

                    return ListView.builder(
                      itemCount: availableUsers.length,
                      itemBuilder: (context, index) {
                        var uData = availableUsers[index].data() as Map<String, dynamic>;
                        String uId = availableUsers[index].id;
                        String uName = uData['name'] ?? 'Unknown';

                        ImageProvider? profileImage;
                        String? base64String = uData['profileImageBase64'];
                        if (base64String != null && base64String.isNotEmpty) {
                          try {
                            profileImage = MemoryImage(base64Decode(base64String));
                          } catch (e) {}
                        }

                        return ListTile(
                          leading: CircleAvatar(
                            backgroundColor: const Color(0xFF4A72FF).withOpacity(0.2),
                            backgroundImage: profileImage,
                            child: profileImage == null ? const Icon(Icons.person, color: Color(0xFF4A72FF)) : null,
                          ),
                          title: Text(uName, style: const TextStyle(fontWeight: FontWeight.bold)),
                          trailing: const Icon(Icons.add_circle, color: Colors.blue),
                          onTap: () async {
                            Navigator.pop(context);
                            currentMembers.add(uId);
                            await FirebaseFirestore.instance.collection('groups').doc(widget.chatId).update({
                              'members': currentMembers
                            });
                            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$uName added to the group!')));
                          },
                        );
                      },
                    );
                  },
                ),
              )
            ],
          ),
        );
      },
    );
  }

  void _removeMember(String memberId, List<dynamic> currentMembers) async {
    bool? confirm = await showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text("Remove Member"),
          content: const Text("Are you sure you want to remove this user from the group?"),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("Cancel")),
            TextButton(onPressed: () => Navigator.pop(context, true), child: const Text("Remove", style: TextStyle(color: Colors.red))),
          ],
        )
    );

    if (confirm == true) {
      currentMembers.remove(memberId);
      await FirebaseFirestore.instance.collection('groups').doc(widget.chatId).update({
        'members': currentMembers
      });
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Member removed.')));
    }
  }

  void _leaveGroup(List<dynamic> currentMembers) async {
    bool? confirm = await showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text("Leave Group"),
          content: const Text("Are you sure you want to leave this group?"),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("Cancel")),
            TextButton(onPressed: () => Navigator.pop(context, true), child: const Text("Leave", style: TextStyle(color: Colors.red))),
          ],
        )
    );

    if (confirm == true) {
      currentMembers.remove(currentUserId);
      await FirebaseFirestore.instance.collection('groups').doc(widget.chatId).update({
        'members': currentMembers
      });
      Navigator.pop(context);
      Navigator.pop(context);
    }
  }

  void _deleteGroupConfirmed() async {
    bool? confirm = await showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text("Delete Group", style: TextStyle(color: Colors.red)),
          content: const Text("Are you sure you want to completely delete this group? This action cannot be undone."),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("Cancel")),
            ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                onPressed: () => Navigator.pop(context, true),
                child: const Text("Delete", style: TextStyle(color: Colors.white))
            ),
          ],
        )
    );

    if (confirm == true) {
      var messages = await FirebaseFirestore.instance.collection('groups').doc(widget.chatId).collection('messages').get();
      for (var msg in messages.docs) {
        await msg.reference.delete();
      }
      await FirebaseFirestore.instance.collection('groups').doc(widget.chatId).delete();

      if (!mounted) return;
      Navigator.pop(context);
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Group deleted successfully.')));
    }
  }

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

    Map<String, dynamic> updateData = {
      'lastMessage': lastMsg,
      'lastMessageTime': FieldValue.serverTimestamp(),
    };

    if (!widget.isGroup && widget.receiverId != null) {
      updateData['unread_${widget.receiverId}'] = FieldValue.increment(1);
    } else if (widget.isGroup) {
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
      String resourceType = fileType == 'document' ? 'raw' : 'image';
      String uploadUrl = 'https://api.cloudinary.com/v1_1/$cloudName/$resourceType/upload';

      var request = http.MultipartRequest('POST', Uri.parse(uploadUrl));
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

  Widget _buildProfileImage() {
    if (widget.isGroup) {
      return CircleAvatar(
        radius: 18,
        backgroundColor: Colors.orangeAccent.withOpacity(0.2),
        child: const Icon(Icons.group, color: Colors.orangeAccent, size: 20),
      );
    } else {
      if (widget.receiverId == null) {
        return CircleAvatar(
          radius: 18,
          backgroundColor: const Color(0xFF4A72FF).withOpacity(0.2),
          child: const Icon(Icons.person, color: Color(0xFF4A72FF), size: 20),
        );
      }
      return FutureBuilder<DocumentSnapshot>(
        future: FirebaseFirestore.instance.collection('users').doc(widget.receiverId).get(),
        builder: (context, snapshot) {
          ImageProvider? profileImg;
          if (snapshot.hasData && snapshot.data!.exists) {
            var data = snapshot.data!.data() as Map<String, dynamic>;
            String? base64 = data['profileImageBase64'];
            if (base64 != null && base64.isNotEmpty) {
              try {
                profileImg = MemoryImage(base64Decode(base64));
              } catch (e) {}
            }
          }
          return CircleAvatar(
            radius: 18,
            backgroundColor: const Color(0xFF4A72FF).withOpacity(0.2),
            backgroundImage: profileImg,
            child: profileImg == null ? const Icon(Icons.person, color: Color(0xFF4A72FF), size: 20) : null,
          );
        },
      );
    }
  }

  Widget _buildCustomTopBar(Color primaryText, bool isDark) {
    if (selectedMessages.isNotEmpty) {
      return Container(
        height: 60,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        color: Theme.of(context).scaffoldBackgroundColor,
        child: Row(
          children: [
            IconButton(
              icon: const Icon(Icons.close),
              onPressed: () => setState(() => selectedMessages.clear()),
            ),
            const SizedBox(width: 16),
            Text("${selectedMessages.length} Selected", style: TextStyle(color: primaryText, fontSize: 18, fontWeight: FontWeight.bold)),
            const Spacer(),
            IconButton(
              icon: const Icon(Icons.delete, color: Colors.redAccent),
              onPressed: _deleteSelectedMessages,
            ),
          ],
        ),
      );
    }

    return Container(
      height: 60,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      color: Theme.of(context).scaffoldBackgroundColor,
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => Navigator.pop(context),
          ),
          const Spacer(),
          InkWell(
            onTap: widget.isGroup ? _showGroupInfoDialog : null,
            borderRadius: BorderRadius.circular(20),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildProfileImage(),
                  const SizedBox(width: 10),
                  Text(
                    widget.chatName,
                    style: TextStyle(color: primaryText, fontSize: 16, fontWeight: FontWeight.bold),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ),
          const Spacer(),
          if (widget.isGroup)
            IconButton(
              icon: const Icon(Icons.more_vert),
              onPressed: _showGroupInfoDialog,
            )
          else
            const SizedBox(width: 48),
        ],
      ),
    );
  }

  Widget _buildDateHeader(DateTime date, bool isDark) {
    DateTime now = DateTime.now();
    DateTime today = DateTime(now.year, now.month, now.day);
    DateTime yesterday = today.subtract(const Duration(days: 1));
    DateTime msgDate = DateTime(date.year, date.month, date.day);

    String label;
    if (msgDate == today) {
      label = "Today";
    } else if (msgDate == yesterday) {
      label = "Yesterday";
    } else {
      label = DateFormat('MMMM d, yyyy').format(date);
    }

    return Center(
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 16),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF2A2A3D) : Colors.grey.shade300,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: isDark ? Colors.white70 : Colors.black87,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    bool isDark = Theme.of(context).brightness == Brightness.dark;
    Color primaryText = isDark ? Colors.white : Colors.black;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 800),
            child: Container(
              decoration: BoxDecoration(
                color: Theme.of(context).scaffoldBackgroundColor,
                border: Border(
                  left: BorderSide(color: isDark ? Colors.white10 : Colors.black12, width: kIsWeb ? 1 : 0),
                  right: BorderSide(color: isDark ? Colors.white10 : Colors.black12, width: kIsWeb ? 1 : 0),
                ),
              ),
              child: Column(
                children: [
                  _buildCustomTopBar(primaryText, isDark),
                  Container(height: 1, color: isDark ? Colors.white10 : Colors.black12),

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
                          padding: const EdgeInsets.symmetric(horizontal: 0, vertical: 20),
                          itemCount: snapshot.data!.docs.length,
                          itemBuilder: (context, index) {
                            var data = snapshot.data!.docs[index].data() as Map<String, dynamic>;
                            String messageId = snapshot.data!.docs[index].id;
                            bool isMe = data['senderId'] == currentUserId;
                            bool isSelected = selectedMessages.contains(messageId);

                            Timestamp? time = data['timestamp'] as Timestamp?;
                            DateTime msgDateTime = time != null ? time.toDate() : DateTime.now();
                            String timeStr = DateFormat('hh:mm a').format(msgDateTime);

                            bool isNewDay = false;
                            if (index == snapshot.data!.docs.length - 1) {
                              isNewDay = true;
                            } else {
                              var prevTimestamp = snapshot.data!.docs[index + 1]['timestamp'] as Timestamp?;
                              DateTime prevDateTime = prevTimestamp != null ? prevTimestamp.toDate() : DateTime.now();

                              if (msgDateTime.year != prevDateTime.year || msgDateTime.month != prevDateTime.month || msgDateTime.day != prevDateTime.day) {
                                isNewDay = true;
                              }
                            }

                            return Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (isNewDay) _buildDateHeader(msgDateTime, isDark),
                                _buildMessageBubble(
                                  data: data,
                                  isMe: isMe,
                                  time: timeStr,
                                  isDark: isDark,
                                  messageId: messageId,
                                  isSelected: isSelected,
                                ),
                              ],
                            );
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
      ),
    );
  }

  Widget _buildMessageBubble({
    required Map<String, dynamic> data,
    required bool isMe,
    required String time,
    required bool isDark,
    required String messageId,
    required bool isSelected,
  }) {
    String text = data['text'] ?? '';
    String fileType = data['fileType'] ?? 'text';
    String fileUrl = data['fileUrl'] ?? '';
    String fileName = data['fileName'] ?? 'Document';
    bool isRead = data['isRead'] ?? false;
    String senderId = data['senderId'] ?? ''; // 🔥 senderId එක අරගත්තා

    double maxWidth = kIsWeb ? 400 : MediaQuery.of(context).size.width * 0.75;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onLongPress: () => _toggleSelection(messageId, isSelected),
      onTap: () {
        if (selectedMessages.isNotEmpty) {
          _toggleSelection(messageId, isSelected);
        }
      },
      child: Container(
        color: isSelected ? const Color(0xFF4A72FF).withOpacity(0.2) : Colors.transparent,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        child: Align(
          alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(
            margin: const EdgeInsets.only(bottom: 8),
            constraints: BoxConstraints(maxWidth: maxWidth),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
                color: isMe ? const Color(0xFF4A72FF) : (isDark ? const Color(0xFF1E1E2C) : Colors.white),
                borderRadius: BorderRadius.circular(16).copyWith(
                  bottomRight: isMe ? const Radius.circular(0) : const Radius.circular(16),
                  bottomLeft: isMe ? const Radius.circular(16) : const Radius.circular(0),
                ),
                boxShadow: [
                  BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 5)
                ]
            ),
            child: Column(
              // 🔥 මෙතන alignment එක වෙනස් කළා නම ලස්සනට පේන්න
              crossAxisAlignment: isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
              children: [

                // 🔥 SENDER NAME (Group Chat වලදී විතරක්)
                if (widget.isGroup && !isMe)
                  FutureBuilder<DocumentSnapshot>(
                    future: FirebaseFirestore.instance.collection('users').doc(senderId).get(),
                    builder: (context, snapshot) {
                      if (!snapshot.hasData || !snapshot.data!.exists) return const SizedBox.shrink();
                      var uData = snapshot.data!.data() as Map<String, dynamic>;
                      String senderName = uData['name'] ?? 'Unknown';
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 6.0),
                        child: Text(
                          senderName,
                          style: const TextStyle(
                            color: Color(0xFF4A72FF),
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      );
                    },
                  ),

                if (fileType == 'text') Text(text, style: TextStyle(color: isMe ? Colors.white : (isDark ? Colors.white : Colors.black87), fontSize: 15)),
                if (fileType == 'image')
                  GestureDetector(
                    onTap: () {
                      if (selectedMessages.isNotEmpty) {
                        _toggleSelection(messageId, isSelected);
                        return;
                      }
                      _launchURL(fileUrl);
                    },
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
                    onTap: () {
                      if (selectedMessages.isNotEmpty) {
                        _toggleSelection(messageId, isSelected);
                        return;
                      }
                      _launchURL(fileUrl);
                    },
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