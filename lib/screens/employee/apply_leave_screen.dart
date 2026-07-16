import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import '../../themes/app_theme.dart';

class ApplyLeaveScreen extends StatefulWidget {
  const ApplyLeaveScreen({Key? key}) : super(key: key);

  @override
  State<ApplyLeaveScreen> createState() => _ApplyLeaveScreenState();
}

class _ApplyLeaveScreenState extends State<ApplyLeaveScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _reasonController = TextEditingController();

  String _selectedLeaveType = 'Casual Leave';
  DateTime? _fromDate;
  DateTime? _toDate;
  bool _isLoading = false;

  // 🔥 වසරකට ලබාදෙන සම්මත නිවාඩු ප්‍රමාණයන්
  final Map<String, int> _leaveLimits = {
    'Casual Leave': 14,
    'Sick Leave': 7,
    'Annual Leave': 14,
    'Half Day': 10,
  };

  // 🔥 දින තෝරාගැනීමේ Function එක
  Future<void> _selectDate(BuildContext context, bool isFromDate) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime(DateTime.now().year + 1),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(primary: AppColors.mainAccent),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        if (isFromDate) {
          _fromDate = picked;
          if (_toDate != null && _toDate!.isBefore(_fromDate!)) {
            _toDate = null;
          }
        } else {
          _toDate = picked;
        }
      });
    }
  }

  // 🔥 Database එකට Leave Request එක යවන Function එක
  Future<void> _submitLeaveRequest() async {
    if (!_formKey.currentState!.validate()) return;
    if (_fromDate == null || _toDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select both From and To dates.'), backgroundColor: Colors.redAccent),
      );
      return;
    }

    setState(() { _isLoading = true; });

    try {
      String uid = FirebaseAuth.instance.currentUser?.uid ?? '';

      if (uid.isEmpty) {
        throw Exception("User is not logged in properly.");
      }

      int totalDays = _toDate!.difference(_fromDate!).inDays + 1;

      await FirebaseFirestore.instance.collection('leaves').add({
        'userId': uid,
        'type': _selectedLeaveType,
        'reason': _reasonController.text.trim(),
        'fromDate': DateFormat('yyyy-MM-dd').format(_fromDate!),
        'toDate': DateFormat('yyyy-MM-dd').format(_toDate!),
        'totalDays': totalDays,
        'status': 'Pending',
        'appliedAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Leave request submitted successfully! 🎉'),
          backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating,
        ),
      );

      Navigator.pop(context);

    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error submitting request: $e'), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() { _isLoading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    bool isDarkMode = Theme.of(context).brightness == Brightness.dark;
    Color primaryTextColor = isDarkMode ? AppColors.textPrimaryDark : AppColors.textPrimaryLight;
    String uid = FirebaseAuth.instance.currentUser?.uid ?? '';

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text('Apply for Leave', style: TextStyle(fontWeight: FontWeight.bold, color: primaryTextColor)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: IconThemeData(color: primaryTextColor),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [

              Text('Your Leave Balance', style: TextStyle(fontWeight: FontWeight.bold, color: primaryTextColor, fontSize: 16)),
              const SizedBox(height: 12),

              StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('leaves')
                    .where('userId', isEqualTo: uid)
                    .snapshots(),
                builder: (context, snapshot) {

                  Map<String, int> usedLeaves = {
                    'Casual Leave': 0,
                    'Sick Leave': 0,
                    'Annual Leave': 0,
                    'Half Day': 0,
                  };

                  if (snapshot.hasData) {
                    for (var doc in snapshot.data!.docs) {
                      var data = doc.data() as Map<String, dynamic>;

                      if (data['status'] == 'Rejected') continue;

                      String type = data['type'] ?? data['leaveType'] ?? '';

                      int days = 0;
                      if (data['totalDays'] != null) {
                        days = int.tryParse(data['totalDays'].toString()) ?? 1;
                      } else {
                        String from = data['fromDate'] ?? data['startDate'] ?? '';
                        String to = data['toDate'] ?? data['endDate'] ?? '';
                        if (from.isNotEmpty && to.isNotEmpty) {
                          try {
                            days = DateTime.parse(to).difference(DateTime.parse(from)).inDays + 1;
                          } catch (e) {}
                        }
                      }

                      if (usedLeaves.containsKey(type)) {
                        usedLeaves[type] = usedLeaves[type]! + days;
                      }
                    }
                  }

                  // 🔥 Scroll වෙන එක අයින් කරලා එක පේළියට (Row + Expanded) හැදුවා
                  return Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: _leaveLimits.keys.toList().asMap().entries.map((entry) {
                      int index = entry.key;
                      String type = entry.value;

                      int total = _leaveLimits[type]!;
                      int used = usedLeaves[type] ?? 0;
                      int remaining = total - used;
                      if (remaining < 0) remaining = 0;

                      IconData icon = Icons.event_note;
                      Color color = AppColors.mainAccent;

                      if (type == 'Sick Leave') { icon = Icons.local_hospital; color = Colors.redAccent; }
                      else if (type == 'Annual Leave') { icon = Icons.flight_takeoff; color = Colors.orangeAccent; }
                      else if (type == 'Half Day') { icon = Icons.timelapse; color = Colors.purpleAccent; }

                      // 🔥 ඉඩ ඉතුරු කරගන්න නම කෙටි කරනවා (උදා: Casual Leave -> Casual)
                      String shortType = type.replaceAll(' Leave', '');

                      return Expanded(
                        child: Container(
                          margin: EdgeInsets.only(right: index == _leaveLimits.length - 1 ? 0 : 8), // අන්තිම එකට right margin ඕන නෑ
                          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
                          decoration: BoxDecoration(
                            color: color.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: color.withOpacity(0.3)),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(icon, color: color, size: 20),
                              const SizedBox(height: 6),
                              Text(
                                shortType,
                                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: primaryTextColor),
                                textAlign: TextAlign.center,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 4),
                              Text('$remaining', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: color)),
                              Text('Left', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 9, color: color)),
                              const SizedBox(height: 4),
                              Text('Total: $total', style: TextStyle(fontSize: 9, color: isDarkMode ? Colors.grey.shade400 : Colors.grey.shade600)),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  );
                },
              ),

              const SizedBox(height: 32),
              const Divider(),
              const SizedBox(height: 24),

              // 🔥 2. Leave Application Form
              Text('Leave Type', style: TextStyle(fontWeight: FontWeight.bold, color: primaryTextColor)),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                value: _selectedLeaveType,
                dropdownColor: Theme.of(context).cardColor,
                style: TextStyle(color: primaryTextColor),
                decoration: InputDecoration(
                  filled: true,
                  fillColor: isDarkMode ? Colors.white.withOpacity(0.05) : Colors.grey.shade100,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                ),
                items: ['Casual Leave', 'Sick Leave', 'Annual Leave', 'Half Day'].map((String type) {
                  return DropdownMenuItem<String>(value: type, child: Text(type));
                }).toList(),
                onChanged: (newValue) => setState(() => _selectedLeaveType = newValue!),
              ),
              const SizedBox(height: 20),

              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('From Date', style: TextStyle(fontWeight: FontWeight.bold, color: primaryTextColor)),
                        const SizedBox(height: 8),
                        InkWell(
                          onTap: () => _selectDate(context, true),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                            decoration: BoxDecoration(
                              color: isDarkMode ? Colors.white.withOpacity(0.05) : Colors.grey.shade100,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(_fromDate != null ? DateFormat('yyyy-MM-dd').format(_fromDate!) : 'Select Date', style: TextStyle(color: _fromDate != null ? primaryTextColor : Colors.grey)),
                                const Icon(Icons.calendar_today, size: 18, color: Colors.grey),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('To Date', style: TextStyle(fontWeight: FontWeight.bold, color: primaryTextColor)),
                        const SizedBox(height: 8),
                        InkWell(
                          onTap: () => _selectDate(context, false),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                            decoration: BoxDecoration(
                              color: isDarkMode ? Colors.white.withOpacity(0.05) : Colors.grey.shade100,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(_toDate != null ? DateFormat('yyyy-MM-dd').format(_toDate!) : 'Select Date', style: TextStyle(color: _toDate != null ? primaryTextColor : Colors.grey)),
                                const Icon(Icons.calendar_today, size: 18, color: Colors.grey),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              Text('Reason for Leave', style: TextStyle(fontWeight: FontWeight.bold, color: primaryTextColor)),
              const SizedBox(height: 8),
              TextFormField(
                controller: _reasonController,
                style: TextStyle(color: primaryTextColor),
                maxLines: 4,
                validator: (value) => value!.isEmpty ? 'Please enter a reason' : null,
                decoration: InputDecoration(
                  hintText: 'Type your reason here...',
                  hintStyle: const TextStyle(color: Colors.grey),
                  filled: true,
                  fillColor: isDarkMode ? Colors.white.withOpacity(0.05) : Colors.grey.shade100,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                ),
              ),
              const SizedBox(height: 40),

              SizedBox(
                width: double.infinity,
                height: 55,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.mainAccent,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: _isLoading ? null : _submitLeaveRequest,
                  child: _isLoading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text('Submit Leave Request', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}