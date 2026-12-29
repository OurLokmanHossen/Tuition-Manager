import 'package:flutter/material.dart';

// The color styles used from the Figma file "Tuition Manager — Tia".
// Name = Figma style name in camelCase, e.g. Brand/Primary -> brandPrimary.
class AppColors {
  // Brand
  static const brandPrimary = Color(0xFF0B7A57);
  static const brandPrimaryDark = Color(0xFF0B5E43);
  static const brandPrimarySoft = Color(0xFFE2EFE6);
  static const brandPrimarySofter = Color(0xFFE8F0EA);
  static const brandPrimaryTint = Color(0xFFE1F2E7);
  static const brandPrimaryDeep = Color(0xFF06573E); // end of green gradients
  static const brandMint = Color(0xFFA9D5BC);
  static const brandMintSoft = Color(0xFFC3E3D0);
  static const brandMintStrong = Color(0xFF6DB995);
  static const brandSky = Color(0xFFCFE8DA); // sky in the pictures

  // Text
  static const textPrimary = Color(0xFF121613);
  static const textStrong = Color(0xFF2A332D);
  static const textBody = Color(0xFF4D5A51);
  static const textSecondary = Color(0xFF5E6A62);
  static const textTertiary = Color(0xFF8A968E);
  static const textDisabled = Color(0xFFB7C2BA);
  static const textOnPrimary = Color(0xFFFFFFFF);
  static const textOnTint = Color(0xFF2A4A39); // notes in a soft green box
  static const textOnGold = Color(0xFF3A2A00);

  // Surface
  static const surfaceWhite = Color(0xFFFFFFFF);
  static const surfaceBackground = Color(0xFFF3F6F3); // every screen
  static const surfaceSubtle = Color(0xFFEEF2EF);
  static const surfaceMuted = Color(0xFFF1F5F2);

  // Border
  static const borderSubtle = Color(0xFFDCE3DD);
  static const borderDefault = Color(0xFFB9C4BC);
  static const borderStrong = Color(0xFF9AA79E);
  static const borderEmphasis = Color(0xFF8A968E);

  // Neutral
  static const neutralBlack = Color(0xFF111111);

  // Status
  static const statusError = Color(0xFFD93036);
  static const statusErrorSoft = Color(0xFFFDE8E8);
  static const statusProGold = Color(0xFFF2C14E);
  static const statusProGoldText = Color(0xFF8A6300);
  static const statusProGoldSoft = Color(0xFFFCEFC7);

  // Paper and wood, in the pictures and on the Payments page
  static const paperMargin = Color(0xFFF0B9A8);
  static const paperHighlighter = Color(0xFFFBE08F);
  static const pictureGoldShade = Color(0xFFD9A535);
  static const pictureWood = Color(0xFFB98F56);
  static const pictureWoodDark = Color(0xFF8A6A3F);

  // See-through: 0x73 = 45%, 0x24 = 14%, 0x8C = 55%
  static const overlayScrim = Color(0x73121613); // behind dialogs and sheets
  static const whiteFaint = Color(0x24FFFFFF);
  static const whiteHalf = Color(0x8CFFFFFF);
  static const shadow = Color(0x240B3C28);
}
