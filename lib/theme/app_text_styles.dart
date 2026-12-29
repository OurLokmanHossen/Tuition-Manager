import 'package:flutter/material.dart';

import 'app_colors.dart';

// Every text style from the Figma file, all in DM Sans (but pictureTitle).
// Name = Figma style name in camelCase, e.g. Heading/H1 -> headingH1.
// No color here: the theme gives text its color (AppColors.textPrimary),
// and a screen can change it with copyWith(color: ...).
//
// height = Figma line height / font size. Styles with "Auto" line height in
// Figma have no height here, so the font's own line height is used.
class AppTextStyles {
  static const fontFamily = 'DM Sans';

  // Display
  static const displayNumberLarge = TextStyle(
    fontFamily: fontFamily,
    fontSize: 42,
    fontWeight: FontWeight.w800,
  );
  static const displayLarge = TextStyle(
    fontFamily: fontFamily,
    fontSize: 32,
    fontWeight: FontWeight.w800,
  );

  // Heading (Figma centres text in the line, so leading is even)
  static const headingH1 = TextStyle(
    fontFamily: fontFamily,
    fontSize: 30,
    fontWeight: FontWeight.w800,
    height: 34.5 / 30,
    letterSpacing: -0.6,
    leadingDistribution: TextLeadingDistribution.even,
  );
  static const headingH2 = TextStyle(
    fontFamily: fontFamily,
    fontSize: 28,
    fontWeight: FontWeight.w800,
    height: 32.2 / 28,
    letterSpacing: -0.6,
    leadingDistribution: TextLeadingDistribution.even,
  );
  static const headingH3 = TextStyle(
    fontFamily: fontFamily,
    fontSize: 26,
    fontWeight: FontWeight.w800,
    height: 29.9 / 26,
    letterSpacing: -0.5,
    leadingDistribution: TextLeadingDistribution.even,
  );
  static const headingH4 = TextStyle(
    fontFamily: fontFamily,
    fontSize: 23,
    fontWeight: FontWeight.w800,
    height: 26.4 / 23,
    letterSpacing: -0.5,
    leadingDistribution: TextLeadingDistribution.even,
  );

  // Title
  static const titleXLarge = TextStyle(
    fontFamily: fontFamily,
    fontSize: 21,
    fontWeight: FontWeight.w700,
  );
  static const titleLarge = TextStyle(
    fontFamily: fontFamily,
    fontSize: 19,
    fontWeight: FontWeight.w800,
  );
  static const titleMedium = TextStyle(
    fontFamily: fontFamily,
    fontSize: 18,
    fontWeight: FontWeight.w700,
  );
  static const titleBase = TextStyle(
    fontFamily: fontFamily,
    fontSize: 16,
    fontWeight: FontWeight.w700,
  );
  static const titleSmall = TextStyle(
    fontFamily: fontFamily,
    fontSize: 15.5,
    fontWeight: FontWeight.w700,
  );

  // Label
  static const labelLarge = TextStyle(
    fontFamily: fontFamily,
    fontSize: 15,
    fontWeight: FontWeight.w700,
  );
  static const labelMedium = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w700,
  );
  static const labelSmall = TextStyle(
    fontFamily: fontFamily,
    fontSize: 13,
    fontWeight: FontWeight.w700,
  );

  // Body
  static const bodyLarge = TextStyle(
    fontFamily: fontFamily,
    fontSize: 15,
    fontWeight: FontWeight.w400,
  );
  static const bodyParagraph = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14.5,
    fontWeight: FontWeight.w400,
    height: 21 / 14.5,
    leadingDistribution: TextLeadingDistribution.even,
  );
  static const bodyMediumStrong = TextStyle(
    fontFamily: fontFamily,
    fontSize: 13.5,
    fontWeight: FontWeight.w600,
  );
  static const bodySmallStrong = TextStyle(
    fontFamily: fontFamily,
    fontSize: 13,
    fontWeight: FontWeight.w600,
  );

  // Caption
  static const captionRegular = TextStyle(
    fontFamily: fontFamily,
    fontSize: 12.5,
    fontWeight: FontWeight.w400,
  );
  static const captionBold = TextStyle(
    fontFamily: fontFamily,
    fontSize: 12.5,
    fontWeight: FontWeight.w700,
  );
  static const captionSemibold = TextStyle(
    fontFamily: fontFamily,
    fontSize: 12,
    fontWeight: FontWeight.w600,
  );

  // Overline and Micro
  static const overline = TextStyle(
    fontFamily: fontFamily,
    fontSize: 11.5,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.8,
  );
  static const microBold = TextStyle(
    fontFamily: fontFamily,
    fontSize: 11,
    fontWeight: FontWeight.w700,
  );
  static const microRegular = TextStyle(
    fontFamily: fontFamily,
    fontSize: 11,
    fontWeight: FontWeight.w400,
  );

  // Code (the OTP / verification code digits)
  static const codeOtp = TextStyle(
    fontFamily: fontFamily,
    fontSize: 22,
    fontWeight: FontWeight.w400,
    letterSpacing: 4,
  );

  // The big text on the Today pictures. Not in Figma, so it has its color.
  static const pictureTitle = TextStyle(
    fontFamily: 'Baloo 2',
    fontSize: 33,
    fontWeight: FontWeight.w800,
    height: 0.92,
    letterSpacing: -0.3,
    leadingDistribution: TextLeadingDistribution.even,
    color: AppColors.brandPrimaryDark,
  );
}
