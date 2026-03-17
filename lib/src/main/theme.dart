part of 'package:edubus/main.dart';

ThemeData _buildTheme() {
  const bg = Color(0xFF0A0E1A);
  const surface = Color(0xFF111827);
  const surface2 = Color(0xFF1A2235);
  const border = Color(0xFF243049);
  const accent = Color(0xFF3B82F6);
  const accent2 = Color(0xFF06B6D4);
  const text = Color(0xFFE2E8F0);
  const text2 = Color(0xFF94A3B8);
  final base = ThemeData.dark();
  return base.copyWith(
    scaffoldBackgroundColor: bg,
    colorScheme: base.colorScheme.copyWith(
      primary: accent,
      secondary: accent2,
      surface: surface,
      onSurface: text,
      onPrimary: Colors.white,
    ),
    textTheme: GoogleFonts.dmSansTextTheme(base.textTheme).apply(
      bodyColor: text,
      displayColor: text,
    ),
    inputDecorationTheme: const InputDecorationTheme(
      filled: true,
      fillColor: surface2,
      labelStyle: TextStyle(color: text2),
      border: OutlineInputBorder(
        borderSide: BorderSide(color: border),
        borderRadius: BorderRadius.all(Radius.circular(12)),
      ),
      enabledBorder: OutlineInputBorder(
        borderSide: BorderSide(color: border),
        borderRadius: BorderRadius.all(Radius.circular(12)),
      ),
      focusedBorder: OutlineInputBorder(
        borderSide: BorderSide(color: accent),
        borderRadius: BorderRadius.all(Radius.circular(12)),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: accent,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
      ),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: surface,
      foregroundColor: text,
      elevation: 0,
    ),
    cardTheme: CardThemeData(
      color: surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: border),
      ),
    ),
  );
}
