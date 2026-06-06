import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:intl/intl.dart';
import '../../themes/app_theme.dart';

class GenerateQRScreen extends StatelessWidget {
  const GenerateQRScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    String todayDate = DateFormat('yyyy-MM-dd').format(DateTime.now());

    // 🔥 මෙන්න මේ කෑල්ල තමයි අලුතින් හැදුවේ (Scanner එක හොයන විදිහටම හැදුවා)
    String qrData = "STAFF_SYNC_$todayDate";

    bool isDarkMode = Theme.of(context).brightness == Brightness.dark;
    Color primaryTextColor = isDarkMode ? AppColors.textPrimaryDark : AppColors.textPrimaryLight;
    Color secondaryTextColor = isDarkMode ? AppColors.textSecondaryDark : AppColors.textSecondaryLight;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text('Daily QR Code', style: TextStyle(fontWeight: FontWeight.bold, color: primaryTextColor)),
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 0,
        iconTheme: IconThemeData(color: primaryTextColor),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.qr_code_scanner, size: 60, color: AppColors.mainAccent),
              const SizedBox(height: 16),
              Text('Scan to Mark Attendance', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: primaryTextColor)),
              const SizedBox(height: 8),
              Text(
                'This QR code is valid for today only. It will automatically expire at midnight.',
                textAlign: TextAlign.center,
                style: TextStyle(color: secondaryTextColor, fontSize: 14),
              ),
              const SizedBox(height: 40),

              // 🔥 QR Code Container
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(color: isDarkMode ? Colors.black.withOpacity(0.5) : Colors.black.withOpacity(0.1), blurRadius: 20, offset: const Offset(0, 10))
                  ],
                ),
                child: QrImageView(
                  data: qrData, // 🔥 හදපු අලුත් Data එක මෙතනට දුන්නා
                  version: QrVersions.auto,
                  size: 250.0,
                  backgroundColor: Colors.white,
                  foregroundColor: Colors.black,
                ),
              ),
              const SizedBox(height: 32),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                decoration: BoxDecoration(
                  color: AppColors.mainAccent.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text('Date: $todayDate', style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.mainAccent, fontSize: 16)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}