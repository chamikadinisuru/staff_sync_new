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
  bool _isLeaveHistory = true;

  // 🔥 අලුතින් එකතු කරපු Date Range State එක
  DateTimeRange? _selectedDateRange;

  // 🔥 Date Picker එක ඕපන් කරන Function එක
  void _pickDateRange() async {
    DateTimeRange? picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)), // ඉස්සරහටත් බලන්න පුළුවන් වෙන්න
      initialDateRange: _selectedDateRange,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: AppColors.mainAccent, // Header background color
              onPrimary: Colors.white, // Header text color
              onSurface: Theme.of(context).brightness == Brightness.dark ? Colors.white : Colors.black, // Body text color
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        _selectedDateRange = picked;
      });
    }
  }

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
        actions: [
          // 🔥 Filter Button එක AppBar එකට දැම්මා
          IconButton(
            icon: Icon(Icons.date_range, color: _selectedDateRange != null ? AppColors.mainAccent : primaryText),
            onPressed: _pickDateRange,
            tooltip: 'Filter by Date',
          ),
        ],
      ),
      body: Column(
        children: [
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

          // 🔥 ෆිල්ටර් එකක් දාලා තියෙනවා නම් ඒක පෙන්වන්න සහ Clear කරන්න අලුත් කෑල්ල
          if (_selectedDateRange != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Filtered: ${DateFormat('MMM dd, yyyy').format(_selectedDateRange!.start)} - ${DateFormat('MMM dd, yyyy').format(_selectedDateRange!.end)}',
                    style: TextStyle(color: AppColors.mainAccent, fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                  InkWell(
                    onTap: () => setState(() => _selectedDateRange = null),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.redAccent.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.clear, color: Colors.redAccent, size: 14),
                          SizedBox(width: 4),
                          Text('Clear', style: TextStyle(color: Colors.redAccent, fontSize: 12, fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                  )
                ],
              ),
            ),
          const SizedBox(height: 10),

          Expanded(
            child: _isLeaveHistory
                ? _buildLeaveHistoryList(isDark, primaryText, secondaryText)
                : _buildAttendanceList(isDark, primaryText, secondaryText),
          ),
        ],
      ),
    );
  }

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
            width: 80,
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
  // 1. LEAVE HISTORY ලිස්ට් එක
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
          return _buildNoDataWidget('No leave history found.', Icons.history_toggle_off, secondaryText);
        }

        // 🔥 මෙතනින් තමයි Date Range එකට ගැලපෙන ඒවා විතරක් Filter කරගන්නේ
        var leaveDocs = snapshot.data!.docs.where((doc) {
          if (_selectedDateRange == null) return true; // ෆිල්ටර් කරලා නැත්නම් ඔක්කොම යවනවා

          var data = doc.data() as Map<String, dynamic>;
          Timestamp? appliedAtTs = data['appliedAt'] as Timestamp?;

          if (appliedAtTs == null) return true;

          DateTime dt = appliedAtTs.toDate();
          DateTime start = _selectedDateRange!.start;
          DateTime end = _selectedDateRange!.end.add(const Duration(hours: 23, minutes: 59, seconds: 59)); // දවසේ අන්තිම වෙනකන්

          return dt.isAfter(start) && dt.isBefore(end);
        }).toList();

        if (leaveDocs.isEmpty) {
          return _buildNoDataWidget('No leaves found for selected dates.', Icons.event_busy, secondaryText);
        }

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
  // 2. ATTENDANCE HISTORY ලිස්ට් එක
  // =========================================================
  Widget _buildAttendanceList(bool isDark, Color primaryText, Color secondaryText) {
    if (currentUserId == null || currentUserId!.isEmpty) {
      return const Center(child: Text("Error: User not logged in."));
    }

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('attendance')
          .where('userId', isEqualTo: currentUserId)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return _buildNoDataWidget('No attendance records found.', Icons.co_present, secondaryText);
        }

        // 🔥 මෙතනින් Attendance දවස් ටික Filter කරනවා
        var attendanceDocs = snapshot.data!.docs.where((doc) {
          if (_selectedDateRange == null) return true;

          var data = doc.data() as Map<String, dynamic>;
          DateTime? dt;

          if (data['timestamp'] != null) {
            dt = (data['timestamp'] as Timestamp).toDate();
          } else if (data['date'] != null) {
            try {
              dt = DateFormat('yyyy-MM-dd').parse(data['date']);
            } catch (e) {}
          }

          if (dt == null) return true;

          DateTime start = _selectedDateRange!.start;
          DateTime end = _selectedDateRange!.end.add(const Duration(hours: 23, minutes: 59, seconds: 59));

          return dt.isAfter(start) && dt.isBefore(end);
        }).toList();

        if (attendanceDocs.isEmpty) {
          return _buildNoDataWidget('No attendance found for selected dates.', Icons.event_busy, secondaryText);
        }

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

            String date = attData['date'] ?? 'N/A';
            String checkIn = attData['checkInTime'] ?? attData['checkIn'] ?? '--:--';
            String checkOut = attData['checkOutTime'] ?? attData['checkOut'] ?? '--:--';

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

  // දත්ත නැති වුණාම පෙන්වන පොදු විජට් එක
  Widget _buildNoDataWidget(String text, IconData icon, Color textColor) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 70, color: Colors.grey.shade400),
          const SizedBox(height: 16),
          Text(text, style: TextStyle(color: textColor, fontSize: 16)),
        ],
      ),
    );
  }
}