import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fl_chart/fl_chart.dart';

class HrOverviewScreen extends StatelessWidget {
  const HrOverviewScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    bool isDark = Theme.of(context).brightness == Brightness.dark;
    Color primaryText = isDark ? Colors.white : Colors.black;
    Color secondaryText = isDark ? Colors.grey.shade400 : Colors.grey.shade600;
    Color cardColor = isDark ? const Color(0xFF1E1E2C) : Colors.white;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      // 🔥 Center සහ ConstrainedBox අයින් කරලා Full Width දුන්නා
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 40),
        children: [
          // 🔴 Header Section
          Text('HR Overview', style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: primaryText)),
          const SizedBox(height: 8),
          Text('Here is your organization overview at a glance.', style: TextStyle(fontSize: 14, color: secondaryText)),
          const SizedBox(height: 32),

          // 🔴 4 Summary Cards (Responsive Layout)
          LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth > 1100) {
                return Row(
                  children: [
                    Expanded(child: _buildEmployeeCountCard(cardColor, primaryText, secondaryText, isDark)),
                    const SizedBox(width: 24),
                    Expanded(child: _buildPendingLeavesCard(cardColor, primaryText, secondaryText, isDark)),
                    const SizedBox(width: 24),
                    Expanded(child: _buildApprovedLeavesCard(cardColor, primaryText, secondaryText, isDark)),
                    const SizedBox(width: 24),
                    Expanded(child: _buildAnnouncementsCard(cardColor, primaryText, secondaryText, isDark)),
                  ],
                );
              } else if (constraints.maxWidth > 700) {
                return Column(
                  children: [
                    Row(
                      children: [
                        Expanded(child: _buildEmployeeCountCard(cardColor, primaryText, secondaryText, isDark)),
                        const SizedBox(width: 16),
                        Expanded(child: _buildPendingLeavesCard(cardColor, primaryText, secondaryText, isDark)),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(child: _buildApprovedLeavesCard(cardColor, primaryText, secondaryText, isDark)),
                        const SizedBox(width: 16),
                        Expanded(child: _buildAnnouncementsCard(cardColor, primaryText, secondaryText, isDark)),
                      ],
                    ),
                  ],
                );
              } else {
                return Column(
                  children: [
                    _buildEmployeeCountCard(cardColor, primaryText, secondaryText, isDark),
                    const SizedBox(height: 16),
                    _buildPendingLeavesCard(cardColor, primaryText, secondaryText, isDark),
                    const SizedBox(height: 16),
                    _buildApprovedLeavesCard(cardColor, primaryText, secondaryText, isDark),
                    const SizedBox(height: 16),
                    _buildAnnouncementsCard(cardColor, primaryText, secondaryText, isDark),
                  ],
                );
              }
            },
          ),

          const SizedBox(height: 32),

          // 🔴 Chart & Recent Leaves Section (Side by side on Desktop)
          LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth > 950) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // වම් පැත්ත (Chart)
                    Expanded(
                      flex: 5,
                      child: _buildChartSection(cardColor, primaryText, secondaryText, isDark),
                    ),
                    const SizedBox(width: 24),
                    // දකුණු පැත්ත (Recent Leaves)
                    Expanded(
                      flex: 4,
                      child: _buildRecentLeavesSection(cardColor, primaryText, secondaryText, isDark),
                    ),
                  ],
                );
              } else {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildChartSection(cardColor, primaryText, secondaryText, isDark),
                    const SizedBox(height: 24),
                    _buildRecentLeavesSection(cardColor, primaryText, secondaryText, isDark),
                  ],
                );
              }
            },
          ),
        ],
      ),
    );
  }

  BoxDecoration _cardDecoration(Color cardColor, bool isDark) {
    return BoxDecoration(
      color: cardColor,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: isDark ? Colors.white10 : Colors.black.withOpacity(0.05)),
      boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10, offset: const Offset(0, 5))],
    );
  }

  Widget _buildEmployeeCountCard(Color cardColor, Color primaryText, Color secondaryText, bool isDark) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('users').where('role', isEqualTo: 'Employee').snapshots(),
      builder: (context, snapshot) {
        int count = snapshot.hasData ? snapshot.data!.docs.length : 0;
        return _summaryCard('Total Staff', count.toString().padLeft(2, '0'), Icons.people_alt, Colors.blueAccent, cardColor, primaryText, secondaryText, isDark);
      },
    );
  }

  Widget _buildPendingLeavesCard(Color cardColor, Color primaryText, Color secondaryText, bool isDark) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('leaves').where('status', isEqualTo: 'Pending').snapshots(),
      builder: (context, snapshot) {
        int count = snapshot.hasData ? snapshot.data!.docs.length : 0;
        return _summaryCard('Pending Leaves', count.toString().padLeft(2, '0'), Icons.pending_actions, Colors.orangeAccent, cardColor, primaryText, secondaryText, isDark);
      },
    );
  }

  Widget _buildApprovedLeavesCard(Color cardColor, Color primaryText, Color secondaryText, bool isDark) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('leaves').where('status', isEqualTo: 'Approved').snapshots(),
      builder: (context, snapshot) {
        int count = 0;
        if (snapshot.hasData) {
          int currentMonth = DateTime.now().month;
          for (var doc in snapshot.data!.docs) {
            Timestamp? appliedAt = (doc.data() as Map<String, dynamic>)['appliedAt'] as Timestamp?;
            if (appliedAt != null && appliedAt.toDate().month == currentMonth) {
              count++;
            }
          }
        }
        return _summaryCard('Approved (Month)', count.toString().padLeft(2, '0'), Icons.check_circle_outline, Colors.green, cardColor, primaryText, secondaryText, isDark);
      },
    );
  }

  Widget _buildAnnouncementsCard(Color cardColor, Color primaryText, Color secondaryText, bool isDark) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('announcements').snapshots(),
      builder: (context, snapshot) {
        int count = snapshot.hasData ? snapshot.data!.docs.length : 0;
        return _summaryCard('Announcements', count.toString().padLeft(2, '0'), Icons.campaign, Colors.purpleAccent, cardColor, primaryText, secondaryText, isDark);
      },
    );
  }

  // 🔥 Admin UI එකේ වගේම ලස්සනට හදපු Summary Card එක
  Widget _summaryCard(String title, String value, IconData icon, Color iconColor, Color cardColor, Color primaryText, Color secondaryText, bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 24),
      decoration: _cardDecoration(cardColor, isDark),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: iconColor.withOpacity(0.1), shape: BoxShape.circle),
            child: Icon(icon, color: iconColor, size: 32),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(value, style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: primaryText, height: 1.2)),
                const SizedBox(height: 4),
                Text(title, style: TextStyle(fontSize: 14, color: secondaryText, fontWeight: FontWeight.w500), maxLines: 1, overflow: TextOverflow.ellipsis),
              ],
            ),
          )
        ],
      ),
    );
  }

  Widget _buildChartSection(Color cardColor, Color primaryText, Color secondaryText, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(32),
      decoration: _cardDecoration(cardColor, isDark),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Leave Analytics', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: primaryText)),
          const SizedBox(height: 8),
          Text('Distribution of approved leaves for the current month.', style: TextStyle(fontSize: 13, color: secondaryText)),
          const SizedBox(height: 40),
          StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance.collection('leaves').where('status', isEqualTo: 'Approved').snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const SizedBox(height: 220, child: Center(child: CircularProgressIndicator()));
              }

              int annual = 0, casual = 0, sick = 0, halfDay = 0;
              int currentMonth = DateTime.now().month;

              if (snapshot.hasData) {
                for (var doc in snapshot.data!.docs) {
                  var data = doc.data() as Map<String, dynamic>;
                  Timestamp? appliedAt = data['appliedAt'] as Timestamp?;
                  if (appliedAt != null && appliedAt.toDate().month == currentMonth) {
                    String type = data['type'] ?? '';
                    if (type == 'Annual Leave') annual++;
                    else if (type == 'Casual Leave') casual++;
                    else if (type == 'Sick Leave') sick++;
                    else if (type == 'Half Day') halfDay++;
                  }
                }
              }

              if (annual == 0 && casual == 0 && sick == 0 && halfDay == 0) {
                return SizedBox(
                  height: 220,
                  child: Center(child: Text('No approved leaves this month.', style: TextStyle(color: secondaryText))),
                );
              }

              return Row(
                children: [
                  Expanded(
                    flex: 1,
                    child: SizedBox(
                      height: 220,
                      child: PieChart(
                        PieChartData(
                          sectionsSpace: 4,
                          centerSpaceRadius: 50,
                          sections: <PieChartSectionData>[
                            if (annual > 0) PieChartSectionData(color: Colors.blueAccent, value: annual.toDouble(), title: '$annual', radius: 45, titleStyle: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 14)),
                            if (casual > 0) PieChartSectionData(color: Colors.green, value: casual.toDouble(), title: '$casual', radius: 45, titleStyle: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 14)),
                            if (sick > 0) PieChartSectionData(color: Colors.redAccent, value: sick.toDouble(), title: '$sick', radius: 45, titleStyle: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 14)),
                            if (halfDay > 0) PieChartSectionData(color: Colors.orange, value: halfDay.toDouble(), title: '$halfDay', radius: 45, titleStyle: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 14)),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 24),
                  Expanded(
                    flex: 1,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _legendItem(Colors.blueAccent, 'Annual Leave', secondaryText),
                        const SizedBox(height: 16),
                        _legendItem(Colors.green, 'Casual Leave', secondaryText),
                        const SizedBox(height: 16),
                        _legendItem(Colors.redAccent, 'Sick Leave', secondaryText),
                        const SizedBox(height: 16),
                        _legendItem(Colors.orange, 'Half Day', secondaryText),
                      ],
                    ),
                  )
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _legendItem(Color color, String text, Color textColor) {
    return Row(
      children: [
        Container(width: 16, height: 16, decoration: BoxDecoration(shape: BoxShape.circle, color: color)),
        const SizedBox(width: 12),
        // 🔥 Layout Error එක එන්නේ නැති වෙන්න Expanded එකක් දැම්මා
        Expanded(
            child: Text(text, style: TextStyle(color: textColor, fontSize: 14, fontWeight: FontWeight.w500), maxLines: 1, overflow: TextOverflow.ellipsis)
        ),
      ],
    );
  }

  Widget _buildRecentLeavesSection(Color cardColor, Color primaryText, Color secondaryText, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(32),
      decoration: _cardDecoration(cardColor, isDark),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Recent Leave Requests', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: primaryText)),
          const SizedBox(height: 8),
          Text('Pending approvals needing your attention.', style: TextStyle(fontSize: 13, color: secondaryText)),
          const SizedBox(height: 24),

          // 🔥 Users Collection එකෙනුත් ඩේටා අරන් අඳුනගන්නවා (Unknown නම හදන්න)
          StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance.collection('users').snapshots(),
            builder: (context, userSnapshot) {

              Map<String, String> userNames = {};
              if (userSnapshot.hasData) {
                for (var doc in userSnapshot.data!.docs) {
                  userNames[doc.id] = (doc.data() as Map<String, dynamic>)['name'] ?? 'Unknown Employee';
                }
              }

              return StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance.collection('leaves').where('status', isEqualTo: 'Pending').snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const SizedBox(height: 150, child: Center(child: CircularProgressIndicator()));
                  }

                  if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                    return SizedBox(
                      height: 150,
                      child: Center(child: Text('All caught up! No pending requests.', style: TextStyle(color: secondaryText))),
                    );
                  }

                  var pendingLeaves = snapshot.data!.docs;
                  pendingLeaves.sort((a, b) {
                    var aTime = (a.data() as Map<String, dynamic>)['appliedAt'] as Timestamp?;
                    var bTime = (b.data() as Map<String, dynamic>)['appliedAt'] as Timestamp?;
                    if (aTime == null || bTime == null) return 0;
                    return bTime.compareTo(aTime);
                  });

                  int displayCount = pendingLeaves.length > 4 ? 4 : pendingLeaves.length;

                  return Column(
                    children: List.generate(displayCount, (index) {
                      var data = pendingLeaves[index].data() as Map<String, dynamic>;

                      // 🔥 UserId එකෙන් නම හොයනවා (Unknown නම්)
                      String uid = data['userId'] ?? data['uid'] ?? '';
                      String empName = data['name'] ?? data['empName'] ?? data['userName'] ?? '';

                      if (empName.isEmpty || empName == 'Unknown' || empName == 'Unknown Employee') {
                        empName = userNames.containsKey(uid) ? userNames[uid]! : 'Unknown Employee';
                      }

                      String leaveType = data['type'] ?? data['leaveType'] ?? 'Leave';
                      String fromDate = data['fromDate'] ?? data['startDate'] ?? '';

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 16.0),
                        child: Row(
                          children: [
                            CircleAvatar(
                              backgroundColor: Colors.orange.withOpacity(0.1),
                              child: const Icon(Icons.pending_actions, color: Colors.orange, size: 20),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(empName, style: TextStyle(fontWeight: FontWeight.bold, color: primaryText, fontSize: 15)),
                                  const SizedBox(height: 4),
                                  Text('$leaveType • $fromDate', style: TextStyle(color: secondaryText, fontSize: 13)),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(color: Colors.orange.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
                              child: const Text('Pending', style: TextStyle(color: Colors.orange, fontWeight: FontWeight.bold, fontSize: 11)),
                            )
                          ],
                        ),
                      );
                    }),
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }
}