import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../../themes/app_theme.dart';

class AdminDailyStatusScreen extends StatelessWidget {
  final int initialIndex;
  const AdminDailyStatusScreen({Key? key, this.initialIndex = 0}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    String todayDate = DateFormat('yyyy-MM-dd').format(DateTime.now());
    bool isDarkMode = Theme.of(context).brightness == Brightness.dark;
    Color primaryTextColor = isDarkMode ? AppColors.textPrimaryDark : AppColors.textPrimaryLight;

    return DefaultTabController(
      length: 2,
      initialIndex: initialIndex,
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor, // 🔥 Dynamic
        appBar: AppBar(
          title: Text("Today's Status", style: TextStyle(fontWeight: FontWeight.bold, color: primaryTextColor)),
          backgroundColor: Theme.of(context).scaffoldBackgroundColor, // 🔥 Dynamic
          iconTheme: IconThemeData(color: primaryTextColor),
          bottom: TabBar(
            indicatorColor: AppColors.mainAccent,
            indicatorWeight: 3,
            labelColor: AppColors.mainAccent,
            unselectedLabelColor: isDarkMode ? Colors.grey.shade600 : Colors.grey.shade400,
            tabs: const [
              Tab(icon: Icon(Icons.login), text: "Working (In)"),
              Tab(icon: Icon(Icons.logout), text: "Left (Out)"),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _buildList(context, todayDate, true),
            _buildList(context, todayDate, false),
          ],
        ),
      ),
    );
  }

  Widget _buildList(BuildContext context, String date, bool isWorking) {
    bool isDarkMode = Theme.of(context).brightness == Brightness.dark;
    Color primaryTextColor = isDarkMode ? AppColors.textPrimaryDark : AppColors.textPrimaryLight;
    Color secondaryTextColor = isDarkMode ? AppColors.textSecondaryDark : AppColors.textSecondaryLight;

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('attendance').where('date', isEqualTo: date).snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return Center(child: Text(isWorking ? "No one is currently working." : "No one has checked out yet.", style: TextStyle(color: secondaryTextColor)));
        }

        var docs = snapshot.data!.docs.where((doc) {
          var data = doc.data() as Map<String, dynamic>;
          bool hasCheckedOut = data.containsKey('checkOutTime') && data['checkOutTime'] != '--:--';
          return isWorking ? !hasCheckedOut : hasCheckedOut;
        }).toList();

        if (docs.isEmpty) {
          return Center(child: Text(isWorking ? "No one is currently working." : "No one has checked out yet.", style: TextStyle(color: secondaryTextColor)));
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: docs.length,
          itemBuilder: (context, index) {
            var data = docs[index].data() as Map<String, dynamic>;
            String name = data['name'] ?? 'Unknown';
            String empId = data['employeeId'] ?? 'N/A';
            String time = isWorking ? data['checkInTime'] : data['checkOutTime'];
            String initial = name.isNotEmpty ? name[0].toUpperCase() : '?';
            Color iconColor = isWorking ? AppColors.mainAccent : AppColors.orangeAccent;
            IconData icon = isWorking ? Icons.work : Icons.directions_walk;

            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              color: Theme.of(context).cardColor, // 🔥 Dynamic Card
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: isDarkMode ? Colors.white10 : Colors.transparent),
              ),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: iconColor.withOpacity(0.1),
                  child: Text(initial, style: TextStyle(color: iconColor, fontWeight: FontWeight.bold, fontSize: 18)),
                ),
                title: Text(name, style: TextStyle(fontWeight: FontWeight.bold, color: primaryTextColor)),
                subtitle: Text(empId, style: TextStyle(fontSize: 12, color: secondaryTextColor)),
                trailing: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Icon(icon, size: 16, color: iconColor),
                    const SizedBox(height: 4),
                    Text(time, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: primaryTextColor)),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}