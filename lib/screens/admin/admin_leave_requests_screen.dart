import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../themes/app_theme.dart';

class AdminLeaveRequestsScreen extends StatelessWidget {
  const AdminLeaveRequestsScreen({Key? key}) : super(key: key);

  Future<void> _updateLeaveStatus(BuildContext context, String docId, String newStatus) async {
    try {
      await FirebaseFirestore.instance.collection('leaves').doc(docId).update({
        'status': newStatus,
      });
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('Leave $newStatus Successfully!'),
              backgroundColor: newStatus == 'Approved' ? Colors.green : Colors.red
          )
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: Colors.redAccent));
    }
  }

  @override
  Widget build(BuildContext context) {
    bool isDarkMode = Theme.of(context).brightness == Brightness.dark;
    Color primaryTextColor = isDarkMode ? AppColors.textPrimaryDark : AppColors.textPrimaryLight;
    Color secondaryTextColor = isDarkMode ? AppColors.textSecondaryDark : AppColors.textSecondaryLight;

    // 🔥 Web ද Mobile ද කියලා අඳුරගන්නවා
    double screenWidth = MediaQuery.of(context).size.width;
    bool isWebScreen = screenWidth >= 1100;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      // 🚨 Web එකේදී AppBar එක ඕනේ නෑ (Main Dashboard එකේ Header එක තියෙන නිසා)
      appBar: !isWebScreen ? AppBar(
        title: Text('Leave Requests', style: TextStyle(fontWeight: FontWeight.bold, color: primaryTextColor)),
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        iconTheme: IconThemeData(color: primaryTextColor),
        elevation: 0,
      ) : null,

      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('leaves').snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
          if (snapshot.hasError) return Center(child: Text("Error: ${snapshot.error}", style: TextStyle(color: primaryTextColor)));
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return Center(child: Text("No leave requests found.", style: TextStyle(color: secondaryTextColor, fontSize: 16)));
          }

          var docs = snapshot.data!.docs;
          docs.sort((a, b) {
            Timestamp? tA = (a.data() as Map<String, dynamic>)['appliedOn'] as Timestamp?;
            Timestamp? tB = (b.data() as Map<String, dynamic>)['appliedOn'] as Timestamp?;
            if (tA == null || tB == null) return 0;
            return tB.compareTo(tA);
          });

          // 🔥 Center සහ ConstrainedBox පාවිච්චි කරලා Web එකේදී List එක මැදට කරනවා
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 800), // උපරිම පළල 800යි
              child: ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: docs.length,
                itemBuilder: (context, index) {
                  var leaveDoc = docs[index];
                  var leave = leaveDoc.data() as Map<String, dynamic>;
                  String docId = leaveDoc.id;

                  String status = leave['status'] ?? 'Pending';
                  Color statusColor = status == 'Approved' ? AppColors.tealAccent : (status == 'Rejected' ? Colors.redAccent : AppColors.orangeAccent);

                  return Card(
                    margin: const EdgeInsets.only(bottom: 16),
                    color: Theme.of(context).cardColor,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: BorderSide(color: isDarkMode ? Colors.white10 : Colors.transparent),
                    ),
                    elevation: isDarkMode ? 4 : 2,
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(leave['name'] ?? 'Employee', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: primaryTextColor)),
                                  Text(leave['employeeId'] ?? '', style: TextStyle(color: AppColors.mainAccent, fontSize: 12, fontWeight: FontWeight.w600)),
                                ],
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                    color: statusColor.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(color: statusColor.withOpacity(0.5))
                                ),
                                child: Text(status, style: TextStyle(color: statusColor, fontWeight: FontWeight.bold, fontSize: 12)),
                              )
                            ],
                          ),
                          const Divider(height: 24),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text("Type: ${leave['leaveType']}", style: TextStyle(fontWeight: FontWeight.w600, color: secondaryTextColor)),
                              Text("${leave['totalDays']} Day(s)", style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.purpleAccent)),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text("Date: ${leave['startDate']} to ${leave['endDate']}", style: TextStyle(color: primaryTextColor, fontSize: 13)),
                          const SizedBox(height: 8),
                          Text("Reason: ${leave['reason'] ?? ''}", style: TextStyle(color: secondaryTextColor, fontSize: 13, fontStyle: FontStyle.italic)),

                          if (status == 'Pending') ...[
                            const SizedBox(height: 16),
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton(
                                    style: OutlinedButton.styleFrom(foregroundColor: Colors.redAccent, side: const BorderSide(color: Colors.redAccent)),
                                    onPressed: () => _updateLeaveStatus(context, docId, 'Rejected'),
                                    child: const Text('Reject'),
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: ElevatedButton(
                                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.tealAccent),
                                    onPressed: () => _updateLeaveStatus(context, docId, 'Approved'),
                                    child: const Text('Approve', style: TextStyle(color: Colors.white)),
                                  ),
                                ),
                              ],
                            )
                          ]
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          );
        },
      ),
    );
  }
}