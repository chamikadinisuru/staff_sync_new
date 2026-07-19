import 'dart:convert'; // 🔥 Base64 Image Decode කරන්න මේක අලුතින් දැම්මා
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

class HrAttendanceScreen extends StatefulWidget {
  const HrAttendanceScreen({Key? key}) : super(key: key);

  @override
  State<HrAttendanceScreen> createState() => _HrAttendanceScreenState();
}

class _HrAttendanceScreenState extends State<HrAttendanceScreen> {
  DateTime _selectedDate = DateTime.now();

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      builder: (context, child) {
        bool isDark = Theme.of(context).brightness == Brightness.dark;
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: isDark
                ? const ColorScheme.dark(primary: Color(0xFF4A72FF), onPrimary: Colors.white, surface: Color(0xFF1E1E2C), onSurface: Colors.white)
                : const ColorScheme.light(primary: Color(0xFF4A72FF), onPrimary: Colors.white, surface: Colors.white, onSurface: Colors.black),
            dialogBackgroundColor: isDark ? const Color(0xFF1E1E2C) : Colors.white,
          ),
          child: child!,
        );
      },
    );
    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    bool isDark = Theme.of(context).brightness == Brightness.dark;
    Color primaryText = isDark ? Colors.white : Colors.black;
    Color secondaryText = isDark ? Colors.grey.shade400 : Colors.grey.shade600;
    Color cardColor = isDark ? const Color(0xFF1E1E2C) : Colors.white;
    Color borderColor = isDark ? Colors.white10 : Colors.black.withOpacity(0.05);

    String formattedDate = DateFormat('yyyy-MM-dd').format(_selectedDate);
    bool isToday = formattedDate == DateFormat('yyyy-MM-dd').format(DateTime.now());

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 850),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 🔴 Header Section
              Padding(
                padding: const EdgeInsets.only(left: 24, right: 24, top: 40, bottom: 24),
                child: Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: cardColor,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: borderColor),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Selected Date', style: TextStyle(color: secondaryText, fontSize: 13, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 8),
                          Text(formattedDate, style: TextStyle(color: primaryText, fontSize: 24, fontWeight: FontWeight.bold)),
                        ],
                      ),
                      Row(
                        children: [
                          if (!isToday)
                            OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                  foregroundColor: Colors.blueAccent, side: const BorderSide(color: Colors.blueAccent),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))
                              ),
                              onPressed: () => setState(() => _selectedDate = DateTime.now()),
                              child: const Text('Today'),
                            ),
                          const SizedBox(width: 12),
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF4A72FF),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))
                            ),
                            onPressed: () => _selectDate(context),
                            icon: const Icon(Icons.calendar_today, color: Colors.white, size: 16),
                            label: const Text('Change', style: TextStyle(color: Colors.white)),
                          ),
                        ],
                      )
                    ],
                  ),
                ),
              ),

              // 🔴 Attendance List
              Expanded(
                child: StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance.collection('users').where('role', isEqualTo: 'Employee').snapshots(),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
                      if (!snapshot.hasData || snapshot.data!.docs.isEmpty) return Center(child: Text('No employees found.', style: TextStyle(color: secondaryText)));

                      var employees = snapshot.data!.docs;

                      return ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                        itemCount: employees.length,
                        itemBuilder: (context, index) {
                          var empData = employees[index].data() as Map<String, dynamic>;
                          String empId = empData['empId'] ?? 'N/A';
                          String name = empData['name'] ?? 'Unknown';
                          String userId = employees[index].id;

                          // 🔥 Profile Image එක Decode කරන කෑල්ල
                          ImageProvider? profileImage;
                          String? base64String = empData['profileImageBase64'];
                          if (base64String != null && base64String.isNotEmpty) {
                            try {
                              profileImage = MemoryImage(base64Decode(base64String));
                            } catch (e) {
                              // Image error එකක් ආවොත් මුකුත් නොකර ඉන්නවා (එතකොට අකුර වැටෙනවා)
                            }
                          }

                          return StreamBuilder<QuerySnapshot>(
                            stream: FirebaseFirestore.instance.collection('attendance')
                                .where('userId', isEqualTo: userId)
                                .where('date', isEqualTo: formattedDate)
                                .snapshots(),
                            builder: (context, attSnapshot) {
                              String punchIn = '--:--';
                              String punchOut = '--:--';
                              String currentStatus = 'Absent';
                              Color statusColor = Colors.redAccent;

                              if (attSnapshot.hasData && attSnapshot.data!.docs.isNotEmpty) {
                                var attData = attSnapshot.data!.docs.first.data() as Map<String, dynamic>;

                                punchIn = attData['punchIn'] ?? attData['checkInTime'] ?? '--:--';
                                punchOut = attData['punchOut'] ?? attData['checkOutTime'] ?? '--:--';

                                if (attData.containsKey('status')) {
                                  currentStatus = attData['status'];
                                } else {
                                  if (punchIn != '--:--') {
                                    currentStatus = (punchOut != '--:--') ? 'Present' : 'Working';
                                  }
                                }
                              }

                              if (currentStatus == 'Present') {
                                statusColor = Colors.green;
                              } else if (currentStatus == 'Working') {
                                statusColor = Colors.blueAccent;
                              } else {
                                statusColor = Colors.redAccent;
                              }

                              return Container(
                                margin: const EdgeInsets.only(bottom: 16),
                                padding: const EdgeInsets.all(20),
                                decoration: BoxDecoration(
                                  color: cardColor,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(color: borderColor),
                                  boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10, offset: const Offset(0, 5))],
                                ),
                                child: Row(
                                  children: [
                                    // 🔥 Profile Picture එක පෙන්වන තැන
                                    CircleAvatar(
                                      radius: 24,
                                      backgroundColor: isDark ? const Color(0xFF2A2A3D) : Colors.grey.shade200,
                                      backgroundImage: profileImage,
                                      child: profileImage == null
                                          ? Text(name.isNotEmpty ? name[0].toUpperCase() : '?', style: TextStyle(color: isDark ? Colors.white : Colors.redAccent, fontWeight: FontWeight.bold, fontSize: 20))
                                          : null,
                                    ),
                                    const SizedBox(width: 16),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(name, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: primaryText)),
                                          const SizedBox(height: 4),
                                          Text(empId, style: TextStyle(fontSize: 12, color: secondaryText)),
                                          const SizedBox(height: 8),
                                          Row(
                                            children: [
                                              const Icon(Icons.login, size: 14, color: Colors.blueAccent),
                                              const SizedBox(width: 4),
                                              Text(punchIn, style: TextStyle(fontSize: 12, color: secondaryText)),
                                              const SizedBox(width: 16),
                                              const Icon(Icons.logout, size: 14, color: Colors.orangeAccent),
                                              const SizedBox(width: 4),
                                              Text(punchOut, style: TextStyle(fontSize: 12, color: secondaryText)),
                                            ],
                                          )
                                        ],
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                                      decoration: BoxDecoration(
                                        color: statusColor.withOpacity(0.1),
                                        borderRadius: BorderRadius.circular(20),
                                        border: Border.all(color: statusColor.withOpacity(0.3)),
                                      ),
                                      child: Text(
                                        currentStatus,
                                        style: TextStyle(color: statusColor, fontWeight: FontWeight.bold, fontSize: 12),
                                      ),
                                    )
                                  ],
                                ),
                              );
                            },
                          );
                        },
                      );
                    }
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}