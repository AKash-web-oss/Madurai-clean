import 'package:flutter/material.dart';

class AppColors {
  const AppColors._();

  static const navy = Color(0xFF071A45);
  static const primaryContainer = Color(0xFF0D3EA7);
  static const primaryFixed = Color(0xFFE8F0FF);
  static const emerald = Color(0xFF006B3F);
  static const emeraldHighlight = Color(0xFF83FBA5);
  static const smartCyan = Color(0xFF00A8C7);
  static const saffron = Color(0xFFFFB000);
  static const background = Color(0xFFF3F8FF);
  static const surface = Color(0xFFFFFFFF);
  static const surfaceContainer = Color(0xFFE3EBF7);
  static const ink = Color(0xFF071018);
  static const outline = Color(0xFF172033);
  static const outlineVariant = Color(0xFF9AA8C2);
  static const danger = Color(0xFFC62828);
  static const warning = Color(0xFFE27900);
  static const muted = Color(0xFF34415A);
  static const darkSurface = Color(0xFF06101F);

  static const opsGradient = LinearGradient(
    colors: [navy, primaryContainer],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const opsBackdrop = LinearGradient(
    colors: [
      Color(0xFFEAF1FF),
      Color(0xFFF5FBFF),
      Color(0xFFEAFBF2),
    ],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const glassGradient = LinearGradient(
    colors: [
      Color(0xEFFFFFFF),
      Color(0xC7FFFFFF),
      Color(0x99EAF4FF),
    ],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}
