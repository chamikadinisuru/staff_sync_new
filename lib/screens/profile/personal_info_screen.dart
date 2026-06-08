import 'dart:convert';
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

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    bool isDarkMode = Theme.of(context).brightness == Brightness.dark;
    Color secondaryTextColor = isDarkMode ? AppColors.textSecondaryDark : AppColors.textSecondaryLight;

    // Web එකද Mobile එකද කියලා බලනවා
    double screenWidth = MediaQuery.of(context).size.width;
    bool isWebScreen = screenWidth >= 1100;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: !isWebScreen ? AppBar(
        title: const Text('Personal Details'),
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 0,
      ) : null,

      // 🔥 අලුතින් දාපු StreamBuilder එක (මේකෙන් හැමවෙලේම අලුත්ම ඩේටා ටික ඔටෝ ගන්නවා)
      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance.collection('users').doc(_auth.currentUser?.uid).snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData || !snapshot.data!.exists) {
            return const Center(child: Text("User data not found"));
          }

          var userDataMap = snapshot.data!.data() as Map<String, dynamic>;

          String name = userDataMap.containsKey('name') ? userDataMap['name'] : 'N/A';
          String empId = userDataMap.containsKey('employeeId') ? userDataMap['employeeId'] : 'N/A';
          String role = userDataMap.containsKey('role') ? userDataMap['role'] : 'N/A';
          String email = _auth.currentUser?.email ?? '';

          // 🔥 Base64 Image එක ගන්නවා
          String? profileImageBase64 = userDataMap.containsKey('profileImageBase64') ? userDataMap['profileImageBase64'] : null;

          ImageProvider? bgImage;
          if (profileImageBase64 != null && profileImageBase64.isNotEmpty) {
            try {
              bgImage = MemoryImage(base64Decode(profileImageBase64));
            } catch (e) {
              print("Error decoding base64: $e");
            }
          }

          return SingleChildScrollView(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 600), // Web එකේ මැදට කරන්න
                child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    children: [
                      if (isWebScreen) const SizedBox(height: 20),

                      // 🔥 Profile Picture (අලුත් පින්තූරේ පෙනෙයි)
                      CircleAvatar(
                        radius: 60,
                        backgroundColor: isDarkMode ? AppColors.mainAccent.withOpacity(0.1) : AppColors.mainAccent.withOpacity(0.05),
                        backgroundImage: bgImage,
                        child: bgImage == null
                            ? const Icon(Icons.person, size: 70, color: AppColors.mainAccent)
                            : null,
                      ),
                      const SizedBox(height: 16),
                      Text(email, style: TextStyle(color: secondaryTextColor, fontSize: 14)),
                      const SizedBox(height: 40),

                      _buildThemeToggleTile(themeProvider, isDarkMode),
                      const SizedBox(height: 24),

                      _buildInfoCard("Full Name", name, Icons.person_outline, isDarkMode, secondaryTextColor),
                      _buildInfoCard("Employee ID", empId, Icons.badge_outlined, isDarkMode, secondaryTextColor),
                      _buildInfoCard("Role", role, Icons.work_outline, isDarkMode, secondaryTextColor),
                      _buildInfoCard("Password", "********", Icons.lock_outline, isDarkMode, secondaryTextColor),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildThemeToggleTile(ThemeProvider themeProvider, bool isDarkMode) {
    return Card(
      elevation: isDarkMode ? 2 : 0,
      margin: EdgeInsets.zero,
      color: Theme.of(context).cardColor,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: isDarkMode ? Colors.white10 : Colors.black.withOpacity(0.05))
      ),
      child: SwitchListTile(
        title: const Text("Dark Mode", style: TextStyle(fontWeight: FontWeight.bold)),
        subtitle: const Text("Enable the deep indigo theme.", style: TextStyle(fontSize: 12)),
        activeColor: AppColors.mainAccent,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        value: themeProvider.isDarkMode,
        onChanged: (value) {
          themeProvider.toggleTheme();
        },
        secondary: CircleAvatar(
          backgroundColor: isDarkMode ? Colors.white10 : Colors.blueGrey.withOpacity(0.1),
          child: Icon(Icons.dark_mode_outlined, color: isDarkMode ? AppColors.mainAccent : Colors.blueGrey),
        ),
      ),
    );
  }

  Widget _buildInfoCard(String label, String value, IconData icon, bool isDarkMode, Color secondaryTextColor) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isDarkMode ? Colors.white10 : Colors.black.withOpacity(0.05)),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(isDarkMode ? 0.2 : 0.02), blurRadius: 4, offset: const Offset(0, 2)),
        ],
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: isDarkMode ? Colors.white10 : Colors.blueGrey.withOpacity(0.1),
            child: Icon(icon, color: isDarkMode ? Colors.grey.shade400 : Colors.blueGrey, size: 20),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: TextStyle(color: secondaryTextColor, fontSize: 12)),
                const SizedBox(height: 4),
                Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}