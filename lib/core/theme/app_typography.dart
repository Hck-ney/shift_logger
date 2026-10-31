import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

/// Text styles ported from the Tailwind fontSize config.
/// Hanken Grotesk for UI text, JetBrains Mono for numeric labels.
abstract final class AppTextStyles {
  static TextStyle _hanken(double size, double lineHeight, FontWeight weight,
          {double letterSpacing = 0}) =>
      GoogleFonts.hankenGrotesk(
        fontSize: size,
        height: lineHeight / size,
        fontWeight: weight,
        letterSpacing: letterSpacing,
        color: AppColors.onSurface,
      );

  static TextStyle _mono(double size, double lineHeight, FontWeight weight,
          {double letterSpacing = 0}) =>
      GoogleFonts.jetBrainsMono(
        fontSize: size,
        height: lineHeight / size,
        fontWeight: weight,
        letterSpacing: letterSpacing,
        color: AppColors.onSurface,
      );

  static TextStyle get bodyMd => _hanken(14, 20, FontWeight.w400);
  static TextStyle get bodySm => _hanken(12, 16, FontWeight.w400);
  static TextStyle get caption =>
      _hanken(11, 14, FontWeight.w500, letterSpacing: 0.33);
  static TextStyle get titleMd => _hanken(14, 20, FontWeight.w600);
  static TextStyle get titleLg => _hanken(16, 22, FontWeight.w600);
  static TextStyle get headlineSm => _hanken(18, 24, FontWeight.w600);

  static TextStyle get labelNumericSm =>
      _mono(11, 14, FontWeight.w500, letterSpacing: 0.22);
  static TextStyle get labelNumericMd =>
      _mono(14, 18, FontWeight.w500, letterSpacing: -0.14);
}
