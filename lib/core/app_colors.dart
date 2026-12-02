import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // Brand colors: the same in light and dark
  static const primary = Color(0xFF0E7C86);
  static const primaryDark = Color(0xFF00626A);
  static const accent = Color(0xFFFF8A4C);

  // Light palette
  static const background = Color(0xFFF5FAFF);
  static const textDark = Color(0xFF0E1D26);

  // Dark palette
  static const darkBackground = Color(0xFF0E1A21);
  static const darkSurface = Color(0xFF16252E);

  /// Secondary text. It is used inside const widgets, which cannot follow
  /// the theme, so it is a mid-tone that stays readable on both light and
  /// dark surfaces (slightly softer than before in light mode).
  static const textMuted = Color(0xFF74818A);
}