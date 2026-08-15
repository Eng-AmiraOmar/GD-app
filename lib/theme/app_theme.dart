import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

// =============================================================
//  🎨 ألوان التطبيق الأساسية
// =============================================================
class AppColors {
  // الألوان الأساسية
  static const Color primary = Color(0xFF1B6A5B); // الأخضر الغامق
  static const Color accent  = Color(0xFFE67E22); // البرتقالي

  // وضع فاتح (Light Mode)
  static const Color lightBackground = Color(0xFFF9FAFB);
  static const Color lightHighlight  = Color(0xFFE0F2F1);
  static const Color lightText       = Color(0xFF2C3E50);

  // ========================================================
  // وضع داكن — Forest Dark Theme 🌲
  // ألوان فحمية بتدرج أخضر خفيف تعطي عمق وأناقة
  // ========================================================
  static const Color darkBackground = Color(0xFF121C1A); // فحمي-أخضر (خلفية رئيسية)
  static const Color darkSurface    = Color(0xFF1A2B27); // سطح AppBar والبطاقات
  static const Color darkCard       = Color(0xFF213530); // بطاقات وحاويات
  static const Color darkElevated   = Color(0xFF284440); // Drawer, Dialog, BottomSheet

  // ألوان النصوص في الوضع الداكن
  static const Color darkTextPrimary   = Color(0xFFE8F5F2); // أبيض مائل للأخضر الخفيف
  static const Color darkTextSecondary = Color(0xFF9FBFB9); // رمادي-أخضر للنص الثانوي
  static const Color darkDivider       = Color(0xFF2A4440); // فاصل خفيف
}

// =============================================================
//  🌟 إعدادات الثيم الكامل للتطبيق
// =============================================================
class AppTheme {
  AppTheme._();

  // ===== الثيم الفاتح =====
  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      primaryColor: AppColors.primary,
      scaffoldBackgroundColor: AppColors.lightBackground,
      cardColor: Colors.white,
      colorScheme: const ColorScheme.light(
        primary: AppColors.primary,
        secondary: AppColors.accent,
        surface: Colors.white,
      ),
      textTheme: GoogleFonts.tajawalTextTheme(ThemeData.light().textTheme).copyWith(
        displayLarge: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold),
        titleLarge:   const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w600),
        bodyMedium:   const TextStyle(color: AppColors.lightText),
        bodyLarge:    const TextStyle(color: AppColors.lightText),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.lightBackground,
        foregroundColor: AppColors.lightText,
        elevation: 0,
        iconTheme: IconThemeData(color: AppColors.primary),
        titleTextStyle: TextStyle(
          color: AppColors.lightText,
          fontWeight: FontWeight.bold,
          fontSize: 18,
          fontFamily: 'Tajawal',
        ),
      ),
      drawerTheme: const DrawerThemeData(backgroundColor: Colors.white),
      elevatedButtonTheme: _buildButtonTheme(),
      inputDecorationTheme: _buildInputTheme(isDark: false),
    );
  }

  // ===== الثيم الداكن — Forest Dark 🌲 =====
  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      primaryColor: AppColors.primary,
      scaffoldBackgroundColor: AppColors.darkBackground,
      cardColor: AppColors.darkCard,
      colorScheme: ColorScheme.dark(
        primary: AppColors.primary,
        secondary: AppColors.accent,
        surface: AppColors.darkSurface,
        onPrimary: Colors.white,
        onSecondary: Colors.white,
        onSurface: AppColors.darkTextPrimary,
        surfaceContainerHighest: AppColors.darkElevated,
      ),
      textTheme: GoogleFonts.tajawalTextTheme(ThemeData.dark().textTheme).copyWith(
        displayLarge: const TextStyle(color: AppColors.darkTextPrimary, fontWeight: FontWeight.bold),
        titleLarge:   const TextStyle(color: AppColors.darkTextPrimary, fontWeight: FontWeight.w600),
        bodyMedium:   const TextStyle(color: AppColors.darkTextSecondary),
        bodyLarge:    const TextStyle(color: AppColors.darkTextPrimary),
        bodySmall:    TextStyle(color: AppColors.darkTextSecondary.withOpacity(0.8)),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.darkSurface,
        foregroundColor: AppColors.darkTextPrimary,
        elevation: 0,
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        iconTheme: IconThemeData(color: AppColors.darkTextPrimary),
        titleTextStyle: TextStyle(
          color: AppColors.darkTextPrimary,
          fontWeight: FontWeight.bold,
          fontSize: 18,
          fontFamily: 'Tajawal',
        ),
      ),
      drawerTheme: const DrawerThemeData(backgroundColor: AppColors.darkElevated),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: AppColors.darkSurface,
      ),
      dialogTheme: const DialogThemeData(backgroundColor: AppColors.darkElevated),
      bottomSheetTheme: const BottomSheetThemeData(backgroundColor: AppColors.darkElevated),
      dividerColor: AppColors.darkDivider,
      listTileTheme: const ListTileThemeData(
        textColor: AppColors.darkTextPrimary,
        iconColor: AppColors.darkTextSecondary,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? AppColors.primary
              : AppColors.darkTextSecondary,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? AppColors.primary.withOpacity(0.5)
              : AppColors.darkDivider,
        ),
      ),
      elevatedButtonTheme: _buildButtonTheme(),
      inputDecorationTheme: _buildInputTheme(isDark: true),
    );
  }

  // ===== Buttons =====
  static ElevatedButtonThemeData _buildButtonTheme() {
    return ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 2,
        padding: const EdgeInsets.symmetric(vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: GoogleFonts.tajawal(fontWeight: FontWeight.bold, fontSize: 18),
      ),
    );
  }

  // ===== Input Fields =====
  static InputDecorationTheme _buildInputTheme({required bool isDark}) {
    return InputDecorationTheme(
      filled: true,
      fillColor: isDark ? AppColors.darkSurface : Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
      hintStyle: TextStyle(
        color: isDark ? AppColors.darkTextSecondary.withOpacity(0.6) : Colors.grey[400],
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(
          color: isDark ? AppColors.darkDivider : const Color(0xFFE0E0E0),
          width: 1,
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.primary, width: 2),
      ),
      prefixIconColor: AppColors.primary,
    );
  }
}
