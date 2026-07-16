import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../auth/login_screen.dart';
import '../admin/admin_attendance_screen.dart';
import '../admin/manage_users_screen.dart';
import '../profile/profile_screen.dart';
import '../admin/generate_qr_screen.dart';
import '../admin/admin_leave_requests_screen.dart';
import '../admin/admin_daily_status_screen.dart';
import '../admin/admin_announcements_screen.dart';
import '../chat/chat_list_screen.dart';
import '../admin/admin_live_track_screen.dart';
import '../hr/hr_reports_screen.dart';

import '../../themes/app_theme.dart';
import '../../providers/theme_provider.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({Key? key}) : super(key: key);

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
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

    final List<Widget> mainPages = [
      _WebDashboardContent(onOpenSubPage: _openSubPage),
      const AdminAttendanceScreen(),
      const AdminAnnouncementsScreen(),
      ChatListScreen(),
      ProfileScreen(onOpenSubPage: _openSubPage),
      const AdminLiveTrackScreen(),
      const HrReportsScreen(),
    ];

    String appBarTitle = _subPageTitle ?? (
        _currentIndex == 0 ? 'Admin Overview' :
        _currentIndex == 1 ? 'Attendance' :
        _currentIndex == 2 ? 'Announcements' :
        _currentIndex == 3 ? 'Chat Portal' :
        _currentIndex == 4 ? 'My Profile' :
        _currentIndex == 5 ? 'Live Tracking' : 'Reports & Exports'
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
                        if (_isSidebarExtended) Text('Staff Sync', style: TextStyle(color: primaryTextColor, fontWeight: FontWeight.bold, fontSize: 18)),
                      ],
                    ),
                  ),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      children: [
                        _buildSidebarTile(0, 'Overview', Icons.dashboard),
                        _buildSidebarTile(1, 'Attendance', Icons.co_present),
                        _buildSidebarTile(2, 'Announces', Icons.campaign),
                        _buildSidebarTile(3, 'Chat Portal', Icons.chat),
                        _buildSidebarTile(5, 'Live Track', Icons.location_on),
                        _buildSidebarTile(6, 'Reports', Icons.assessment),
                        _buildSidebarTile(4, 'My Settings', Icons.settings),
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
                          icon: Icon(
                              isDarkMode ? Icons.light_mode : Icons.dark_mode,
                              color: isDarkMode ? Colors.orangeAccent : Colors.grey.shade600
                          ),
                          onPressed: () {
                            themeProvider.toggleTheme();
                          }
                      ),

                      IconButton(icon: Icon(Icons.notifications_none, color: isDarkMode ? Colors.grey.shade600 : Colors.grey.shade400), onPressed: () {}),
                      const SizedBox(width: 16),

                      StreamBuilder<DocumentSnapshot>(
                          stream: FirebaseFirestore.instance.collection('users').doc(FirebaseAuth.instance.currentUser?.uid).snapshots(),
                          builder: (context, snapshot) {
                            String adminName = 'Admin User';
                            String adminRole = 'System Administrator';
                            ImageProvider? bgImage;

                            if (snapshot.hasData && snapshot.data!.exists) {
                              var userData = snapshot.data!.data() as Map<String, dynamic>;
                              adminName = userData['name'] ?? adminName;
                              adminRole = userData['role'] ?? adminRole;

                              String? base64String = userData.containsKey('profileImageBase64') ? userData['profileImageBase64'] : null;
                              if (base64String != null && base64String.isNotEmpty) {
                                try {
                                  bgImage = MemoryImage(base64Decode(base64String));
                                } catch (e) {
                                  debugPrint("Error decoding base64: $e");
                                }
                              }
                            }

                            return Row(
                              children: [
                                CircleAvatar(
                                  backgroundColor: AppColors.mainAccent.withOpacity(0.1),
                                  backgroundImage: bgImage,
                                  child: bgImage == null
                                      ? const Icon(Icons.person_outline, color: AppColors.mainAccent, size: 20)
                                      : null,
                                ),
                                const SizedBox(width: 10),
                                Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(adminName, style: TextStyle(fontWeight: FontWeight.bold, color: primaryTextColor)),
                                    Text(adminRole, style: TextStyle(fontSize: 12, color: isDarkMode ? AppColors.textSecondaryDark : AppColors.textSecondaryLight)),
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
        currentIndex: _currentIndex > 4 ? 0 : _currentIndex,
        onTap: _changeMainPage,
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

class _WebDashboardContent extends StatelessWidget {
  final Function(Widget, String) onOpenSubPage;

  const _WebDashboardContent({required this.onOpenSubPage});

  @override
  Widget build(BuildContext context) {
    bool isDarkMode = Theme.of(context).brightness == Brightness.dark;
    Color primaryTextColor = isDarkMode ? AppColors.textPrimaryDark : AppColors.textPrimaryLight;

    String today = DateFormat('yyyy-MM-dd').format(DateTime.now());

    return StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('users').snapshots(),
        builder: (context, userSnapshot) {

          int totalStaff = userSnapshot.hasData ? userSnapshot.data!.docs.length : 0;

          Map<String, String> userMap = {};
          if (userSnapshot.hasData) {
            for (var doc in userSnapshot.data!.docs) {
              userMap[doc.id] = (doc.data() as Map<String, dynamic>)['name'] ?? 'Unknown';
            }
          }

          return StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance.collection('attendance').where('date', isEqualTo: today).snapshots(),
              builder: (context, attSnapshot) {

                int presentToday = attSnapshot.hasData ? attSnapshot.data!.docs.length : 0;
                var attendanceRecords = attSnapshot.hasData ? attSnapshot.data!.docs : [];

                return StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance.collection('leaves').where('status', isEqualTo: 'Pending').snapshots(),
                    builder: (context, leaveSnapshot) {

                      int pendingLeaves = leaveSnapshot.hasData ? leaveSnapshot.data!.docs.length : 0;

                      return StreamBuilder<QuerySnapshot>(
                          stream: FirebaseFirestore.instance.collection('announcements').snapshots(),
                          builder: (context, announceSnapshot) {

                            int activeAnnouncements = announceSnapshot.hasData ? announceSnapshot.data!.docs.length : 0;

                            return SingleChildScrollView(
                              padding: const EdgeInsets.all(32.0),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Welcome, Admin 👋', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: primaryTextColor)),
                                  const SizedBox(height: 8),
                                  Text('Here is your organization overview at a glance.', style: TextStyle(color: isDarkMode ? AppColors.textSecondaryDark : AppColors.textSecondaryLight)),
                                  const SizedBox(height: 40),

                                  LayoutBuilder(
                                      builder: (context, constraints) {
                                        int crossAxisCount = constraints.maxWidth > 1000 ? 4 : (constraints.maxWidth > 600 ? 2 : 1);
                                        return GridView.count(
                                          crossAxisCount: crossAxisCount,
                                          shrinkWrap: true,
                                          physics: const NeverScrollableScrollPhysics(),
                                          mainAxisSpacing: 24,
                                          crossAxisSpacing: 24,
                                          childAspectRatio: crossAxisCount == 4 ? 2 : 2.5,
                                          children: [
                                            _buildStatCard(context, 'Total Staff', totalStaff.toString().padLeft(2, '0'), Icons.people, AppColors.mainAccent),
                                            _buildStatCard(context, 'Present Today', presentToday.toString().padLeft(2, '0'), Icons.check_circle, AppColors.tealAccent),
                                            _buildStatCard(context, 'Leave Requests', pendingLeaves.toString().padLeft(2, '0'), Icons.event_note, AppColors.magentaAccent),
                                            _buildStatCard(context, 'Active Announcements', activeAnnouncements.toString().padLeft(2, '0'), Icons.campaign, AppColors.purpleAccent),
                                          ],
                                        );
                                      }
                                  ),
                                  const SizedBox(height: 40),

                                  Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                        flex: 2,
                                        child: Container(
                                          padding: const EdgeInsets.all(24),
                                          decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(16)),
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text('System Functions', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: primaryTextColor)),
                                              const SizedBox(height: 20),
                                              LayoutBuilder(
                                                  builder: (context, constraints) {
                                                    return GridView.count(
                                                      crossAxisCount: constraints.maxWidth > 500 ? 3 : 2,
                                                      shrinkWrap: true,
                                                      physics: const NeverScrollableScrollPhysics(),
                                                      mainAxisSpacing: 16,
                                                      crossAxisSpacing: 16,
                                                      childAspectRatio: 1.6,
                                                      children: [
                                                        _buildActionButton(context, 'Manage Users', Icons.manage_accounts, AppColors.mainAccent, () => onOpenSubPage(ManageUsersScreen(onOpenSubPage: onOpenSubPage), 'Manage Users')),
                                                        _buildActionButton(context, 'Generate QR', Icons.qr_code_2, AppColors.purpleAccent, () => onOpenSubPage(const GenerateQRScreen(), 'Generate QR Code')),
                                                        _buildActionButton(context, 'Leave Requests', Icons.event_note, AppColors.magentaAccent, () => onOpenSubPage(const AdminLeaveRequestsScreen(), 'Leave Requests')),
                                                        _buildActionButton(context, 'Daily Status', Icons.fact_check, AppColors.tealAccent, () => onOpenSubPage(const AdminDailyStatusScreen(initialIndex: 0), 'Daily Status')),
                                                        _buildActionButton(context, 'Reports', Icons.assessment, AppColors.orangeAccent, () => onOpenSubPage(const HrReportsScreen(), 'Reports & Exports')),
                                                        _buildActionButton(context, 'Live Track', Icons.location_on, Colors.redAccent, () => onOpenSubPage(const AdminLiveTrackScreen(), 'Live Tracking')),
                                                      ],
                                                    );
                                                  }
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 32),

                                      Expanded(
                                        flex: 1,
                                        child: Container(
                                          padding: const EdgeInsets.all(24),
                                          decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(16)),
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text('Live Activity Feed', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: primaryTextColor)),
                                              const SizedBox(height: 20),

                                              if (attendanceRecords.isEmpty)
                                                Padding(
                                                  padding: const EdgeInsets.all(16.0),
                                                  child: Text("No activity recorded today yet.", style: TextStyle(color: isDarkMode ? Colors.white54 : Colors.black54)),
                                                )
                                              else
                                                ListView.builder(
                                                  shrinkWrap: true,
                                                  physics: const NeverScrollableScrollPhysics(),
                                                  itemCount: attendanceRecords.length > 5 ? 5 : attendanceRecords.length,
                                                  itemBuilder: (context, index) {
                                                    var data = attendanceRecords[index].data() as Map<String, dynamic>;
                                                    String uid = data['userId'] ?? '';
                                                    String name = userMap[uid] ?? 'Unknown';
                                                    String checkIn = data['checkInTime'] ?? '--:--';
                                                    String checkOut = data['checkOutTime'] ?? '--:--';
                                                    bool isCheckedOut = checkOut != '--:--' && checkOut.isNotEmpty;

                                                    return _buildLiveCheckInListTile(context, name, checkIn, checkOut, isCheckedOut);
                                                  },
                                                ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),

                                  const SizedBox(height: 40),
                                  // 🔥 Chart එක දැන් පේජ් එකේ යටින්ම (Bottom) පෙන්වයි
                                  const _WeeklyAttendanceChartWidget(),
                                  const SizedBox(height: 24),
                                ],
                              ),
                            );
                          }
                      );
                    }
                );
              }
          );
        }
    );
  }

  Widget _buildStatCard(BuildContext context, String title, String val, IconData icon, Color iconColor) {
    bool isDarkMode = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(16)),
      child: Row(
        children: [
          Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: iconColor.withOpacity(0.1), shape: BoxShape.circle), child: Icon(icon, color: iconColor, size: 28)),
          const SizedBox(width: 20),
          Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
            Text(val, style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: isDarkMode ? AppColors.textPrimaryDark : AppColors.textPrimaryLight)),
            const SizedBox(height: 4),
            Text(title, style: TextStyle(fontSize: 14, color: isDarkMode ? AppColors.textSecondaryDark : AppColors.textSecondaryLight)),
          ]),
        ],
      ),
    );
  }

  Widget _buildActionButton(BuildContext context, String title, IconData icon, Color iconColor, VoidCallback onTap) {
    bool isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        hoverColor: iconColor.withOpacity(0.05),
        splashColor: iconColor.withOpacity(0.1),
        child: Container(
          decoration: BoxDecoration(
            color: isDarkMode ? Colors.black26 : Colors.blue.shade50.withOpacity(0.5),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: isDarkMode ? Colors.white10 : Colors.black.withOpacity(0.02)),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: iconColor.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 28, color: iconColor),
              ),
              const SizedBox(height: 12),
              Text(
                  title,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: isDarkMode ? AppColors.textPrimaryDark : const Color(0xFF0D253F),
                  )
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLiveCheckInListTile(BuildContext context, String name, String checkIn, String checkOut, bool isCheckedOut) {
    bool isDarkMode = Theme.of(context).brightness == Brightness.dark;
    Color statusColor = isCheckedOut ? AppColors.magentaAccent : AppColors.tealAccent;
    String timeToShow = isCheckedOut ? checkOut : checkIn;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: isDarkMode ? Colors.white.withOpacity(0.05) : Colors.grey.shade100, borderRadius: BorderRadius.circular(12)),
      child: Row(
        children: [
          Icon(isCheckedOut ? Icons.logout : Icons.login, color: statusColor, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Column( crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(name, style: TextStyle(fontWeight: FontWeight.bold, color: isDarkMode ? AppColors.textPrimaryDark : AppColors.textPrimaryLight)),
              const SizedBox(height: 2),
              Text(isCheckedOut ? 'Checked Out at $timeToShow' : 'Checked In at $timeToShow', style: TextStyle(fontSize: 12, color: isDarkMode ? AppColors.textSecondaryDark : AppColors.textSecondaryLight)),
            ]),
          ),
          const Text('Today', style: TextStyle(fontSize: 12, color: Colors.grey)),
        ],
      ),
    );
  }
}

