import 'package:flutter/material.dart';

class AppColors {
  const AppColors._();

  static const emerald = Color(0xFF005B3F);
  static const primaryContainer = Color(0xFF20D88F);
  static const deepTeal = Color(0xFF006B86);
  static const blueAccent = Color(0xFF1178FF);
  static const smartBlue = Color(0xFF073B8E);
  static const nightNavy = Color(0xFF071A2F);
  static const saffron = Color(0xFFFFB000);
  static const softOffWhite = Color(0xFFF4FFF8);
  static const surfaceBright = Color(0xFFFFFFFF);
  static const surfaceContainer = Color(0xFFDDEFE8);
  static const surfaceContainerLow = Color(0xFFEAF8F1);
  static const outline = Color(0xFF23362E);
  static const outlineVariant = Color(0xFF8FB7A6);
  static const secondaryContainer = Color(0xFFE5F2FF);
  static const ink = Color(0xFF081711);
  static const darkSurface = Color(0xFF06110D);
  static const danger = Color(0xFFC62828);
  static const warning = Color(0xFFE27900);

  static const brandGradient = LinearGradient(
    colors: [nightNavy, smartBlue, emerald],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const civicBackdrop = LinearGradient(
    colors: [
      Color(0xFFEAFBF2),
      Color(0xFFEAF5FF),
      Color(0xFFFFF7DB),
    ],
    begin: Alignment.topCenter,
    end: Alignment.bottomRight,
  );

  static const glassGradient = LinearGradient(
    colors: [
      Color(0xEFFFFFFF),
      Color(0xBFFFFFFF),
      Color(0x99E9FFF5),
    ],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}
