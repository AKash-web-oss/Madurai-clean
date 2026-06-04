import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

class AppTheme {
  const AppTheme._();

  static ThemeData light() {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.navy,
      primary: AppColors.navy,
      secondary: AppColors.emerald,
      tertiary: AppColors.saffron,
      surface: AppColors.surface,
      brightness: Brightness.light,
    ).copyWith(
      primaryContainer: AppColors.primaryContainer,
      secondaryContainer: AppColors.emeraldHighlight,
      outline: AppColors.outline,
      outlineVariant: AppColors.outlineVariant,
    );
    return _base(scheme).copyWith(
      scaffoldBackgroundColor: AppColors.background,
      cardTheme: _cardTheme(Colors.white),
    );
  }

  static ThemeData dark() {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.navy,
      primary: const Color(0xFF91B4F2),
      secondary: const Color(0xFF6BD6A4),
      tertiary: AppColors.saffron,
      surface: const Color(0xFF172033),
      brightness: Brightness.dark,
    );
    return _base(scheme).copyWith(
      scaffoldBackgroundColor: AppColors.darkSurface,
      cardTheme: _cardTheme(const Color(0xFF172033)),
    );
  }

  static ThemeData _base(ColorScheme scheme) {
    final baseTextTheme = GoogleFonts.spaceGroteskTextTheme();
    final textTheme = baseTextTheme.copyWith(
      displayLarge:
          baseTextTheme.displayLarge?.copyWith(fontWeight: FontWeight.w900),
      displayMedium:
          baseTextTheme.displayMedium?.copyWith(fontWeight: FontWeight.w900),
      displaySmall:
          baseTextTheme.displaySmall?.copyWith(fontWeight: FontWeight.w900),
      headlineLarge:
          baseTextTheme.headlineLarge?.copyWith(fontWeight: FontWeight.w900),
      headlineMedium:
          baseTextTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w900),
      headlineSmall:
          baseTextTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w900),
      titleLarge:
          baseTextTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
      titleMedium:
          baseTextTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
      titleSmall:
          baseTextTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
      labelLarge: baseTextTheme.labelLarge?.copyWith(
        fontSize: 16,
        fontWeight: FontWeight.w900,
      ),
      bodyLarge: baseTextTheme.bodyLarge?.copyWith(
        fontSize: 18,
        height: 1.45,
        fontWeight: FontWeight.w600,
      ),
      bodyMedium: baseTextTheme.bodyMedium?.copyWith(
        fontSize: 16,
        height: 1.45,
        fontWeight: FontWeight.w600,
      ),
      bodySmall: baseTextTheme.bodySmall?.copyWith(
        fontSize: 14,
        height: 1.35,
        fontWeight: FontWeight.w600,
      ),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      textTheme: textTheme,
      appBarTheme: const AppBarTheme(
        elevation: 0,
        centerTitle: false,
        backgroundColor: Colors.transparent,
        foregroundColor: AppColors.navy,
      ),
      navigationBarTheme: NavigationBarThemeData(
        elevation: 0,
        height: 96,
        backgroundColor: scheme.surface.withOpacity(0.94),
        indicatorColor: AppColors.emeraldHighlight.withOpacity(0.72),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            size: selected ? 34 : 30,
            color: selected ? AppColors.navy : AppColors.muted,
          );
        }),
        labelTextStyle: WidgetStatePropertyAll(
          GoogleFonts.spaceGrotesk(fontSize: 13, fontWeight: FontWeight.w900),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AppColors.outline, width: 2),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AppColors.outline, width: 2),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AppColors.navy, width: 3),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.navy,
          foregroundColor: Colors.white,
          minimumSize: const Size(64, 64),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 18),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          textStyle: textTheme.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.navy,
          minimumSize: const Size(64, 64),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 17),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          side: const BorderSide(color: AppColors.outline, width: 2),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          minimumSize: const Size(58, 58),
          iconSize: 30,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
      ),
    );
  }

  static CardTheme _cardTheme(Color color) {
    return CardTheme(
      color: color,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: const BorderSide(color: AppColors.outline, width: 2),
      ),
    );
  }
}
