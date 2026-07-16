import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:excel/excel.dart' hide Border;
import 'package:universal_html/html.dart' as html;

class HrReportsScreen extends StatefulWidget {
  const HrReportsScreen({Key? key}) : super(key: key);

  @override
  State<HrReportsScreen> createState() => _HrReportsScreenState();
}

class _HrReportsScreenState extends State<HrReportsScreen> {
  String _selectedReportType = 'Leave Summary Report';
  String _selectedFormat = 'PDF Document (.pdf)';

  DateTime? _startDate;
  DateTime? _endDate;
  bool _isExporting = false;

  final List<String> _reportTypes = [
    'Leave Summary Report',
    'Attendance Logs Report',
    'Employee Master Directory'
  ];

  final List<String> _formats = [
    'Excel Format (.xlsx)',
    'PDF Document (.pdf)'
  ];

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
          if (_endDate != null && _endDate!.isBefore(_startDate!)) {
            _endDate = _startDate;
          }
        } else {
          _endDate = picked;
        }
      });
    }
  }

  // =========================================================================
  // 🔥 REAL REPORT GENERATION LOGIC
  // =========================================================================
  Future<void> _generateReport() async {
    if (_startDate == null || _endDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select both From and To dates!'), backgroundColor: Colors.redAccent),
      );
      return;
    }

    setState(() => _isExporting = true);

    try {
      List<List<String>> reportData = await _fetchDataForReport();

      if (reportData.length <= 1) {
        throw Exception("No records found for the selected date range.");
      }

      if (_selectedFormat.contains('PDF')) {
        await _generateAndDownloadPDF(reportData);
      } else {
        await _generateAndDownloadExcel(reportData);
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$_selectedReportType Exported Successfully!'),
          backgroundColor: Colors.green,
          duration: const Duration(seconds: 4),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceAll("Exception: ", "")), backgroundColor: Colors.redAccent),
      );
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  Future<List<List<String>>> _fetchDataForReport() async {
    List<List<String>> data = [];
    String startStr = DateFormat('yyyy-MM-dd').format(_startDate!);
    String endStr = DateFormat('yyyy-MM-dd').format(_endDate!);

    // 🔥 Users Collection එකෙන් ඔක්කොම නම් ටික කලින්ම අරන් තියාගන්නවා (Unknown අවුල 100% ක් හදන්න)
    var usersSnap = await FirebaseFirestore.instance.collection('users').get();
    Map<String, String> userNamesMap = {};
    for (var uDoc in usersSnap.docs) {
      String uid = uDoc.id;
      String empId = uDoc.data()['employeeId'] ?? '';
      String name = uDoc.data()['name'] ?? 'Unknown';

      userNamesMap[uid] = name;
      if (empId.isNotEmpty) {
        userNamesMap[empId] = name;
      }
    }

    if (_selectedReportType == 'Leave Summary Report') {
      data.add(['Employee Name', 'Leave Type', 'Start Date', 'End Date', 'Days', 'Status']);
      var snap = await FirebaseFirestore.instance.collection('leaves').get();

      for (var doc in snap.docs) {
        var leave = doc.data();
        String lDate = leave['startDate'] ?? leave['fromDate'] ?? '';
        String eDate = leave['endDate'] ?? leave['toDate'] ?? '';

        if (lDate.compareTo(startStr) >= 0 && lDate.compareTo(endStr) <= 0) {

          String totalDays = leave['totalDays']?.toString() ?? '';
          if (totalDays.isEmpty || totalDays == 'null') {
            if (lDate.isNotEmpty && eDate.isNotEmpty) {
              try {
                DateTime startD = DateTime.parse(lDate);
                DateTime endD = DateTime.parse(eDate);
                totalDays = (endD.difference(startD).inDays + 1).toString();
              } catch (e) {
                totalDays = '-';
              }
            } else {
              totalDays = '-';
            }
          }

          // 🔥 නම හරියටම ගන්නවා
          String uid = leave['userId'] ?? leave['uid'] ?? '';
          String empId = leave['employeeId'] ?? '';
          String empName = leave['name'] ?? leave['userName'] ?? leave['employeeName'] ?? '';

          if (empName.isEmpty || empName == 'Unknown' || empName == 'Unknown Employee') {
            if (uid.isNotEmpty && userNamesMap.containsKey(uid)) {
              empName = userNamesMap[uid]!;
            } else if (empId.isNotEmpty && userNamesMap.containsKey(empId)) {
              empName = userNamesMap[empId]!;
            } else {
              empName = 'Unknown';
            }
          }

          data.add([
            empName,
            leave['type'] ?? leave['leaveType'] ?? '-',
            lDate,
            eDate,
            totalDays,
            leave['status'] ?? 'Pending'
          ]);
        }
      }
    }
    else if (_selectedReportType == 'Attendance Logs Report') {
      data.add(['Date', 'Employee Name', 'Check In', 'Check Out', 'Status']);
      var snap = await FirebaseFirestore.instance.collection('attendance').get();
      for (var doc in snap.docs) {
        var att = doc.data();
        String aDate = att['date'] ?? '';
        if (aDate.compareTo(startStr) >= 0 && aDate.compareTo(endStr) <= 0) {

          // 🔥 Attendance එකෙත් නම හරියටම ගන්නවා
          String uid = att['userId'] ?? att['uid'] ?? '';
          String empId = att['employeeId'] ?? '';
          String empName = att['name'] ?? att['userName'] ?? att['employeeName'] ?? '';

          if (empName.isEmpty || empName == 'Unknown' || empName == 'Unknown Employee') {
            if (uid.isNotEmpty && userNamesMap.containsKey(uid)) {
              empName = userNamesMap[uid]!;
            } else if (empId.isNotEmpty && userNamesMap.containsKey(empId)) {
              empName = userNamesMap[empId]!;
            } else {
              empName = 'Unknown';
            }
          }

          data.add([
            aDate,
            empName,
            att['checkInTime'] ?? att['checkIn'] ?? '-',
            att['checkOutTime'] ?? att['checkOut'] ?? '-',
            att['status'] ?? 'Present'
          ]);
        }
      }
    }
    else if (_selectedReportType == 'Employee Master Directory') {
      data.add(['Employee Name', 'Email', 'Role', 'Status']);
      var snap = await FirebaseFirestore.instance.collection('users').get();
      for (var doc in snap.docs) {
        var user = doc.data();
        data.add([
          user['name'] ?? 'Unknown',
          user['email'] ?? '-',
          user['role'] ?? 'Employee',
          'Active'
        ]);
      }
    }
    return data;
  }

  Future<void> _generateAndDownloadPDF(List<List<String>> data) async {
    final pdf = pw.Document();
    String dateRange = "${DateFormat('MMM dd, yyyy').format(_startDate!)} - ${DateFormat('MMM dd, yyyy').format(_endDate!)}";

    pdf.addPage(
      pw.MultiPage(
        build: (pw.Context context) => [
          pw.Center(
              child: pw.Column(
                  children: [
                    // 🔥 "–" අයින් කරලා සාමාන්‍ය "-" (hyphen) එක දැම්මා, එතකොට 🗙 එන්නේ නෑ!
                    pw.Text('Staff Sync - Integrated Workplace Platform', style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold, color: PdfColors.blue900)),
                    pw.SizedBox(height: 4),
                    pw.Text('for BIG GROW LANKA', style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold, color: PdfColors.blue800)),
                    pw.SizedBox(height: 8),
                    pw.Text('Human Resources Department', style: const pw.TextStyle(fontSize: 14, color: PdfColors.grey700)),
                    pw.SizedBox(height: 20),
                    pw.Text(_selectedReportType, style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold)),
                    pw.SizedBox(height: 8),
                    pw.Text('Report Period: $dateRange', style: const pw.TextStyle(fontSize: 12, color: PdfColors.grey600)),
                    pw.SizedBox(height: 24),
                  ]
              )
          ),
          pw.TableHelper.fromTextArray(
            headers: data.first,
            data: data.sublist(1),
            headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: PdfColors.white),
            headerDecoration: const pw.BoxDecoration(color: PdfColors.blue800),
            rowDecoration: const pw.BoxDecoration(border: pw.Border(bottom: pw.BorderSide(color: PdfColors.grey300, width: 0.5))),
            cellAlignment: pw.Alignment.centerLeft,
            cellPadding: const pw.EdgeInsets.all(6),
          ),
        ],
      ),
    );

    await Printing.sharePdf(bytes: await pdf.save(), filename: '${_selectedReportType.replaceAll(' ', '_')}.pdf');
  }

  Future<void> _generateAndDownloadExcel(List<List<String>> data) async {
    var excel = Excel.createExcel();
    Sheet sheetObject = excel['Sheet1'];

    sheetObject.appendRow([TextCellValue('Staff Sync - Integrated Workplace Platform')]);
    sheetObject.appendRow([TextCellValue('for BIG GROW LANKA')]);
    sheetObject.appendRow([TextCellValue('Human Resources Department')]);
    sheetObject.appendRow([TextCellValue('')]);
    sheetObject.appendRow([TextCellValue(_selectedReportType)]);
    sheetObject.appendRow([TextCellValue("Period: ${DateFormat('yyyy-MM-dd').format(_startDate!)} to ${DateFormat('yyyy-MM-dd').format(_endDate!)}")]);
    sheetObject.appendRow([TextCellValue('')]);

    for (var row in data) {
      sheetObject.appendRow(row.map((e) => TextCellValue(e)).toList());
    }

    var fileBytes = excel.encode();
    if (fileBytes != null) {
      final blob = html.Blob([fileBytes]);
      final url = html.Url.createObjectUrlFromBlob(blob);
      final anchor = html.AnchorElement(href: url)
        ..setAttribute("download", "${_selectedReportType.replaceAll(' ', '_')}.xlsx")
        ..click();
      html.Url.revokeObjectUrl(url);
    }
  }

  // =========================================================================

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
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 700),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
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
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Reports & Exports', style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: primaryText)),
                          const SizedBox(height: 4),
                          Text('Generate and export organization data sheets safely.', style: TextStyle(fontSize: 14, color: secondaryText)),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                Container(
                  padding: const EdgeInsets.all(24),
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
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.settings_suggest, color: Colors.blueAccent, size: 22),
                          const SizedBox(width: 10),
                          Text('Export Configuration', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: primaryText)),
                        ],
                      ),
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 12),
                        child: Divider(),
                      ),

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
                      const SizedBox(height: 16),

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
                      const SizedBox(height: 16),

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
                                  value.contains('Excel') ? Icons.table_chart : Icons.picture_as_pdf,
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
                      const SizedBox(height: 24),

                      SizedBox(
                        width: double.infinity,
                        height: 52,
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
                            _isExporting ? 'Processing Data...' : 'Generate & Download Report',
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
      padding: const EdgeInsets.only(bottom: 8.0, left: 4),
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

  Widget _buildDateContainer(BuildContext context, Color bgColor, Color borderColor, Color primaryText, bool isFromDate) {
    DateTime? displayDate = isFromDate ? _startDate : _endDate;

    return InkWell(
      onTap: () => _selectDate(context, isFromDate),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: borderColor)
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                displayDate != null ? DateFormat('MMM dd, yyyy').format(displayDate) : 'Select Date',
                style: TextStyle(color: displayDate != null ? primaryText : Colors.grey.shade500, fontSize: 15, fontWeight: FontWeight.w500),
                overflow: TextOverflow.ellipsis,
              ),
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