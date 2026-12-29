import 'dart:math';

import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_radius.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/app_widgets.dart';
import '../onboarding/onboarding_land.dart' show drawCloud;

// The hill pictures on the Today page. Each one is drawn on a box of a fixed
// size and then scaled to the width of the screen, text included.

// A day with classes: Tia walks to the house, one step for each class taught.
class ClassDayPicture extends StatelessWidget {
  const ClassDayPicture({super.key, required this.done, required this.total});

  final int done;
  final int total;

  @override
  Widget build(BuildContext context) {
    final allDone = done == total;
    return TweenAnimationBuilder<double>(
      tween: Tween(end: done.toDouble()),
      duration: motionTime(context, 500),
      curve: Curves.easeOut,
      builder: (context, taught, _) {
        final double tiaX = 14 + 208 * min(taught / total, 1);
        return HillPicture(
          size: const Size(368, 210),
          painter: _ClassDayPainter(tiaX: tiaX, showPath: !allDone),
          children: [
            Positioned(
              left: tiaX,
              bottom: 7,
              child: Image.asset(
                'assets/images/${allDone ? 'tia_cheer' : 'tia_happy'}.png',
                height: allDone ? 64 : 58,
                excludeFromSemantics: true,
              ),
            ),
            Positioned(
              top: 15,
              left: 0,
              right: 0,
              child: Column(
                children: [
                  Text(
                    allDone
                        ? 'All done!'
                        : "You've\n$total ${total == 1 ? 'class' : 'classes'} today",
                    textAlign: TextAlign.center,
                    style: AppTextStyles.pictureTitle,
                  ),
                  const SizedBox(height: 5),
                  Semantics(
                    container: true,
                    label: '$done of $total taught',
                    excludeSemantics: true,
                    child: CustomPaint(
                      key: const Key('classRing'),
                      painter: ClassRingPainter(taught: taught, total: total),
                      child: SizedBox.square(
                        dimension: 54,
                        child: Center(
                          child: Text(
                            '$done',
                            style: AppTextStyles.pictureTitle.copyWith(
                              fontSize: 25,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

// A day without classes: a bigger picture. Tia is only there to welcome.
class DayOffPicture extends StatelessWidget {
  const DayOffPicture({
    super.key,
    required this.title,
    required this.message,
    this.withTia = false,
  });

  final String title;
  final String message;
  final bool withTia;

  @override
  Widget build(BuildContext context) {
    return HillPicture(
      size: const Size(368, 424),
      painter: const _DayOffPainter(),
      children: [
        if (withTia)
          Positioned(
            left: 84,
            bottom: 18,
            child: Image.asset(
              'assets/images/tia_cheer.png',
              height: 128,
              excludeFromSemantics: true,
            ),
          ),
        Positioned(
          top: 26,
          left: 16,
          right: 16,
          child: Column(
            children: [
              Text(
                title,
                textAlign: TextAlign.center,
                style: AppTextStyles.pictureTitle.copyWith(fontSize: 38),
              ),
              const SizedBox(height: 3),
              Text(
                message,
                textAlign: TextAlign.center,
                style: AppTextStyles.bodyLarge.copyWith(
                  fontSize: 19,
                  color: AppColors.textStrong,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// Any picture with the hills: [children] stand on what [painter] draws.
class HillPicture extends StatelessWidget {
  const HillPicture({
    super.key,
    required this.size,
    required this.painter,
    required this.children,
  });

  final Size size;
  final CustomPainter painter;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: AppRadius.sheet,
      child: FittedBox(
        fit: BoxFit.fitWidth,
        // The text is part of the picture: it grows with it, not by itself.
        child: MediaQuery.withNoTextScaling(
          child: CustomPaint(
            painter: painter,
            child: SizedBox.fromSize(
              size: size,
              child: Stack(children: children),
            ),
          ),
        ),
      ),
    );
  }
}

// One part for each class; a part fills when that class is taught.
class ClassRingPainter extends CustomPainter {
  const ClassRingPainter({required this.taught, required this.total});

  final double taught; // 1.5 = the second part is half full
  final int total;

  @override
  void paint(Canvas canvas, Size size) {
    const width = 7.0;
    final center = size.center(Offset.zero);
    final circle = Rect.fromCircle(
      center: center,
      radius: (size.width - width) / 2,
    );
    canvas.drawCircle(
      center,
      circle.width / 2,
      Paint()..color = AppColors.surfaceWhite,
    );
    Paint line(Color color) => Paint()
      ..color = color
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final part = 2 * pi / total;
    // Room for the round ends; less when there are many classes.
    final gap = total == 1 ? 0.0 : min(0.32, part / 2);
    for (var i = 0; i < total; i++) {
      final start = -pi / 2 + i * part + gap / 2;
      final length = part - gap;
      canvas.drawArc(circle, start, length, false, line(AppColors.brandMint));
      final full = (taught - i).clamp(0.0, 1.0);
      if (full > 0) {
        canvas.drawArc(
          circle,
          start,
          length * full,
          false,
          line(AppColors.brandPrimary),
        );
      }
    }
  }

  @override
  bool shouldRepaint(ClassRingPainter old) =>
      taught != old.taught || total != old.total;
}

class _ClassDayPainter extends CustomPainter {
  const _ClassDayPainter({required this.tiaX, required this.showPath});

  final double tiaX;
  final bool showPath;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawColor(AppColors.brandSky, BlendMode.src);
    drawSun(canvas, const Offset(330, 52), 21);
    drawCloud(canvas, 22, 50, 0.5);
    _drawHill(
      canvas,
      AppColors.brandMint,
      Path()
        ..moveTo(0, 156)
        ..cubicTo(60, 124, 120, 130, 185, 150)
        ..cubicTo(250, 170, 300, 162, 368, 126),
    );
    _drawHill(
      canvas,
      AppColors.brandMintStrong,
      Path()
        ..moveTo(0, 178)
        ..cubicTo(60, 158, 130, 160, 190, 172)
        ..cubicTo(250, 184, 310, 176, 368, 154),
    );
    _drawHouse(canvas, const Offset(299.6, 137.4), 0.8);
    _drawHill(
      canvas,
      AppColors.brandPrimary,
      Path()
        ..moveTo(0, 194)
        ..cubicTo(80, 178, 150, 182, 220, 187)
        ..cubicTo(290, 192, 330, 188, 368, 178),
    );
    if (!showPath) return;
    // Dots from Tia to the door.
    final dot = Paint()..color = AppColors.surfaceWhite.withValues(alpha: 0.9);
    for (var x = tiaX + 60; x < 316; x += 8) {
      final up = 9 * pow(x / 316, 6).toDouble(); // it climbs near the door
      canvas.drawCircle(Offset(x, 202 - up), 1.5, dot);
    }
  }

  @override
  bool shouldRepaint(_ClassDayPainter old) =>
      tiaX != old.tiaX || showPath != old.showPath;
}

class _DayOffPainter extends CustomPainter {
  const _DayOffPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawColor(AppColors.brandSky, BlendMode.src);
    drawSun(canvas, const Offset(286, 172), 34);
    drawCloud(canvas, 226, 176, 0.95);
    drawCloud(canvas, 34, 132, 0.8);
    drawBackHills(canvas);
    drawTree(canvas, 66, 346, 1, AppColors.brandPrimaryDark);
    drawTree(canvas, 100, 344, 0.72, AppColors.brandPrimary);
    drawTree(canvas, 338, 340, 0.8, AppColors.brandPrimaryDark);
    _drawHouse(canvas, const Offset(210.2, 235), 1.72);
    drawGround(canvas);
    // The path from the door.
    canvas.drawPath(
      Path()
        ..moveTo(234, 344)
        ..lineTo(254, 344)
        ..cubicTo(262, 366, 214, 372, 196, 388)
        ..cubicTo(178, 404, 196, 412, 206, 424)
        ..lineTo(132, 424)
        ..cubicTo(120, 402, 148, 384, 186, 372)
        ..cubicTo(224, 360, 236, 356, 234, 344),
      Paint()..color = AppColors.brandMintStrong,
    );
  }

  @override
  bool shouldRepaint(_DayOffPainter old) => false;
}

void drawBox(Canvas canvas, Rect rect, double radius, Color color) =>
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, Radius.circular(radius)),
      Paint()..color = color,
    );

Paint linePaint(Color color, double width) => Paint()
  ..color = color
  ..strokeWidth = width
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round
  ..style = PaintingStyle.stroke;

void drawSun(Canvas canvas, Offset center, double radius) =>
    canvas.drawCircle(center, radius, Paint()..color = AppColors.statusProGold);

// The two hills at the back of the big pictures.
void drawBackHills(Canvas canvas) {
  _drawHill(
    canvas,
    AppColors.brandMint,
    Path()
      ..moveTo(0, 262)
      ..cubicTo(60, 190, 130, 196, 200, 236)
      ..cubicTo(270, 276, 300, 262, 368, 194),
  );
  _drawHill(
    canvas,
    AppColors.brandMintStrong,
    Path()
      ..moveTo(0, 312)
      ..cubicTo(60, 272, 130, 278, 195, 300)
      ..cubicTo(260, 322, 310, 306, 368, 262),
  );
}

// The green ground in front of them.
void drawGround(Canvas canvas) {
  _drawHill(
    canvas,
    AppColors.brandPrimary,
    Path()
      ..moveTo(0, 352)
      ..cubicTo(80, 324, 150, 334, 215, 342)
      ..cubicTo(280, 350, 320, 344, 368, 326),
  );
}

// [top] is the line of the hill, left to right; below it all is filled.
void _drawHill(Canvas canvas, Color color, Path top) => canvas.drawPath(
  top
    ..lineTo(368, 500)
    ..lineTo(0, 500),
  Paint()..color = color,
);

void drawTree(Canvas canvas, double x, double y, double scale, Color leaves) {
  canvas.drawRect(
    Rect.fromLTRB(x - 3 * scale, y - 20 * scale, x + 3 * scale, y),
    Paint()..color = AppColors.brandPrimaryDark,
  );
  canvas.drawCircle(
    Offset(x, y - 36 * scale),
    21 * scale,
    Paint()..color = leaves,
  );
}

void _drawHouse(Canvas canvas, Offset topLeft, double scale) {
  void box(Rect rect, double radius, Color color) => canvas.drawRRect(
    RRect.fromRectAndRadius(rect, Radius.circular(radius)),
    Paint()..color = color,
  );
  final roof = Path()
    ..moveTo(0, 26)
    ..lineTo(29, 2)
    ..lineTo(58, 26)
    ..close();
  final roofPaint = Paint()..color = AppColors.brandPrimaryDark;

  canvas.save();
  canvas.translate(topLeft.dx, topLeft.dy);
  canvas.scale(scale);
  box(const Rect.fromLTWH(6, 22, 46, 42), 3, AppColors.surfaceWhite);
  canvas.drawPath(roof, roofPaint);
  canvas.drawPath(
    roof,
    // The same shape again as a line, for round corners.
    roofPaint
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeJoin = StrokeJoin.round,
  );
  box(const Rect.fromLTWH(13, 40, 13, 24), 6.5, AppColors.brandPrimaryDark);
  box(const Rect.fromLTWH(33, 36, 13, 13), 3, AppColors.statusProGold);
  canvas.restore();
}
