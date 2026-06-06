import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart'; // 🔥 Firebase Auth එක Import කරා

class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({Key? key}) : super(key: key);

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  // Controllers
  final TextEditingController _currentPasswordController = TextEditingController();
  final TextEditingController _newPasswordController = TextEditingController();
  final TextEditingController _confirmPasswordController = TextEditingController();

  // State Variables
  bool _obscureCurrent = true;
  bool _obscureNew = true;
  bool _obscureConfirm = true;
  bool _isLoading = false; // 🔥 Loading state එක පාලනය කරන්න

  @override
  void dispose() {
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  // 🔥 Firebase Password Update Function එක
  Future<void> _updatePassword() async {
    final currentPassword = _currentPasswordController.text.trim();
    final newPassword = _newPasswordController.text.trim();
    final confirmPassword = _confirmPasswordController.text.trim();

    // 1. Basic Validation (හිස්ව තියෙනවද, පාස්වර්ඩ් සමානද බලනවා)
    if (currentPassword.isEmpty || newPassword.isEmpty || confirmPassword.isEmpty) {
      _showSnackBar('Please fill all fields', Colors.redAccent);
      return;
    }
    if (newPassword != confirmPassword) {
      _showSnackBar('New passwords do not match!', Colors.redAccent);
      return;
    }

    setState(() { _isLoading = true; }); // Loading පටන් ගන්නවා

    try {
      User? user = FirebaseAuth.instance.currentUser;

      if (user != null && user.email != null) {
        // 2. Re-authenticate (පරණ පාස්වර්ඩ් එක දීලා කන්ෆර්ම් කරනවා)
        AuthCredential credential = EmailAuthProvider.credential(
          email: user.email!,
          password: currentPassword,
        );
        await user.reauthenticateWithCredential(credential);

        // 3. Update Password (අලුත් එක අප්ඩේට් කරනවා)
        await user.updatePassword(newPassword);

        _showSnackBar('Password updated successfully! 🎉', Colors.green);

        if (!context.mounted) return;
        Navigator.pop(context); // වැඩේ හරි ගියාම පේජ් එකෙන් Back වෙනවා
      }
    } on FirebaseAuthException catch (e) {
      // 4. Error Handling (වැරදි පාස්වර්ඩ් දුන්නොත්)
      String errorMessage = 'An error occurred. Please try again.';
      if (e.code == 'wrong-password' || e.code == 'invalid-credential') {
        errorMessage = 'Your current password is incorrect.';
      } else if (e.code == 'weak-password') {
        errorMessage = 'The new password is too weak.';
      }
      _showSnackBar(errorMessage, Colors.redAccent);
    } catch (e) {
      _showSnackBar('Something went wrong.', Colors.redAccent);
    } finally {
      if (mounted) setState(() { _isLoading = false; }); // Loading නවත්තනවා
    }
  }

  // පොඩි මැසේජ් පෙන්නන්න හදපු ෆන්ක්ෂන් එක
  void _showSnackBar(String msg, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: const TextStyle(color: Colors.white)),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: isDarkMode ? Colors.white : Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Security & Password',
          style: TextStyle(
              color: isDarkMode ? Colors.white : Colors.black,
              fontWeight: FontWeight.bold
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Change Your Password',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: isDarkMode ? Colors.white : Colors.black,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'To ensure your account is safe, please enter your current password before setting a new one.',
              style: TextStyle(
                  color: isDarkMode ? Colors.grey.shade400 : Colors.grey.shade600,
                  fontSize: 14
              ),
            ),
            const SizedBox(height: 30),

            _buildPasswordField(
              controller: _currentPasswordController,
              hintText: 'Current Password',
              icon: Icons.lock_outline,
              obscureText: _obscureCurrent,
              isDarkMode: isDarkMode,
              onToggle: () => setState(() => _obscureCurrent = !_obscureCurrent),
            ),
            const SizedBox(height: 20),

            _buildPasswordField(
              controller: _newPasswordController,
              hintText: 'New Password',
              icon: Icons.restore,
              obscureText: _obscureNew,
              isDarkMode: isDarkMode,
              onToggle: () => setState(() => _obscureNew = !_obscureNew),
            ),
            const SizedBox(height: 20),

            _buildPasswordField(
              controller: _confirmPasswordController,
              hintText: 'Confirm New Password',
              icon: Icons.lock_clock_outlined,
              obscureText: _obscureConfirm,
              isDarkMode: isDarkMode,
              onToggle: () => setState(() => _obscureConfirm = !_obscureConfirm),
            ),
            const SizedBox(height: 30),

            // 🔥 Update Password Button එකට Function එක ලින්ක් කරා
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _updatePassword,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF3F63F6),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  disabledBackgroundColor: const Color(0xFF3F63F6).withOpacity(0.5),
                ),
                child: _isLoading
                    ? const SizedBox(
                    height: 24, width: 24,
                    child: CircularProgressIndicator(color: Colors.white, strokeWidth: 3)
                )
                    : const Text(
                  'Update Password',
                  style: TextStyle(fontSize: 16, color: Colors.white, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPasswordField({
    required TextEditingController controller,
    required String hintText,
    required IconData icon,
    required bool obscureText,
    required bool isDarkMode,
    required VoidCallback onToggle,
  }) {
    return TextFormField(
      controller: controller,
      obscureText: obscureText,
      style: TextStyle(color: isDarkMode ? Colors.white : Colors.black),
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: TextStyle(color: isDarkMode ? Colors.grey.shade500 : Colors.grey.shade600),
        prefixIcon: Icon(icon, color: isDarkMode ? Colors.grey.shade400 : Colors.grey.shade700),
        suffixIcon: IconButton(
          icon: Icon(
            obscureText ? Icons.visibility_off : Icons.visibility,
            color: isDarkMode ? Colors.grey.shade400 : Colors.grey.shade600,
          ),
          onPressed: onToggle,
        ),
        filled: true,
        fillColor: isDarkMode ? const Color(0xFF1E1E1E) : Colors.transparent,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: isDarkMode ? Colors.grey.shade700 : Colors.grey.shade400),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: isDarkMode ? Colors.grey.shade700 : Colors.grey.shade400),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Color(0xFF3F63F6), width: 2),
        ),
      ),
    );
  }
}