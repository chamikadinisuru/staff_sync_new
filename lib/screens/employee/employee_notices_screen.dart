import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

class EmployeeNoticesScreen extends StatelessWidget {
  const EmployeeNoticesScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // 🔥 Theme එක (Dark ද Light ද කියලා අඳුරගන්නවා)
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDarkMode ? Colors.white : Colors.black;
    final bgColor = isDarkMode ? const Color(0xFF0D1117) : Colors.grey.shade100; // ඔයාගේ Background එකට ගැළපෙන්න

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        title: Text(
          'Announcements',
          style: TextStyle(color: textColor, fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: IconThemeData(color: textColor),
        centerTitle: false,
      ),
      // 🔥 StreamBuilder එකෙන් Database එකේ තියෙන දේවල් Real-time ගන්නවා
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('announcements') // 🔴 Admin ඩේටා සේව් කරන Collection එකේ නම (මේක announcements ද notices ද කියලා ෂුවර් කරගන්න)
            .orderBy('timestamp', descending: true) // අලුත්ම ඒවා උඩින් පේන්න හදලා තියෙන්නේ
            .snapshots(),
        builder: (context, snapshot) {
          // 1. Data ලෝඩ් වෙනකන් පෙන්නන එක
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: Color(0xFF3F63F6)));
          }

          // 2. Error එකක් ආවොත් පෙන්නන එක
          if (snapshot.hasError) {
            return Center(child: Text('Error loading notices!', style: TextStyle(color: textColor)));
          }

          // 3. Notices මුකුත් නැත්නම් පෙන්නන එක
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.campaign_outlined, size: 80, color: Colors.grey.shade400),
                  const SizedBox(height: 16),
                  Text(
                    'No new announcements.',
                    style: TextStyle(color: isDarkMode ? Colors.grey.shade400 : Colors.grey.shade600, fontSize: 16),
                  ),
                ],
              ),
            );
          }

          // 4. Data තියෙනවා නම් List එක පෙන්නනවා
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: snapshot.data!.docs.length,
            itemBuilder: (context, index) {
              var doc = snapshot.data!.docs[index];
              var data = doc.data() as Map<String, dynamic>;

              // 🔴 Database එකේ ෆීල්ඩ් වල නම් මෙතනට දෙන්න
              String title = data['title'] ?? 'No Title';
              String message = data['message'] ?? data['content'] ?? data['description'] ?? 'No details provided.';

              // Timestamp එක ලස්සනට Date එකක් විදිහට හදනවා
              String dateString = 'Recently';
              if (data['timestamp'] != null) {
                if (data['timestamp'] is Timestamp) {
                  DateTime date = (data['timestamp'] as Timestamp).toDate();
                  dateString = DateFormat('MMM dd, yyyy - hh:mm a').format(date);
                } else {
                  dateString = data['timestamp'].toString();
                }
              } else if (data['date'] != null) {
                dateString = data['date'];
              }

              // 🔥 Admin ස්ක්‍රීන් එකේ වගේම Drop-down වෙන ලස්සන Card එක
              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                color: isDarkMode ? const Color(0xFF1E2130) : Colors.white, // ඔයාගේ Admin කාඩ් එකේ නිල්-කළු පාට
                child: Theme(
                  data: Theme.of(context).copyWith(dividerColor: Colors.transparent), // ඇතුළේ ඉරි මැකෙන්න
                  child: ExpansionTile(
                    iconColor: const Color(0xFF3F63F6),
                    collapsedIconColor: isDarkMode ? Colors.grey.shade400 : Colors.grey.shade600,
                    title: Text(
                      title,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: isDarkMode ? Colors.white : Colors.black87,
                      ),
                    ),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 4.0),
                      child: Text(
                        dateString,
                        style: TextStyle(
                          fontSize: 12,
                          color: const Color(0xFF3F63F6), // Date එකට නිල් පාට දුන්නා Admin එකේ වගේ
                        ),
                      ),
                    ),
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(left: 16.0, right: 16.0, bottom: 16.0),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            message,
                            style: TextStyle(
                              height: 1.5,
                              color: isDarkMode ? Colors.grey.shade300 : Colors.black87,
                            ),
                          ),
                        ),
                      )
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}