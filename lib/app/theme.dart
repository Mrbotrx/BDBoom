import 'package:material_ui/material_ui.dart';

class AppTheme {
  static const Color primaryBackground = Color(0xFF080808);
  static const Color secondaryBackground = Color(0xFF151515);
  static const Color cardBackground = Color(0xFF202020);
  static const Color accentRed = Color(0xFFE50914);
  static const Color primaryText = Color(0xFFFFFFFF);
  static const Color secondaryText = Color(0xFFA0A0A0);

  static ThemeData get darkTheme {
    final base = ThemeData.dark(useMaterial3: true);
    return base.copyWith(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: primaryBackground,
      primaryColor: accentRed,
      colorScheme: const ColorScheme.dark(
        primary: accentRed,
        secondary: accentRed,
        surface: secondaryBackground,
        error: Color(0xFFFF4D4D),
        onPrimary: primaryText,
        onSecondary: primaryText,
        onSurface: primaryText,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: primaryBackground,
        foregroundColor: primaryText,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: primaryText,
          fontSize: 20,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.3,
        ),
      ),
      cardTheme: CardThemeData(
        color: cardBackground,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: secondaryBackground,
        indicatorColor: accentRed.withAlpha(46),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final isSelected = states.contains(WidgetState.selected);
          return TextStyle(
            color: isSelected ? primaryText : secondaryText,
            fontSize: 11,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final isSelected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: isSelected ? accentRed : secondaryText,
            size: 24,
          );
        }),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: cardBackground,
        selectedColor: accentRed,
        labelStyle: const TextStyle(color: primaryText, fontSize: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: Color(0xFF2D2D2D)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: secondaryBackground,
        hintStyle: const TextStyle(color: secondaryText),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: accentRed, width: 1.5),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: accentRed,
          foregroundColor: primaryText,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          textStyle: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 14,
          ),
        ),
      ),
      textTheme: base.textTheme.copyWith(
        headlineSmall: const TextStyle(
          color: primaryText,
          fontWeight: FontWeight.w800,
          fontSize: 22,
        ),
        titleLarge: const TextStyle(
          color: primaryText,
          fontWeight: FontWeight.w700,
          fontSize: 18,
        ),
        titleMedium: const TextStyle(
          color: primaryText,
          fontWeight: FontWeight.w600,
          fontSize: 15,
        ),
        bodyMedium: const TextStyle(
          color: primaryText,
          fontSize: 14,
        ),
        bodySmall: const TextStyle(
          color: secondaryText,
          fontSize: 12,
        ),
      ),
    );
  }
}
