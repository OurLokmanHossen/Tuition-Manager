import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/app_widgets.dart';
import '../onboarding/onboarding_land.dart' show drawCloud;
import '../today/today_picture.dart';

// The Students and Payments tabs before the first student: Tia in the hills
// beside a [board] or a page of the fee register, and one button.
class NoStudentsPage extends StatelessWidget {
  const NoStudentsPage.students({super.key, required this.onAddStudent})
    : tab = 'Students',
      title = 'No students yet',
      message = 'Add a student to see\ntheir classes here.',
      tia = 'tia_happy',
      board = true;

  const NoStudentsPage.payments({super.key, required this.onAddStudent})
    : tab = 'Payments',
      title = 'No fees yet',
      message = 'Add a student to keep\ntrack of their fees.',
      tia = 'tia_wallet',
      board = false;

  final String tab;
  final String title;
  final String message;
  final String tia; // the image of Tia
  final bool board; // true = the school board, false = the fee page
  final VoidCallback onAddStudent;

  @override
  Widget build(BuildContext context) {
    return ListView(
      // Room at the bottom for the tab bar.
      padding: const EdgeInsets.fromLTRB(22, 22, 22, 120),
      children: [
        Text(
          tab,
          textAlign: TextAlign.center,
          style: AppTextStyles.headingH1.copyWith(color: AppColors.textPrimary),
        ),
        const SizedBox(height: 16),
        HillPicture(
          size: const Size(368, 546),
          painter: _NoStudentsPainter(board: board),
          children: [
            Positioned(
              left: board ? 48 : 40,
              bottom: 52,
              child: Image.asset(
                'assets/images/$tia.png',
                height: 146,
                excludeFromSemantics: true,
              ),
            ),
            Positioned(
              top: 34,
              left: 16,
              right: 16,
              child: Column(
                children: [
                  Text(
                    title,
                    style: AppTextStyles.pictureTitle.copyWith(fontSize: 42),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    message,
                    textAlign: TextAlign.center,
                    style: AppTextStyles.bodyLarge.copyWith(
                      fontSize: 20,
                      color: AppColors.textStrong,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        AddFirstStudentButton(onPressed: onAddStudent),
      ],
    );
  }
}

class _NoStudentsPainter extends CustomPainter {
  const _NoStudentsPainter({required this.board});

  final bool board;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawColor(AppColors.brandSky, BlendMode.src);
    canvas.translate(0, 90); // more sky than the Today pictures
    drawSun(canvas, const Offset(64, 134), 33);
    drawCloud(canvas, 78, 132, 0.85);
    drawCloud(canvas, 262, 96, 0.75);
    drawBackHills(canvas);
    drawGround(canvas);
    board ? _drawBoard(canvas) : _drawFeePage(canvas);
  }

  @override
  bool shouldRepaint(_NoStudentsPainter old) => board != old.board;
}

void _drawShadow(Canvas canvas, Offset center, double width) => canvas.drawOval(
  Rect.fromCenter(center: center, width: width, height: 12),
  Paint()..color = AppColors.brandPrimaryDark.withValues(alpha: 0.35),
);

// A green board on three legs, with ABC on it.
void _drawBoard(Canvas canvas) {
  _drawShadow(canvas, const Offset(272, 362), 148);
  final leg = linePaint(AppColors.pictureWoodDark, 6);
  canvas.drawLine(const Offset(214, 356), const Offset(232, 214), leg);
  canvas.drawLine(const Offset(330, 356), const Offset(312, 214), leg);
  canvas.drawLine(const Offset(272, 356), const Offset(272, 200), leg);
  drawBox(
    canvas,
    const Rect.fromLTWH(194, 206, 156, 108),
    10,
    AppColors.pictureWood,
  );
  drawBox(
    canvas,
    const Rect.fromLTWH(202, 214, 140, 92),
    5,
    AppColors.brandPrimaryDark,
  );

  final chalk = linePaint(AppColors.surfaceWhite, 3.4);
  canvas.drawPath(
    Path()
      // A
      ..moveTo(224, 254)
      ..lineTo(232, 232)
      ..lineTo(240, 254)
      ..moveTo(227, 247)
      ..lineTo(237, 247)
      // B
      ..moveTo(252, 243)
      ..lineTo(258, 243)
      ..arcToPoint(
        const Offset(258, 232),
        radius: const Radius.circular(5.5),
        clockwise: false,
      )
      ..lineTo(252, 232)
      ..lineTo(252, 254)
      ..lineTo(259, 254)
      ..arcToPoint(
        const Offset(259, 243),
        radius: const Radius.circular(5.5),
        clockwise: false,
      )
      // C
      ..moveTo(293, 236)
      ..arcToPoint(
        const Offset(293, 250),
        radius: const Radius.circular(11),
        largeArc: true,
        clockwise: false,
      ),
    chalk,
  );
  final faint = linePaint(AppColors.whiteHalf, 3.4);
  canvas.drawLine(const Offset(222, 274), const Offset(300, 274), faint);
  canvas.drawLine(const Offset(222, 288), const Offset(270, 288), faint);
  drawBox(
    canvas,
    const Rect.fromLTWH(306, 296, 20, 6),
    3,
    AppColors.surfaceWhite,
  );
}

// An empty page of the fee register: the PAID stamps are still missing.
void _drawFeePage(Canvas canvas) {
  _drawShadow(canvas, const Offset(262, 352), 160);
  // Tilted a little around its middle.
  canvas.translate(260, 260);
  canvas.rotate(0.05);
  canvas.translate(-260, -260);
  drawBox(
    canvas,
    const Rect.fromLTWH(185, 182, 150, 166),
    16,
    AppColors.borderSubtle,
  );
  drawBox(
    canvas,
    const Rect.fromLTWH(176, 172, 168, 168),
    16,
    AppColors.surfaceWhite,
  );
  canvas.drawLine(
    const Offset(202, 172),
    const Offset(202, 340),
    linePaint(AppColors.paperMargin, 1.6),
  );
  const names = [52.0, 44.0, 58.0]; // how long the three grey names are
  for (final (i, width) in names.indexed) {
    final y = 178.0 + 40 * i;
    canvas.drawLine(
      Offset(176, y + 40),
      Offset(344, y + 40),
      linePaint(AppColors.brandMintSoft, 1.6),
    );
    canvas.drawCircle(
      Offset(188, y + 20),
      5,
      Paint()..color = AppColors.surfaceBackground,
    );
    const grey = AppColors.borderSubtle;
    drawBox(canvas, Rect.fromLTWH(212, y + 14, width, 7), 3.5, grey);
    drawBox(canvas, Rect.fromLTWH(212, y + 26, width * 0.6, 6), 3, grey);
    canvas.save();
    canvas.translate(288, y + 10);
    const DashedBorder(
      color: AppColors.brandMint,
      radius: 5,
    ).paint(canvas, const Size(44, 22));
    canvas.restore();
  }
}
