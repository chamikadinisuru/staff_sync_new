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
        return AlertDialog(
          backgroundColor: Theme.of(context).cardColor,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text('New Announcement', style: TextStyle(color: primaryTextColor, fontWeight: FontWeight.bold)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _titleController,
                style: TextStyle(color: primaryTextColor),
                decoration: InputDecoration(
                  labelText: 'Title',
                  labelStyle: const TextStyle(color: Colors.grey),
                  enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: isDarkMode ? Colors.white24 : Colors.black26)),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _messageController,
                style: TextStyle(color: primaryTextColor),
                maxLines: 3,
                decoration: InputDecoration(
                  labelText: 'Message',
                  labelStyle: const TextStyle(color: Colors.grey),
                  enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: isDarkMode ? Colors.white24 : Colors.black26)),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                _titleController.clear();
                _messageController.clear();
                Navigator.pop(context);
              },
              child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.mainAccent),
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
              child: const Text('Post', style: TextStyle(color: Colors.white)),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    bool isDarkMode = Theme.of(context).brightness == Brightness.dark;
    Color primaryTextColor = isDarkMode ? AppColors.textPrimaryDark : AppColors.textPrimaryLight;
    Color secondaryTextColor = isDarkMode ? AppColors.textSecondaryDark : AppColors.textSecondaryLight;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: StreamBuilder<QuerySnapshot>(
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
                // 🔥 මෙන්න මේ කෑල්ල තමයි Error එක දුන්නේ. ඒක මම 100% Safe විදිහට හැදුවා! 'border:' වෙනුවට 'side:' දැම්මා.
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(color: isDarkMode ? Colors.white10 : Colors.black.withOpacity(0.05)),
                ),
                elevation: isDarkMode ? 4 : 2,
                child: ExpansionTile(
                  iconColor: AppColors.mainAccent,
                  collapsedIconColor: secondaryTextColor,
                  title: Text(data['title'] ?? '', style: TextStyle(fontWeight: FontWeight.bold, color: primaryTextColor)),
                  subtitle: Text(dateStr, style: TextStyle(fontSize: 12, color: AppColors.mainAccent)),
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(data['message'] ?? '', style: TextStyle(color: secondaryTextColor)),
                          const Divider(height: 32),
                          Row(
                            children: [
                              const Icon(Icons.remove_red_eye, size: 16, color: Colors.grey),
                              const SizedBox(width: 8),
                              Text("Viewed by $viewCount user(s)", style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.grey)),
                            ],
                          ),
                          const SizedBox(height: 8),
                          if (viewCount > 0)
                            ...viewers.entries.map((entry) {
                              var viewerData = entry.value as Map<String, dynamic>;
                              Timestamp? viewTime = viewerData['time'] as Timestamp?;
                              String timeStr = viewTime != null ? DateFormat('MMM dd, hh:mm a').format(viewTime.toDate()) : '';
                              return Padding(
                                padding: const EdgeInsets.symmetric(vertical: 4),
                                child: Row(
                                  children: [
                                    const Icon(Icons.check_circle, size: 14, color: Colors.green),
                                    const SizedBox(width: 8),
                                    Expanded(child: Text(viewerData['name'] ?? 'Unknown', style: TextStyle(color: primaryTextColor, fontSize: 13))),
                                    Text(timeStr, style: TextStyle(color: secondaryTextColor, fontSize: 12)),
                                  ],
                                ),
                              );
                            }).toList(),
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
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.mainAccent,
        onPressed: _showAddAnnouncementDialog,
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }
}