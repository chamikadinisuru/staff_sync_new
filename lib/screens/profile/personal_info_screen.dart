import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';
import '../../providers/theme_provider.dart';
import '../../themes/app_theme.dart';

class PersonalInfoScreen extends StatefulWidget {
  const PersonalInfoScreen({Key? key}) : super(key: key);

  @override
  State<PersonalInfoScreen> createState() => _PersonalInfoScreenState();
}

class _PersonalInfoScreenState extends State<PersonalInfoScreen> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  User? user;
  Map<String, dynamic>? userDataMap; // 🔥 ක්‍රෑෂ් වෙන එක නවත්වන්න Map එකක් පාවිච්චි කළා
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchUserData();
  }

  Future<void> _fetchUserData() async {
    user = _auth.currentUser;
    if (user != null) {
      DocumentSnapshot doc = await FirebaseFirestore.instance.collection('users').doc(user!.uid).get();
      if (doc.exists) {
        // 🔥 සේෆ් විදිහට ඩේටා ටික Map එකකට කන්වර්ට් කරනවා
        userDataMap = doc.data() as Map<String, dynamic>?;
      }
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Scaffold(body: Center(child: CircularProgressIndicator()));

    final themeProvider = Provider.of<ThemeProvider>(context);
    bool isDarkMode = Theme.of(context).brightness == Brightness.dark;
    Color secondaryTextColor = isDarkMode ? AppColors.textSecondaryDark : AppColors.textSecondaryLight;

    // 🔥 ෆීල්ඩ් එක මිස් වෙලා නම් ක්‍රෑෂ් වෙන්නේ නෑ, 'N/A' කියලා වැටෙනවා
    String name = userDataMap?['name'] ?? 'N/A';
    String empId = userDataMap?['employeeId'] ?? 'N/A';
    String role = userDataMap?['role'] ?? 'N/A';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Personal Details'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          children: [
            // Profile Picture
            CircleAvatar(
              radius: 60,
              backgroundColor: isDarkMode ? AppColors.mainAccent.withOpacity(0.1) : AppColors.mainAccent.withOpacity(0.05),
              child: const Icon(Icons.person, size: 70, color: AppColors.mainAccent),
            ),
            const SizedBox(height: 16),
            Text(user?.email ?? '', style: TextStyle(color: secondaryTextColor)),
            const SizedBox(height: 32),

            // 🔥 Dark Mode Switch එක
            _buildThemeToggleTile(themeProvider),
            const SizedBox(height: 24),

            // User Info (Safe variables පාවිච්චි කරලා තියෙන්නේ)
            _buildInfoCard("Full Name", name, Icons.person_outline),
            _buildInfoCard("Employee ID", empId, Icons.badge_outlined),
            _buildInfoCard("Role", role, Icons.work_outline),
            _buildInfoCard("Password", "********", Icons.lock_outline),
          ],
        ),
      ),
    );
  }

  Widget _buildThemeToggleTile(ThemeProvider themeProvider) {
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 0),
      color: Theme.of(context).cardColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: Colors.blueGrey, width: 0.2)),
      child: SwitchListTile(
        title: const Text("Dark Mode", style: TextStyle(fontWeight: FontWeight.bold)),
        subtitle: const Text("Enable the deep indigo theme."),
        activeColor: AppColors.mainAccent,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        value: themeProvider.isDarkMode,
        onChanged: (value) {
          themeProvider.toggleTheme();
        },
        secondary: const CircleAvatar(
          backgroundColor: AppColors.cardDark,
          child: Icon(Icons.dark_mode_outlined, color: AppColors.textSecondaryDark),
        ),
      ),
    );
  }

  Widget _buildInfoCard(String label, String value, IconData icon) {
    bool isDarkMode = Theme.of(context).brightness == Brightness.dark;
    Color secondaryTextColor = isDarkMode ? AppColors.textSecondaryDark : AppColors.textSecondaryLight;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isDarkMode ? Colors.blueGrey.shade800 : Colors.blueGrey.shade100, width: 0.5),
        boxShadow: [
          BoxShadow(color: isDarkMode ? Colors.black.withOpacity(0.02) : Colors.black.withOpacity(0.01), blurRadius: 4, offset: const Offset(0, 2)),
        ],
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: isDarkMode ? Colors.blueGrey.withOpacity(0.1) : Colors.blueGrey.withOpacity(0.05),
            child: Icon(icon, color: Colors.blueGrey, size: 20),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: TextStyle(color: secondaryTextColor, fontSize: 12)),
                Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}