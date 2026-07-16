import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../../themes/app_theme.dart';

class AdminDailyStatusScreen extends StatefulWidget {
  final int initialIndex;
  const AdminDailyStatusScreen({Key? key, this.initialIndex = 0}) : super(key: key);

  @override
  State<AdminDailyStatusScreen> createState() => _AdminDailyStatusScreenState();
}

class _AdminDailyStatusScreenState extends State<AdminDailyStatusScreen> {
  DateTime _selectedDate = DateTime.now();

  // 🔥 Date Picker එක ඕපන් කරන Function එක (Theme එක Fix කළා)
  void _pickDate() async {
    bool isDark = Theme.of(context).brightness == Brightness.dark;

    DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            // 🔥 Dark Mode සහ Light Mode වලට වෙන වෙනම Theme එක දෙනවා
            colorScheme: isDark
                ? ColorScheme.dark(
              primary: AppColors.mainAccent,
              onPrimary: Colors.white,
              surface: Theme.of(context).cardColor,
              onSurface: Colors.white,
            )
                : ColorScheme.light(
              primary: AppColors.mainAccent,
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: Colors.black,
            ),
            dialogBackgroundColor: Theme.of(context).cardColor,
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    String queryDate = DateFormat('yyyy-MM-dd').format(_selectedDate);
    String todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());

    String displayTitle = (queryDate == todayStr)
        ? "Today's Status"
        : "Status: ${DateFormat('MMM dd, yyyy').format(_selectedDate)}";

    bool isDarkMode = Theme.of(context).brightness == Brightness.dark;
    Color primaryTextColor = isDarkMode ? AppColors.textPrimaryDark : AppColors.textPrimaryLight;

    return DefaultTabController(
      length: 2,
      initialIndex: widget.initialIndex,
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        appBar: AppBar(
          title: Text(displayTitle, style: TextStyle(fontWeight: FontWeight.bold, color: primaryTextColor, fontSize: 18)),
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          iconTheme: IconThemeData(color: primaryTextColor),
          actions: [
            IconButton(
              icon: Icon(Icons.date_range, color: (queryDate != todayStr) ? AppColors.mainAccent : primaryTextColor),
              onPressed: _pickDate,
              tooltip: 'Filter by Date',
            ),
          ],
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
            _buildList(context, queryDate, true),
            _buildList(context, queryDate, false),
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
          return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(isWorking ? Icons.work_off : Icons.directions_run, size: 60, color: Colors.grey.shade400),
                  const SizedBox(height: 16),
                  Text(
                      isWorking ? "No one is currently working." : "No one has checked out yet.",
                      style: TextStyle(color: secondaryTextColor, fontSize: 16)
                  ),
                ],
              )
          );
        }

        var docs = snapshot.data!.docs.where((doc) {
          var data = doc.data() as Map<String, dynamic>;
          bool hasCheckedOut = data.containsKey('checkOutTime') && data['checkOutTime'] != '--:--';
          return isWorking ? !hasCheckedOut : hasCheckedOut;
        }).toList();

        if (docs.isEmpty) {
          return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(isWorking ? Icons.work_off : Icons.directions_run, size: 60, color: Colors.grey.shade400),
                  const SizedBox(height: 16),
                  Text(
                      isWorking ? "No one is currently working." : "No one has checked out yet.",
                      style: TextStyle(color: secondaryTextColor, fontSize: 16)
                  ),
                ],
              )
          );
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
              color: Theme.of(context).cardColor,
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