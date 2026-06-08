import 'package:flutter/material.dart';
import '../../themes/app_theme.dart';

class HelpSupportScreen extends StatelessWidget {
  const HelpSupportScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    bool isDarkMode = Theme.of(context).brightness == Brightness.dark;
    Color primaryTextColor = isDarkMode ? AppColors.textPrimaryDark : AppColors.textPrimaryLight;

    // 🔥 Screen එකේ පළල මනිනවා Web ද Mobile ද අඳුරගන්න
    double screenWidth = MediaQuery.of(context).size.width;
    bool isWebScreen = screenWidth >= 1100;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      // 🚨 Web එකේදී AppBar එක අනවශ්‍යයි (Dashboard Header එක තියෙන නිසා)
      appBar: !isWebScreen ? AppBar(
        title: Text('Help & Support', style: TextStyle(fontWeight: FontWeight.bold, color: primaryTextColor)),
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 0,
        iconTheme: IconThemeData(color: primaryTextColor),
      ) : null,

      body: SingleChildScrollView(
        // 🔥 Web එකේදී Content එක මැදට ගන්න Center > ConstrainedBox පාවිච්චි කරනවා
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 800), // FAQs වලට ටිකක් ඉඩ ඕනේ නිසා 800ක් දුන්නා
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (isWebScreen) const SizedBox(height: 20), // Web එකට උඩින් පොඩි ඉඩක්

                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(colors: [AppColors.mainAccent, Color(0xFF4A729E)]),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.support_agent, size: 50, color: Colors.white),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: const [
                              Text("Need immediate help?", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
                              SizedBox(height: 4),
                              Text("Contact the IT Admin department.", style: TextStyle(color: Colors.white70, fontSize: 12)),
                              SizedBox(height: 8),
                              Text("admin@staffsync.com", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                            ],
                          ),
                        )
                      ],
                    ),
                  ),
                  const SizedBox(height: 32),
                  Text("Frequently Asked Questions", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: primaryTextColor)),
                  const SizedBox(height: 16),

                  // 🔥 දැන් හැම ප්‍රශ්නෙකටම අදාල නියම උත්තර ටික මෙතනින් පාස් කරනවා
                  _buildFAQTile(
                      context,
                      "How do I check my attendance?",
                      "You can check your daily attendance logs by navigating to the 'Attendance' tab from the main menu. It displays your check-in and check-out times along with your current status."
                  ),
                  _buildFAQTile(
                      context,
                      "What if I forget my password?",
                      "If you forget your password, you can use the 'Forgot Password' link on the login screen to securely reset it. Alternatively, you can contact your system administrator for assistance."
                  ),
                  _buildFAQTile(
                      context,
                      "How do I request a leave?",
                      "Navigate to the 'Leave Requests' section from your dashboard or quick actions. Click on the 'Request Leave' button, fill out the required dates and reasons, and submit it for your manager's approval."
                  ),
                  _buildFAQTile(
                      context,
                      "Why is my profile image not updating?",
                      "Please ensure you have a stable internet connection. If the issue persists, try uploading a smaller image file or log out and log back in to refresh your data."
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // 🔥 Answer එක ගන්න විදිහට Function එක අප්ඩේට් කළා
  Widget _buildFAQTile(BuildContext context, String question, String answer) {
    bool isDarkMode = Theme.of(context).brightness == Brightness.dark;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: isDarkMode ? Colors.white10 : Colors.black.withOpacity(0.05)),
      ),
      child: ExpansionTile(
        title: Text(question, style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: isDarkMode ? AppColors.textPrimaryDark : AppColors.textPrimaryLight)),
        iconColor: AppColors.mainAccent,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 16.0, right: 16.0, bottom: 16.0),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                answer, // 🔥 අර පාස් කරපු උත්තරේ මෙතන පෙන්නනවා
                style: TextStyle(
                  color: isDarkMode ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                  height: 1.5,
                ),
              ),
            ),
          )
        ],
      ),
    );
  }
}