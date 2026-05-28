import 'package:flutter/material.dart';

// 🔥 මෙන්න මේ AppColors ක්ලාස් එක තමයි මිස් වෙලා තිබ්බේ!
class AppColors {
  static const Color surfaceLight = Color(0xFFF7F8FA);
  static const Color surfaceDark = Color(0xFF121422);

  static const Color cardLight = Colors.white;
  static const Color cardDark = Color(0xFF1A1E2F);

  static const Color textPrimaryLight = Color(0xFF1E2135);
  static const Color textPrimaryDark = Color(0xFFE0E3EB);
  static const Color textSecondaryLight = Color(0xFF606880);
  static const Color textSecondaryDark = Color(0xFFA0A6C0);

  static const Color mainAccent = Color(0xFF3E6FFF);
  static const Color tealAccent = Color(0xFF00BCD4);
  static const Color magentaAccent = Color(0xFFE91E63);
  static const Color purpleAccent = Color(0xFF9C27B0);
  static const Color orangeAccent = Color(0xFFFF9800);
}

class AppTheme {
  static ThemeData lightTheme() {
    return ThemeData(
      brightness: Brightness.light,
      primaryColor: AppColors.mainAccent,
      scaffoldBackgroundColor: AppColors.surfaceLight,
      cardColor: AppColors.cardLight,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.surfaceLight,
        elevation: 0,
        iconTheme: IconThemeData(color: AppColors.textPrimaryLight),
        titleTextStyle: TextStyle(
          color: AppColors.textPrimaryLight,
          fontWeight: FontWeight.bold,
          fontSize: 18,
        ),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: AppColors.cardLight,
        selectedItemColor: AppColors.mainAccent,
        unselectedItemColor: Colors.grey,
        selectedIconTheme: IconThemeData(color: AppColors.mainAccent),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.mainAccent,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
      textTheme: const TextTheme(
        headlineMedium: TextStyle(color: AppColors.textPrimaryLight, fontWeight: FontWeight.bold, fontSize: 24),
        bodyLarge: TextStyle(color: AppColors.textPrimaryLight),
        bodyMedium: TextStyle(color: AppColors.textSecondaryLight),
      ),
      iconTheme: const IconThemeData(color: AppColors.mainAccent),
    );
  }

  static ThemeData darkTheme() {
    return ThemeData(
      brightness: Brightness.dark,
      primaryColor: AppColors.mainAccent,
      scaffoldBackgroundColor: AppColors.surfaceDark,
      cardColor: AppColors.cardDark,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.surfaceDark,
        elevation: 0,
        iconTheme: IconThemeData(color: AppColors.textPrimaryDark),
        titleTextStyle: TextStyle(
          color: AppColors.textPrimaryDark,
          fontWeight: FontWeight.bold,
          fontSize: 18,
        ),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: AppColors.cardDark,
        selectedItemColor: AppColors.mainAccent,
        unselectedItemColor: Colors.grey,
        selectedIconTheme: IconThemeData(color: AppColors.mainAccent),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.mainAccent,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
      textTheme: const TextTheme(
        headlineMedium: TextStyle(color: AppColors.textPrimaryDark, fontWeight: FontWeight.bold, fontSize: 24),
        bodyLarge: TextStyle(color: AppColors.textPrimaryDark),
        bodyMedium: TextStyle(color: AppColors.textSecondaryDark),
      ),
      iconTheme: const IconThemeData(color: AppColors.mainAccent),
    );
  }
}