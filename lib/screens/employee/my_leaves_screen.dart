import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class MyLeavesScreen extends StatelessWidget {
  const MyLeavesScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    User? user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        title: const Text('My Leaves', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        backgroundColor: const Color(0xFF0D253F),
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 0,
      ),
      // User කෙනෙක් නැත්නම් Error එකක් පෙන්නනවා
      body: user == null
          ? const Center(child: Text("User not logged in"))
      // 🔥 StreamBuilder එකෙන් දත්ත Live අදිනවා
          : StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('leaves')
            .where('uid', isEqualTo: user.uid) // ලොග් වෙලා ඉන්න කෙනාගේ නිවාඩු විතරක් අදිනවා
            .orderBy('appliedOn', descending: true) // අලුත්ම ඒවා උඩින් පෙන්නනවා
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(
              child: Text("No leave requests found.", style: TextStyle(color: Colors.grey, fontSize: 16)),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: snapshot.data!.docs.length,
            itemBuilder: (context, index) {
              var leave = snapshot.data!.docs[index].data() as Map<String, dynamic>;

              String status = leave['status'] ?? 'Pending';
              Color statusColor;
              IconData statusIcon;

              // 🔥 Status එක අනුව පාටයි Icon එකයි මාරු කරනවා
              if (status == 'Approved') {
                statusColor = Colors.green;
                statusIcon = Icons.check_circle;
              } else if (status == 'Rejected') {
                statusColor = Colors.red;
                statusIcon = Icons.cancel;
              } else {
                statusColor = Colors.orange;
                statusIcon = Icons.pending;
              }

              return Card(
                margin: const EdgeInsets.only(bottom: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                elevation: 2,
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                              leave['leaveType'] ?? 'Leave',
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Color(0xFF0D253F))
                          ),
                          // Status Badge එක
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                                color: statusColor.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: statusColor.withOpacity(0.5))
                            ),
                            child: Row(
                              children: [
                                Icon(statusIcon, size: 14, color: statusColor),
                                const SizedBox(width: 4),
                                Text(status, style: TextStyle(color: statusColor, fontWeight: FontWeight.bold, fontSize: 12)),
                              ],
                            ),
                          )
                        ],
                      ),
                      const Divider(height: 24),
                      Row(
                        children: [
                          const Icon(Icons.calendar_today, size: 16, color: Colors.grey),
                          const SizedBox(width: 8),
                          Text("${leave['startDate']}  To  ${leave['endDate']}", style: const TextStyle(color: Colors.black87, fontWeight: FontWeight.w500)),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Icon(Icons.av_timer, size: 16, color: Colors.grey),
                          const SizedBox(width: 8),
                          Text("${leave['totalDays']} Day(s)", style: const TextStyle(color: Colors.black87, fontWeight: FontWeight.w500)),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                          "Reason: ${leave['reason'] ?? 'No reason provided'}",
                          style: const TextStyle(color: Colors.grey, fontSize: 13, fontStyle: FontStyle.italic)
                      ),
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