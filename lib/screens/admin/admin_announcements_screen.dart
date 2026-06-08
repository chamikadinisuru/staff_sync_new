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

    // 🔥 Web ද Mobile ද කියලා අඳුරගන්නවා
    double screenWidth = MediaQuery.of(context).size.width;
    bool isWebScreen = screenWidth >= 1100;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      // 🚨 Web එකේදී AppBar එක ඕනේ නෑ
      appBar: !isWebScreen ? AppBar(
        title: Text('Announcements', style: TextStyle(fontWeight: FontWeight.bold, color: primaryTextColor)),
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 0,
        iconTheme: IconThemeData(color: primaryTextColor),
      ) : null,

      // 🔥 Content එක සහ FAB එක ලස්සනට Web එකේදී සීමා කරන්න Stack එකක් ගන්නවා
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800), // උපරිම පළල 800යි
          child: Stack(
            children: [
              StreamBuilder<QuerySnapshot>(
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

              // 🔥 Floating Action Button එක ලිස්ට් එකේ සීමාව (maxWidth) ඇතුලට ගන්නවා Web එකේදී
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