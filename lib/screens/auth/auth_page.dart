import 'dart:math' show max;

import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_radius.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/page_widgets.dart';
import '../onboarding/onboarding_land.dart' show drawCloud;
import '../today/today_picture.dart';
import 'auth_widgets.dart' show MaxWidth;

// The look of log in, sign up, forgot password and the Pro page:
// Tia in the hills on top, and a plain sheet over them. All of it scrolls.
class AuthPage extends StatelessWidget {
  const AuthPage({
    super.key,
    required this.title,
    this.note,
    required this.children,
    this.link,
    this.leading = const BackSquareButton(),
    this.trailing,
    this.goldCard = false,
  });

  final String title; // one or two short lines
  final String? note;
  final List<Widget> children;
  final Widget? link; // at the bottom of the screen
  final Widget leading;
  final Widget? trailing; // top right, in the place of the sun
  final bool goldCard; // Tia wears the Pro card

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surfaceBackground,
      body: LayoutBuilder(
        builder: (context, screen) {
          // No wider than a phone on tablets.
          final side = max(24.0, (screen.maxWidth - MaxWidth.width) / 2);
          return SingleChildScrollView(
            physics: const ClampingScrollPhysics(),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: screen.maxHeight),
              child: SafeArea(
                minimum: const EdgeInsets.only(bottom: 16),
                child: CustomPaint(
                  painter: _LandPainter(sun: trailing == null),
                  child: Column(
                    // Keeps [link] at the bottom of a tall screen.
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        children: [
                          Padding(
                            padding: EdgeInsets.symmetric(horizontal: side),
                            child: _buildTop(),
                          ),
                          _buildSheet(side),
                        ],
                      ),
                      ?link,
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildTop() {
    return SizedBox(
      height: _LandPainter.sheetTop,
      child: Stack(
        children: [
          Positioned(top: 12, child: leading),
          if (trailing != null) Positioned(top: 14, right: 0, child: trailing!),
          Positioned(
            left: 0,
            right: 98, // ends before the hair of Tia
            top: 68,
            height: 72,
            // A long title shrinks instead of wrapping.
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.topLeft,
              child: Text(
                title,
                textScaler: TextScaler.noScaling, // big enough already
                style: AppTextStyles.pictureTitle.copyWith(fontSize: 37),
              ),
            ),
          ),
          Positioned(right: 15, bottom: 10, child: _Tia(goldCard)),
        ],
      ),
    );
  }

  Widget _buildSheet(double side) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(side, 24, side, 16),
      decoration: BoxDecoration(
        color: AppColors.surfaceBackground,
        borderRadius: BorderRadius.vertical(top: AppRadius.sheet.topLeft),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (note != null) ...[
            Text(
              note!,
              style: AppTextStyles.bodyLarge.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 18),
          ],
          ...children,
        ],
      ),
    );
  }
}

// Tia with a small teacher card around her neck.
class _Tia extends StatelessWidget {
  const _Tia(this.goldCard);

  final bool goldCard;

  static const width = 123.0;
  static const height = 138.0;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      foregroundPainter: _BadgePainter(goldCard),
      child: Image.asset(
        'assets/images/tia_cheer.png',
        width: width,
        height: height,
        excludeFromSemantics: true,
      ),
    );
  }
}

class _BadgePainter extends CustomPainter {
  const _BadgePainter(this.gold);

