import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:firebase_auth/firebase_auth.dart'; // 🔥 ලොග් වෙලා ඉන්න කෙනාව ගන්න මේක ඕනේ

class EmployeeNoticesScreen extends StatelessWidget {
  const EmployeeNoticesScreen({Key? key}) : super(key: key);

  // 🔥 Employee කෙනෙක් Announcement එකක් බැලුවම Database එකට සේව් කරන Function එක
  Future<void> _markAsViewed(String docId) async {
    User? currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) return; // ලොග් වෙලා නැත්නම් මුකුත් කරන්නේ නෑ

    String uid = currentUser.uid;

    try {
      // 1. මුලින්ම ලොග් වෙලා ඉන්න User ගේ නම 'users' collection එකෙන් ගන්නවා
      DocumentSnapshot userDoc = await FirebaseFirestore.instance.collection('users').doc(uid).get();
      String userName = 'Unknown Employee';

      if (userDoc.exists) {
        var userData = userDoc.data() as Map<String, dynamic>;
        userName = userData['name'] ?? 'Unknown Employee';
      }

      // 2. ඊටපස්සේ ඒ නමයි වෙලාවයි 'announcements' එකේ viewers ලිස්ට් එකට දානවා
      await FirebaseFirestore.instance.collection('announcements').doc(docId).set({
        'viewers': {
          uid: {
            'name': userName,
            'time': FieldValue.serverTimestamp(), // 🔥 බැලූ වෙලාව
          }
        }
      }, SetOptions(merge: true)); // merge: true දුන්නම පරණ අයගේ නම් මැකෙන්නේ නෑ

    } catch (e) {
      debugPrint("Error updating view status: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDarkMode ? Colors.white : Colors.black;
    final bgColor = isDarkMode ? const Color(0xFF0D1117) : Colors.grey.shade100;

    // දැනට ලොග් වෙලා ඉන්න කෙනාගේ ID එක
    final currentUserId = FirebaseAuth.instance.currentUser?.uid;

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
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('announcements')
            .orderBy('timestamp', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: Color(0xFF3F63F6)));
          }

          if (snapshot.hasError) {
            return Center(child: Text('Error loading notices!', style: TextStyle(color: textColor)));
          }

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

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: snapshot.data!.docs.length,
            itemBuilder: (context, index) {
              var doc = snapshot.data!.docs[index];
              var data = doc.data() as Map<String, dynamic>;
              String docId = doc.id;

              String title = data['title'] ?? 'No Title';
              String message = data['message'] ?? data['content'] ?? data['description'] ?? 'No details provided.';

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

              // 🔥 මේ කෙනා මේක කලින් බලලා තියෙනවද කියලා චෙක් කරනවා
              Map<String, dynamic> viewers = {};
              if (data['viewers'] != null) {
                viewers = Map<String, dynamic>.from(data['viewers'] as Map);
              }
              bool hasViewed = currentUserId != null && viewers.containsKey(currentUserId);

              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                color: isDarkMode ? const Color(0xFF1E2130) : Colors.white,
                child: Theme(
                  data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                  child: ExpansionTile(
                    iconColor: const Color(0xFF3F63F6),
                    collapsedIconColor: isDarkMode ? Colors.grey.shade400 : Colors.grey.shade600,

                    // 🔥 කෙනෙක් මේක දිගහරිනකොට (Click කරාම) Database එක අප්ඩේට් කරනවා
                    onExpansionChanged: (isExpanded) {
                      if (isExpanded && !hasViewed) {
                        _markAsViewed(docId); // කලින් බලලා නැත්නම් විතරක් සේව් කරනවා
                      }
                    },

                    title: Row(
                      children: [
                        Expanded(
                          child: Text(
                            title,
                            style: TextStyle(
                              fontWeight: hasViewed ? FontWeight.normal : FontWeight.bold, // 🔥 බලලා නැත්නම් අකුරු තද කරලා පෙන්වනවා
                              fontSize: 16,
                              color: isDarkMode ? Colors.white : Colors.black87,
                            ),
                          ),
                        ),
                        // 🔥 අලුත් එකක් නම් "New" කියලා පොඩි Badge එකක් පෙන්වනවා
                        if (!hasViewed)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.redAccent,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Text('New', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                          ),
                      ],
                    ),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 4.0),
                      child: Text(
                        dateString,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF3F63F6),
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