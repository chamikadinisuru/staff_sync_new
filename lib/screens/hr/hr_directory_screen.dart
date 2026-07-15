import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class HrDirectoryScreen extends StatefulWidget {
  const HrDirectoryScreen({Key? key}) : super(key: key);

  @override
  State<HrDirectoryScreen> createState() => _HrDirectoryScreenState();
}

class _HrDirectoryScreenState extends State<HrDirectoryScreen> {
  String searchQuery = "";

  String _generateRandomPassword([int length = 8]) {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789';
    final rnd = Random();
    return String.fromCharCodes(Iterable.generate(length, (_) => chars.codeUnitAt(rnd.nextInt(chars.length))));
  }

  String _generateEmpId() {
    return 'EMP-${1000 + Random().nextInt(9000)}';
  }

  void _showAddEmployeeDialog() {
    TextEditingController nameController = TextEditingController();
    TextEditingController emailController = TextEditingController();

    String empId = _generateEmpId();
    String tempPassword = _generateRandomPassword();

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
            builder: (context, setState) {
              bool isDark = Theme.of(context).brightness == Brightness.dark;
              Color bgColor = isDark ? const Color(0xFF1E1E2C) : Colors.white;
              Color fieldColor = isDark ? const Color(0xFF2A2A3D) : Colors.grey.shade100;
              Color textColor = isDark ? Colors.white : Colors.black;

              return Dialog(
                backgroundColor: bgColor,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                child: Container(
                  width: 450,
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Add New Staff User', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: textColor)),
                      const SizedBox(height: 24),
                      _buildLabel('Employee ID (Auto-Generated)', textColor),
                      _buildReadOnlyField(empId, fieldColor, textColor),
                      const SizedBox(height: 16),
                      _buildLabel('Full Name', textColor),
                      TextField(
                        controller: nameController,
                        style: TextStyle(color: textColor),
                        decoration: _inputDecoration('e.g. John Doe', fieldColor, textColor),
                      ),
                      const SizedBox(height: 16),
                      _buildLabel('Email Address', textColor),
                      TextField(
                        controller: emailController,
                        keyboardType: TextInputType.emailAddress,
                        style: TextStyle(color: textColor),
                        decoration: _inputDecoration('example@gmail.com', fieldColor, textColor),
                      ),
                      const SizedBox(height: 16),
                      _buildLabel('System Role', textColor),
                      _buildReadOnlyField('Employee', fieldColor, textColor),
                      const SizedBox(height: 16),
                      _buildLabel('Temporary Password (Auto-Generated)', textColor),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        decoration: BoxDecoration(color: fieldColor, borderRadius: BorderRadius.circular(8)),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(tempPassword, style: TextStyle(color: textColor, fontSize: 15, letterSpacing: 1.5)),
                            GestureDetector(
                              onTap: () => setState(() => tempPassword = _generateRandomPassword()),
                              child: const Icon(Icons.refresh, color: Colors.grey, size: 20),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 32),
                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF4A72FF),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                          onPressed: () async {
                            if (nameController.text.isNotEmpty && emailController.text.isNotEmpty) {
                              await FirebaseFirestore.instance.collection('users').add({
                                'name': nameController.text.trim(),
                                'email': emailController.text.trim(),
                                'empId': empId,
                                'role': 'Employee',
                                'tempPassword': tempPassword,
                                'createdAt': FieldValue.serverTimestamp(),
                                'profileImageBase64': '',
                              });
                              Navigator.pop(context);
                              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('User Registered Successfully!'), backgroundColor: Colors.green));
                            }
                          },
                          child: const Text('Register & Save User', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }
        );
      },
    );
  }

  Widget _buildLabel(String text, Color color) => Padding(padding: const EdgeInsets.only(bottom: 8.0), child: Text(text, style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: color.withOpacity(0.9))));

  Widget _buildReadOnlyField(String text, Color bgColor, Color textColor) => Container(width: double.infinity, padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14), decoration: BoxDecoration(color: bgColor, borderRadius: BorderRadius.circular(8)), child: Text(text, style: TextStyle(color: textColor, fontSize: 15)));

  InputDecoration _inputDecoration(String hint, Color bgColor, Color hintColor) => InputDecoration(hintText: hint, hintStyle: TextStyle(color: hintColor.withOpacity(0.4)), filled: true, fillColor: bgColor, contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14), border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none));

  @override
  Widget build(BuildContext context) {
    bool isDark = Theme.of(context).brightness == Brightness.dark;
    Color primaryText = isDark ? Colors.white : Colors.black;
    Color secondaryText = isDark ? Colors.grey.shade400 : Colors.grey.shade600;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('users').snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
          if (!snapshot.hasData) return Center(child: Text('No users found.', style: TextStyle(color: secondaryText)));

          var filteredUsers = snapshot.data!.docs.where((doc) {
            var data = doc.data() as Map<String, dynamic>;
            String name = (data['name'] ?? '').toString().toLowerCase();
            String empId = (data['empId'] ?? '').toString().toLowerCase();
            return name.contains(searchQuery) || empId.contains(searchQuery);
          }).toList();

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(24.0),
                child: Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: TextField(
                        onChanged: (value) => setState(() => searchQuery = value.toLowerCase()),
                        decoration: InputDecoration(
                          hintText: 'Search by Name or EMP ID...',
                          prefixIcon: Icon(Icons.search, color: secondaryText),
                          filled: true,
                          fillColor: isDark ? const Color(0xFF1E1E2C) : Colors.grey.shade200,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                        ),
                      ),
                    ),
                    const SizedBox(width: 24),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      decoration: BoxDecoration(
                          color: const Color(0xFF4A72FF).withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFF4A72FF).withOpacity(0.3))
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.people_alt, color: Color(0xFF4A72FF), size: 20),
                          const SizedBox(width: 8),
                          Text('Total Staff: ${filteredUsers.length}', style: const TextStyle(color: Color(0xFF4A72FF), fontWeight: FontWeight.bold, fontSize: 16)),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    ElevatedButton.icon(
                      onPressed: _showAddEmployeeDialog,
                      style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF4A72FF),
                          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))
                      ),
                      icon: const Icon(Icons.person_add, color: Colors.white),
                      label: const Text('Add Employee', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: filteredUsers.isEmpty
                    ? Center(child: Text('No matching employees found.', style: TextStyle(color: secondaryText)))
                    : LayoutBuilder(
                    builder: (context, constraints) {
                      // 🔥 Breakpoints adjust kele ahet jyamule 5 cards basatil
                      int crossAxisCount = constraints.maxWidth > 1100 ? 5
                          : constraints.maxWidth > 900 ? 4
                          : constraints.maxWidth > 650 ? 3
                          : constraints.maxWidth > 450 ? 2 : 1;

                      return GridView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 8.0),
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: crossAxisCount,
                          mainAxisExtent: 180, // 🔥 Card chi height lhan keli ahe (220 to 180)
                          crossAxisSpacing: 16, // Spacing sudha adjust kela ahe
                          mainAxisSpacing: 16,
                        ),
                        itemCount: filteredUsers.length,
                        itemBuilder: (context, index) {
                          var userData = filteredUsers[index].data() as Map<String, dynamic>;
                          String name = userData['name'] ?? 'Unknown';
                          String email = userData['email'] ?? 'No Email';
                          String empId = userData['empId'] ?? 'N/A';
                          String role = userData['role'] ?? 'Employee';

                          ImageProvider? profileImage;
                          String? base64Str = userData['profileImageBase64'];
                          if (base64Str != null && base64Str.isNotEmpty) {
                            try { profileImage = MemoryImage(base64Decode(base64Str)); } catch (e) {}
                          }

                          return Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: isDark ? const Color(0xFF1E1E2C) : Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: isDark ? Colors.white10 : Colors.black.withOpacity(0.05)),
                              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10, offset: const Offset(0, 5))],
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                CircleAvatar(
                                  radius: 28, // 🔥 Profile photo chi radius lhan keli ahe
                                  backgroundColor: const Color(0xFF4A72FF).withOpacity(0.1),
                                  backgroundImage: profileImage,
                                  child: profileImage == null ? const Icon(Icons.person, color: Color(0xFF4A72FF), size: 28) : null,
                                ),
                                const SizedBox(height: 10),
                                Text(name, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: primaryText), maxLines: 1, overflow: TextOverflow.ellipsis),
                                const SizedBox(height: 4),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                  decoration: BoxDecoration(color: role == 'Admin' ? Colors.redAccent.withOpacity(0.1) : (role == 'HR Manager' ? Colors.purpleAccent.withOpacity(0.1) : Colors.green.withOpacity(0.1)), borderRadius: BorderRadius.circular(12)),
                                  child: Text(role, style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: role == 'Admin' ? Colors.redAccent : (role == 'HR Manager' ? Colors.purpleAccent : Colors.green))),
                                ),
                                const Spacer(),
                                Text(empId, style: TextStyle(fontSize: 12, color: primaryText, fontWeight: FontWeight.w600)),
                                Text(email, style: TextStyle(fontSize: 11, color: secondaryText), maxLines: 1, overflow: TextOverflow.ellipsis),
                              ],
                            ),
                          );
                        },
                      );
                    }
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}