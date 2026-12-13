import 'package:material_ui/material_ui.dart';

class C {
  static const orange = Color(0xFFFF9F1C);
  static const sun = Color(0xFFFFC93C);
  static const purple = Color(0xFF8C52FF);
  static const purpleDark = Color(0xFF5B2DB8);
  static const pink = Color(0xFFFF4D6D);
  static const green = Color(0xFF2ECC71);
  static const blue = Color(0xFF3498FF);
  static const teal = Color(0xFF1ABC9C);
  static const sky = Color(0xFFE8F4FF);
  static const ink = Color(0xFF2D2A4A);
  static const soft = Color(0xFF6E6A8F);
  static const card = Colors.white;

  static const tiles = [pink, orange, green, blue, purple, teal, Color(0xFFFF7AA2), Color(0xFF00B8D9)];
}

ThemeData appTheme(double textScale) {
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(seedColor: C.purple, primary: C.purple, secondary: C.orange),
    fontFamily: 'Nunito',
    scaffoldBackgroundColor: C.sky,
  );
  return base.copyWith(
    textTheme: base.textTheme.apply(bodyColor: C.ink, displayColor: C.ink).copyWith(
          headlineLarge: const TextStyle(fontFamily: 'Fredoka', fontWeight: FontWeight.w700, fontSize: 32, color: C.ink),
          headlineMedium: const TextStyle(fontFamily: 'Fredoka', fontWeight: FontWeight.w700, fontSize: 26, color: C.ink),
          titleLarge: const TextStyle(fontFamily: 'Fredoka', fontWeight: FontWeight.w600, fontSize: 22, color: C.ink),
          titleMedium: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17, color: C.ink),
          bodyLarge: const TextStyle(fontWeight: FontWeight.w700, fontSize: 17, color: C.ink),
          bodyMedium: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15, color: C.ink),
        ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: const BorderSide(color: Color(0xFFD9D2F5), width: 2)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: const BorderSide(color: C.purple, width: 2.5)),
      labelStyle: const TextStyle(fontWeight: FontWeight.w700, color: C.soft),
    ),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating, backgroundColor: C.ink),
    dialogTheme: DialogThemeData(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28))),
  );
}
