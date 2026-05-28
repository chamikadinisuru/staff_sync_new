import 'package:flutter/material.dart';
import '../auth/login_screen.dart';
import '../admin/admin_attendance_screen.dart';
import '../admin/manage_users_screen.dart';
import '../profile/profile_screen.dart';
import '../admin/generate_qr_screen.dart';
import '../admin/admin_leave_requests_screen.dart';
import '../admin/admin_daily_status_screen.dart';
import '../admin/admin_announcements_screen.dart';
import '../../themes/app_theme.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({Key? key}) : super(key: key);

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  int _currentIndex = 0;

  Widget _buildDashboardContent() {
    bool isDarkMode = Theme.of(context).brightness == Brightness.dark;
    Color primaryTextColor = isDarkMode ? AppColors.textPrimaryDark : AppColors.textPrimaryLight;
    Color secondaryTextColor = isDarkMode ? AppColors.textSecondaryDark : AppColors.textSecondaryLight;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: _buildStatCard('Total Staff', '45', Icons.people, AppColors.mainAccent)),
              const SizedBox(width: 16),
              Expanded(child: _buildStatCard('Present', '38', Icons.check_circle, AppColors.tealAccent)),
            ],
          ),
          const SizedBox(height: 32),
          Text('Quick Actions', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: primaryTextColor)),
          const SizedBox(height: 16),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 16,
            crossAxisSpacing: 16,
            childAspectRatio: 2.5,
            children: [
              _buildActionButton('Manage Users', Icons.manage_accounts, AppColors.mainAccent, () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ManageUsersScreen()))),
              _buildActionButton('Generate QR', Icons.qr_code_2, AppColors.purpleAccent, () => Navigator.push(context, MaterialPageRoute(builder: (_) => const GenerateQRScreen()))),
              _buildActionButton('Leave Requests', Icons.event_note, AppColors.magentaAccent, () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminLeaveRequestsScreen()))),
              _buildActionButton('Daily Status', Icons.fact_check, AppColors.tealAccent, () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminDailyStatusScreen(initialIndex: 0)))),
              _buildActionButton('Reports', Icons.assessment, AppColors.orangeAccent, () => _showMsg('Reports Screen Coming Soon!')),
              _buildActionButton('Live Track', Icons.location_on, Colors.redAccent, () => _showMsg('Live Track Screen Coming Soon!')),
            ],
          ),
          const SizedBox(height: 32),
          Text('Recent Check-ins (Live)', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: primaryTextColor)),
          const SizedBox(height: 16),
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: 3,
            itemBuilder: (context, index) {
              bool isCheckedOut = index == 1;
              String name = index == 0 ? "Chamika" : (index == 1 ? "Kasun" : "Nimal");
              String empId = "EMP-00${index + 1}";
              String checkIn = "08:${30 + index} AM";
              String checkOut = "05:${15 + index} PM";
              Color statusColor = isCheckedOut ? AppColors.magentaAccent : AppColors.tealAccent;

              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Theme.of(context).cardColor,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: statusColor.withOpacity(0.3)),
                ),
                child: Row(
                  children: [
                    Icon(isCheckedOut ? Icons.logout : Icons.login, color: statusColor),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('$name ($empId)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: primaryTextColor)),
                          const SizedBox(height: 4),
                          Text(isCheckedOut ? 'In: $checkIn  |  Out: $checkOut' : 'Checked in at $checkIn', style: TextStyle(fontSize: 13, color: secondaryTextColor)),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  void _showMsg(String msg) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));

  Widget _buildStatCard(String title, String val, IconData icon, Color iconColor) {
    bool isDarkMode = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(16)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: iconColor.withOpacity(0.1), shape: BoxShape.circle), child: Icon(icon, color: iconColor)),
        const SizedBox(height: 16),
        Text(val, style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: isDarkMode ? AppColors.textPrimaryDark : AppColors.textPrimaryLight)),
        Text(title, style: TextStyle(fontSize: 14, color: isDarkMode ? AppColors.textSecondaryDark : AppColors.textSecondaryLight)),
      ]),
    );
  }

  Widget _buildActionButton(String title, IconData icon, Color iconColor, VoidCallback onTap) {
    bool isDarkMode = Theme.of(context).brightness == Brightness.dark;
    return ElevatedButton(
      style: ElevatedButton.styleFrom(
          backgroundColor: Theme.of(context).cardColor,
          foregroundColor: isDarkMode ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          padding: const EdgeInsets.symmetric(horizontal: 12)
      ),
      onPressed: onTap,
      child: Row(children: [Icon(icon, size: 20, color: iconColor), const SizedBox(width: 8), Expanded(child: Text(title, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)))]),
    );
  }

  @override
  Widget build(BuildContext context) {
    bool isDarkMode = Theme.of(context).brightness == Brightness.dark;
    Color primaryTextColor = isDarkMode ? AppColors.textPrimaryDark : AppColors.textPrimaryLight;

    final List<Widget> pages = [
      _buildDashboardContent(),
      const AdminAttendanceScreen(),
      const AdminAnnouncementsScreen(),
      const Center(child: Text('Chat / Reports Page (Coming Soon)')),
      const ProfileScreen(),
    ];

    String appBarTitle = _currentIndex == 0 ? 'Admin Dashboard' : (_currentIndex == 2 ? 'Announcements' : '');

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: (_currentIndex == 0 || _currentIndex == 2) ? AppBar(
        title: Text(appBarTitle, style: TextStyle(color: primaryTextColor, fontWeight: FontWeight.bold)),
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        iconTheme: IconThemeData(color: primaryTextColor),
        actions: [
          IconButton(
            icon: Icon(Icons.logout, color: primaryTextColor),
            onPressed: () {
              Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => const LoginScreen()));
            },
          ),
        ],
      ) : null,
      body: pages[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        type: BottomNavigationBarType.fixed,
        backgroundColor: Theme.of(context).cardColor,
        selectedItemColor: AppColors.mainAccent,
        unselectedItemColor: isDarkMode ? Colors.grey.shade600 : Colors.grey.shade400,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.dashboard), label: 'Home'),
          BottomNavigationBarItem(icon: Icon(Icons.co_present), label: 'Attendance'),
          BottomNavigationBarItem(icon: Icon(Icons.campaign), label: 'Announces'),
          BottomNavigationBarItem(icon: Icon(Icons.chat), label: 'Chat'),
          BottomNavigationBarItem(icon: Icon(Icons.settings), label: 'Settings'),
        ],
      ),
    );
  }
}