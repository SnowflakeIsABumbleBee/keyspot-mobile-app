import 'package:material_ui/material_ui.dart';

/// Farben aus dem keyspot Brand Guide.
class Ks {
  static const deep = Color(0xFF001E2D);
  static const navy = Color(0xFF022537);
  static const petrol = Color(0xFF004669);
  static const lime = Color(0xFFCCFF8A);
  static const blue = Color(0xFF00A7DD);
  static const soft = Color(0xFFCFE8F8);
  static const muted = Color(0xFFA3A9AC);
  static const red = Color(0xFFFC5855);
  static const warn = Color(0xFFFFAF38);
  static const card = Color(0x0FFFFFFF);
  static const line = Color(0x1FFFFFFF);
}

/// Bewusst nur dunkel: augenschonend, für unterwegs und im Auto.
ThemeData buildTheme() {
  final base = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: Ks.deep,
    colorScheme: const ColorScheme.dark(
      primary: Ks.lime,
      onPrimary: Ks.navy,
      secondary: Ks.blue,
      surface: Ks.navy,
      onSurface: Colors.white,
      error: Ks.red,
    ),
  );
  return base.copyWith(
    appBarTheme: const AppBarTheme(
      backgroundColor: Ks.deep,
      elevation: 0,
      scrolledUnderElevation: 0,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: const Color(0xFF00131D),
      indicatorColor: Ks.lime.withValues(alpha: 0.18),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (s) => TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: s.contains(WidgetState.selected) ? Ks.lime : Ks.muted,
        ),
      ),
      iconTheme: WidgetStateProperty.resolveWith(
        (s) => IconThemeData(
          color: s.contains(WidgetState.selected) ? Ks.lime : Ks.muted,
        ),
      ),
    ),
    snackBarTheme: const SnackBarThemeData(
      backgroundColor: Ks.soft,
      contentTextStyle: TextStyle(color: Ks.navy, fontWeight: FontWeight.w600),
      behavior: SnackBarBehavior.floating,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Ks.card,
      hintStyle: const TextStyle(color: Ks.muted),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Ks.line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Ks.line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Ks.lime),
      ),
    ),
  );
}
