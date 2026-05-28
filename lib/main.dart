import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';

// 🔥 අපි අලුතින් ජෙනරේට් කරපු ෆයිල් එක මෙතනින් import කළා
import 'firebase_options.dart';

import 'providers/theme_provider.dart';
import 'themes/app_theme.dart';
import 'screens/auth/splash_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 🔥 Web එකට සපෝට් කරන්න options කෑල්ල අනිවාර්යයෙන්ම දැම්මා!
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(
    // 🔥 Theme Provider එක මුළු ඇප් එකටම දුන්නා!
    ChangeNotifierProvider(
      create: (context) => ThemeProvider(),
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Consumer<ThemeProvider>(
      builder: (context, themeProvider, child) {
        return MaterialApp(
          title: 'Staff Sync',
          debugShowCheckedModeBanner: false,
          // 🔥 මෙතනින් තමයි Theme එක ස්විච් වෙන්නේ
          themeMode: themeProvider.isDarkMode ? ThemeMode.dark : ThemeMode.light,
          theme: AppTheme.lightTheme(),
          darkTheme: AppTheme.darkTheme(),
          home: const SplashScreen(),
        );
      },
    );
  }
}