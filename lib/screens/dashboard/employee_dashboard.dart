import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../services/auth_service.dart';
import '../auth/login_screen.dart';
import '../profile/profile_screen.dart';
import '../attendance/qr_scanner_screen.dart';
import '../employee/apply_leave_screen.dart';
import '../employee/employee_history_screen.dart';
import '../chat/chat_list_screen.dart';
// 🔥 අලුතින් හදපු Share Location Screen එක මෙතනට Import කළා
import '../employee/share_location_screen.dart';

import '../../themes/app_theme.dart';
import '../../providers/theme_provider.dart';

class EmployeeDashboard extends StatefulWidget {
  const EmployeeDashboard({Key? key}) : super(key: key);

  @override
  State<EmployeeDashboard> createState() => _EmployeeDashboardState();
}

class _EmployeeDashboardState extends State<EmployeeDashboard> {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String userName = "Loading...";
  String todayDate = DateFormat('yyyy-MM-dd').format(DateTime.now());

  @override
  void initState() {
    super.initState();
    _fetchUserName();
  }

  Future<void> _fetchUserName() async {
    User? user = _auth.currentUser;
    if (user != null) {
      DocumentSnapshot doc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
      if (doc.exists && mounted) {
        setState(() {
          userName = doc['name'] ?? "Employee";
        });
      }
    }
  }