// =========================================================================
// 🔥 NEW: Weekly Attendance Trend Chart (Custom Widget with Real Data)
// =========================================================================
class _WeeklyAttendanceChartWidget extends StatelessWidget {
  const _WeeklyAttendanceChartWidget({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    bool isDarkMode = Theme.of(context).brightness == Brightness.dark;
    Color primaryTextColor = isDarkMode ? AppColors.textPrimaryDark : AppColors.textPrimaryLight;
    Color secondaryTextColor = isDarkMode ? AppColors.textSecondaryDark : AppColors.textSecondaryLight;

    // දවස් 6 කට කලින් දවස හොයාගන්නවා (අද දවසත් එක්ක දවස් 7යි)
    DateTime sevenDaysAgoDate = DateTime.now().subtract(const Duration(days: 6));
    String sevenDaysAgoStr = DateFormat('yyyy-MM-dd').format(sevenDaysAgoDate);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: isDarkMode ? [] : [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Weekly Attendance Trend', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: primaryTextColor)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.mainAccent.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text('Last 7 Days', style: TextStyle(color: AppColors.mainAccent, fontWeight: FontWeight.bold, fontSize: 12)),
              ),
            ],
          ),
          const SizedBox(height: 32),

          StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('attendance')
                .where('date', isGreaterThanOrEqualTo: sevenDaysAgoStr)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const SizedBox(height: 200, child: Center(child: CircularProgressIndicator()));
              }

              // දවස් 7ට අදාල දත්ත ගබඩා කරන්න Map එකක් හදාගන්නවා
              Map<String, int> dailyCounts = {};
              List<String> last7DaysStr = [];
              List<String> last7DaysLabels = [];

              for (int i = 6; i >= 0; i--) {
                DateTime d = DateTime.now().subtract(Duration(days: i));
                String dateKey = DateFormat('yyyy-MM-dd').format(d);
                String label = DateFormat('EEE').format(d); // e.g. Mon, Tue
                last7DaysStr.add(dateKey);
                last7DaysLabels.add(label);
                dailyCounts[dateKey] = 0;
              }

              if (snapshot.hasData) {
                for (var doc in snapshot.data!.docs) {
                  var data = doc.data() as Map<String, dynamic>;
                  String date = data['date'] ?? '';
                  if (dailyCounts.containsKey(date)) {
                    dailyCounts[date] = dailyCounts[date]! + 1;
                  }
                }
              }

              // Chart එකේ උපරිම උස හොයාගන්නවා (Max value)
              int maxCount = 0;
              for (int count in dailyCounts.values) {
                if (count > maxCount) maxCount = count;
              }
              if (maxCount < 5) maxCount = 5; // Chart එක ගොඩක් කොට නොවෙන්න අවම අගයක් දෙනවා

              return SizedBox(
                height: 200,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: List.generate(7, (index) {
                    String dateKey = last7DaysStr[index];
                    String label = last7DaysLabels[index];
                    int count = dailyCounts[dateKey]!;

                    // ප්‍රතිශතය හොයාගෙන Bar එකේ උස හදනවා
                    double heightPercent = count / maxCount;

                    return Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          // අගය පෙන්වන Label එක
                          Text(count.toString(), style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: primaryTextColor)),
                          const SizedBox(height: 8),
                          // 📊 Animated Bar එක
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 500),
                            curve: Curves.easeOut,
                            height: 140 * heightPercent,
                            width: 35,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [AppColors.mainAccent, AppColors.mainAccent.withOpacity(0.6)],
                                begin: Alignment.bottomCenter,
                                end: Alignment.topCenter,
                              ),
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          const SizedBox(height: 12),
                          // දවසේ නම
                          Text(label, style: TextStyle(fontSize: 12, color: secondaryTextColor, fontWeight: FontWeight.bold)),
                        ],
                      ),
                    );
                  }),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}