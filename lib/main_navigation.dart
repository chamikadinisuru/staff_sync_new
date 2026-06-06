import 'package:flutter/material.dart';

import 'screens/dashboard/employee_dashboard.dart';
import 'screens/profile/profile_screen.dart';
import 'screens/employee/employee_history_screen.dart';
// 🔥 අලුතින් හදපු Notices Screen එක Import කළා!
import 'screens/employee/employee_notices_screen.dart';

// Note: Other screens are temporarily commented out until they are created
// import 'screens/chat/chat_screen.dart';

class MainNavigation extends StatefulWidget {
  const MainNavigation({Key? key}) : super(key: key);

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    bool isDarkMode = Theme.of(context).brightness == Brightness.dark;

    // 🔥 Navigation බාර් එකේ පේජ් ලයිස්තුව
    final List<Widget> screens = [
      const EmployeeDashboard(),           // 0 - Home
      const EmployeeHistoryScreen(),       // 1 - History
      const EmployeeNoticesScreen(),       // 2 - Notices (🔥 අලුත් ස්ක්‍රීන් එක ලින්ක් කළා!)
      const Center(child: Text("Chat Screen Coming Soon")),    // 3 - Chat
      const ProfileScreen(),               // 4 - Profile
    ];

    return Scaffold(
      body: screens[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        type: BottomNavigationBarType.fixed,
        backgroundColor: Theme.of(context).cardColor,
        selectedItemColor: isDarkMode ? Colors.blueAccent : const Color(0xFF0D253F),
        unselectedItemColor: isDarkMode ? Colors.grey.shade600 : Colors.grey.shade400,
        showUnselectedLabels: true,
        selectedFontSize: 12,
        unselectedFontSize: 10,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.dashboard_outlined), activeIcon: Icon(Icons.dashboard), label: 'Home'),
          BottomNavigationBarItem(icon: Icon(Icons.history_outlined), activeIcon: Icon(Icons.history), label: 'History'),
          BottomNavigationBarItem(icon: Icon(Icons.campaign_outlined), activeIcon: Icon(Icons.campaign), label: 'Notices'),
          BottomNavigationBarItem(icon: Icon(Icons.chat_bubble_outline), activeIcon: Icon(Icons.chat_bubble), label: 'Chat'),
          BottomNavigationBarItem(icon: Icon(Icons.person_outline), activeIcon: Icon(Icons.person), label: 'Profile'),
        ],
      ),
    );
  }
}