import 'package:flutter/material.dart';

class AppTheme {
  // Border Radius
  static const double borderRadius = 24.0;
  static const double cardBorderRadius = 26.0;
  static const double buttonBorderRadius = 16.0;
  static const double inputBorderRadius = 16.0;
  
  // Spacing
  static const double spacingXS = 4.0;
  static const double spacingS = 8.0;
  static const double spacingM = 16.0;
  static const double spacingL = 24.0;
  static const double spacingXL = 32.0;
  static const double spacingXXL = 48.0;
  
  // Light Theme Colors
  static const Color lightPrimary = Color(0xFF007AFF);
  static const Color lightPrimaryDark = Color(0xFF0051D5);
  static const Color lightBackground = Color(0xFFF5F5F7);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightTextPrimary = Color(0xFF1C1C1E);
  static const Color lightTextSecondary = Color(0xFF3C3C43);
  static const Color lightTextTertiary = Color(0xFF6E6E73);
  static const Color lightDivider = Color(0xFFE5E5EA);
  
  // Dark Theme Colors
  static const Color darkPrimary = Color(0xFF0A84FF);
  static const Color darkPrimaryDark = Color(0xFF0051D5);
  static const Color darkBackground = Color(0xFF000000);
  static const Color darkSurface = Color(0xFF1C1C1E);
  static const Color darkTextPrimary = Color(0xFFFFFFFF);
  static const Color darkTextSecondary = Color(0xFF98989D);
  static const Color darkTextTertiary = Color(0xFF6E6E73);
  static const Color darkDivider = Color(0xFF38383A);
  
  // Gradient Colors - Light (reduced saturation for better readability)
  static const List<Color> lightGradientSoft = [
    Color(0xFFF5F7FA),
    Color(0xFFF8F9FB),
    Color(0xFFFAFBFC),
  ];
  
  static const List<Color> lightGradientPrimary = [
    Color(0xFF007AFF),
    Color(0xFF5856D6),
    Color(0xFFAF52DE),
  ];
  
  // Gradient Colors - Dark (reduced saturation for better readability)
  static const List<Color> darkGradientSoft = [
    Color(0xFF0D0D0D),
    Color(0xFF151520),
    Color(0xFF1A1A25),
  ];
  
  static const List<Color> darkGradientPrimary = [
    Color(0xFF0A84FF),
    Color(0xFF5856D6),
    Color(0xFFAF52DE),
  ];
  
  // Action Gradient Colors
  static const List<Color> gradientPurple = [
    Color(0xFF667EEA),
    Color(0xFF764BA2),
  ];
  
  static const List<Color> gradientPink = [
    Color(0xFFF093FB),
    Color(0xFFF5576C),
  ];
  
  static const List<Color> gradientBlue = [
    Color(0xFF4FACFE),
    Color(0xFF00F2FE),
  ];
  
  // Glassmorphism - Refined opacity (improved contrast)
  static double getGlassOpacity(bool isDark) => isDark ? 0.30 : 0.65;
  static double getGlassBorderOpacity(bool isDark) => isDark ? 0.40 : 0.75;
  static double getGlassBlurSigma() => 12.0; // Increased blur for subtle effect
  
  // Shadows
  static List<BoxShadow> getSoftShadow(bool isDark) => [
    BoxShadow(
      color: Colors.black.withValues(alpha: 0.15),
      blurRadius: 20,
      offset: const Offset(0, 10),
    ),
  ];
  
  static List<BoxShadow> getCardShadow(bool isDark) => [
    BoxShadow(
      color: Colors.black.withValues(alpha: isDark ? 0.15 : 0.08),
      blurRadius: 20,
      offset: const Offset(0, 6),
    ),
    BoxShadow(
      color: Colors.black.withValues(alpha: isDark ? 0.08 : 0.04),
      blurRadius: 10,
      offset: const Offset(0, 2),
    ),
  ];
  
  static List<BoxShadow> getButtonShadow(Color color) => [
    BoxShadow(
      color: color.withValues(alpha: 0.3),
      blurRadius: 20,
      offset: const Offset(0, 10),
    ),
  ];
  
  // Text Styles Hierarchy
  static TextStyle getDisplayLarge(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return TextStyle(
      fontSize: 42,
      fontWeight: FontWeight.bold,
      color: isDark ? darkTextPrimary : lightTextPrimary,
      letterSpacing: -1.0,
      height: 1.2,
    );
  }
  
  static TextStyle getDisplayMedium(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return TextStyle(
      fontSize: 32,
      fontWeight: FontWeight.bold,
      color: isDark ? darkTextPrimary : lightTextPrimary,
      letterSpacing: -0.5,
      height: 1.2,
    );
  }
  
  static TextStyle getDisplaySmall(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return TextStyle(
      fontSize: 24,
      fontWeight: FontWeight.bold,
      color: isDark ? darkTextPrimary : lightTextPrimary,
      letterSpacing: -0.3,
      height: 1.3,
    );
  }
  
  static TextStyle getTitleLarge(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return TextStyle(
      fontSize: 20,
      fontWeight: FontWeight.w600,
      color: isDark ? darkTextPrimary : lightTextPrimary,
      letterSpacing: -0.3,
      height: 1.3,
    );
  }
  
