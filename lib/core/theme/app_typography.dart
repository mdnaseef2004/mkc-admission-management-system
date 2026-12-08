import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_colors.dart';

/// Mandatory Poppins typography hierarchy used across the entire MKC Admission app.
abstract final class AppTypography {
  static final Map<FontWeight, TextStyle> _poppinsWeightCache = {};

  static TextStyle _base(FontWeight weight) =>
      _poppinsWeightCache.putIfAbsent(
        weight,
        () => GoogleFonts.poppins(fontWeight: weight),
      );

  static TextStyle regular({
    double size = 14,
    Color? color,
    double? height,
  }) {
    return _base(FontWeight.w400).copyWith(
      fontSize: size,
      color: color,
      height: height,
    );
  }

  static TextStyle medium({
    double size = 13,
    Color? color,
    double? height,
  }) {
    return _base(FontWeight.w500).copyWith(
      fontSize: size,
      color: color,
      height: height,
    );
  }

  static TextStyle semiBold({
    double size = 16,
    Color? color,
    double? height,
  }) {
    return _base(FontWeight.w600).copyWith(
      fontSize: size,
      color: color,
      height: height,
    );
  }

  static TextStyle bold({
    double size = 22,
    Color? color,
    double? height,
  }) {
    return _base(FontWeight.w700).copyWith(
      fontSize: size,
      color: color,
      height: height,
    );
  }

  static TextStyle extraBold({
    double size = 28,
    Color? color,
    double? height,
  }) {
    return _base(FontWeight.w800).copyWith(
      fontSize: size,
      color: color,
      height: height,
    );
  }

  static TextTheme buildTextTheme({required bool isDark}) {
    final primary = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final secondary = isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    return GoogleFonts.poppinsTextTheme().copyWith(
      displaySmall: extraBold(size: 28, color: primary),
      headlineMedium: bold(size: 22, color: primary),
      titleLarge: semiBold(size: 18, color: primary),
      titleMedium: semiBold(size: 16, color: primary),
      bodyLarge: regular(size: 15, color: primary),
      bodyMedium: regular(size: 14, color: primary),
      bodySmall: regular(size: 12, color: secondary),
      labelLarge: medium(size: 14, color: primary),
      labelMedium: medium(size: 12, color: secondary),
    );
  }
}
