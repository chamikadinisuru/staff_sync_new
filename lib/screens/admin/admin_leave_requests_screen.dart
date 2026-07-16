import 'dart:convert'; // 🔥 Profile Image එක Decode කරන්න මේක ඕනේ
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../../themes/app_theme.dart';

class AdminLeaveRequestsScreen extends StatefulWidget {
  const AdminLeaveRequestsScreen({Key? key}) : super(key: key);

  @override
  State<AdminLeaveRequestsScreen> createState() => _AdminLeaveRequestsScreenState();
}

class _AdminLeaveRequestsScreenState extends State<AdminLeaveRequestsScreen> {
  // 🔥 Filter කරන්න ඕනේ කරන State Variables
  DateTime _selectedMonth = DateTime.now();
  String _selectedLeaveType = 'All';

  final List<String> _leaveTypes = [
    'All',
    'Annual Leave',
    'Casual Leave',
    'Sick Leave',
    'Half Day'
  ];

  void _previousMonth() {
    setState(() {
      _selectedMonth = DateTime(_selectedMonth.year, _selectedMonth.month - 1, 1);
    });
  }

  void _nextMonth() {
    setState(() {
      _selectedMonth = DateTime(_selectedMonth.year, _selectedMonth.month + 1, 1);
    });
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
        title: Text('Leave Reports Overview', style: TextStyle(fontWeight: FontWeight.bold, color: primaryTextColor)),
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        iconTheme: IconThemeData(color: primaryTextColor),
        elevation: 0,
      ) : null,

      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: Column(
            children: [
              const SizedBox(height: 16),

              // 1. Month Selector
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    icon: Icon(Icons.chevron_left, color: primaryTextColor),
                    onPressed: _previousMonth,
                  ),
                  const SizedBox(width: 16),
                  Text(
                    DateFormat('MMMM yyyy').format(_selectedMonth),
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: primaryTextColor),
                  ),
                  const SizedBox(width: 16),
                  IconButton(
                    icon: Icon(Icons.chevron_right, color: primaryTextColor),
                    onPressed: _nextMonth,
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // 2. Leave Type Filter Chips
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: _leaveTypes.map((type) {
                    bool isSelected = _selectedLeaveType == type;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8.0),
                      child: FilterChip(
                        label: Text(type),
                        selected: isSelected,
                        onSelected: (bool selected) {
                          setState(() {
                            _selectedLeaveType = type;
                          });
                        },
                        backgroundColor: Colors.transparent,
                        selectedColor: AppColors.mainAccent.withOpacity(0.2),
                        checkmarkColor: AppColors.mainAccent,
                        labelStyle: TextStyle(
                          color: isSelected ? AppColors.mainAccent : secondaryTextColor,
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                          side: BorderSide(
                            color: isSelected ? AppColors.mainAccent : (isDarkMode ? Colors.white24 : Colors.black12),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                child: Divider(color: isDarkMode ? Colors.white10 : Colors.black.withOpacity(0.05)),
              ),

              // 3. Filtered Leave Reports List
              Expanded(
                child: StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance.collection('leaves').snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
                    if (snapshot.hasError) return Center(child: Text("Error: ${snapshot.error}", style: TextStyle(color: primaryTextColor)));
                    if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                      return Center(child: Text("No leave records found.", style: TextStyle(color: secondaryTextColor, fontSize: 16)));
                    }

                    var docs = snapshot.data!.docs.where((doc) {
                      var leave = doc.data() as Map<String, dynamic>;

                      String leaveType = leave['type'] ?? leave['leaveType'] ?? 'Unknown Type';
                      if (_selectedLeaveType != 'All' && leaveType != _selectedLeaveType) {
                        return false;
                      }

                      DateTime? leaveDate;
                      String fromDateStr = leave['fromDate'] ?? leave['startDate'] ?? '';

                      if (fromDateStr.isNotEmpty) {
                        try {
                          leaveDate = DateTime.parse(fromDateStr);
                        } catch (e) {
                          // Ignore parse error
                        }
                      }

                      if (leaveDate == null && leave['appliedOn'] != null) {
                        leaveDate = (leave['appliedOn'] as Timestamp).toDate();
                      }

                      if (leaveDate != null) {
                        if (leaveDate.year != _selectedMonth.year || leaveDate.month != _selectedMonth.month) {
                          return false;
                        }
                      }

                      return true;
                    }).toList();

                    if (docs.isEmpty) {
                      return Center(child: Text("No leaves found for ${_selectedLeaveType == 'All' ? 'this month' : _selectedLeaveType}.", style: TextStyle(color: secondaryTextColor, fontSize: 16)));
                    }

                    docs.sort((a, b) {
                      Timestamp? tA = (a.data() as Map<String, dynamic>)['appliedOn'] as Timestamp?;
                      Timestamp? tB = (b.data() as Map<String, dynamic>)['appliedOn'] as Timestamp?;
                      if (tA == null || tB == null) return 0;
                      return tB.compareTo(tA);
                    });

                    return ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      itemCount: docs.length,
                      itemBuilder: (context, index) {
                        var leaveDoc = docs[index];
                        var leave = leaveDoc.data() as Map<String, dynamic>;

                        String uid = leave['userId'] ?? leave['uid'] ?? '';
                        String leaveType = leave['type'] ?? leave['leaveType'] ?? 'Unknown Type';
                        String fromDate = leave['fromDate'] ?? leave['startDate'] ?? 'N/A';
                        String toDate = leave['toDate'] ?? leave['endDate'] ?? 'N/A';
                        String reason = leave['reason'] ?? 'No reason provided';
                        String status = leave['status'] ?? 'Pending';
                        Color statusColor = status == 'Approved' ? AppColors.tealAccent : (status == 'Rejected' ? Colors.redAccent : AppColors.orangeAccent);

                        // 🔥 දවස් ගාන (Days) හරියටම Calculate කරනවා (නැත්නම් - Day(s) කියලා වැටෙනවා)
                        String totalDays = leave['totalDays']?.toString() ?? '';
                        if (totalDays.isEmpty || totalDays == 'null') {
                          if (fromDate != 'N/A' && toDate != 'N/A') {
                            try {
                              DateTime startD = DateTime.parse(fromDate);
                              DateTime endD = DateTime.parse(toDate);
                              totalDays = (endD.difference(startD).inDays + 1).toString();
                            } catch (e) {
                              totalDays = '-';
                            }
                          } else {
                            totalDays = '-';
                          }
                        }

                        // 🔥 FutureBuilder එකක් දාලා users collection එකෙන් නමයි Profile පික් එකයි ගන්නවා
                        return FutureBuilder<DocumentSnapshot>(
                          future: FirebaseFirestore.instance.collection('users').doc(uid).get(),
                          builder: (context, userSnapshot) {
                            String empName = leave['name'] ?? leave['userName'] ?? 'Unknown Employee';
                            String empId = leave['employeeId'] ?? '';
                            ImageProvider? profileImage;

                            if (userSnapshot.hasData && userSnapshot.data!.exists) {
                              var userData = userSnapshot.data!.data() as Map<String, dynamic>;
                              // නමයි ID එකයි Database එකෙන් ගන්නවා
                              empName = userData['name'] ?? empName;
                              empId = userData['employeeId'] ?? empId;

                              // Profile Image එක Base64 වලින් Decode කරනවා
                              String? base64String = userData['profileImageBase64'];
                              if (base64String != null && base64String.isNotEmpty) {
                                try {
                                  profileImage = MemoryImage(base64Decode(base64String));
                                } catch (e) {
                                  // Image decode error
                                }
                              }
                            }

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
                                        // 🔥 Profile Image එකයි Name එකයි දාන Row එක
                                        Expanded(
                                          child: Row(
                                            children: [
                                              CircleAvatar(
                                                radius: 22,
                                                backgroundColor: AppColors.mainAccent.withOpacity(0.1),
                                                backgroundImage: profileImage,
                                                child: profileImage == null
                                                    ? Text(
                                                  empName.isNotEmpty && empName != 'Unknown Employee' ? empName[0].toUpperCase() : '?',
                                                  style: const TextStyle(color: AppColors.mainAccent, fontWeight: FontWeight.bold, fontSize: 18),
                                                )
                                                    : null,
                                              ),
                                              const SizedBox(width: 12),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment: CrossAxisAlignment.start,
                                                  children: [
                                                    Text(empName, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: primaryTextColor), overflow: TextOverflow.ellipsis),
                                                    if (empId.isNotEmpty)
                                                      Text(empId, style: TextStyle(color: AppColors.mainAccent, fontSize: 12, fontWeight: FontWeight.w600)),
                                                  ],
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 8),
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
                                        Text("Type: $leaveType", style: TextStyle(fontWeight: FontWeight.w600, color: secondaryTextColor)),
                                        Text("$totalDays Day(s)", style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.purpleAccent)),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    Text("Date: $fromDate to $toDate", style: TextStyle(color: primaryTextColor, fontSize: 13)),
                                    const SizedBox(height: 8),
                                    Text("Reason: $reason", style: TextStyle(color: secondaryTextColor, fontSize: 13, fontStyle: FontStyle.italic)),
                                  ],
                                ),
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
    );
  }
}