import 'dart:convert'; // 🔥 Base64 පින්තූර decode කරන්න මේක ඕනේ
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../../themes/app_theme.dart';

class AdminAnnouncementsScreen extends StatefulWidget {
  const AdminAnnouncementsScreen({Key? key}) : super(key: key);

  @override
  State<AdminAnnouncementsScreen> createState() => _AdminAnnouncementsScreenState();
}

class _AdminAnnouncementsScreenState extends State<AdminAnnouncementsScreen> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _messageController = TextEditingController();

  void _showAddAnnouncementDialog() {
    bool isDarkMode = Theme.of(context).brightness == Brightness.dark;
    Color primaryTextColor = isDarkMode ? AppColors.textPrimaryDark : AppColors.textPrimaryLight;

    showDialog(
      context: context,
      builder: (context) {
        return Dialog(
          backgroundColor: Theme.of(context).cardColor,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          child: Container(
            width: 500,
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Create Announcement', style: TextStyle(fontSize: 22, color: primaryTextColor, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                const Text('Share updates with your team.', style: TextStyle(color: Colors.grey)),
                const SizedBox(height: 24),

                TextField(
                  controller: _titleController,
                  style: TextStyle(color: primaryTextColor),
                  decoration: InputDecoration(
                    labelText: 'Title',
                    filled: true,
                    fillColor: isDarkMode ? Colors.white.withOpacity(0.05) : Colors.grey.shade100,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                  ),
                ),
                const SizedBox(height: 16),

                TextField(
                  controller: _messageController,
                  style: TextStyle(color: primaryTextColor),
                  maxLines: 4,
                  decoration: InputDecoration(
                    labelText: 'Message',
                    filled: true,
                    fillColor: isDarkMode ? Colors.white.withOpacity(0.05) : Colors.grey.shade100,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                  ),
                ),
                const SizedBox(height: 32),

                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () {
                        _titleController.clear();
                        _messageController.clear();
                        Navigator.pop(context);
                      },
                      child: const Text('Cancel', style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)),
                    ),
                    const SizedBox(width: 16),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.mainAccent,
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: () async {
                        if (_titleController.text.isNotEmpty && _messageController.text.isNotEmpty) {
                          await FirebaseFirestore.instance.collection('announcements').add({
                            'title': _titleController.text.trim(),
                            'message': _messageController.text.trim(),
                            'timestamp': FieldValue.serverTimestamp(),
                            'viewers': <String, dynamic>{},
                          });
                          _titleController.clear();
                          _messageController.clear();
                          if (!context.mounted) return;
                          Navigator.pop(context);
                        }
                      },
                      child: const Text('Post', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _deleteAnnouncement(String docId) async {
    bool isDarkMode = Theme.of(context).brightness == Brightness.dark;
    Color primaryTextColor = isDarkMode ? AppColors.textPrimaryDark : AppColors.textPrimaryLight;

    bool confirm = await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Theme.of(context).cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Delete Announcement', style: TextStyle(color: primaryTextColor, fontWeight: FontWeight.bold)),
        content: Text('Are you sure you want to delete this announcement? This action cannot be undone.', style: TextStyle(color: isDarkMode ? AppColors.textSecondaryDark : AppColors.textSecondaryLight)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    ) ?? false;

    if (confirm) {
      try {
        await FirebaseFirestore.instance.collection('announcements').doc(docId).delete();
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Announcement deleted successfully', style: TextStyle(color: Colors.white)), backgroundColor: Colors.redAccent),
        );
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e', style: const TextStyle(color: Colors.white)), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    bool isDarkMode = Theme.of(context).brightness == Brightness.dark;
    Color primaryTextColor = isDarkMode ? AppColors.textPrimaryDark : AppColors.textPrimaryLight;
    Color secondaryTextColor = isDarkMode ? AppColors.textSecondaryDark : AppColors.textSecondaryLight;

    double screenWidth = MediaQuery.of(context).size.width;
    bool isWebScreen = screenWidth >= 1100;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: !isWebScreen ? AppBar(
        title: Text('Announcements', style: TextStyle(fontWeight: FontWeight.bold, color: primaryTextColor)),
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 0,
        iconTheme: IconThemeData(color: primaryTextColor),
      ) : null,

      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: Stack(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (isWebScreen) const SizedBox(height: 20),
                  if (isWebScreen)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                      child: Text('Announcements', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: primaryTextColor)),
                    ),

                  Expanded(
                    child: StreamBuilder<QuerySnapshot>(
                      stream: FirebaseFirestore.instance.collection('announcements').orderBy('timestamp', descending: true).snapshots(),
                      builder: (context, snapshot) {
                        if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
                        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                          return Center(child: Text("No announcements yet.", style: TextStyle(color: secondaryTextColor)));
                        }

                        return ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: snapshot.data!.docs.length,
                          itemBuilder: (context, index) {
                            var doc = snapshot.data!.docs[index];
                            var data = doc.data() as Map<String, dynamic>;
                            String docId = doc.id;

                            Timestamp? t = data['timestamp'] as Timestamp?;
                            String dateStr = t != null ? DateFormat('MMM dd, yyyy - hh:mm a').format(t.toDate()) : 'Now';

                            Map<String, dynamic> viewers = {};
                            if (data['viewers'] != null) {
                              viewers = Map<String, dynamic>.from(data['viewers'] as Map);
                            }
                            int viewCount = viewers.length;

                            return Card(
                              margin: const EdgeInsets.only(bottom: 16),
                              color: Theme.of(context).cardColor,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                                side: BorderSide(color: isDarkMode ? Colors.white10 : Colors.black.withOpacity(0.05)),
                              ),
                              elevation: isDarkMode ? 4 : 2,
                              child: ExpansionTile(
                                iconColor: AppColors.mainAccent,
                                collapsedIconColor: secondaryTextColor,
                                title: Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(child: Text(data['title'] ?? '', style: TextStyle(fontWeight: FontWeight.bold, color: primaryTextColor))),
                                    IconButton(
                                      icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 20),
                                      onPressed: () => _deleteAnnouncement(docId),
                                    ),
                                  ],
                                ),
                                subtitle: Text(dateStr, style: TextStyle(fontSize: 12, color: AppColors.mainAccent)),
                                children: [
                                  Padding(
                                    padding: const EdgeInsets.all(16.0),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(data['message'] ?? '', style: TextStyle(color: secondaryTextColor, fontSize: 14)),
                                        const SizedBox(height: 16),
                                        Divider(color: isDarkMode ? Colors.white10 : Colors.black.withOpacity(0.05)),
                                        const SizedBox(height: 8),
                                        Row(
                                          children: [
                                            Icon(Icons.visibility, size: 18, color: isDarkMode ? Colors.grey.shade400 : Colors.grey.shade600),
                                            const SizedBox(width: 8),
                                            Text("Viewed by $viewCount user(s)", style: TextStyle(fontWeight: FontWeight.bold, color: isDarkMode ? Colors.grey.shade300 : Colors.grey.shade700)),
                                          ],
                                        ),
                                        const SizedBox(height: 12),

                                        // 🔥 කවුරුත් බලලා නැත්නම් "No views yet" පෙන්වීම
                                        if (viewCount == 0)
                                          Text("No views yet.", style: TextStyle(color: Colors.grey.shade500, fontStyle: FontStyle.italic, fontSize: 13))
                                        else
                                          Container(
                                            decoration: BoxDecoration(
                                              color: isDarkMode ? Colors.black12 : Colors.grey.shade50,
                                              borderRadius: BorderRadius.circular(12),
                                              border: Border.all(color: isDarkMode ? Colors.white10 : Colors.black.withOpacity(0.05)),
                                            ),
                                            padding: const EdgeInsets.all(12),
                                            child: Column(
                                              children: viewers.entries.map((entry) {
                                                String viewerUid = entry.key; // 🔥 User ගේ ID එක
                                                var viewerData = entry.value as Map<String, dynamic>;
                                                Timestamp? viewTime = viewerData['time'] as Timestamp?;
                                                String timeStr = viewTime != null ? DateFormat('MMM dd, hh:mm a').format(viewTime.toDate()) : '';

                                                // 🔥 Profile Image එක ගන්න FutureBuilder එක
                                                return FutureBuilder<DocumentSnapshot>(
                                                    future: FirebaseFirestore.instance.collection('users').doc(viewerUid).get(),
                                                    builder: (context, userSnapshot) {
                                                      ImageProvider? bgImage;

                                                      // Data ආවට පස්සේ පින්තූරේ හදාගන්නවා
                                                      if (userSnapshot.hasData && userSnapshot.data!.exists) {
                                                        var uData = userSnapshot.data!.data() as Map<String, dynamic>;
                                                        String? base64String = uData.containsKey('profileImageBase64') ? uData['profileImageBase64'] : null;
                                                        if (base64String != null && base64String.isNotEmpty) {
                                                          try {
                                                            bgImage = MemoryImage(base64Decode(base64String));
                                                          } catch (e) {
                                                            debugPrint("Image decode error: $e");
                                                          }
                                                        }
                                                      }

                                                      return Padding(
                                                        padding: const EdgeInsets.only(bottom: 8.0),
                                                        child: Row(
                                                          children: [
                                                            CircleAvatar(
                                                              radius: 12,
                                                              backgroundColor: AppColors.mainAccent.withOpacity(0.2),
                                                              backgroundImage: bgImage, // 🔥 පින්තූරේ මෙතන සෙට් වෙනවා
                                                              child: bgImage == null ? const Icon(Icons.person, size: 14, color: AppColors.mainAccent) : null,
                                                            ),
                                                            const SizedBox(width: 10),
                                                            Expanded(child: Text(viewerData['name'] ?? 'Unknown', style: TextStyle(color: primaryTextColor, fontWeight: FontWeight.w500, fontSize: 13))),
                                                            Text(timeStr, style: TextStyle(color: secondaryTextColor, fontSize: 12)),
                                                          ],
                                                        ),
                                                      );
                                                    }
                                                );
                                              }).toList(),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),

              Positioned(
                bottom: 24,
                right: 24,
                child: FloatingActionButton(
                  backgroundColor: AppColors.mainAccent,
                  onPressed: _showAddAnnouncementDialog,
                  child: const Icon(Icons.add, color: Colors.white),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}