import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../themes/app_theme.dart';

class HRLeaveRequestsScreen extends StatefulWidget {
  const HRLeaveRequestsScreen({Key? key}) : super(key: key);

  @override
  State<HRLeaveRequestsScreen> createState() => _HRLeaveRequestsScreenState();
}

class _HRLeaveRequestsScreenState extends State<HRLeaveRequestsScreen> {

  // 🔥 Firebase Update Function
  Future<void> _updateLeaveStatus(String docId, String status) async {
    try {
      await FirebaseFirestore.instance.collection('leaves').doc(docId).update({
        'status': status,
        'actionedAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Leave Request $status Successfully!'),
          backgroundColor: status == 'Approved' ? Colors.green : Colors.redAccent,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
      );
    }
  }

  // 🔥 Database එකෙන් අයින් කරන්න Function එක (අර Error Box ටික Delete කරන්න)
  Future<void> _deleteInvalidLeave(String docId) async {
    try {
      await FirebaseFirestore.instance.collection('leaves').doc(docId).delete();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Invalid record deleted.'), backgroundColor: Colors.green),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error deleting: $e'), backgroundColor: Colors.red),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    bool isDarkMode = Theme.of(context).brightness == Brightness.dark;
    Color primaryTextColor = isDarkMode ? AppColors.textPrimaryDark : AppColors.textPrimaryLight;
    Color secondaryTextColor = isDarkMode ? AppColors.textSecondaryDark : AppColors.textSecondaryLight;

