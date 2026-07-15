import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class HrReportsScreen extends StatefulWidget {
  const HrReportsScreen({Key? key}) : super(key: key);

  @override
  State<HrReportsScreen> createState() => _HrReportsScreenState();
}

class _HrReportsScreenState extends State<HrReportsScreen> {
  String _selectedReportType = 'Leave Summary Report';
  String _selectedFormat = 'CSV Format (.csv)';

  DateTime? _startDate;
  DateTime? _endDate;
  bool _isExporting = false;

  final List<String> _reportTypes = [
    'Leave Summary Report',
    'Attendance Logs Report',
    'Employee Master Directory'
  ];

  final List<String> _formats = [
    'CSV Format (.csv)',
    'Excel Format (.xlsx)',
    'PDF Document (.pdf)'
  ];

  // 🔥 Full screen එන එක අයින් කරලා Popup Date Picker එකක් හැදුවා
  Future<void> _selectDate(BuildContext context, bool isFromDate) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: isFromDate
          ? (_startDate ?? DateTime.now())
          : (_endDate ?? (_startDate ?? DateTime.now())),
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      builder: (context, child) {
        bool isDark = Theme.of(context).brightness == Brightness.dark;
        // 🔥 Dark Mode අකුරු වල පාට Fixed
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: isDark
                ? const ColorScheme.dark(
              primary: Color(0xFF4A72FF),
              onPrimary: Colors.white,
              surface: Color(0xFF1E1E2C),
              onSurface: Colors.white,
            )
                : const ColorScheme.light(
              primary: Color(0xFF4A72FF),
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: Colors.black,
            ),
            dialogBackgroundColor: isDark ? const Color(0xFF1E1E2C) : Colors.white,
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        if (isFromDate) {
          _startDate = picked;
          // To Date එක From Date එකට වඩා පරණ වෙන්න බැරි වෙන්න හැදුවා
          if (_endDate != null && _endDate!.isBefore(_startDate!)) {
            _endDate = _startDate;
          }
        } else {
          _endDate = picked;
        }
      });
    }
  }

  void _generateReport() {
    if (_startDate == null || _endDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select both From and To dates!'), backgroundColor: Colors.redAccent),
      );
      return;
    }

    setState(() => _isExporting = true);

    Future.delayed(const Duration(seconds: 2), () {
      setState(() => _isExporting = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$_selectedReportType Downloaded Successfully to your Downloads folder!'),
          backgroundColor: Colors.green,
          duration: const Duration(seconds: 4),
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    bool isDark = Theme.of(context).brightness == Brightness.dark;
    Color primaryText = isDark ? Colors.white : Colors.black;
    Color secondaryText = isDark ? Colors.grey.shade400 : Colors.grey.shade600;
    Color cardColor = isDark ? const Color(0xFF1E1E2C) : Colors.white;
    Color borderColor = isDark ? Colors.white10 : Colors.black.withOpacity(0.05);
    Color inputBgColor = isDark ? const Color(0xFF2A2A3D) : Colors.grey.shade50;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      // 🔥 Scroll Type එක අයින් කරලා ලස්සනට මැදට Align කළා
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 40),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 800),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center, // Vertically Center
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                          color: const Color(0xFF4A72FF).withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12)
                      ),
                      child: const Icon(Icons.analytics_outlined, color: Color(0xFF4A72FF), size: 28),
                    ),
                    const SizedBox(width: 16),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Reports & Exports', style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: primaryText)),
                        const SizedBox(height: 4),
                        Text('Generate and export organization data sheets safely.', style: TextStyle(fontSize: 14, color: secondaryText)),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 40),

                Container(
                  padding: const EdgeInsets.all(32),
                  decoration: BoxDecoration(
                    color: cardColor,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: borderColor),
                    boxShadow: [
                      BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 15, offset: const Offset(0, 8))
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.settings_suggest, color: Colors.blueAccent, size: 22),
                          const SizedBox(width: 10),
                          Text('Export Configuration', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: primaryText)),
                        ],
                      ),
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 20),
                        child: Divider(),
                      ),

                      // Report Type
                      _buildLabel('Select Report Type', primaryText),
                      _buildDropdownContainer(
                        inputBgColor,
                        borderColor,
                        DropdownButton<String>(
                          value: _selectedReportType,
                          isExpanded: true,
                          dropdownColor: cardColor,
                          underline: const SizedBox(),
                          icon: const Icon(Icons.keyboard_arrow_down, color: Colors.grey),
                          style: TextStyle(color: primaryText, fontSize: 15, fontWeight: FontWeight.w500),
                          items: _reportTypes.map((String value) => DropdownMenuItem<String>(value: value, child: Text(value))).toList(),
                          onChanged: (val) => setState(() => _selectedReportType = val!),
                        ),
                      ),
                      const SizedBox(height: 24),

                      // 🔥 Side-by-side Date Pickers (Popup Window)
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildLabel('From Date', primaryText),
                                _buildDateContainer(context, inputBgColor, borderColor, primaryText, true),
                              ],
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildLabel('To Date', primaryText),
                                _buildDateContainer(context, inputBgColor, borderColor, primaryText, false),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),

                      // File Format
                      _buildLabel('File Format', primaryText),
                      _buildDropdownContainer(
                        inputBgColor,
                        borderColor,
                        DropdownButton<String>(
                          value: _selectedFormat,
                          isExpanded: true,
                          dropdownColor: cardColor,
                          underline: const SizedBox(),
                          icon: const Icon(Icons.keyboard_arrow_down, color: Colors.grey),
                          style: TextStyle(color: primaryText, fontSize: 15, fontWeight: FontWeight.w500),
                          items: _formats.map((String value) => DropdownMenuItem<String>(value: value, child: Row(
                            children: [
                              Icon(
                                  value.contains('CSV') ? Icons.grid_on : value.contains('Excel') ? Icons.table_chart : Icons.picture_as_pdf,
                                  size: 18,
                                  color: value.contains('PDF') ? Colors.redAccent : Colors.green
                              ),
                              const SizedBox(width: 10),
                              Text(value),
                            ],
                          ))).toList(),
                          onChanged: (val) => setState(() => _selectedFormat = val!),
                        ),
                      ),
                      const SizedBox(height: 40),

                      // Export Button
                      SizedBox(
                        width: double.infinity,
                        height: 56,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF4A72FF),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                              elevation: 2,
                              shadowColor: const Color(0xFF4A72FF).withOpacity(0.5)
                          ),
                          onPressed: _isExporting ? null : _generateReport,
                          icon: _isExporting
                              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                              : const Icon(Icons.cloud_download_rounded, color: Colors.white, size: 22),
                          label: Text(
                            _isExporting ? 'Generating Document...' : 'Generate & Download Report',
                            style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold, letterSpacing: 0.5),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLabel(String text, Color color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10.0, left: 4),
      child: Text(text, style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: color.withOpacity(0.9))),
    );
  }

  Widget _buildDropdownContainer(Color bgColor, Color borderColor, Widget child) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: borderColor)
      ),
      child: child,
    );
  }

  // 🔥 Date Picker Button UI එක
  Widget _buildDateContainer(BuildContext context, Color bgColor, Color borderColor, Color primaryText, bool isFromDate) {
    DateTime? displayDate = isFromDate ? _startDate : _endDate;

    return InkWell(
      onTap: () => _selectDate(context, isFromDate),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: borderColor)
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              displayDate != null ? DateFormat('MMM dd, yyyy').format(displayDate) : 'Select Date',
              style: TextStyle(color: displayDate != null ? primaryText : Colors.grey.shade500, fontSize: 15, fontWeight: FontWeight.w500),
            ),
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(color: Colors.blueAccent.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
              child: const Icon(Icons.date_range, size: 18, color: Colors.blueAccent),
            ),
          ],
        ),
      ),
    );
  }
}