  static TextStyle getTitleMedium(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return TextStyle(
      fontSize: 17,
      fontWeight: FontWeight.w600,
      color: isDark ? darkTextPrimary : lightTextPrimary,
      letterSpacing: -0.2,
      height: 1.4,
    );
  }
  
  static TextStyle getBodyLarge(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return TextStyle(
      fontSize: 17,
      fontWeight: FontWeight.normal,
      color: isDark ? darkTextPrimary : lightTextPrimary,
      height: 1.5,
    );
  }
  
  static TextStyle getBodyMedium(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return TextStyle(
      fontSize: 15,
      fontWeight: FontWeight.normal,
      color: isDark ? darkTextSecondary : lightTextSecondary,
      height: 1.5,
    );
  }
  
  static TextStyle getBodySmall(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return TextStyle(
      fontSize: 13,
      fontWeight: FontWeight.normal,
      color: isDark ? darkTextTertiary : lightTextTertiary,
      height: 1.4,
    );
  }
  
  static TextStyle getCaption(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w500,
      color: isDark ? darkTextTertiary : lightTextTertiary,
      height: 1.3,
    );
  }
  
  // Theme Data
  static ThemeData getLightTheme() {
    return ThemeData(
      useMaterial3: false,
      brightness: Brightness.light,
      primaryColor: lightPrimary,
      scaffoldBackgroundColor: lightBackground,
      colorScheme: const ColorScheme.light(
        primary: lightPrimary,
        surface: lightSurface,
        onSurface: lightTextPrimary,
        onPrimary: Colors.white,
      ),
      textTheme: const TextTheme(
        displayLarge: TextStyle(
          fontSize: 42,
          fontWeight: FontWeight.bold,
          color: Color(0xFF1C1C1E),
          letterSpacing: -1.0,
          height: 1.2,
        ),
        displayMedium: TextStyle(
          fontSize: 32,
          fontWeight: FontWeight.bold,
          color: Color(0xFF1C1C1E),
          letterSpacing: -0.5,
          height: 1.2,
        ),
        displaySmall: TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.bold,
          color: Color(0xFF1C1C1E),
          letterSpacing: -0.3,
          height: 1.3,
        ),
        titleLarge: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: Color(0xFF1C1C1E),
          letterSpacing: -0.3,
          height: 1.3,
        ),
        titleMedium: TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.w600,
          color: Color(0xFF1C1C1E),
          letterSpacing: -0.2,
          height: 1.4,
        ),
        bodyLarge: TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.normal,
          color: Color(0xFF1C1C1E),
          height: 1.5,
        ),
        bodyMedium: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.normal,
          color: Color(0xFF3C3C43),
          height: 1.5,
        ),
        bodySmall: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.normal,
          color: Color(0xFF6E6E73),
          height: 1.4,
        ),
        labelSmall: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: Color(0xFF6E6E73),
          height: 1.3,
        ),
      ),
    );
  }
  
  static ThemeData getDarkTheme() {
    return ThemeData(
      useMaterial3: false,
      brightness: Brightness.dark,
      primaryColor: darkPrimary,
      scaffoldBackgroundColor: darkBackground,
      colorScheme: const ColorScheme.dark(
        primary: darkPrimary,
        surface: darkSurface,
        onSurface: darkTextPrimary,
        onPrimary: Colors.white,
      ),
      textTheme: const TextTheme(
        displayLarge: TextStyle(
          fontSize: 42,
          fontWeight: FontWeight.bold,
          color: darkTextPrimary,
          letterSpacing: -1.0,
          height: 1.2,
        ),
        displayMedium: TextStyle(
          fontSize: 32,
          fontWeight: FontWeight.bold,
          color: darkTextPrimary,
          letterSpacing: -0.5,
          height: 1.2,
        ),
        displaySmall: TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.bold,
          color: darkTextPrimary,
          letterSpacing: -0.3,
          height: 1.3,
        ),
        titleLarge: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: darkTextPrimary,
          letterSpacing: -0.3,
          height: 1.3,
        ),
        titleMedium: TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.w600,
          color: darkTextPrimary,
          letterSpacing: -0.2,
          height: 1.4,
        ),
        bodyLarge: TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.normal,
          color: darkTextPrimary,
          height: 1.5,
        ),
        bodyMedium: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.normal,
          color: darkTextSecondary,
          height: 1.5,
        ),
        bodySmall: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.normal,
          color: darkTextTertiary,
          height: 1.4,
        ),
        labelSmall: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: darkTextTertiary,
          height: 1.3,
        ),
      ),
    );
  }
  
  // Gradient Helpers
  static BoxDecoration getGradientDecoration(
    BuildContext context,
    List<Color> colors, {
    AlignmentGeometry begin = Alignment.topLeft,
    AlignmentGeometry end = Alignment.bottomRight,
  }) {
    return BoxDecoration(
      gradient: LinearGradient(
        begin: begin,
        end: end,
        colors: colors,
      ),
    );
  }
  
  static BoxDecoration getBackgroundGradient(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: isDark ? darkGradientSoft : lightGradientSoft,
        stops: const [0.0, 0.5, 1.0],
      ),
    );
  }
  
  static BoxDecoration getPrimaryGradient(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: isDark ? darkGradientPrimary : lightGradientPrimary,
        stops: const [0.0, 0.5, 1.0],
      ),
    );
  }
}
