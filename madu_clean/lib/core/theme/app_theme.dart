import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

class AppTheme {
  const AppTheme._();

  static ThemeData light({
    required Locale locale,
    required bool highContrast,
  }) {
    return _buildTheme(
      brightness: Brightness.light,
      locale: locale,
      highContrast: highContrast,
    );
  }

  static ThemeData dark({
    required Locale locale,
    required bool highContrast,
  }) {
    return _buildTheme(
      brightness: Brightness.dark,
      locale: locale,
      highContrast: highContrast,
    );
  }

  static ThemeData _buildTheme({
    required Brightness brightness,
    required Locale locale,
    required bool highContrast,
  }) {
    final isDark = brightness == Brightness.dark;
    final baseScheme = ColorScheme.fromSeed(
      seedColor: AppColors.emerald,
      brightness: brightness,
      primary: AppColors.emerald,
      secondary: AppColors.deepTeal,
      tertiary: AppColors.saffron,
      surface: isDark ? AppColors.darkSurface : AppColors.surfaceBright,
    );
    final scheme = highContrast
        ? baseScheme.copyWith(
            primary: isDark ? const Color(0xFF6EF0B1) : AppColors.emerald,
            secondary:
                isDark ? const Color(0xFF70D7EE) : const Color(0xFF005B73),
            outline: isDark ? Colors.white70 : Colors.black87,
          )
        : baseScheme.copyWith(
            primaryContainer: AppColors.primaryContainer,
            surfaceContainer: AppColors.surfaceContainer,
            surfaceContainerLow: AppColors.surfaceContainerLow,
            outline: AppColors.outline,
            outlineVariant: AppColors.outlineVariant,
          );

    final baseTextTheme = locale.languageCode == 'ta'
        ? GoogleFonts.muktaMalarTextTheme()
        : GoogleFonts.spaceGroteskTextTheme();
    final textTheme = baseTextTheme.copyWith(
      headlineLarge:
          baseTextTheme.headlineLarge?.copyWith(fontWeight: FontWeight.w900),
      headlineMedium:
          baseTextTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w900),
      headlineSmall:
          baseTextTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w900),
      titleLarge:
          baseTextTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
      titleMedium:
          baseTextTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900),
      titleSmall:
          baseTextTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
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
      labelLarge: baseTextTheme.labelLarge?.copyWith(
        fontSize: 16,
        fontWeight: FontWeight.w900,
      ),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor:
          isDark ? AppColors.darkSurface : AppColors.softOffWhite,
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        centerTitle: false,
        elevation: 0,
        foregroundColor: isDark ? Colors.white : AppColors.emerald,
        backgroundColor: Colors.transparent,
      ),
      cardTheme: CardTheme(
        elevation: 0,
        color: isDark ? const Color(0xFF17231F) : Colors.white,
        shadowColor: Colors.black.withOpacity(0.08),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: isDark ? Colors.white10 : AppColors.outlineVariant,
            width: 1.2,
          ),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        elevation: 0,
        height: 94,
        backgroundColor:
            isDark ? AppColors.darkSurface.withOpacity(0.94) : Colors.white,
        indicatorColor: AppColors.primaryContainer.withOpacity(0.22),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            size: selected ? 34 : 30,
            color: selected
                ? (isDark ? const Color(0xFF7DFFC4) : AppColors.emerald)
                : scheme.outline,
          );
        }),
        labelTextStyle: WidgetStateProperty.all(
          textTheme.labelSmall?.copyWith(
            fontSize: 13,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isDark ? const Color(0xFF17231F) : Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.outlineVariant, width: 1.4),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.outlineVariant, width: 1.4),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.primary, width: 2),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, 64),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 18),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          textStyle: textTheme.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(64, 64),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 17),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          side: BorderSide(color: scheme.outlineVariant, width: 1.4),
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
      chipTheme: ChipThemeData(
        labelStyle: textTheme.labelLarge?.copyWith(fontSize: 15),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: FadeUpwardsPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.windows: FadeUpwardsPageTransitionsBuilder(),
          TargetPlatform.macOS: FadeUpwardsPageTransitionsBuilder(),
          TargetPlatform.linux: FadeUpwardsPageTransitionsBuilder(),
        },
      ),
    );
  }
}
