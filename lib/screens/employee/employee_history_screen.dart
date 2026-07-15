import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import '../../themes/app_theme.dart';

class EmployeeHistoryScreen extends StatefulWidget {
  const EmployeeHistoryScreen({Key? key}) : super(key: key);

  @override
  State<EmployeeHistoryScreen> createState() => _EmployeeHistoryScreenState();
}

class _EmployeeHistoryScreenState extends State<EmployeeHistoryScreen> {
  final String? currentUserId = FirebaseAuth.instance.currentUser?.uid;
  bool _isLeaveHistory = true; // 🔥 Custom Tabs මාරු කරන්න හදපු State එක

  @override
  Widget build(BuildContext context) {
    bool isDark = Theme.of(context).brightness == Brightness.dark;
    Color primaryText = isDark ? Colors.white : Colors.black;
    Color secondaryText = isDark ? Colors.grey.shade400 : Colors.grey.shade600;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text('My History', style: TextStyle(fontWeight: FontWeight.bold, color: primaryText)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: IconThemeData(color: primaryText),
      ),
      body: Column(
        children: [
          // 🔴 ඔයාගේ පරණ Custom Tabs ඩිසයින් එක (Leave History & Attendance)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildCustomTab(
                    icon: Icons.event_note,
                    text: 'Leave History',
                    isSelected: _isLeaveHistory,
                    onTap: () => setState(() => _isLeaveHistory = true),
                    isDark: isDark
                ),
                _buildCustomTab(
                    icon: Icons.co_present,
                    text: 'Attendance',
                    isSelected: !_isLeaveHistory,
                    onTap: () => setState(() => _isLeaveHistory = false),
                    isDark: isDark
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          // 🔴 Content Area එක (Tab එක අනුව මාරු වෙනවා)
          Expanded(
            child: _isLeaveHistory
                ? _buildLeaveHistoryList(isDark, primaryText, secondaryText)
                : _buildAttendanceList(isDark, primaryText, secondaryText),
          ),
        ],
      ),
    );
  }

  // 🔥 Custom Tab හදන Widget එක
  Widget _buildCustomTab({required IconData icon, required String text, required bool isSelected, required VoidCallback onTap, required bool isDark}) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Icon(icon, color: isSelected ? AppColors.mainAccent : (isDark ? Colors.grey.shade500 : Colors.grey.shade400)),
          const SizedBox(height: 8),
          Text(
            text,
            style: TextStyle(
              color: isSelected ? AppColors.mainAccent : (isDark ? Colors.grey.shade500 : Colors.grey.shade400),
              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            height: 3,
            width: 80, // නිල් පාට ඉරේ දිග
            decoration: BoxDecoration(
              color: isSelected ? AppColors.mainAccent : Colors.transparent,
              borderRadius: BorderRadius.circular(2),
            ),
          )
        ],
      ),
    );
  }

  // =========================================================
  // 1. LEAVE HISTORY ලිස්ට් එක (Real-time)
  // =========================================================
  Widget _buildLeaveHistoryList(bool isDark, Color primaryText, Color secondaryText) {
    if (currentUserId == null || currentUserId!.isEmpty) {
      return const Center(child: Text("Error: User not logged in."));
    }

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('leaves')
          .where('userId', isEqualTo: currentUserId)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.history_toggle_off, size: 70, color: Colors.grey.shade400),
                const SizedBox(height: 16),
                Text('No leave history found.', style: TextStyle(color: secondaryText, fontSize: 16)),
              ],
            ),
          );
        }

        var leaveDocs = snapshot.data!.docs;
        leaveDocs.sort((a, b) {
          var aData = a.data() as Map<String, dynamic>;
          var bData = b.data() as Map<String, dynamic>;
          Timestamp? aTime = aData['appliedAt'] as Timestamp?;
          Timestamp? bTime = bData['appliedAt'] as Timestamp?;
          if (aTime == null && bTime == null) return 0;
          if (aTime == null) return -1;
          if (bTime == null) return 1;
          return bTime.compareTo(aTime);
        });

        return ListView.builder(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          itemCount: leaveDocs.length,
          itemBuilder: (context, index) {
            var leaveData = leaveDocs[index].data() as Map<String, dynamic>;

            String leaveType = leaveData['type'] ?? 'Casual Leave';
            String reason = leaveData['reason'] ?? 'No reason provided.';
            String fromDate = leaveData['fromDate'] ?? '';
            String toDate = leaveData['toDate'] ?? '';
            String status = leaveData['status'] ?? 'Pending';

            // 🔥 HR එකෙන් දාපු Notice එක ගන්නවා
            String hrNotice = leaveData['hrNotice'] ?? '';

            Timestamp? appliedAtTs = leaveData['appliedAt'] as Timestamp?;
            String appliedDateStr = appliedAtTs != null
                ? DateFormat('MMM dd, yyyy').format(appliedAtTs.toDate())
                : '';

            Color statusColor;
            IconData statusIcon;

            if (status == 'Approved') {
              statusColor = Colors.green;
              statusIcon = Icons.check_circle;
            } else if (status == 'Rejected') {
              statusColor = Colors.redAccent;
              statusIcon = Icons.cancel;
            } else {
              statusColor = Colors.orangeAccent;
              statusIcon = Icons.pending;
            }

            return Container(
              margin: const EdgeInsets.only(bottom: 16),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Theme.of(context).cardColor,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: isDark ? Colors.white10 : Colors.black.withOpacity(0.05)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(leaveType, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: primaryText)),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: statusColor.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: statusColor.withOpacity(0.5)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(statusIcon, color: statusColor, size: 14),
                            const SizedBox(width: 4),
                            Text(status, style: TextStyle(color: statusColor, fontWeight: FontWeight.bold, fontSize: 12)),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Icon(Icons.date_range, size: 14, color: secondaryText),
                      const SizedBox(width: 6),
                      Text('$fromDate   to   $toDate', style: TextStyle(fontSize: 13, color: primaryText)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text('Reason: $reason', style: TextStyle(fontSize: 13, color: secondaryText)),

                  // 🔥 HR එකෙන් මැසේජ් එකක් එවලා තියෙනවා නම් විතරක් මේ පෙට්ටිය පෙන්නනවා
                  if (hrNotice.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: isDark ? Colors.grey.shade900 : Colors.blue.shade50,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.blue.withOpacity(0.3)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Message from HR:', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.blue, fontSize: 12)),
                          const SizedBox(height: 4),
                          Text(hrNotice, style: TextStyle(color: primaryText, fontSize: 13)),
                        ],
                      ),
                    ),
                  ],

                  if (appliedDateStr.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Align(
                      alignment: Alignment.bottomRight,
                      child: Text('Applied on: $appliedDateStr', style: TextStyle(fontSize: 11, color: Colors.grey.shade500)),
                    ),
                  ]
                ],
              ),
            );
          },
        );
      },
    );
  }

  // =========================================================
  // 2. ATTENDANCE HISTORY ලිස්ට් එක (Real-time Firebase එකෙන්)
  // =========================================================
  Widget _buildAttendanceList(bool isDark, Color primaryText, Color secondaryText) {
    if (currentUserId == null || currentUserId!.isEmpty) {
      return const Center(child: Text("Error: User not logged in."));
    }

    return StreamBuilder<QuerySnapshot>(
      // 🔥 Firebase එකේ attendance collection එකෙන් ඩේටා ගන්නවා
      stream: FirebaseFirestore.instance
          .collection('attendance')
          .where('userId', isEqualTo: currentUserId)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.co_present, size: 70, color: Colors.grey.shade400),
                const SizedBox(height: 16),
                Text('No attendance records found.', style: TextStyle(color: secondaryText, fontSize: 16)),
              ],
            ),
          );
        }

        var attendanceDocs = snapshot.data!.docs;
        // 🔥 අලුත්ම Attendance එක උඩින් පේන්න Sort කරනවා
        attendanceDocs.sort((a, b) {
          var aData = a.data() as Map<String, dynamic>;
          var bData = b.data() as Map<String, dynamic>;

          Timestamp? aTime = aData['timestamp'] as Timestamp?;
          Timestamp? bTime = bData['timestamp'] as Timestamp?;

          if (aTime == null && bTime == null) return 0;
          if (aTime == null) return -1;
          if (bTime == null) return 1;
          return bTime.compareTo(aTime);
        });

        return ListView.builder(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          itemCount: attendanceDocs.length,
          itemBuilder: (context, index) {
            var attData = attendanceDocs[index].data() as Map<String, dynamic>;

            // ඩේටාබේස් එකේ තියෙන ෆීල්ඩ් නම්
            String date = attData['date'] ?? 'N/A';
            String checkIn = attData['checkIn'] ?? '--:--';
            String checkOut = attData['checkOut'] ?? '--:--';

            // 🔥 Status එක හදාගන්න විදිහ
            String status = attData['status'] ?? '';
            if (status.isEmpty) {
              if (checkIn != '--:--') {
                status = 'Present';
              } else {
                status = 'Not Marked';
              }
            }

            Color statusColor;
            if (status.toLowerCase() == 'absent' || status == 'Not Marked') {
              statusColor = Colors.redAccent;
            } else if (status.toLowerCase() == 'pending') {
              statusColor = Colors.orangeAccent;
            } else {
              statusColor = Colors.green;
            }

            return Container(
              margin: const EdgeInsets.only(bottom: 16),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Theme.of(context).cardColor,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: isDark ? Colors.white10 : Colors.black.withOpacity(0.05)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(date, style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: primaryText)),
                      const SizedBox(height: 8),
                      Text('Check-in: $checkIn', style: TextStyle(fontSize: 13, color: secondaryText)),
                      const SizedBox(height: 4),
                      Text('Check-out: $checkOut', style: TextStyle(fontSize: 13, color: secondaryText)),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: statusColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: statusColor.withOpacity(0.5)),
                    ),
                    child: Text(
                      status,
                      style: TextStyle(color: statusColor, fontWeight: FontWeight.bold, fontSize: 12),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}