    double screenWidth = MediaQuery.of(context).size.width;
    bool isWebScreen = screenWidth >= 1100;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: !isWebScreen ? AppBar(
        title: Text('HR Leave Portal', style: TextStyle(fontWeight: FontWeight.bold, color: primaryTextColor)),
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 0,
      ) : null,

      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1000),
          child: Padding(
            padding: const EdgeInsets.all(32.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (isWebScreen) ...[
                  Text('HR Leave Management', style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: primaryTextColor)),
                  const SizedBox(height: 8),
                  Text('Review, approve, or reject employee leave applications.', style: TextStyle(color: secondaryTextColor)),
                  const SizedBox(height: 32),
                ],

                Expanded(
                  child: StreamBuilder<QuerySnapshot>(
                    // 🔥 මෙතන 'where' එක අයින් කළා. එතකොට Pending, Approved, Rejected ඔක්කොම එනවා.
                    stream: FirebaseFirestore.instance
                        .collection('leaves')
                        .orderBy('appliedAt', descending: true)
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
                              Icon(Icons.assignment_turned_in_outlined, size: 70, color: Colors.grey.shade400),
                              const SizedBox(height: 16),
                              Text('No leave requests found.', style: TextStyle(color: secondaryTextColor, fontSize: 16)),
                            ],
                          ),
                        );
                      }

                      return ListView.builder(
                        itemCount: snapshot.data!.docs.length,
                        itemBuilder: (context, index) {
                          var doc = snapshot.data!.docs[index];
                          var leaveData = doc.data() as Map<String, dynamic>;
                          String docId = doc.id;

                          String uid = leaveData['userId'] ?? '';
                          String leaveType = leaveData['type'] ?? 'Casual Leave';
                          String reason = leaveData['reason'] ?? 'No reason provided.';
                          String fromDate = leaveData['fromDate'] ?? '';
                          String toDate = leaveData['toDate'] ?? '';

                          // 🔥 Status එක ගන්නවා (Pending, Approved, Rejected)
                          String status = leaveData['status'] ?? 'Pending';

                          // 🚨 Invalid ඩේටා පෙන්නනවා සහ ඒක මකාගන්න Button එකකුත් දෙනවා.
                          if (uid.isEmpty) {
                            return Container(
                              margin: const EdgeInsets.only(bottom: 20),
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: Theme.of(context).cardColor,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: Colors.redAccent.withOpacity(0.5)),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  const Expanded(
                                    child: Text(
                                      "⚠️ Error: Invalid Leave Request (User ID missing). Please delete this.",
                                      style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.delete, color: Colors.red),
                                    onPressed: () => _deleteInvalidLeave(docId), // 🔥 මෙතනින් ක්ලික් කරලා මකන්න
                                  )
                                ],
                              ),
                            );
                          }

                          return FutureBuilder<DocumentSnapshot>(
                            future: FirebaseFirestore.instance.collection('users').doc(uid).get(),
                            builder: (context, userSnapshot) {
                              String empName = 'Loading...';
                              String empId = '...';
                              ImageProvider? empImage;

                              if (userSnapshot.hasData && userSnapshot.data!.exists) {
                                var uData = userSnapshot.data!.data() as Map<String, dynamic>;
                                empName = uData['name'] ?? 'Unknown';
                                empId = uData['employeeId'] ?? 'N/A';

                                String? base64 = uData.containsKey('profileImageBase64') ? uData['profileImageBase64'] : null;
                                if (base64 != null && base64.isNotEmpty) {
                                  try { empImage = MemoryImage(base64Decode(base64)); } catch (e) {}
                                }
                              }

                              // 🔥 Status එක අනුව පාට වෙනස් කරනවා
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
                                margin: const EdgeInsets.only(bottom: 20),
                                padding: const EdgeInsets.all(24),
                                decoration: BoxDecoration(
                                  color: Theme.of(context).cardColor,
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(color: isDarkMode ? Colors.white10 : Colors.black.withOpacity(0.05)),
                                  boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.01), blurRadius: 10, offset: const Offset(0, 4))],
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    CircleAvatar(
                                      radius: 24,
                                      backgroundColor: AppColors.mainAccent.withOpacity(0.1),
                                      backgroundImage: empImage,
                                      child: empImage == null ? const Icon(Icons.person, color: AppColors.mainAccent) : null,
                                    ),
                                    const SizedBox(width: 20),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(empName, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: primaryTextColor)),
                                          Text('ID: $empId • Type: $leaveType', style: TextStyle(fontSize: 13, color: AppColors.mainAccent, fontWeight: FontWeight.w600)),
                                          const SizedBox(height: 12),
                                          Row(
                                            children: [
                                              Icon(Icons.calendar_today, size: 14, color: secondaryTextColor),
                                              const SizedBox(width: 6),
                                              Text('Duration: $fromDate  -  $toDate', style: TextStyle(fontSize: 13, color: primaryTextColor)),
                                            ],
                                          ),
                                          const SizedBox(height: 8),
                                          Text('Reason: $reason', style: TextStyle(fontSize: 14, color: secondaryTextColor, height: 1.4)),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 20),

                                    // 🔥 Status එක Pending නම් Buttons පෙන්වනවා. නැත්නම් Status Text එක පෙන්වනවා.
                                    status == 'Pending'
                                        ? Column(
                                      children: [
                                        ElevatedButton.icon(
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: Colors.green,
                                            foregroundColor: Colors.white,
                                            minimumSize: const Size(130, 45),
                                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                            elevation: 0,
                                          ),
                                          onPressed: () => _updateLeaveStatus(docId, 'Approved'),
                                          icon: const Icon(Icons.check, size: 18),
                                          label: const Text('Approve', style: TextStyle(fontWeight: FontWeight.bold)),
                                        ),
                                        const SizedBox(height: 10),
                                        OutlinedButton.icon(
                                          style: OutlinedButton.styleFrom(
                                            foregroundColor: Colors.redAccent,
                                            side: const BorderSide(color: Colors.redAccent),
                                            minimumSize: const Size(130, 45),
                                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                          ),
                                          onPressed: () => _updateLeaveStatus(docId, 'Rejected'),
                                          icon: const Icon(Icons.close, size: 18),
                                          label: const Text('Reject', style: TextStyle(fontWeight: FontWeight.bold)),
                                        ),
                                      ],
                                    )
                                        : Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                      decoration: BoxDecoration(
                                        color: statusColor.withOpacity(0.1),
                                        borderRadius: BorderRadius.circular(20),
                                        border: Border.all(color: statusColor.withOpacity(0.3)),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(statusIcon, color: statusColor, size: 18),
                                          const SizedBox(width: 8),
                                          Text(
                                            status,
                                            style: TextStyle(color: statusColor, fontWeight: FontWeight.bold),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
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
      ),
    );
  }
}