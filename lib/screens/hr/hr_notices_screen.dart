import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';

class HrNoticesScreen extends StatefulWidget {
  const HrNoticesScreen({Key? key}) : super(key: key);

  @override
  State<HrNoticesScreen> createState() => _HrNoticesScreenState();
}

class _HrNoticesScreenState extends State<HrNoticesScreen> {

  void _showAddNoticeDialog() {
    TextEditingController titleController = TextEditingController();
    TextEditingController messageController = TextEditingController();

    showDialog(
        context: context,
        builder: (context) {
          bool isDark = Theme.of(context).brightness == Brightness.dark;
          Color bgColor = isDark ? const Color(0xFF1E1E2C) : Colors.white;
          Color fieldColor = isDark ? const Color(0xFF2A2A3D) : Colors.grey.shade100;
          Color textColor = isDark ? Colors.white : Colors.black;

          return Dialog(
            backgroundColor: bgColor,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: Container(
              width: 450,
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Post New Announcement', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: textColor)),
                  const SizedBox(height: 24),
                  Text('Notice Title', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: textColor.withOpacity(0.9))),
                  const SizedBox(height: 8),
                  TextField(
                    controller: titleController,
                    style: TextStyle(color: textColor),
                    decoration: InputDecoration(hintText: 'e.g. Tomorrow is a Public Holiday', hintStyle: TextStyle(color: textColor.withOpacity(0.4)), filled: true, fillColor: fieldColor, border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none)),
                  ),
                  const SizedBox(height: 16),
                  Text('Message / Details', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: textColor.withOpacity(0.9))),
                  const SizedBox(height: 8),
                  TextField(
                    controller: messageController,
                    maxLines: 4,
                    style: TextStyle(color: textColor),
                    decoration: InputDecoration(hintText: 'Type your message here...', hintStyle: TextStyle(color: textColor.withOpacity(0.4)), filled: true, fillColor: fieldColor, border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none)),
                  ),
                  const SizedBox(height: 32),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF4A72FF), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))),
                      onPressed: () async {
                        if (titleController.text.isNotEmpty && messageController.text.isNotEmpty) {
                          await FirebaseFirestore.instance.collection('announcements').add({
                            'title': titleController.text.trim(),
                            'message': messageController.text.trim(),
                            'timestamp': FieldValue.serverTimestamp(),
                            'authorId': FirebaseAuth.instance.currentUser?.uid,
                            'postedBy': 'HR Manager'
                          });
                          Navigator.pop(context);
                          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Announcement Posted Successfully!'), backgroundColor: Colors.green));
                        }
                      },
                      child: const Text('Post Announcement', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ),
          );
        }
    );
  }

  void _deleteNotice(String docId) {
    showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Delete Announcement'),
          content: const Text('Are you sure you want to delete this announcement?'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel', style: TextStyle(color: Colors.grey))),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
              onPressed: () {
                FirebaseFirestore.instance.collection('announcements').doc(docId).delete();
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Announcement Deleted!'), backgroundColor: Colors.redAccent));
              },
              child: const Text('Delete', style: TextStyle(color: Colors.white)),
            ),
          ],
        )
    );
  }

  @override
  Widget build(BuildContext context) {
    bool isDark = Theme.of(context).brightness == Brightness.dark;
    Color primaryText = isDark ? Colors.white : Colors.black;
    Color secondaryText = isDark ? Colors.grey.shade400 : Colors.grey.shade600;
    Color cardColor = isDark ? const Color(0xFF1E1E2C) : Colors.white;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddNoticeDialog,
        backgroundColor: const Color(0xFF4A72FF),
        elevation: 4,
        child: const Icon(Icons.add, color: Colors.white, size: 28),
      ),
      // 🔥 Admin UI එකේ වගේම මැදට Align වෙන්න Center සහ ConstrainedBox පාවිච්චි කළා
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 850), // උපරිම පළල Admin UI එකට සමාන කළා
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(left: 24.0, right: 24.0, top: 40.0, bottom: 20.0),
                child: Text('Announcements', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: primaryText)),
              ),
              Expanded(
                child: StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance.collection('announcements').orderBy('timestamp', descending: true).snapshots(),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
                      if (!snapshot.hasData || snapshot.data!.docs.isEmpty) return Center(child: Text('No announcements posted yet.', style: TextStyle(color: secondaryText)));

                      return ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 8.0),
                        itemCount: snapshot.data!.docs.length,
                        itemBuilder: (context, index) {
                          var doc = snapshot.data!.docs[index];
                          var data = doc.data() as Map<String, dynamic>;

                          String title = data['title'] ?? 'No Title';
                          String message = data['message'] ?? '';
                          Timestamp? timestamp = data['timestamp'] as Timestamp?;
                          String dateStr = timestamp != null ? DateFormat('MMM dd, yyyy - hh:mm a').format(timestamp.toDate()) : 'Just now';

                          return Card(
                            color: cardColor,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                              side: BorderSide(color: isDark ? Colors.white10 : Colors.black.withOpacity(0.05)),
                            ),
                            margin: const EdgeInsets.only(bottom: 16),
                            child: Theme(
                              data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                              child: ExpansionTile(
                                title: Row(
                                  children: [
                                    Expanded(
                                      child: Text(title, style: TextStyle(color: primaryText, fontWeight: FontWeight.bold, fontSize: 16)),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 20),
                                      onPressed: () => _deleteNotice(doc.id),
                                      padding: EdgeInsets.zero,
                                      constraints: const BoxConstraints(),
                                    ),
                                  ],
                                ),
                                subtitle: Padding(
                                  padding: const EdgeInsets.only(top: 4.0),
                                  child: Text(dateStr, style: const TextStyle(color: Colors.blueAccent, fontSize: 12)),
                                ),
                                iconColor: Colors.grey,
                                collapsedIconColor: Colors.grey,
                                children: [
                                  Padding(
                                    padding: const EdgeInsets.only(left: 16.0, right: 16.0, bottom: 20.0),
                                    child: Align(
                                      alignment: Alignment.centerLeft,
                                      child: Text(message, style: TextStyle(color: primaryText.withOpacity(0.8), height: 1.5, fontSize: 14)),
                                    ),
                                  )
                                ],
                              ),
                            ),
                          );
                        },
                      );
                    }
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}