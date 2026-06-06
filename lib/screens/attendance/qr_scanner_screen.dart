import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';

class AttendanceQRScreen extends StatefulWidget {
  final bool isCheckIn;
  const AttendanceQRScreen({Key? key, required this.isCheckIn}) : super(key: key);

  @override
  State<AttendanceQRScreen> createState() => _AttendanceQRScreenState();
}

class _AttendanceQRScreenState extends State<AttendanceQRScreen> {
  bool isProcessing = false;

  final MobileScannerController cameraController = MobileScannerController(
    facing: CameraFacing.back,
  );

  @override
  void dispose() {
    cameraController.dispose();
    super.dispose();
  }

  Future<void> _markAttendance(String qrData) async {
    if (isProcessing) return;

    // 🔥 ස්කෑන් වුණ කෝඩ් එකේ අමතර හිස්තැන් (Spaces) තියෙනවා නම් අයින් කරනවා
    String scannedCode = qrData.trim();

    // අද දවසට අදාල QR කේතය මොකක්ද කියලා හදාගන්නවා
    String todayDate = DateFormat('yyyy-MM-dd').format(DateTime.now());
    String expectedQR = "STAFF_SYNC_$todayDate";

    // 🔴 මේකෙන් Console එකේ පෙන්වයි ඇත්තටම මොකක්ද ස්කෑන් වුණේ කියලා (Error එක හොයාගන්න ලේසියි)
    print("------------------------------------------------");
    print("Scanned QR  : '$scannedCode'");
    print("Expected QR : '$expectedQR'");
    print("------------------------------------------------");

    // QR එක අද දවසට අදාල එක නෙවෙයි නම් Expired කියනවා
    if (scannedCode != expectedQR) {
      _showSnackBar("Invalid or Expired QR Code!", Colors.redAccent);
      await Future.delayed(const Duration(seconds: 2));
      return;
    }

    setState(() { isProcessing = true; });

    try {
      User? user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      String currentTime = DateFormat('hh:mm a').format(DateTime.now());

      DocumentReference attendanceRef = FirebaseFirestore.instance
          .collection('attendance')
          .doc('${user.uid}_$todayDate');

      if (widget.isCheckIn) {
        // --- CHECK IN LOGIC ---
        DocumentSnapshot doc = await attendanceRef.get();
        if (doc.exists) {
          _showSnackBar("You have already checked in today!", Colors.orange);
        } else {
          DocumentSnapshot userDoc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
          String empName = userDoc['name'] ?? 'Employee';
          String empId = userDoc['employeeId'] ?? '';

          await attendanceRef.set({
            'userId': user.uid,
            'name': empName,
            'employeeId': empId,
            'date': todayDate,
            'checkInTime': currentTime,
            'timestamp': FieldValue.serverTimestamp(),
          });

          if (!mounted) return;
          _showSnackBar("Check-In Successful!", Colors.green);
          Navigator.pop(context);
        }
      } else {
        // --- CHECK OUT LOGIC ---
        DocumentSnapshot doc = await attendanceRef.get();
        if (!doc.exists) {
          _showSnackBar("Please Check-In first!", Colors.redAccent);
        } else {
          var data = doc.data() as Map<String, dynamic>;
          if (data.containsKey('checkOutTime')) {
            _showSnackBar("You have already checked out!", Colors.orange);
          } else {
            await attendanceRef.update({
              'checkOutTime': currentTime,
            });

            if (!mounted) return;
            _showSnackBar("Check-Out Successful!", Colors.green);
            Navigator.pop(context);
          }
        }
      }
    } catch (e) {
      if (!mounted) return;
      _showSnackBar("Error: ${e.toString()}", Colors.redAccent);
    } finally {
      if (mounted) setState(() { isProcessing = false; });
    }
  }

  void _showSnackBar(String msg, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(msg, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          backgroundColor: color,
          behavior: SnackBarBehavior.floating,
        )
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDarkMode ? Colors.white : Colors.black;
    final iconColor = isDarkMode ? Colors.white : Colors.black87;

    return Scaffold(
      appBar: AppBar(
        title: Text(
            widget.isCheckIn ? 'Scan to Check-In' : 'Scan to Check-Out',
            style: TextStyle(color: textColor, fontWeight: FontWeight.bold)
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: IconThemeData(color: iconColor),
        actions: [
          IconButton(
            color: iconColor,
            icon: const Icon(Icons.flash_on),
            iconSize: 28.0,
            onPressed: () => cameraController.toggleTorch(),
          ),
          IconButton(
            color: iconColor,
            icon: const Icon(Icons.flip_camera_ios),
            iconSize: 28.0,
            onPressed: () => cameraController.switchCamera(),
          ),
        ],
      ),
      body: Stack(
        children: [
          MobileScanner(
            controller: cameraController,
            onDetect: (capture) {
              final List<Barcode> barcodes = capture.barcodes;
              if (barcodes.isNotEmpty) {
                final String code = barcodes.first.rawValue ?? "";
                if (code.isNotEmpty && !isProcessing) {
                  _markAttendance(code);
                }
              }
            },
          ),
          Center(
            child: Container(
              width: 250,
              height: 250,
              decoration: BoxDecoration(
                border: Border.all(
                    color: widget.isCheckIn ? Colors.greenAccent : Colors.orangeAccent,
                    width: 4
                ),
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
          Positioned(
            bottom: 50,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                    color: isDarkMode ? Colors.black87 : Colors.white.withOpacity(0.9),
                    borderRadius: BorderRadius.circular(8),
                    boxShadow: [
                      const BoxShadow(color: Colors.black26, blurRadius: 4, spreadRadius: 1)
                    ]
                ),
                child: Text(
                  isProcessing ? "Processing..." : "Align QR code within the frame",
                  style: TextStyle(
                      color: isDarkMode ? Colors.white : Colors.black,
                      fontSize: 16,
                      fontWeight: FontWeight.w500
                  ),
                ),
              ),
            ),
          )
        ],
      ),
    );
  }
}