import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import '../../themes/app_theme.dart'; // 🔥 Theme එක ඉම්පෝර්ට් කළා

class ApplyLeaveScreen extends StatefulWidget {
  const ApplyLeaveScreen({Key? key}) : super(key: key);

  @override
  State<ApplyLeaveScreen> createState() => _ApplyLeaveScreenState();
}

class _ApplyLeaveScreenState extends State<ApplyLeaveScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _reasonController = TextEditingController();

  String _selectedLeaveType = 'Casual Leave';
  DateTime? _startDate;
  DateTime? _endDate;
  bool _isLoading = false;

  final List<String> _leaveTypes = ['Casual Leave', 'Sick Leave', 'Annual Leave', 'Half Day'];

  Future<void> _selectDate(BuildContext context, bool isStart) async {
    final DateTime now = DateTime.now();
    final DateTime today = DateTime(now.year, now.month, now.day);
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: isStart ? (_startDate ?? today) : (_endDate ?? _startDate ?? today),
      firstDate: isStart ? today : (_startDate ?? today),
      lastDate: today.add(const Duration(days: 365)),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.light(primary: AppColors.mainAccent),
        ),
        child: child!,
      ),
    );

    if (picked != null) {
      setState(() {
        if (isStart) {
          _startDate = picked;
          if (_endDate != null && _endDate!.isBefore(_startDate!)) _endDate = null;
        } else {
          _endDate = picked;
        }
      });
    }
  }

  Future<void> _submitLeaveRequest() async {
    if (!_formKey.currentState!.validate()) return;
    if (_startDate == null || _endDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please select dates'), backgroundColor: Colors.redAccent));
      return;
    }

    setState(() => _isLoading = true);
    try {
      User? user = FirebaseAuth.instance.currentUser;
      DocumentSnapshot userDoc = await FirebaseFirestore.instance.collection('users').doc(user!.uid).get();
      int totalDays = _endDate!.difference(_startDate!).inDays + 1;

      await FirebaseFirestore.instance.collection('leaves').add({
        'uid': user.uid,
        'name': userDoc.get('name'),
        'employeeId': userDoc.get('employeeId'),
        'leaveType': _selectedLeaveType,
        'startDate': DateFormat('yyyy-MM-dd').format(_startDate!),
        'endDate': DateFormat('yyyy-MM-dd').format(_endDate!),
        'totalDays': totalDays,
        'reason': _reasonController.text.trim(),
        'status': 'Pending',
        'appliedOn': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Request Submitted Successfully!'), backgroundColor: Colors.green));
      Navigator.pop(context);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: Colors.redAccent));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    bool isDarkMode = Theme.of(context).brightness == Brightness.dark;
    Color primaryTextColor = isDarkMode ? AppColors.textPrimaryDark : AppColors.textPrimaryLight;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor, // 🔥 Dynamic
      appBar: AppBar(
        title: Text('Apply Leave', style: TextStyle(fontWeight: FontWeight.bold, color: primaryTextColor)),
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        iconTheme: IconThemeData(color: primaryTextColor),
        elevation: 0,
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
              _buildSectionTitle('Available Balances', isDarkMode),
              _buildLeaveBalanceCards(isDarkMode),
              const SizedBox(height: 32),

              _buildSectionTitle('Leave Type', isDarkMode),
              DropdownButtonFormField<String>(
                value: _selectedLeaveType,
                dropdownColor: Theme.of(context).cardColor,
                style: TextStyle(color: primaryTextColor, fontSize: 15),
                decoration: _inputDecoration(isDarkMode),
                items: _leaveTypes.map((t) => DropdownMenuItem(value: t, child: Text(t))).toList(),
                onChanged: (v) => setState(() => _selectedLeaveType = v!),
              ),
              const SizedBox(height: 24),

              Row(
                children: [
                  Expanded(child: _buildDateField('Start Date', _startDate, true, isDarkMode)),
                  const SizedBox(width: 16),
                  Expanded(child: _buildDateField('End Date', _endDate, false, isDarkMode)),
                ],
              ),
              const SizedBox(height: 24),

              _buildSectionTitle('Reason for Leave', isDarkMode),
              TextFormField(
                controller: _reasonController,
                maxLines: 4,
                style: TextStyle(color: primaryTextColor),
                decoration: _inputDecoration(isDarkMode, hint: 'Briefly explain your reason...'),
                validator: (val) => val!.isEmpty ? 'Please enter a reason' : null,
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
                  onPressed: _submitLeaveRequest,
                  child: const Text('SUBMIT REQUEST', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLeaveBalanceCards(bool isDarkMode) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _buildBalanceCard('Casual', '14', AppColors.mainAccent, isDarkMode),
        _buildBalanceCard('Sick', '07', AppColors.orangeAccent, isDarkMode),
        _buildBalanceCard('Annual', '14', AppColors.purpleAccent, isDarkMode),
      ],
    );
  }

  Widget _buildBalanceCard(String title, String count, Color color, bool isDarkMode) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: isDarkMode ? color.withOpacity(0.1) : color.withOpacity(0.05),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(isDarkMode ? 0.3 : 0.2)),
        ),
        child: Column(
          children: [
            Text(count, style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: color)),
            const SizedBox(height: 4),
            Text(title, style: TextStyle(fontSize: 12, color: isDarkMode ? AppColors.textPrimaryDark : Colors.black87, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title, bool isDarkMode) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(title, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: isDarkMode ? AppColors.textPrimaryDark : AppColors.textPrimaryLight)),
  );

  InputDecoration _inputDecoration(bool isDarkMode, {String hint = ''}) => InputDecoration(
    hintText: hint,
    hintStyle: TextStyle(color: isDarkMode ? AppColors.textSecondaryDark : AppColors.textSecondaryLight),
    filled: true,
    fillColor: Theme.of(context).cardColor,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: isDarkMode ? Colors.white10 : Colors.black12)),
    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: isDarkMode ? Colors.white10 : Colors.black12)),
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
  );

  Widget _buildDateField(String label, DateTime? date, bool isStart, bool isDarkMode) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _buildSectionTitle(label, isDarkMode),
      InkWell(
        onTap: () => _selectDate(context, isStart),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: isDarkMode ? Colors.white10 : Colors.black12)
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(date == null ? 'Select' : DateFormat('MMM dd').format(date), style: TextStyle(fontSize: 14, color: isDarkMode ? AppColors.textPrimaryDark : AppColors.textPrimaryLight)),
              const Icon(Icons.calendar_month, color: AppColors.mainAccent, size: 20),
            ],
          ),
        ),
      ),
    ],
  );
}