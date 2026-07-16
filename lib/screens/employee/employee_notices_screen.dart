import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:firebase_auth/firebase_auth.dart';

class EmployeeNoticesScreen extends StatefulWidget {
  const EmployeeNoticesScreen({Key? key}) : super(key: key);

  @override
  State<EmployeeNoticesScreen> createState() => _EmployeeNoticesScreenState();
}

class _EmployeeNoticesScreenState extends State<EmployeeNoticesScreen> {
  // 🔥 අලුතින් එකතු කරපු Date Range State එක
  DateTimeRange? _selectedDateRange;

  // 🔥 Employee කෙනෙක් Announcement එකක් බැලුවම Database එකට සේව් කරන Function එක
  Future<void> _markAsViewed(String docId) async {
    User? currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) return;

    String uid = currentUser.uid;

    try {
      DocumentSnapshot userDoc = await FirebaseFirestore.instance.collection('users').doc(uid).get();
      String userName = 'Unknown Employee';

      if (userDoc.exists) {
        var userData = userDoc.data() as Map<String, dynamic>;
        userName = userData['name'] ?? 'Unknown Employee';
      }

      await FirebaseFirestore.instance.collection('announcements').doc(docId).set({
        'viewers': {
          uid: {
            'name': userName,
            'time': FieldValue.serverTimestamp(),
          }
        }
      }, SetOptions(merge: true));

    } catch (e) {
      debugPrint("Error updating view status: $e");
    }
  }

  // 🔥 Date Picker එක ඕපන් කරන Function එක
  void _pickDateRange() async {
    DateTimeRange? picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      initialDateRange: _selectedDateRange,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: const Color(0xFF3F63F6),
              onPrimary: Colors.white,
              onSurface: Theme.of(context).brightness == Brightness.dark ? Colors.white : Colors.black,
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
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDarkMode ? Colors.white : Colors.black;
    final bgColor = isDarkMode ? const Color(0xFF0D1117) : Colors.grey.shade100;

    final currentUserId = FirebaseAuth.instance.currentUser?.uid;

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        title: Text(
          'Announcements',
          style: TextStyle(color: textColor, fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: IconThemeData(color: textColor),
        centerTitle: false,
        actions: [
          // 🔥 Filter Button එක AppBar එකට දැම්මා
          IconButton(
            icon: Icon(Icons.date_range, color: _selectedDateRange != null ? const Color(0xFF3F63F6) : textColor),
            onPressed: _pickDateRange,
            tooltip: 'Filter by Date',
          ),
        ],
      ),
      body: Column(
        children: [
          // 🔥 ෆිල්ටර් එකක් දාලා තියෙනවා නම් ඒක පෙන්වන්න සහ Clear කරන්න අලුත් කෑල්ල
          if (_selectedDateRange != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Filtered: ${DateFormat('MMM dd, yyyy').format(_selectedDateRange!.start)} - ${DateFormat('MMM dd, yyyy').format(_selectedDateRange!.end)}',
                    style: const TextStyle(color: Color(0xFF3F63F6), fontWeight: FontWeight.bold, fontSize: 13),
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

          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('announcements')
                  .orderBy('timestamp', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator(color: Color(0xFF3F63F6)));
                }

                if (snapshot.hasError) {
                  return Center(child: Text('Error loading notices!', style: TextStyle(color: textColor)));
                }

                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.campaign_outlined, size: 80, color: Colors.grey.shade400),
                        const SizedBox(height: 16),
                        Text(
                          'No new announcements.',
                          style: TextStyle(color: isDarkMode ? Colors.grey.shade400 : Colors.grey.shade600, fontSize: 16),
                        ),
                      ],
                    ),
                  );
                }

                // 🔥 මෙතනින් තමයි Date Range එකට ගැලපෙන ඒවා විතරක් Filter කරගන්නේ
                var filteredDocs = snapshot.data!.docs.where((doc) {
                  if (_selectedDateRange == null) return true; // ෆිල්ටර් නැත්නම් ඔක්කොම යවනවා

                  var data = doc.data() as Map<String, dynamic>;
                  DateTime? dt;

                  if (data['timestamp'] != null) {
                    if (data['timestamp'] is Timestamp) {
                      dt = (data['timestamp'] as Timestamp).toDate();
                    }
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

                if (filteredDocs.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.event_busy, size: 80, color: Colors.grey.shade400),
                        const SizedBox(height: 16),
                        Text(
                          'No announcements found for selected dates.',
                          style: TextStyle(color: isDarkMode ? Colors.grey.shade400 : Colors.grey.shade600, fontSize: 16),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: filteredDocs.length,
                  itemBuilder: (context, index) {
                    var doc = filteredDocs[index];
                    var data = doc.data() as Map<String, dynamic>;
                    String docId = doc.id;

                    String title = data['title'] ?? 'No Title';
                    String message = data['message'] ?? data['content'] ?? data['description'] ?? 'No details provided.';

                    String dateString = 'Recently';
                    if (data['timestamp'] != null) {
                      if (data['timestamp'] is Timestamp) {
                        DateTime date = (data['timestamp'] as Timestamp).toDate();
                        dateString = DateFormat('MMM dd, yyyy - hh:mm a').format(date);
                      } else {
                        dateString = data['timestamp'].toString();
                      }
                    } else if (data['date'] != null) {
                      dateString = data['date'];
                    }

                    Map<String, dynamic> viewers = {};
                    if (data['viewers'] != null) {
                      viewers = Map<String, dynamic>.from(data['viewers'] as Map);
                    }
                    bool hasViewed = currentUserId != null && viewers.containsKey(currentUserId);

                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      color: isDarkMode ? const Color(0xFF1E2130) : Colors.white,
                      child: Theme(
                        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                        child: ExpansionTile(
                          iconColor: const Color(0xFF3F63F6),
                          collapsedIconColor: isDarkMode ? Colors.grey.shade400 : Colors.grey.shade600,
                          onExpansionChanged: (isExpanded) {
                            if (isExpanded && !hasViewed) {
                              _markAsViewed(docId);
                            }
                          },
                          title: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  title,
                                  style: TextStyle(
                                    fontWeight: hasViewed ? FontWeight.normal : FontWeight.bold,
                                    fontSize: 16,
                                    color: isDarkMode ? Colors.white : Colors.black87,
                                  ),
                                ),
                              ),
                              if (!hasViewed)
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: Colors.redAccent,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: const Text('New', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                                ),
                            ],
                          ),
                          subtitle: Padding(
                            padding: const EdgeInsets.only(top: 4.0),
                            child: Text(
                              dateString,
                              style: const TextStyle(
                                fontSize: 12,
                                color: Color(0xFF3F63F6),
                              ),
                            ),
                          ),
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(left: 16.0, right: 16.0, bottom: 16.0),
                              child: Align(
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  message,
                                  style: TextStyle(
                                    height: 1.5,
                                    color: isDarkMode ? Colors.grey.shade300 : Colors.black87,
                                  ),
                                ),
                              ),
                            )
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}