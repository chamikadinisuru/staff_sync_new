import 'dart:math';
import 'package:flutter/material.dart';
import '../../services/auth_service.dart';
import '../../themes/app_theme.dart';

class AddUserScreen extends StatefulWidget {
  const AddUserScreen({Key? key}) : super(key: key);

  @override
  State<AddUserScreen> createState() => _AddUserScreenState();
}

class _AddUserScreenState extends State<AddUserScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _empIdController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  String _selectedRole = 'Employee';
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _generateAutomaticDetails();
  }

  void _generateAutomaticDetails() {
    int randomId = Random().nextInt(9000) + 1000;
    _empIdController.text = 'EMP-$randomId';

    const chars = 'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789@#\$';
    String randomPassword = List.generate(8, (index) => chars[Random().nextInt(chars.length)]).join();
    _passwordController.text = randomPassword;
  }

  void _registerUser() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
    });

    AuthService authService = AuthService();
    var result = await authService.registerNewUserByAdmin(
      email: _emailController.text.trim(),
      password: _passwordController.text.trim(),
      name: _nameController.text.trim(),
      role: _selectedRole,
      employeeId: _empIdController.text.trim(),
    );

    setState(() {
      _isLoading = false;
    });

    if (result != null && result['success'] == true) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('User Created Successfully!'), backgroundColor: Colors.green),
      );
      Navigator.pop(context);
    } else {
      String error = result != null ? result['error'] : 'Registration failed';
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error), backgroundColor: Colors.redAccent),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    bool isDarkMode = Theme.of(context).brightness == Brightness.dark;
    Color primaryTextColor = isDarkMode ? AppColors.textPrimaryDark : AppColors.textPrimaryLight;

    // 🔥 Web ද Mobile ද කියලා අඳුරගන්නවා
    double screenWidth = MediaQuery.of(context).size.width;
    bool isWebScreen = screenWidth >= 1100;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      // 🚨 Web එකේදී AppBar එක ඕනේ නෑ (Main Dashboard එකේ Header එක තියෙන නිසා)
      appBar: !isWebScreen ? AppBar(
        title: Text('Add New Staff User', style: TextStyle(fontWeight: FontWeight.bold, color: primaryTextColor)),
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 0,
        iconTheme: IconThemeData(color: primaryTextColor),
      ) : null,

      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
        // 🔥 Web එකේදී Content එක මැදට ගන්න Center > ConstrainedBox පාවිච්චි කරනවා
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600), // උපරිම පළල 600යි
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (isWebScreen) const SizedBox(height: 20), // Web එකට උඩින් පොඩි ඉඩක්

                    if (isWebScreen)
                      Text('Add New Staff User', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: primaryTextColor)),
                    if (isWebScreen) const SizedBox(height: 24),

                    Text('Employee ID (Auto-Generated)', style: TextStyle(fontWeight: FontWeight.bold, color: primaryTextColor)),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _empIdController,
                      readOnly: true,
                      style: TextStyle(color: primaryTextColor),
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: isDarkMode ? Colors.white10 : Colors.grey.withOpacity(0.1),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                      ),
                    ),
                    const SizedBox(height: 20),

                    Text('Full Name', style: TextStyle(fontWeight: FontWeight.bold, color: primaryTextColor)),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _nameController,
                      style: TextStyle(color: primaryTextColor),
                      validator: (val) => val!.isEmpty ? 'Enter full name' : null,
                      decoration: InputDecoration(
                        hintText: 'John Doe',
                        hintStyle: TextStyle(color: Colors.grey.shade500),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: isDarkMode ? Colors.white24 : Colors.grey.shade300)),
                        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: isDarkMode ? Colors.white24 : Colors.grey.shade300)),
                        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.mainAccent, width: 2)),
                      ),
                    ),
                    const SizedBox(height: 20),

                    Text('Email Address', style: TextStyle(fontWeight: FontWeight.bold, color: primaryTextColor)),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      style: TextStyle(color: primaryTextColor),
                      validator: (val) => val!.isEmpty ? 'Enter email address' : null,
                      decoration: InputDecoration(
                        hintText: 'example@gmail.com',
                        hintStyle: TextStyle(color: Colors.grey.shade500),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: isDarkMode ? Colors.white24 : Colors.grey.shade300)),
                        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: isDarkMode ? Colors.white24 : Colors.grey.shade300)),
                        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.mainAccent, width: 2)),
                      ),
                    ),
                    const SizedBox(height: 20),

                    Text('System Role', style: TextStyle(fontWeight: FontWeight.bold, color: primaryTextColor)),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      value: _selectedRole,
                      dropdownColor: Theme.of(context).cardColor,
                      style: TextStyle(color: primaryTextColor),
                      items: ['Employee', 'Admin'].map((role) {
                        return DropdownMenuItem(value: role, child: Text(role));
                      }).toList(),
                      onChanged: (val) {
                        setState(() {
                          _selectedRole = val!;
                        });
                      },
                      decoration: InputDecoration(
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: isDarkMode ? Colors.white24 : Colors.grey.shade300)),
                        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: isDarkMode ? Colors.white24 : Colors.grey.shade300)),
                        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.mainAccent, width: 2)),
                      ),
                    ),
                    const SizedBox(height: 20),

                    Text('Temporary Password (Auto-Generated)', style: TextStyle(fontWeight: FontWeight.bold, color: primaryTextColor)),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _passwordController,
                      readOnly: true,
                      style: TextStyle(color: primaryTextColor),
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: isDarkMode ? Colors.white10 : Colors.grey.withOpacity(0.1),
                        suffixIcon: IconButton(
                          icon: const Icon(Icons.refresh),
                          onPressed: _generateAutomaticDetails,
                        ),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                      ),
                    ),
                    const SizedBox(height: 30),

                    SizedBox(
                      width: double.infinity,
                      height: 55,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.mainAccent,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        onPressed: _registerUser,
                        child: const Text('Register & Save User', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}