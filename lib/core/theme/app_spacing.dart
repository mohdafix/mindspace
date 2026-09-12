import 'package:flutter/material.dart';

class AppSpacing {
  // Padding
  static const double screenPadding = 16.0;
  static const double cardPadding = 16.0;
  static const double cardPaddingLarge = 20.0;

  // Margins
  static const double cardMarginVertical = 6.0;
  static const double cardMarginHorizontal = 16.0;
  static const double sectionGap = 24.0;
  static const double elementGap = 8.0;
  static const double elementGapLarge = 12.0;

  // Border Radius
  static const double radiusCard = 20.0;
  static const double radiusButton = 16.0;
  static const double radiusChip = 12.0;
  static const double radiusNav = 28.0;
  static const double radiusSmall = 8.0;

  // Bottom Nav
  static const double bottomNavHeight = 64.0;
  static const double bottomNavHorizontalMargin = 16.0;
  static const double bottomNavBottomMargin = 16.0;

  // Convenience
  static const screenPaddingInsets = EdgeInsets.symmetric(horizontal: screenPadding);
  static const cardPaddingInsets = EdgeInsets.all(cardPadding);
  static const cardMarginInsets = EdgeInsets.symmetric(horizontal: cardMarginHorizontal, vertical: cardMarginVertical);
}
