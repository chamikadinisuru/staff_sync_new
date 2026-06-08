import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'add_user_screen.dart';
import 'delete_user_screen.dart';
import '../../themes/app_theme.dart';

class ManageUsersScreen extends StatelessWidget {
  const ManageUsersScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    bool isDarkMode = Theme.of(context).brightness == Brightness.dark;
    Color primaryTextColor = isDarkMode ? AppColors.textPrimaryDark : AppColors.textPrimaryLight;
    Color secondaryTextColor = isDarkMode ? AppColors.textSecondaryDark : AppColors.textSecondaryLight;

    // 🔥 Web ද Mobile ද කියලා අඳුරගන්නවා
    double screenWidth = MediaQuery.of(context).size.width;
    bool isWebScreen = screenWidth >= 1100;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      // 🚨 Web එකේදී AppBar එක ඕනේ නෑ (Main Dashboard එකේ Header එක තියෙන නිසා)
      appBar: !isWebScreen ? AppBar(
        title: Text('Manage Users', style: TextStyle(fontWeight: FontWeight.bold, color: primaryTextColor)),
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 0,
        iconTheme: IconThemeData(color: primaryTextColor),
      ) : null,

      body: SingleChildScrollView(
        // 🔥 Web එකේදී Content එක මැදට ගන්න Center > ConstrainedBox පාවිච්චි කරනවා
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 800), // උපරිම පළල 800යි
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (isWebScreen) const SizedBox(height: 20), // Web එකට උඩින් පොඩි ඉඩක්

                  // 🔥 Action Buttons
                  _buildActionCard(context, 'Add New User', 'Create a new employee account', Icons.person_add, Colors.green, () {
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const AddUserScreen()));
                  }),
                  _buildActionCard(context, 'Delete / Remove Users', 'Remove an employee from the system', Icons.person_remove, Colors.redAccent, () {
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const DeleteUserScreen()));
                  }),

                  const SizedBox(height: 32),
                  Text('Current System Users', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: primaryTextColor)),
                  const SizedBox(height: 16),

                  // 🔥 Users List
                  StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance.collection('users').snapshots(),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
                      if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                        return Text("No users found.", style: TextStyle(color: secondaryTextColor));
                      }

                      return ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: snapshot.data!.docs.length,
                        itemBuilder: (context, index) {
                          var user = snapshot.data!.docs[index].data() as Map<String, dynamic>;
                          String name = user['name'] ?? 'Unknown';
                          String initial = name.isNotEmpty ? name[0].toUpperCase() : '?';

                          return Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            decoration: BoxDecoration(
                              color: Theme.of(context).cardColor,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: isDarkMode ? Colors.white10 : Colors.black.withOpacity(0.05)),
                            ),
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: isDarkMode ? Colors.grey.shade800 : Colors.blueGrey.shade50,
                                child: Text(initial, style: TextStyle(color: primaryTextColor, fontWeight: FontWeight.bold)),
                              ),
                              title: Text(name, style: TextStyle(fontWeight: FontWeight.bold, color: primaryTextColor)),
                              subtitle: Text("${user['email']}\nID: ${user['employeeId']} | Role: ${user['role']}", style: TextStyle(fontSize: 12, color: secondaryTextColor)),
                              isThreeLine: true,
                            ),
                          );
                        },
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildActionCard(BuildContext context, String title, String subtitle, IconData icon, Color iconColor, VoidCallback onTap) {
    bool isDarkMode = Theme.of(context).brightness == Brightness.dark;
    Color primaryTextColor = isDarkMode ? AppColors.textPrimaryDark : AppColors.textPrimaryLight;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: isDarkMode ? Colors.white10 : Colors.black.withOpacity(0.05)),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 8, offset: const Offset(0, 3))],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: iconColor.withOpacity(0.1), shape: BoxShape.circle),
              child: Icon(icon, color: iconColor),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: primaryTextColor)),
                  const SizedBox(height: 4),
                  Text(subtitle, style: const TextStyle(fontSize: 12, color: Colors.grey)),
                ],
              ),
            ),
            Icon(Icons.arrow_forward_ios, size: 16, color: isDarkMode ? Colors.grey.shade600 : Colors.grey.shade400),
          ],
        ),
      ),
    );
  }
}