import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';

import '../auth/login_screen.dart';
import '../profile/profile_screen.dart';
import '../hr/hr_overview_screen.dart';
import '../hr/hr_attendance_screen.dart';
import '../hr/hr_leave_requests_screen.dart';
import '../hr/hr_directory_screen.dart';
import '../hr/hr_reports_screen.dart';
import '../hr/hr_notices_screen.dart';
import '../chat/chat_list_screen.dart';
// 🔥 Live Track Screen එක මෙතනින් Import කළා
import '../admin/admin_live_track_screen.dart';

import '../../themes/app_theme.dart';
import '../../providers/theme_provider.dart';

class HRDashboard extends StatefulWidget {
  const HRDashboard({Key? key}) : super(key: key);

  @override
  State<HRDashboard> createState() => _HRDashboardState();
}

class _HRDashboardState extends State<HRDashboard> {
  int _currentIndex = 0;
  bool _isSidebarExtended = true;

  Widget? _currentSubPage;
  String? _subPageTitle;

  void _changeMainPage(int index) {
    setState(() {
      _currentIndex = index;
      _currentSubPage = null;
      _subPageTitle = null;
    });
  }

  void _openSubPage(Widget page, String title) {
    setState(() {
      _currentSubPage = page;
      _subPageTitle = title;
    });
  }