  final bool gold;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawPath(
      Path()
        ..moveTo(25, 78)
        ..quadraticBezierTo(44, 92, 63, 98)
        ..quadraticBezierTo(82, 92, 101, 78),
      linePaint(AppColors.statusProGold, 6),
    );
    canvas.translate(56.4, 104.5);
    canvas.rotate(-0.07);
    canvas.scale(0.86);
    final card = RRect.fromLTRBR(
      -21,
      -18.5,
      21,
      18.5,
      const Radius.circular(7),
    );
    canvas.drawRRect(card, Paint()..color = AppColors.surfaceWhite);
    canvas.save();
    canvas.clipRRect(card);
    canvas.drawRect(
      const Rect.fromLTRB(-21, -18.5, 21, -7.5),
      Paint()
        ..color = gold ? AppColors.statusProGold : AppColors.brandPrimaryDark,
    );
    canvas.restore();
    canvas.drawRRect(
      card,
      linePaint(
        gold ? AppColors.pictureGoldShade : AppColors.brandPrimaryDark,
        1.6,
      ),
    );
    canvas.drawCircle(
      const Offset(-10, 3.5),
      5,
      Paint()..color = AppColors.brandMint,
    );
    final line = linePaint(AppColors.brandMint, 3);
    canvas.drawLine(const Offset(0, 1), const Offset(14, 1), line);
    canvas.drawLine(const Offset(0, 7.5), const Offset(10, 7.5), line);
  }

  @override
  bool shouldRepaint(_BadgePainter old) => old.gold != gold;
}

// Sky, sun, clouds, trees and hills, drawn for a screen 412 wide.
class _LandPainter extends CustomPainter {
  const _LandPainter({required this.sun});

  final bool sun;

  static const sheetTop = 239.0;

  @override
  void paint(Canvas canvas, Size size) {
    // Ends just under the round corners of the sheet.
    canvas.clipRect(Rect.fromLTRB(0, -300, size.width, sheetTop + 40));
    canvas.drawColor(AppColors.brandSky, BlendMode.src);
    canvas.translate((size.width - 412) / 2, 0);
    if (sun) {
      drawSun(canvas, const Offset(372, 37), 25);
      drawCloud(canvas, 334, 43, 0.7);
    }
    drawCloud(canvas, 120, 19, 0.7);
    drawWideHill(
      canvas,
      AppColors.brandMint,
      Path()
        ..moveTo(-pastScreen, 140)
        ..lineTo(-420, 140)
        ..cubicTo(-280, 140, -70, 205, 0, 159)
        ..cubicTo(70, 113, 150, 119, 226, 145)
        ..cubicTo(302, 171, 346, 159, 412, 117)
        ..cubicTo(478, 75, 640, 130, 780, 130)
        ..lineTo(pastScreen, 130),
    );
    drawWideHill(
      canvas,
      AppColors.brandMintStrong,
      Path()
        ..moveTo(-pastScreen, 180)
        ..lineTo(-420, 180)
        ..cubicTo(-280, 180, -70, 221, 0, 193)
        ..cubicTo(70, 165, 150, 169, 222, 185)
        ..cubicTo(294, 201, 346, 189, 412, 161)
        ..cubicTo(478, 133, 640, 175, 780, 175)
        ..lineTo(pastScreen, 175),
    );
    drawTree(canvas, 48, 219, 0.85, AppColors.brandPrimaryDark);
    drawTree(canvas, 78, 217, 0.6, AppColors.brandPrimary);
    drawWideHill(
      canvas,
      AppColors.brandPrimary,
      Path()
        ..moveTo(-pastScreen, 215)
        ..lineTo(-420, 215)
        ..cubicTo(-300, 215, -90, 239, 0, 221)
        ..cubicTo(90, 203, 170, 209, 244, 214)
        ..cubicTo(318, 219, 356, 215, 412, 203)
        ..cubicTo(468, 191, 640, 212, 780, 212)
        ..lineTo(pastScreen, 212),
    );
  }

  @override
  bool shouldRepaint(_LandPainter old) => old.sun != sun;
}

const pastScreen = 3000.0; // further than the edge of any screen

// One hill as wide as any screen. The [top] line is curved from -420 to 780,
// wide enough for a tablet; below it all is filled.
void drawWideHill(Canvas canvas, Color color, Path top) => canvas.drawPath(
  top
    ..lineTo(pastScreen, pastScreen)
    ..lineTo(-pastScreen, pastScreen),
  Paint()..color = color,
);
