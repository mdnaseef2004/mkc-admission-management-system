import 'package:flutter/material.dart';

/// Official MKC Admission colour tokens inspired by soft iOS CRM surfaces.
abstract final class AppColors {
  // Brand Primary Colours
  static const Color royalBlue = Color(0xFF315EFB);
  static const Color deepNavy = Color(0xFF14213D);
  static const Color violet = Color(0xFF7957E8);
  static const Color skyBlue = Color(0xFF56B4FF);

  // Status Colours
  static const Color statusCompleted = Color(0xFF16A36A);
  static const Color statusCompletedSoft = Color(0xFFDCFCE7);
  static const Color statusProcessing = Color(0xFFF59E0B);
  static const Color statusProcessingSoft = Color(0xFFFEF3C7);
  static const Color statusDenied = Color(0xFFE5484D);
  static const Color statusDeniedSoft = Color(0xFFFEE2E2);

  // Admin Role Identity Colours
  static const Color admissionYellow = Color(0xFFF59E0B);
  static const Color admissionYellowSoft = Color(0xFFFEF3C7);
  static const Color admissionYellowDark = Color(0xFFB45309);

  static const Color institutionBlue = Color(0xFF315EFB);
  static const Color institutionBlueSoft = Color(0xFFDBEAFE);

  static const Color superPurple = Color(0xFF7957E8);
  static const Color superPurpleSoft = Color(0xFFEDE9FE);

  // Light Mode Surfaces (Whisper-soft iOS canvas matching reference)
  static const Color lightBackground = Color(0xFFF4F6FB);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightInputFill = Color(0xFFF7F9FD);
  static const Color lightBorder = Color(0xFFE6ECF5);
  static const Color lightTextPrimary = Color(0xFF14213D);
  static const Color lightTextSecondary = Color(0xFF64748B);

  // Dark Mode Surfaces
  static const Color darkBackground = Color(0xFF0B1120);
  static const Color darkSurface = Color(0xFF131C31);
  static const Color darkInputFill = Color(0xFF1A2540);
  static const Color darkBorder = Color(0xFF243252);
  static const Color darkTextPrimary = Color(0xFFF8FAFC);
  static const Color darkTextSecondary = Color(0xFF94A3B8);
}
