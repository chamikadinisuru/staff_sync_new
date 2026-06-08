import 'package:flutter/material.dart';
import 'login_screen.dart'; // Ensure this path matches your folder structure

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // 🔥 App එකේ Theme එක අනුව පාට වෙනස් වෙන්න හදලා තියෙනවා (Dark/Light mode support)
    bool isDarkMode = Theme.of(context).brightness == Brightness.dark;
    Color bgColor = isDarkMode ? Theme.of(context).scaffoldBackgroundColor : Colors.white;
    Color primaryColor = isDarkMode ? Colors.white : const Color(0xFF0D253F);
    Color iconBgColor = isDarkMode ? Colors.white10 : const Color(0xFF0D253F).withOpacity(0.1);
    Color buttonColor = const Color(0xFF0D253F); // Button එක හැමතිස්සෙම Dark Blue තියෙන්න හැදුවා

    return Scaffold(
      backgroundColor: bgColor,
      body: SafeArea(
        child: Center(
          // 💻 🔥 Web එකේදී UI එක ඇදෙන එක නවත්වන්න Max Width එක 500ක් දුන්නා
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 500),
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Spacer(),

                  // Main Illustration or Icon
                  Container(
                    padding: const EdgeInsets.all(30),
                    decoration: BoxDecoration(
                      color: iconBgColor,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.people_alt_rounded,
                      size: 120,
                      color: primaryColor,
                    ),
                  ),
                  const SizedBox(height: 40),

                  // Welcome Header Text
                  Text(
                    'Welcome to Staff Sync',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: primaryColor,
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Subtitle Description
                  Text(
                    'The ultimate enterprise workforce management platform exclusively designed for your company.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 15,
                      color: isDarkMode ? Colors.grey.shade400 : Colors.grey.shade600,
                      height: 1.5,
                    ),
                  ),
                  const Spacer(),

                  // Navigation Button to Login Screen
                  SizedBox(
                    width: double.infinity,
                    height: 55,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: buttonColor,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () {
                        // Navigate to Login Screen and remove Welcome Screen from the stack
                        Navigator.pushReplacement(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const LoginScreen(),
                          ),
                        );
                      },
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            'Get Started',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          SizedBox(width: 8),
                          Icon(
                            Icons.arrow_forward,
                            color: Colors.white,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}