import 'package:material_ui/material_ui.dart';

import '../../domain/entities/app_settings.dart';

/// App-wide Material theme. Seeded from the user's colour pick, with Srisarni
/// canvas / card radii layered on so surfaces match DESIGN.md.
abstract final class AppTheme {
  static const _canvas = Color(0xFFF5F7FA);
  static const _darkCanvas = Color(0xFF071227);
  static const _border = Color(0xFFE3E8EF);
  static const _darkBorder = Color(0xFF1B2A41);

  static ThemeData light(ThemeColor color) => ThemeData(
        colorSchemeSeed: Color(color.argb),
        useMaterial3: true,
        scaffoldBackgroundColor: _canvas,
        cardTheme: CardThemeData(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: _border),
          ),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(52),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
        ),
        navigationBarTheme: const NavigationBarThemeData(
          backgroundColor: Colors.white,
        ),
      );

  static ThemeData dark(ThemeColor color) => ThemeData(
        colorSchemeSeed: Color(color.argb),
        brightness: Brightness.dark,
        useMaterial3: true,
        scaffoldBackgroundColor: _darkCanvas,
        cardTheme: CardThemeData(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: _darkBorder),
          ),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(52),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
        ),
      );
}
