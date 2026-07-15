import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

class HrLeaveRequestsScreen extends StatefulWidget {
  const HrLeaveRequestsScreen({Key? key}) : super(key: key);

  @override
  State<HrLeaveRequestsScreen> createState() => _HrLeaveRequestsScreenState();
}

class _HrLeaveRequestsScreenState extends State<HrLeaveRequestsScreen> {
  DateTime _selectedMonth = DateTime.now();
  String _selectedLeaveType = 'All';

  final List<String> _leaveTypes = ['All', 'Annual Leave', 'Casual Leave', 'Sick Leave', 'Half Day'];

  void _previousMonth() {
    setState(() {
      _selectedMonth = DateTime(_selectedMonth.year, _selectedMonth.month - 1);
    });
  }

  void _nextMonth() {
    setState(() {
      _selectedMonth = DateTime(_selectedMonth.year, _selectedMonth.month + 1);
    });
  }

  void _showActionDialog(String docId, bool isApprove) {
    TextEditingController noticeController = TextEditingController();
    String actionText = isApprove ? 'Approve' : 'Reject';
    Color actionColor = isApprove ? Colors.green : Colors.redAccent;

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text('$actionText Leave Request', style: TextStyle(color: actionColor, fontWeight: FontWeight.bold)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Are you sure you want to $actionText this leave?'),
              const SizedBox(height: 16),
              TextField(
                controller: noticeController,
                maxLines: 3,
                decoration: InputDecoration(
                  labelText: 'Notice to Employee (Optional)',
                  hintText: 'Type your message here...',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: actionColor, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))),
              onPressed: () {
                FirebaseFirestore.instance.collection('leaves').doc(docId).update({
                  'status': isApprove ? 'Approved' : 'Rejected',
                  'hrNotice': noticeController.text.trim(),
                  'actionedAt': FieldValue.serverTimestamp(),
                }).then((_) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Leave $actionText successfully!'), backgroundColor: actionColor),
                  );
                });
              },
              child: Text(actionText, style: const TextStyle(color: Colors.white)),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    bool isDark = Theme.of(context).brightness == Brightness.dark;
    Color primaryText = isDark ? Colors.white : Colors.black;
    Color secondaryText = isDark ? Colors.grey.shade400 : Colors.grey.shade600;

    String monthYearText = DateFormat('MMMM yyyy').format(_selectedMonth);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 850),
          child: Column(
            children: [
              // 🔴 Month Selector
              Container(
                padding: const EdgeInsets.only(top: 32, bottom: 10, left: 20, right: 20),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(icon: Icon(Icons.arrow_back_ios, color: primaryText, size: 20), onPressed: _previousMonth),
                    Text(monthYearText, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: primaryText)),
                    IconButton(icon: Icon(Icons.arrow_forward_ios, color: primaryText, size: 20), onPressed: _nextMonth),
                  ],
                ),
              ),

              // 🔴 Filter Buttons (Leave Types)
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                child: Row(
                  children: _leaveTypes.map((type) {
                    bool isSelected = _selectedLeaveType == type;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8.0),
                      child: ChoiceChip(
                        label: Text(type),
                        selected: isSelected,
                        selectedColor: Colors.blueAccent.withOpacity(0.2),
                        backgroundColor: isDark ? Colors.grey.shade900 : Colors.grey.shade200,
                        labelStyle: TextStyle(
                            color: isSelected ? Colors.blueAccent : secondaryText,
                            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal
                        ),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: BorderSide.none),
                        onSelected: (selected) {
                          setState(() { _selectedLeaveType = type; });
                        },
                      ),
                    );
                  }).toList(),
                ),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8.0),
                child: Divider(height: 1),
              ),

              // 🔴 Leave List
              Expanded(
                child: StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance.collection('leaves').snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                      return const Center(child: Text('No leave requests found.'));
                    }

                    var allLeaves = snapshot.data!.docs;
                    var filteredLeaves = allLeaves.where((doc) {
                      var data = doc.data() as Map<String, dynamic>;
                      Timestamp? appliedAt = data['appliedAt'] as Timestamp?;
                      if (appliedAt == null) return false;

                      DateTime date = appliedAt.toDate();
                      bool isMonthMatch = date.year == _selectedMonth.year && date.month == _selectedMonth.month;
                      bool isTypeMatch = _selectedLeaveType == 'All' || data['type'] == _selectedLeaveType;

                      return isMonthMatch && isTypeMatch;
                    }).toList();

                    if (filteredLeaves.isEmpty) {
                      return Center(
                        child: Text('No leave requests found for selected filters.', style: TextStyle(color: secondaryText)),
                      );
                    }

                    filteredLeaves.sort((a, b) {
                      var aTime = (a.data() as Map<String, dynamic>)['appliedAt'] as Timestamp?;
                      var bTime = (b.data() as Map<String, dynamic>)['appliedAt'] as Timestamp?;
                      if (aTime == null || bTime == null) return 0;
                      return bTime.compareTo(aTime);
                    });

                    return ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 8.0),
                      itemCount: filteredLeaves.length,
                      itemBuilder: (context, index) {
                        var docId = filteredLeaves[index].id;
                        var leaveData = filteredLeaves[index].data() as Map<String, dynamic>;
                        String userId = leaveData['userId'] ?? '';

                        String leaveType = leaveData['type'] ?? 'Casual Leave';
                        String reason = leaveData['reason'] ?? 'No reason provided.';
                        String fromDate = leaveData['fromDate'] ?? '';
                        String toDate = leaveData['toDate'] ?? '';
                        String status = leaveData['status'] ?? 'Pending';

                        Color statusColor = status == 'Pending' ? Colors.orange : (status == 'Approved' ? Colors.green : Colors.redAccent);

                        return Container(
                          // 🔥 කාඩ් එක යටින් තියෙන පරතරය අඩු කළා
                          margin: const EdgeInsets.only(bottom: 12),
                          decoration: BoxDecoration(
                            color: Theme.of(context).cardColor,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: isDark ? Colors.white10 : Colors.black.withOpacity(0.05)),
                            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10, offset: const Offset(0, 5))],
                          ),
                          child: FutureBuilder<DocumentSnapshot>(
                              future: FirebaseFirestore.instance.collection('users').doc(userId).get(),
                              builder: (context, userSnapshot) {
                                String empName = leaveData['empName'] ?? 'Unknown Employee';
                                String empIdText = 'ID: $userId';
                                ImageProvider? profileImage;

                                if (userSnapshot.hasData && userSnapshot.data!.exists) {
                                  var userData = userSnapshot.data!.data() as Map<String, dynamic>;
                                  empName = userData['name'] ?? empName;

                                  if (userData.containsKey('empId') && userData['empId'] != null && userData['empId'].toString().isNotEmpty) {
                                    empIdText = 'ID: ${userData['empId']}';
                                  } else if (userData.containsKey('employeeId') && userData['employeeId'] != null && userData['employeeId'].toString().isNotEmpty) {
                                    empIdText = 'ID: ${userData['employeeId']}';
                                  }

                                  String? base64Str = userData['profileImageBase64'];
                                  if (base64Str != null && base64Str.isNotEmpty) {
                                    try { profileImage = MemoryImage(base64Decode(base64Str)); } catch (e) {}
                                  }
                                }

                                return Padding(
                                  // 🔥 කාඩ් එක ඇතුලේ හිඩැස (Padding) 20 න් 16 ට අඩු කළා
                                  padding: const EdgeInsets.all(16.0),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          CircleAvatar(
                                            radius: 20, // 🔥 පින්තූරේ පොඩ්ඩක් කුඩා කළා
                                            backgroundColor: Colors.blueAccent.withOpacity(0.1),
                                            backgroundImage: profileImage,
                                            child: profileImage == null ? const Icon(Icons.person, color: Colors.blueAccent, size: 20) : null,
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text(empName, style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: primaryText)),
                                                const SizedBox(height: 2),
                                                Text(empIdText, style: TextStyle(fontSize: 12, color: secondaryText)),
                                              ],
                                            ),
                                          ),
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                            decoration: BoxDecoration(color: statusColor.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
                                            child: Text(status, style: TextStyle(color: statusColor, fontWeight: FontWeight.bold, fontSize: 11)),
                                          ),
                                        ],
                                      ),
                                      const Padding(
                                        // 🔥 Divider එකේ හිඩැස ගොඩක් අඩු කළා (16 න් 10 ට)
                                        padding: EdgeInsets.symmetric(vertical: 10),
                                        child: Divider(height: 1),
                                      ),
                                      Row(
                                        children: [
                                          Icon(Icons.category, size: 14, color: secondaryText),
                                          const SizedBox(width: 8),
                                          Text(leaveType, style: TextStyle(color: primaryText, fontWeight: FontWeight.w500, fontSize: 13)),
                                        ],
                                      ),
                                      const SizedBox(height: 6), // 🔥 පරතරය අඩු කළා
                                      Row(
                                        children: [
                                          Icon(Icons.date_range, size: 14, color: secondaryText),
                                          const SizedBox(width: 8),
                                          Text('$fromDate  to  $toDate', style: TextStyle(color: primaryText, fontSize: 12)),
                                        ],
                                      ),
                                      const SizedBox(height: 6), // 🔥 පරතරය අඩු කළා
                                      Row(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Icon(Icons.subject, size: 14, color: secondaryText),
                                          const SizedBox(width: 8),
                                          Expanded(child: Text(reason, style: TextStyle(color: secondaryText, fontSize: 12))),
                                        ],
                                      ),
                                      if (status == 'Pending')
                                        Padding(
                                          padding: const EdgeInsets.only(top: 12.0),
                                          child: Row(
                                            mainAxisAlignment: MainAxisAlignment.end,
                                            children: [
                                              OutlinedButton(
                                                style: OutlinedButton.styleFrom(
                                                    foregroundColor: Colors.redAccent,
                                                    side: const BorderSide(color: Colors.redAccent),
                                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                                    minimumSize: const Size(80, 36) // බට්න් සයිස් එක ගානට හැදුවා
                                                ),
                                                onPressed: () => _showActionDialog(docId, false),
                                                child: const Text('Reject'),
                                              ),
                                              const SizedBox(width: 12),
                                              ElevatedButton(
                                                style: ElevatedButton.styleFrom(
                                                    backgroundColor: Colors.green,
                                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                                    minimumSize: const Size(80, 36)
                                                ),
                                                onPressed: () => _showActionDialog(docId, true),
                                                child: const Text('Approve', style: TextStyle(color: Colors.white)),
                                              ),
                                            ],
                                          ),
                                        )
                                    ],
                                  ),
                                );
                              }
                          ),
                        );
                      },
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