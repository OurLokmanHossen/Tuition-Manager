import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_radius.dart';
import 'app_text_styles.dart';

// The one theme of the app. Everything Flutter draws by itself (loading
// circle, messages, dialogs, text cursor) takes its look from here.
ThemeData buildAppTheme() {
  return ThemeData(
    fontFamily: AppTextStyles.fontFamily,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.brandPrimary,
      primary: AppColors.brandPrimary,
      error: AppColors.statusError,
      surface: AppColors.surfaceWhite,
      onSurface: AppColors.textPrimary,
    ),
    scaffoldBackgroundColor: AppColors.surfaceBackground,
    dialogTheme: DialogThemeData(
      backgroundColor: AppColors.surfaceWhite,
      barrierColor: AppColors.overlayScrim,
      insetPadding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: AppRadius.sheet),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: AppColors.textPrimary,
      actionTextColor: AppColors.brandMint,
      contentTextStyle: AppTextStyles.bodyParagraph.copyWith(
        color: AppColors.textOnPrimary,
      ),
    ),
  );
}
