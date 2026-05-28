import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../themes/app_theme.dart'; // 🔥 Theme එක ඉම්පෝර්ට් කළා

class DeleteUserScreen extends StatelessWidget {
  const DeleteUserScreen({Key? key}) : super(key: key);

  // යූසර්ව මකන්න කලින් කන්ෆර්ම් කරන ෆන්ක්ෂන් එක
  Future<void> _deleteUser(BuildContext context, String docId, String name) async {
    bool confirm = await showDialog(
      context: context,
      builder: (context) {
        bool isDarkMode = Theme.of(context).brightness == Brightness.dark;
        Color primaryTextColor = isDarkMode ? AppColors.textPrimaryDark : AppColors.textPrimaryLight;
        Color secondaryTextColor = isDarkMode ? AppColors.textSecondaryDark : AppColors.textSecondaryLight;

        return AlertDialog(
          backgroundColor: Theme.of(context).cardColor, // 🔥 Dynamic Card Color
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text('Delete User', style: TextStyle(color: primaryTextColor, fontWeight: FontWeight.bold)),
          content: Text('Are you sure you want to delete $name?', style: TextStyle(color: secondaryTextColor)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Delete', style: TextStyle(color: Colors.white)),
            ),
          ],
        );
      },
    ) ?? false;

    if (confirm) {
      try {
        await FirebaseFirestore.instance.collection('users').doc(docId).delete();
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('User deleted successfully!'), backgroundColor: Colors.green));
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: Colors.redAccent));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    bool isDarkMode = Theme.of(context).brightness == Brightness.dark;
    Color primaryTextColor = isDarkMode ? AppColors.textPrimaryDark : AppColors.textPrimaryLight;
    Color secondaryTextColor = isDarkMode ? AppColors.textSecondaryDark : AppColors.textSecondaryLight;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor, // 🔥 Dynamic Background
      appBar: AppBar(
        title: Text('Delete Users', style: TextStyle(fontWeight: FontWeight.bold, color: primaryTextColor)),
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 0,
        iconTheme: IconThemeData(color: primaryTextColor),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('users').snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return Center(child: Text("No users found.", style: TextStyle(color: secondaryTextColor)));
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: snapshot.data!.docs.length,
            itemBuilder: (context, index) {
              var userDoc = snapshot.data!.docs[index];
              var user = userDoc.data() as Map<String, dynamic>;
              String docId = userDoc.id;
              String name = user['name'] ?? 'Unknown';
              String role = user['role'] ?? 'Employee';
              String empId = user['employeeId'] ?? 'No ID';
              String initial = name.isNotEmpty ? name[0].toUpperCase() : '?';

              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: Theme.of(context).cardColor, // 🔥 Dynamic Card Color
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: isDarkMode ? Colors.white10 : Colors.black.withOpacity(0.05)),
                  boxShadow: [BoxShadow(color: Colors.black.withOpacity(isDarkMode ? 0.2 : 0.02), blurRadius: 4, offset: const Offset(0, 2))],
                ),
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  leading: CircleAvatar(
                    backgroundColor: isDarkMode ? Colors.grey.shade800 : Colors.blueGrey.shade50,
                    child: Text(initial, style: TextStyle(color: primaryTextColor, fontWeight: FontWeight.bold)),
                  ),
                  title: Text(name, style: TextStyle(fontWeight: FontWeight.bold, color: primaryTextColor)),
                  subtitle: Text("$empId • $role", style: TextStyle(fontSize: 12, color: secondaryTextColor)),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                    onPressed: () => _deleteUser(context, docId, name),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}