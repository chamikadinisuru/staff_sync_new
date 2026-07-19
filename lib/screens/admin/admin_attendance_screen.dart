import 'dart:convert'; // 🔥 Base64 Image Decode කරන්න මේක අලුතින් දැම්මා
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../../themes/app_theme.dart';

class AdminAttendanceScreen extends StatefulWidget {
  const AdminAttendanceScreen({Key? key}) : super(key: key);

  @override
  State<AdminAttendanceScreen> createState() => _AdminAttendanceScreenState();
}

class _AdminAttendanceScreenState extends State<AdminAttendanceScreen> {
  DateTime _selectedDate = DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);

  Future<void> _selectDate(BuildContext context) async {
    final DateTime now = DateTime.now();
    final DateTime todayMidnight = DateTime(now.year, now.month, now.day);

    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: todayMidnight,
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.light(primary: AppColors.mainAccent),
        ),
        child: child!,
      ),
    );

    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  void _setToday() {
    setState(() {
      _selectedDate = DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);
    });
  }

  @override
  Widget build(BuildContext context) {
    String formattedDate = DateFormat('yyyy-MM-dd').format(_selectedDate);
    bool isDarkMode = Theme.of(context).brightness == Brightness.dark;
    Color primaryTextColor = isDarkMode ? AppColors.textPrimaryDark : AppColors.textPrimaryLight;
    Color secondaryTextColor = isDarkMode ? AppColors.textSecondaryDark : AppColors.textSecondaryLight;

    // 🔥 Web ද Mobile ද කියලා අඳුරගන්නවා
    double screenWidth = MediaQuery.of(context).size.width;
    bool isWebScreen = screenWidth >= 1100;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      // 🚨 Web එකේදී AppBar එක ඕනේ නෑ
      appBar: !isWebScreen ? AppBar(
        title: Text('Attendance Logs', style: TextStyle(fontWeight: FontWeight.bold, color: primaryTextColor)),
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 0,
        iconTheme: IconThemeData(color: primaryTextColor),
      ) : null,

      // 🔥 Web එකේදී මුළු Content එකම මැදට ගන්න Center > ConstrainedBox පාවිච්චි කරනවා
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800), // උපරිම පළල 800යි
          child: Column(
            children: [
              if (isWebScreen) const SizedBox(height: 20), // Web එකට උඩින් පොඩි ඉඩක්

              // Date Selector Container
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                    color: Theme.of(context).cardColor,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(color: Colors.black.withOpacity(isDarkMode ? 0.2 : 0.05), blurRadius: 10, offset: const Offset(0, 4))
                    ]
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Selected Date', style: TextStyle(color: secondaryTextColor, fontSize: 12, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          formattedDate,
                          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: primaryTextColor),
                        ),
                        Row(
                          children: [
                            OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.mainAccent,
                                side: const BorderSide(color: AppColors.mainAccent),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                padding: const EdgeInsets.symmetric(horizontal: 12),
                              ),
                              onPressed: _setToday,
                              child: const Text('Today', style: TextStyle(fontWeight: FontWeight.bold)),
                            ),
                            const SizedBox(width: 8),
                            ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.mainAccent,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                padding: const EdgeInsets.symmetric(horizontal: 12),
                              ),
                              onPressed: () => _selectDate(context),
                              icon: const Icon(Icons.calendar_month, size: 16),
                              label: const Text('Change'),
                            ),
                          ],
                        )
                      ],
                    ),
                  ],
                ),
              ),

              // Attendance List
              Expanded(
                child: StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance.collection('users').snapshots(),
                  builder: (context, userSnapshot) {
                    if (userSnapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
                    if (!userSnapshot.hasData || userSnapshot.data!.docs.isEmpty) return Center(child: Text('No employees found.', style: TextStyle(color: secondaryTextColor)));

                    var users = userSnapshot.data!.docs;

                    return StreamBuilder<QuerySnapshot>(
                        stream: FirebaseFirestore.instance.collection('attendance').where('date', isEqualTo: formattedDate).snapshots(),
                        builder: (context, attSnapshot) {
                          if (attSnapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());

                          Map<String, Map<String, dynamic>> attendanceMap = {};
                          if (attSnapshot.hasData) {
                            for (var doc in attSnapshot.data!.docs) {
                              var data = doc.data() as Map<String, dynamic>;
                              attendanceMap[data['userId']] = data;
                            }
                          }

                          return ListView.builder(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            itemCount: users.length,
                            itemBuilder: (context, index) {
                              var user = users[index].data() as Map<String, dynamic>;
                              String uid = users[index].id;
                              String name = user['name'] ?? 'Unknown';
                              String empId = user['employeeId'] ?? 'N/A';
                              String initial = name.isNotEmpty ? name[0].toUpperCase() : '?';

                              // 🔥 Profile Image එක Decode කරන කෑල්ල
                              ImageProvider? profileImage;
                              String? base64String = user['profileImageBase64'];
                              if (base64String != null && base64String.isNotEmpty) {
                                try {
                                  profileImage = MemoryImage(base64Decode(base64String));
                                } catch (e) {
                                  // Error එකක් ආවොත් මුකුත් කරන්නේ නෑ
                                }
                              }

                              var attRecord = attendanceMap[uid];
                              bool isPresent = attRecord != null;
                              String checkIn = isPresent ? (attRecord['checkInTime'] ?? '--:--') : '--:--';
                              String checkOut = isPresent ? (attRecord['checkOutTime'] ?? '--:--') : '--:--';

                              String status = 'Absent';
                              Color statusColor = Colors.redAccent;

                              if (isPresent) {
                                if (attRecord.containsKey('checkOutTime') && attRecord['checkOutTime'] != '--:--') {
                                  status = 'Present';
                                  statusColor = AppColors.tealAccent;
                                } else {
                                  status = 'Working';
                                  statusColor = AppColors.mainAccent;
                                }
                              }

                              return Card(
                                margin: const EdgeInsets.only(bottom: 12),
                                color: Theme.of(context).cardColor,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                  side: BorderSide(color: isDarkMode ? Colors.white10 : Colors.transparent),
                                ),
                                elevation: isDarkMode ? 4 : 1,
                                child: Padding(
                                  padding: const EdgeInsets.all(16.0),
                                  child: Row(
                                    children: [
                                      // 🔥 CircleAvatar එක Update කළා
                                      CircleAvatar(
                                        backgroundColor: statusColor.withOpacity(0.1),
                                        radius: 24,
                                        backgroundImage: profileImage,
                                        child: profileImage == null
                                            ? Text(initial, style: TextStyle(color: statusColor, fontWeight: FontWeight.bold, fontSize: 18))
                                            : null,
                                      ),
                                      const SizedBox(width: 16),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(name, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: primaryTextColor)),
                                            Text(empId, style: TextStyle(color: secondaryTextColor, fontSize: 12)),
                                            const SizedBox(height: 8),
                                            Row(
                                              children: [
                                                Icon(Icons.login, size: 14, color: AppColors.tealAccent),
                                                const SizedBox(width: 4),
                                                Text(checkIn, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: secondaryTextColor)),
                                                const SizedBox(width: 16),
                                                Icon(Icons.logout, size: 14, color: AppColors.orangeAccent),
                                                const SizedBox(width: 4),
                                                Text(checkOut, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: secondaryTextColor)),
                                              ],
                                            )
                                          ],
                                        ),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                        decoration: BoxDecoration(
                                            color: statusColor.withOpacity(0.1),
                                            borderRadius: BorderRadius.circular(12),
                                            border: Border.all(color: statusColor.withOpacity(0.3))
                                        ),
                                        child: Text(status, style: TextStyle(color: statusColor, fontWeight: FontWeight.bold, fontSize: 11)),
                                      )
                                    ],
                                  ),
                                ),
                              );
                            },
                          );
                        }
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}