  void _closeSubPage() {
    setState(() {
      _currentSubPage = null;
      _subPageTitle = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    bool isDarkMode = Theme.of(context).brightness == Brightness.dark;
    Color primaryTextColor = isDarkMode ? AppColors.textPrimaryDark : AppColors.textPrimaryLight;
    double screenWidth = MediaQuery.of(context).size.width;
    bool isLargeWebScreen = screenWidth > 1100;

    // 🔥 Live Track එක 7 වෙනි Page එක විදිහට ඇඩ් කළා
    final List<Widget> mainPages = [
      const HrOverviewScreen(),
      const HrAttendanceScreen(),
      const HrLeaveRequestsScreen(),
      const HrDirectoryScreen(),
      const HrReportsScreen(),
      const HrNoticesScreen(),
      ChatListScreen(),
      const AdminLiveTrackScreen(),
      ProfileScreen(onOpenSubPage: _openSubPage),
    ];

    // 🔥 Title එක අප්ඩේට් කළා
    String appBarTitle = _subPageTitle ?? (
        _currentIndex == 0 ? 'Overview' :
        _currentIndex == 1 ? 'Attendance' :
        _currentIndex == 2 ? 'Leave Portal' :
        _currentIndex == 3 ? 'Directory' :
        _currentIndex == 4 ? 'Reports' :
        _currentIndex == 5 ? 'Announcements' :
        _currentIndex == 6 ? 'Chat Portal' :
        _currentIndex == 7 ? 'Live Tracking' : 'My Settings'
    );

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: Row(
        children: [
          if (isLargeWebScreen)
            AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              width: _isSidebarExtended ? 250 : 80,
              decoration: BoxDecoration(
                  color: Theme.of(context).cardColor,
                  border: Border(right: BorderSide(color: isDarkMode ? Colors.white10 : Colors.black.withOpacity(0.05)))
              ),
              child: Column(
                children: [
                  Container(
                    height: 80,
                    padding: const EdgeInsets.all(16),
                    alignment: Alignment.centerLeft,
                    child: Row(
                      children: [
                        const Icon(Icons.diversity_3, color: AppColors.mainAccent, size: 28),
                        if (_isSidebarExtended) const SizedBox(width: 12),
                        if (_isSidebarExtended) Text('Staff Sync HR', style: TextStyle(color: primaryTextColor, fontWeight: FontWeight.bold, fontSize: 18)),
                      ],
                    ),
                  ),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      children: [
                        _buildSidebarTile(0, 'Overview', Icons.dashboard),
                        _buildSidebarTile(1, 'Attendance', Icons.how_to_reg),
                        _buildSidebarTile(2, 'Leave Portal', Icons.event_note),
                        _buildSidebarTile(3, 'Directory', Icons.people_alt),
                        _buildSidebarTile(4, 'Reports', Icons.analytics),
                        _buildSidebarTile(5, 'Announcements', Icons.campaign),
                        _buildSidebarTile(6, 'Chat Portal', Icons.chat),
                        _buildSidebarTile(7, 'Live Track', Icons.location_on), // 🔥 අලුත් Sidebar Button එක
                        _buildSidebarTile(8, 'My Settings', Icons.settings),
                      ],
                    ),
                  ),
                  Divider(color: isDarkMode ? Colors.white10 : Colors.black.withOpacity(0.05)),
                  IconButton(
                    icon: Icon(_isSidebarExtended ? Icons.arrow_back_ios : Icons.arrow_forward_ios, size: 16),
                    onPressed: () => setState(() => _isSidebarExtended = !_isSidebarExtended),
                  ),
                  const SizedBox(height: 10),
                ],
              ),
            ),

          Expanded(
            child: Column(
              children: [
                Container(
                  height: 80,
                  decoration: BoxDecoration(
                    color: Theme.of(context).cardColor,
                    border: Border(bottom: BorderSide(color: isDarkMode ? Colors.white10 : Colors.black.withOpacity(0.05))),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Row(
                    children: [
                      if (_currentSubPage != null)
                        Padding(
                          padding: const EdgeInsets.only(right: 16),
                          child: IconButton(
                            icon: const Icon(Icons.arrow_back),
                            onPressed: _closeSubPage,
                          ),
                        ),
                      Text(appBarTitle, style: TextStyle(color: primaryTextColor, fontWeight: FontWeight.bold, fontSize: 20)),
                      const Spacer(),

                      IconButton(
                        icon: Icon(isDarkMode ? Icons.light_mode : Icons.dark_mode, color: isDarkMode ? Colors.orangeAccent : Colors.grey.shade600),
                        onPressed: () => themeProvider.toggleTheme(),
                      ),

                      const SizedBox(width: 16),

                      StreamBuilder<DocumentSnapshot>(
                          stream: FirebaseFirestore.instance.collection('users').doc(FirebaseAuth.instance.currentUser?.uid).snapshots(),
                          builder: (context, snapshot) {
                            String hrName = 'HR Manager';
                            String hrRole = 'Human Resources';
                            ImageProvider? bgImage;

                            if (snapshot.hasData && snapshot.data!.exists) {
                              var userData = snapshot.data!.data() as Map<String, dynamic>;
                              hrName = userData['name'] ?? hrName;
                              hrRole = userData['role'] ?? hrRole;
                              String? base64String = userData.containsKey('profileImageBase64') ? userData['profileImageBase64'] : null;
                              if (base64String != null && base64String.isNotEmpty) {
                                try { bgImage = MemoryImage(base64Decode(base64String)); } catch (e) {}
                              }
                            }

                            return Row(
                              children: [
                                CircleAvatar(
                                  backgroundColor: AppColors.mainAccent.withOpacity(0.1),
                                  backgroundImage: bgImage,
                                  child: bgImage == null ? const Icon(Icons.person, color: AppColors.mainAccent, size: 20) : null,
                                ),
                                const SizedBox(width: 10),
                                Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(hrName, style: TextStyle(fontWeight: FontWeight.bold, color: primaryTextColor)),
                                    Text(hrRole, style: TextStyle(fontSize: 12, color: isDarkMode ? AppColors.textSecondaryDark : AppColors.textSecondaryLight)),
                                  ],
                                ),
                              ],
                            );
                          }
                      ),

                      const SizedBox(width: 24),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(foregroundColor: Colors.redAccent, side: const BorderSide(color: Colors.redAccent), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                        onPressed: () => Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => const LoginScreen())),
                        icon: const Icon(Icons.logout, size: 16),
                        label: const Text('Logout'),
                      ),
                    ],
                  ),
                ),

                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    child: _currentSubPage ?? mainPages[_currentIndex],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),

      bottomNavigationBar: !isLargeWebScreen
          ? BottomNavigationBar(
        currentIndex: _currentIndex > 5 ? 5 : _currentIndex,
        onTap: _changeMainPage,
        type: BottomNavigationBarType.fixed,
        backgroundColor: Theme.of(context).cardColor,
        selectedItemColor: AppColors.mainAccent,
        unselectedItemColor: isDarkMode ? Colors.grey.shade600 : Colors.grey.shade400,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.dashboard), label: 'Overview'),
          BottomNavigationBarItem(icon: Icon(Icons.how_to_reg), label: 'Attendance'),
          BottomNavigationBarItem(icon: Icon(Icons.event_note), label: 'Leaves'),
          BottomNavigationBarItem(icon: Icon(Icons.people_alt), label: 'Directory'),
          BottomNavigationBarItem(icon: Icon(Icons.analytics), label: 'Reports'),
          BottomNavigationBarItem(icon: Icon(Icons.chat), label: 'Chat'),
        ],
      )
          : null,
    );
  }

  Widget _buildSidebarTile(int index, String title, IconData icon) {
    bool isDarkMode = Theme.of(context).brightness == Brightness.dark;
    bool isSelected = _currentIndex == index && _currentSubPage == null;

    return ListTile(
      selected: isSelected,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      leading: Icon(icon, color: isSelected ? AppColors.mainAccent : (isDarkMode ? Colors.grey.shade600 : Colors.grey.shade400)),
      title: _isSidebarExtended ? Text(title, style: TextStyle(fontWeight: isSelected ? FontWeight.bold : FontWeight.w500, color: isSelected ? AppColors.mainAccent : (isDarkMode ? AppColors.textPrimaryDark : AppColors.textPrimaryLight))) : null,
      onTap: () => _changeMainPage(index),
      tileColor: isSelected ? AppColors.mainAccent.withOpacity(0.1) : Colors.transparent,
    );
  }
}