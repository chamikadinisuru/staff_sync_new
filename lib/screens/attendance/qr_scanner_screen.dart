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
    detectionSpeed: DetectionSpeed.normal,
    facing: CameraFacing.back,
  );

  @override
  void dispose() {
    cameraController.dispose();
    super.dispose();
  }

  Future<void> _markAttendance(String qrData) async {
    if (isProcessing) return;

    // 🔥 දිනපතා වෙනස් වන QR ලොජික් එක
    String todayDate = DateFormat('yyyy-MM-dd').format(DateTime.now());
    String expectedQR = "STAFF_SYNC_$todayDate";

    // QR එක අද දවසට අදාල එක නෙවෙයි නම් Expired කියනවා
    if (qrData != expectedQR) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Invalid or Expired QR Code!"), backgroundColor: Colors.red)
      );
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
          ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text("You have already checked in today!"), backgroundColor: Colors.orange)
          );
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
          ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text("Check-In Successful!"), backgroundColor: Colors.green)
          );
          Navigator.pop(context);
        }
      } else {
        // --- CHECK OUT LOGIC ---
        DocumentSnapshot doc = await attendanceRef.get();
        if (!doc.exists) {
          ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text("Please Check-In first!"), backgroundColor: Colors.red)
          );
        } else {
          var data = doc.data() as Map<String, dynamic>;
          if (data.containsKey('checkOutTime')) {
            ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text("You have already checked out!"), backgroundColor: Colors.orange)
            );
          } else {
            await attendanceRef.update({
              'checkOutTime': currentTime,
            });

            if (!mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text("Check-Out Successful!"), backgroundColor: Colors.green)
            );
            Navigator.pop(context);
          }
        }
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error: ${e.toString()}"), backgroundColor: Colors.red)
      );
    } finally {
      if (mounted) setState(() { isProcessing = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isCheckIn ? 'Scan to Check-In' : 'Scan to Check-Out', style: const TextStyle(color: Colors.white)),
        backgroundColor: const Color(0xFF0D253F),
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            color: Colors.white,
            icon: const Icon(Icons.flash_on),
            iconSize: 28.0,
            onPressed: () => cameraController.toggleTorch(),
          ),
          IconButton(
            color: Colors.white,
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
                border: Border.all(color: Colors.greenAccent, width: 4),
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
                decoration: BoxDecoration(color: Colors.black87, borderRadius: BorderRadius.circular(8)),
                child: Text(
                  isProcessing ? "Processing..." : "Align QR code within the frame",
                  style: const TextStyle(color: Colors.white, fontSize: 16),
                ),
              ),
            ),
          )
        ],
      ),
    );
  }
}