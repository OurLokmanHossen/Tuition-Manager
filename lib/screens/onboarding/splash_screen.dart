import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';

// S01: green screen with Tia while the app starts.
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  // Colors only used here (not Figma styles).

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light, // white status bar icons
      child: Scaffold(
        body: Container(
          width: double.infinity,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [AppColors.brandPrimary, AppColors.brandPrimaryDeep],
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 160,
                height: 160,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: AppColors.whiteFaint, // white 10%
                  shape: BoxShape.circle,
                ),
                child: Image.asset(
                  'assets/images/tia_neutral.png',
                  width: 106,
                  height: 118.72,
                  semanticLabel: 'Tia, the app mascot',
                ),
              ),
              const SizedBox(height: 34),
              Text(
                'Tuition Manager',
                style: AppTextStyles.headingH2.copyWith(
                  color: AppColors.textOnPrimary,
                ),
              ),
              const SizedBox(height: 9),
              Text(
                'Teach. Track. Grow.',
                style: AppTextStyles.labelLarge.copyWith(
                  color: AppColors.brandPrimarySoft,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