  void _showAnnouncementDetails(String docId, String title, String msg, String dateStr) {
    User? user = _auth.currentUser;
    if (user != null) {
      FirebaseFirestore.instance.collection('announcements').doc(docId).set({
        'viewers': {
          user.uid: {
            'name': userName,
            'time': FieldValue.serverTimestamp(),
          }
        }
      }, SetOptions(merge: true));
    }

    bool isDarkMode = Theme.of(context).brightness == Brightness.dark;
    Color primaryTextColor = isDarkMode ? AppColors.textPrimaryDark : AppColors.textPrimaryLight;
    Color secondaryTextColor = isDarkMode ? AppColors.textSecondaryDark : AppColors.textSecondaryLight;

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: Theme.of(context).cardColor,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Row(
            children: [
              const Icon(Icons.campaign, color: AppColors.orangeAccent, size: 28),
              const SizedBox(width: 12),
              Expanded(child: Text(title, style: TextStyle(color: primaryTextColor, fontWeight: FontWeight.bold))),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(dateStr, style: TextStyle(color: AppColors.mainAccent, fontSize: 12, fontWeight: FontWeight.w600)),
              const SizedBox(height: 16),
              Text(msg, style: TextStyle(color: secondaryTextColor, fontSize: 15, height: 1.5)),
            ],
          ),
          actions: [
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.mainAccent,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: () => Navigator.pop(context),
              child: const Text('Close', style: TextStyle(color: Colors.white)),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    User? currentUser = _auth.currentUser;
    final themeProvider = Provider.of<ThemeProvider>(context);
    bool isDarkMode = Theme.of(context).brightness == Brightness.dark;
    Color primaryColor = isDarkMode ? AppColors.textPrimaryDark : AppColors.textPrimaryLight;
    Color secondaryColor = isDarkMode ? AppColors.textSecondaryDark : AppColors.textSecondaryLight;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text('Staff Dashboard', style: TextStyle(color: primaryColor, fontWeight: FontWeight.bold)),
        elevation: 0,
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        actions: [
          IconButton(
            icon: Icon(isDarkMode ? Icons.light_mode : Icons.dark_mode, color: isDarkMode ? Colors.orangeAccent : Colors.grey.shade600),
            onPressed: () => themeProvider.toggleTheme(),
          ),
          IconButton(
            icon: const Icon(Icons.logout, color: Colors.redAccent),
            onPressed: () async {
              await AuthService().signOut();
              if (!context.mounted) return;
              Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => const LoginScreen()), (route) => false);
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            StreamBuilder<DocumentSnapshot>(
                stream: FirebaseFirestore.instance.collection('users').doc(currentUser?.uid).snapshots(),
                builder: (context, snapshot) {
                  ImageProvider? bgImage;
                  if (snapshot.hasData && snapshot.data!.exists) {
                    var data = snapshot.data!.data() as Map<String, dynamic>;
                    String? base64String = data['profileImageBase64'];
                    if (base64String != null && base64String.isNotEmpty) {
                      try { bgImage = MemoryImage(base64Decode(base64String)); } catch (e) {}
                    }
                  }
                  return Row(
                    children: [
                      CircleAvatar(
                        radius: 30,
                        backgroundColor: AppColors.mainAccent.withOpacity(0.1),
                        backgroundImage: bgImage,
                        child: bgImage == null ? const Icon(Icons.person, color: AppColors.mainAccent, size: 30) : null,
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Hello, $userName 👋', style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold), maxLines: 1, overflow: TextOverflow.ellipsis),
                            const SizedBox(height: 4),
                            Text(DateFormat('EEEE, MMMM d, yyyy').format(DateTime.now()), style: TextStyle(fontSize: 14, color: secondaryColor)),
                          ],
                        ),
                      ),
                    ],
                  );
                }
            ),
            const SizedBox(height: 24),

            StreamBuilder<DocumentSnapshot>(
              stream: FirebaseFirestore.instance.collection('attendance').doc('${currentUser?.uid}_$todayDate').snapshots(),
              builder: (context, snapshot) {
                bool hasCheckedIn = false;
                bool hasCheckedOut = false;
                String checkInTime = "--:--";
                String checkOutTime = "--:--";

                if (snapshot.hasData && snapshot.data!.exists) {
                  var data = snapshot.data!.data() as Map<String, dynamic>;
                  hasCheckedIn = true;
                  checkInTime = data['checkInTime'] ?? "--:--";
                  hasCheckedOut = data.containsKey('checkOutTime') && data['checkOutTime'] != "--:--";
                  if (hasCheckedOut) checkOutTime = data['checkOutTime'];
                }

                return Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [AppColors.mainAccent, Color(0xFF4A729E)], begin: Alignment.topLeft, end: Alignment.bottomRight),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [BoxShadow(color: AppColors.mainAccent.withOpacity(0.2), blurRadius: 10, offset: const Offset(0, 5))],
                  ),
                  child: Column(
                    children: [
                      const Text("Today's Status", style: TextStyle(color: Colors.white70, fontSize: 14)),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          InkWell(onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AttendanceQRScreen(isCheckIn: true))), child: _buildTimeBlock("Check In", checkInTime, Icons.login, hasCheckedIn ? AppColors.tealAccent : Colors.white)),
                          Container(width: 1, height: 40, color: Colors.white24),
                          InkWell(onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AttendanceQRScreen(isCheckIn: false))), child: _buildTimeBlock("Check Out", checkOutTime, Icons.logout, hasCheckedOut ? AppColors.magentaAccent : Colors.white)),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: 32),

            Text('Quick Actions', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: primaryColor)),
            const SizedBox(height: 16),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              // 🔥 මෙන්න මේක 2.0 ඉඳන් 1.5 වලට අඩු කළා. දැන් කාඩ් එකේ උස වැඩියි.
              childAspectRatio: 1.5,
              children: [
                _buildActionCard(context, 'Scan QR', 'Mark Attendance', Icons.qr_code_scanner, AppColors.mainAccent, () => _showScanOptionsDialog(context)),
                _buildActionCard(context, 'Apply Leave', 'Request time off', Icons.event_available, AppColors.magentaAccent, () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ApplyLeaveScreen()))),
                _buildActionCard(context, 'History', 'Leaves & Attendance', Icons.history, AppColors.tealAccent, () => Navigator.push(context, MaterialPageRoute(builder: (_) => const EmployeeHistoryScreen()))),
                _buildActionCard(context, 'Chat Portal', 'Team Messages', Icons.chat, AppColors.purpleAccent, () => Navigator.push(context, MaterialPageRoute(builder: (_) => ChatListScreen()))),
                _buildActionCard(context, 'Profile', 'Update details', Icons.person, AppColors.orangeAccent, () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfileScreen()))),
                _buildActionCard(context, 'Share Location', 'Live tracking', Icons.share_location, Colors.green, () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ShareLocationScreen()))),
              ],
            ),
            const SizedBox(height: 32),

            Text('Company Announcements', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: primaryColor)),
            const SizedBox(height: 16),

            StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance.collection('announcements').orderBy('timestamp', descending: true).limit(3).snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) return Text('No new announcements at the moment.', style: TextStyle(color: secondaryColor));

                return ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: snapshot.data!.docs.length,
                  itemBuilder: (context, index) {
                    var doc = snapshot.data!.docs[index];
                    var data = doc.data() as Map<String, dynamic>;
                    Timestamp? t = data['timestamp'] as Timestamp?;
                    String dateStr = t != null ? DateFormat('MMM dd, hh:mm a').format(t.toDate()) : 'New';
                    String title = data['title'] ?? '';
                    String msg = data['message'] ?? '';

                    return Card(
                      elevation: 1,
                      margin: const EdgeInsets.only(bottom: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      color: Theme.of(context).cardColor,
                      child: ListTile(
                        leading: CircleAvatar(backgroundColor: AppColors.orangeAccent.withOpacity(0.1), child: const Icon(Icons.campaign, color: AppColors.orangeAccent)),
                        title: Text(title, style: TextStyle(fontWeight: FontWeight.bold, color: primaryColor)),
                        subtitle: Text(msg, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(color: secondaryColor)),
                        trailing: const Icon(Icons.chevron_right, color: Colors.grey),
                        onTap: () => _showAnnouncementDetails(doc.id, title, msg, dateStr),
                      ),
                    );
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showScanOptionsDialog(BuildContext context) {
    showModalBottomSheet(
        context: context, backgroundColor: Theme.of(context).cardColor, shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
        builder: (context) {
          return Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text("What do you want to scan for?", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 20),
                ListTile(leading: const Icon(Icons.login, color: AppColors.tealAccent), title: const Text("Check In"), onTap: () { Navigator.pop(context); Navigator.push(context, MaterialPageRoute(builder: (_) => const AttendanceQRScreen(isCheckIn: true))); }),
                const Divider(),
                ListTile(leading: const Icon(Icons.logout, color: AppColors.magentaAccent), title: const Text("Check Out"), onTap: () { Navigator.pop(context); Navigator.push(context, MaterialPageRoute(builder: (_) => const AttendanceQRScreen(isCheckIn: false))); }),
              ],
            ),
          );
        }
    );
  }

  Widget _buildTimeBlock(String label, String time, IconData icon, Color color) {
    return Column(children: [
      Icon(icon, color: color, size: 30),
      const SizedBox(height: 8),
      Text(time, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: color)),
      const SizedBox(height: 4),
      Text(label, style: const TextStyle(fontSize: 12, color: Colors.white70))
    ]);
  }

  Widget _buildActionCard(BuildContext context, String title, String subtitle, IconData icon, Color color, VoidCallback onTap) {
    bool isDarkMode = Theme.of(context).brightness == Brightness.dark;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withOpacity(0.3)),
          boxShadow: [BoxShadow(color: color.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))],
        ),
        child: Row(
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // 🔥 Text එක දිග වැඩි වුණොත් කපලා දාන්න හැදුවා
                  Text(title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Theme.of(context).textTheme.bodyLarge?.color)
                  ),
                  const SizedBox(height: 2),
                  // 🔥 Subtitle එකත් ඒ විදිහටම හැදුවා
                  Text(subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 10, color: isDarkMode ? AppColors.textSecondaryDark : AppColors.textSecondaryLight)
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}