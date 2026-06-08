import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';

import '../../services/auth_service.dart';
import '../auth/login_screen.dart';
import 'personal_info_screen.dart';
import 'change_password_screen.dart';
import 'help_support_screen.dart';
import '../../themes/app_theme.dart';

class ProfileScreen extends StatefulWidget {
  // 🔥 Dashboard එකෙන් එවන Navigation Function එක ගන්න Variable එකක් හැදුවා
  final Function(Widget, String)? onOpenSubPage;

  const ProfileScreen({Key? key, this.onOpenSubPage}) : super(key: key);

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String userName = "Loading...";
  String userEmail = "";
  String userRole = "";
  String? profileImageBase64;
  bool _isImageUploading = false;

  @override
  void initState() {
    super.initState();
    _fetchUserData();
  }

  Future<void> _fetchUserData() async {
    User? user = _auth.currentUser;
    if (user != null) {
      DocumentSnapshot doc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
      if (doc.exists && mounted) {
        setState(() {
          userName = doc['name'] ?? "User";
          userEmail = user.email ?? "";
          userRole = doc['role'] ?? "Employee";

          profileImageBase64 = (doc.data() as Map<String, dynamic>).containsKey('profileImageBase64')
              ? doc['profileImageBase64']
              : null;
        });
      }
    }
  }

  Future<void> _pickAndUploadImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 30,
        maxWidth: 400,
        maxHeight: 400
    );

    if (pickedFile == null) return;

    setState(() => _isImageUploading = true);

    try {
      User? user = _auth.currentUser;
      if (user == null) return;

      Uint8List imageBytes = await pickedFile.readAsBytes();
      String base64String = base64Encode(imageBytes);

      await FirebaseFirestore.instance.collection('users').doc(user.uid).update({
        'profileImageBase64': base64String,
      });

      setState(() {
        profileImageBase64 = base64String;
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Profile photo updated successfully! 🎉"), backgroundColor: Colors.green),
      );
    } catch (e) {
      print("Upload Error: $e");
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Failed to save image."), backgroundColor: Colors.redAccent),
      );
    } finally {
      if (mounted) setState(() => _isImageUploading = false);
    }
  }

  // 🔥 අලුත් Navigation ලොජික් එක (Web නම් Sidebar එකට යවනවා, Mobile නම් Full Screen යවනවා)
  void _navigate(Widget screen, String title) {
    if (MediaQuery.of(context).size.width >= 1100 && widget.onOpenSubPage != null) {
      widget.onOpenSubPage!(screen, title); // Web Nested Navigation
    } else {
      Navigator.push(context, MaterialPageRoute(builder: (_) => screen)); // Mobile Full Screen
    }
  }

  @override
  Widget build(BuildContext context) {
    bool isDarkMode = Theme.of(context).brightness == Brightness.dark;
    Color primaryTextColor = isDarkMode ? AppColors.textPrimaryDark : AppColors.textPrimaryLight;
    Color secondaryTextColor = isDarkMode ? AppColors.textSecondaryDark : AppColors.textSecondaryLight;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: MediaQuery.of(context).size.width < 1100 ? AppBar(
        title: Text('My Profile', style: TextStyle(fontWeight: FontWeight.bold, color: primaryTextColor)),
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 0,
        iconTheme: IconThemeData(color: primaryTextColor),
      ) : null,

      body: SingleChildScrollView(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                children: [
                  if (MediaQuery.of(context).size.width >= 1100)
                    const SizedBox(height: 20),

                  Center(
                    child: GestureDetector(
                      onTap: _isImageUploading ? null : _pickAndUploadImage,
                      child: Stack(
                        children: [
                          CircleAvatar(
                            radius: 50,
                            backgroundColor: isDarkMode ? AppColors.mainAccent.withOpacity(0.1) : Colors.blue.shade50,
                            backgroundImage: profileImageBase64 != null
                                ? MemoryImage(base64Decode(profileImageBase64!))
                                : null,
                            child: profileImageBase64 == null
                                ? const Icon(Icons.person, size: 50, color: AppColors.mainAccent)
                                : null,
                          ),
                          if (_isImageUploading)
                            Container(
                              width: 100,
                              height: 100,
                              decoration: BoxDecoration(color: Colors.black.withOpacity(0.5), shape: BoxShape.circle),
                              child: const Center(child: CircularProgressIndicator(color: Colors.white)),
                            ),
                          Positioned(
                            bottom: 0,
                            right: 0,
                            child: Container(
                              padding: const EdgeInsets.all(4),
                              decoration: const BoxDecoration(color: AppColors.mainAccent, shape: BoxShape.circle),
                              child: const Icon(Icons.camera_alt, color: Colors.white, size: 16),
                            ),
                          )
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(userName, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: primaryTextColor)),
                  const SizedBox(height: 4),
                  Text("${userRole.toUpperCase()} | $userEmail", style: TextStyle(fontSize: 13, color: secondaryTextColor)),
                  const SizedBox(height: 32),

                  // 🔥 කලින් Navigator.push වෙනුවට අපි අලුතින් හදපු _navigate function එක දානවා
                  _buildMenuTile(context, 'Personal Information', Icons.person_outline, () {
                    _navigate(const PersonalInfoScreen(), 'Personal Information');
                  }),
                  _buildMenuTile(context, 'Security & Passwords', Icons.lock_outline, () {
                    _navigate(const ChangePasswordScreen(), 'Change Password');
                  }),
                  _buildMenuTile(context, 'Help & Support', Icons.help_outline, () {
                    _navigate(const HelpSupportScreen(), 'Help & Support');
                  }),

                  const SizedBox(height: 24),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.redAccent,
                      side: const BorderSide(color: Colors.redAccent),
                      minimumSize: const Size(double.infinity, 50),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: () async {
                      await AuthService().signOut();
                      if (!context.mounted) return;
                      Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => const LoginScreen()), (route) => false);
                    },
                    icon: const Icon(Icons.logout),
                    label: const Text('Logout', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMenuTile(BuildContext context, String title, IconData icon, VoidCallback onTap) {
    bool isDarkMode = Theme.of(context).brightness == Brightness.dark;
    Color primaryTextColor = isDarkMode ? AppColors.textPrimaryDark : AppColors.textPrimaryLight;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isDarkMode ? Colors.white10 : Colors.black.withOpacity(0.05)),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 5, offset: const Offset(0, 2))],
      ),
      child: ListTile(
        leading: Icon(icon, color: AppColors.mainAccent),
        title: Text(title, style: TextStyle(fontWeight: FontWeight.w600, color: primaryTextColor)),
        trailing: Icon(Icons.arrow_forward_ios, size: 16, color: isDarkMode ? Colors.grey.shade600 : Colors.grey.shade400),
        onTap: onTap,
      ),
    );
  }
}