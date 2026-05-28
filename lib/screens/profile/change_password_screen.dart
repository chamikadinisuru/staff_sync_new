import 'package:flutter/material.dart';
import '../../themes/app_theme.dart';

class ChangePasswordScreen extends StatelessWidget {
  const ChangePasswordScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    bool isDarkMode = Theme.of(context).brightness == Brightness.dark;
    Color primaryTextColor = isDarkMode ? AppColors.textPrimaryDark : AppColors.textPrimaryLight;
    Color secondaryTextColor = isDarkMode ? AppColors.textSecondaryDark : AppColors.textSecondaryLight;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text('Security & Password', style: TextStyle(fontWeight: FontWeight.bold, color: primaryTextColor)),
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 0,
        iconTheme: IconThemeData(color: primaryTextColor),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Change Your Password', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: primaryTextColor)),
            const SizedBox(height: 8),
            Text('To ensure your account is safe, please enter your current password before setting a new one.', style: TextStyle(color: secondaryTextColor, fontSize: 14)),
            const SizedBox(height: 32),

            _buildTextField(context, 'Current Password', Icons.lock_outline),
            const SizedBox(height: 16),
            _buildTextField(context, 'New Password', Icons.lock_reset),
            const SizedBox(height: 16),
            _buildTextField(context, 'Confirm New Password', Icons.lock_clock_outlined),
            const SizedBox(height: 32),

            SizedBox(
              width: double.infinity,
              height: 55,
              child: ElevatedButton(
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Password logic not connected yet')));
                },
                child: const Text('Update Password', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTextField(BuildContext context, String hint, IconData icon) {
    bool isDarkMode = Theme.of(context).brightness == Brightness.dark;
    return TextField(
      obscureText: true,
      style: TextStyle(color: isDarkMode ? AppColors.textPrimaryDark : AppColors.textPrimaryLight),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(color: isDarkMode ? AppColors.textSecondaryDark : AppColors.textSecondaryLight),
        prefixIcon: Icon(icon, color: isDarkMode ? Colors.grey.shade500 : Colors.grey),
        suffixIcon: Icon(Icons.visibility_off, color: isDarkMode ? Colors.grey.shade500 : Colors.grey),
        filled: true,
        fillColor: Theme.of(context).cardColor,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: isDarkMode ? Colors.white10 : Colors.black12)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: isDarkMode ? Colors.white10 : Colors.black12)),
      ),
    );
  }
}