import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_radius.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/page_widgets.dart';
import '../onboarding/onboarding_land.dart' show drawCloud;
import '../today/today_picture.dart';
import 'auth_widgets.dart' show MaxWidth;

// The look of the first log-in page and of "Check your email": Tia in a round
// hill picture, like on Today, with one title and one line under it.
class PicturePage extends StatelessWidget {
  const PicturePage({
    super.key,
    required this.title,
    required this.text,
    required this.children,
    this.withLetter = false,
    this.onBack,
  });

  final String title;
  final String text;
  final List<Widget> children;
  final bool withLetter; // Tia looks over an envelope
  final VoidCallback? onBack; // null = no back button

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surfaceBackground,
      body: SafeArea(
        minimum: const EdgeInsets.only(bottom: 16),
        child: LayoutBuilder(
          builder: (context, screen) => MaxWidth(
            child: Column(
              children: [
                if (onBack != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: BackSquareButton(onPressed: onBack),
                    ),
                  ),
                // The picture takes the room that the text leaves.
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                    child: _buildPicture(),
                  ),
                ),
                // Very big text scrolls instead of pushing the picture away.
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: screen.maxHeight * 0.7,
                  ),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(24, 30, 24, 8),
                    child: _buildText(),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // Drawn 368 wide and then scaled. The sun and clouds hang from the top, the
  // hills stand on the bottom, so any height looks right.
  Widget _buildPicture() {
    return ClipRRect(
      borderRadius: AppRadius.sheet,
      child: LayoutBuilder(
        builder: (context, box) => FittedBox(
          child: CustomPaint(
            painter: const _LandPainter(),
            foregroundPainter: withLetter ? const _LetterPainter() : null,
            child: Container(
              width: 368,
              height: 368 * box.maxHeight / box.maxWidth,
              padding: EdgeInsets.only(bottom: withLetter ? 88 : 24),
              alignment: Alignment.bottomCenter,
              child: Image.asset(
                'assets/images/${withLetter ? 'tia_happy' : 'tia_cheer'}.png',
                height: withLetter ? 178 : 224,
                excludeFromSemantics: true,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildText() {
    return Column(
      children: [
        Text(
          title,
          textAlign: TextAlign.center,
          style: AppTextStyles.headingH1.copyWith(color: AppColors.textPrimary),
        ),
        const SizedBox(height: 6),
        Text(
          text,
          textAlign: TextAlign.center,
          style: AppTextStyles.bodyLarge.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
        ...children,
      ],
    );
  }
}

class _LandPainter extends CustomPainter {
  const _LandPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawColor(AppColors.brandSky, BlendMode.src);
    drawSun(canvas, const Offset(296, 78), 31);
    drawCloud(canvas, 250, 88, 0.95);
    drawCloud(canvas, 36, 112, 0.95);
    canvas.translate(0, size.height - 404); // the ground ends at 404
    drawBackHills(canvas);
    drawTree(canvas, 40, 352, 1.05, AppColors.brandPrimaryDark);
    drawTree(canvas, 78, 350, 0.75, AppColors.brandPrimary);
    drawTree(canvas, 330, 346, 1.05, AppColors.brandPrimaryDark);
    drawGround(canvas);
  }

  @override
  bool shouldRepaint(_LandPainter old) => false;
}

// A white envelope with a gold seal, in front of Tia.
class _LetterPainter extends CustomPainter {
  const _LetterPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.translate(size.width / 2, size.height - 92);
    canvas.drawOval(
      const Rect.fromLTRB(-96, 50, 96, 75),
      Paint()..color = AppColors.brandPrimaryDeep.withValues(alpha: 0.45),
    );
    canvas.clipRRect(
      RRect.fromLTRBR(-93, -62, 93, 62, const Radius.circular(14)),
    );
    canvas.drawColor(AppColors.surfaceWhite, BlendMode.src);

    final fold = linePaint(AppColors.brandMint, 3);
    canvas.drawLine(const Offset(-88, 57), const Offset(-24, 0), fold);
    canvas.drawLine(const Offset(88, 57), const Offset(24, 0), fold);
    final flap = Path()
      ..moveTo(-93, -62)
      ..lineTo(-12, 14)
      ..quadraticBezierTo(0, 24, 12, 14)
      ..lineTo(93, -62)
      ..close();
    canvas.drawPath(flap, Paint()..color = AppColors.brandPrimarySoft);
    canvas.drawPath(flap, fold);

    canvas.drawCircle(
      const Offset(0, 16),
      19.5,
      Paint()..color = AppColors.statusProGold,
    );
    canvas.drawPath(
      Path()
        ..moveTo(-8, 16)
        ..lineTo(-2, 22)
        ..lineTo(9, 10),
      linePaint(AppColors.brandPrimaryDark, 4.8),
    );
  }

  @override
  bool shouldRepaint(_LetterPainter old) => false;
}
