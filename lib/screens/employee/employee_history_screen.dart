import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../themes/app_theme.dart'; // 🔥 Theme එක ඉම්පෝර්ට් කළා

class EmployeeHistoryScreen extends StatelessWidget {
  const EmployeeHistoryScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    User? user = FirebaseAuth.instance.currentUser;
    bool isDarkMode = Theme.of(context).brightness == Brightness.dark;
    Color primaryTextColor = isDarkMode ? AppColors.textPrimaryDark : AppColors.textPrimaryLight;

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor, // 🔥 Dynamic Background
        appBar: AppBar(
          title: Text('My History', style: TextStyle(fontWeight: FontWeight.bold, color: primaryTextColor)),
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          iconTheme: IconThemeData(color: primaryTextColor),
          elevation: 0,
          bottom: TabBar(
            indicatorColor: AppColors.mainAccent,
            indicatorWeight: 3,
            labelColor: AppColors.mainAccent,
            unselectedLabelColor: isDarkMode ? Colors.grey.shade600 : Colors.grey.shade400,
            tabs: const [
              Tab(icon: Icon(Icons.event_note), text: "Leave History"),
              Tab(icon: Icon(Icons.co_present), text: "Attendance"),
            ],
          ),
        ),
        body: user == null
            ? Center(child: Text("User not logged in", style: TextStyle(color: primaryTextColor)))
            : TabBarView(
          children: [
            _buildLeaveHistory(context, user.uid),
            _buildAttendanceHistory(context, user.uid),
          ],
        ),
      ),
    );
  }

  Widget _buildLeaveHistory(BuildContext context, String uid) {
    bool isDarkMode = Theme.of(context).brightness == Brightness.dark;
    Color primaryTextColor = isDarkMode ? AppColors.textPrimaryDark : AppColors.textPrimaryLight;
    Color secondaryTextColor = isDarkMode ? AppColors.textSecondaryDark : AppColors.textSecondaryLight;

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('leaves').where('uid', isEqualTo: uid).snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
        if (snapshot.hasError) return Center(child: Text("Error: ${snapshot.error}", style: const TextStyle(color: Colors.redAccent)));
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return Center(child: Text("No leave requests found.", style: TextStyle(color: secondaryTextColor)));
        }

        var docs = snapshot.data!.docs;
        docs.sort((a, b) {
          Timestamp? tA = (a.data() as Map<String, dynamic>)['appliedOn'] as Timestamp?;
          Timestamp? tB = (b.data() as Map<String, dynamic>)['appliedOn'] as Timestamp?;
          if (tA == null || tB == null) return 0;
          return tB.compareTo(tA);
        });

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: docs.length,
          itemBuilder: (context, index) {
            var leave = docs[index].data() as Map<String, dynamic>;
            String status = leave['status'] ?? 'Pending';
            Color statusColor = status == 'Approved' ? AppColors.tealAccent : (status == 'Rejected' ? Colors.redAccent : AppColors.orangeAccent);

            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              color: Theme.of(context).cardColor, // 🔥 Dynamic Card
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(color: isDarkMode ? Colors.white10 : Colors.transparent)
              ),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(leave['leaveType'] ?? 'Leave', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: primaryTextColor)),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(color: statusColor.withOpacity(0.1), borderRadius: BorderRadius.circular(12), border: Border.all(color: statusColor.withOpacity(0.3))),
                          child: Text(status, style: TextStyle(color: statusColor, fontWeight: FontWeight.bold, fontSize: 11)),
                        )
                      ],
                    ),
                    const Divider(height: 20),
                    Text("Date: ${leave['startDate']} to ${leave['endDate']}", style: TextStyle(fontSize: 13, color: primaryTextColor)),
                    const SizedBox(height: 4),
                    Text("Reason: ${leave['reason'] ?? ''}", style: TextStyle(fontSize: 12, color: secondaryTextColor, fontStyle: FontStyle.italic)),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildAttendanceHistory(BuildContext context, String uid) {
    bool isDarkMode = Theme.of(context).brightness == Brightness.dark;
    Color primaryTextColor = isDarkMode ? AppColors.textPrimaryDark : AppColors.textPrimaryLight;
    Color secondaryTextColor = isDarkMode ? AppColors.textSecondaryDark : AppColors.textSecondaryLight;

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('attendance').where('userId', isEqualTo: uid).snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
        if (snapshot.hasError) return Center(child: Text("Error: ${snapshot.error}", style: const TextStyle(color: Colors.redAccent)));
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return Center(child: Text("No attendance records found.", style: TextStyle(color: secondaryTextColor)));
        }

        var docs = snapshot.data!.docs;
        docs.sort((a, b) {
          Timestamp? tA = (a.data() as Map<String, dynamic>)['timestamp'] as Timestamp?;
          Timestamp? tB = (b.data() as Map<String, dynamic>)['timestamp'] as Timestamp?;
          if (tA == null || tB == null) return 0;
          return tB.compareTo(tA);
        });

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: docs.length,
          itemBuilder: (context, index) {
            var att = docs[index].data() as Map<String, dynamic>;

            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              color: Theme.of(context).cardColor, // 🔥 Dynamic Card
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(color: isDarkMode ? Colors.white10 : Colors.transparent)
              ),
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                leading: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: AppColors.mainAccent.withOpacity(0.1), shape: BoxShape.circle),
                  child: const Icon(Icons.co_present, color: AppColors.mainAccent),
                ),
                title: Text(att['date'] ?? '', style: TextStyle(fontWeight: FontWeight.bold, color: primaryTextColor)),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 8.0),
                  child: Row(
                    children: [
                      const Icon(Icons.login, size: 14, color: AppColors.tealAccent),
                      const SizedBox(width: 4),
                      Text(att['checkInTime'] ?? '--:--', style: TextStyle(fontSize: 13, color: secondaryTextColor)),
                      const SizedBox(width: 16),
                      const Icon(Icons.logout, size: 14, color: AppColors.orangeAccent),
                      const SizedBox(width: 4),
                      Text(att['checkOutTime'] ?? '--:--', style: TextStyle(fontSize: 13, color: secondaryTextColor)),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}