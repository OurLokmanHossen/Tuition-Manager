import 'dart:math';

import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';

// One page of the picture is drawn on a 390 x 474 box.
const sceneSize = Size(390, 474);

// Scenery only, not Figma styles.

// The sky, hills and ground behind the onboarding pages.
// It is one long picture, 4 pages wide, that slides while you swipe.
class LandPainter extends CustomPainter {
  LandPainter(this.controller, {required this.bottom, required this.scale})
    : super(repaint: controller);

  final PageController controller;
  final double bottom; // where the picture box ends on the screen
  final double scale;

  @override
  void paint(Canvas canvas, Size size) {
    final ready = controller.hasClients && controller.position.haveDimensions;
    final page = ready ? controller.page! : 0.0;

    canvas.drawColor(AppColors.brandPrimarySoft, BlendMode.src);
    // From here on, 1 unit = 1 unit of the picture box, and the middle of
    // the current page is in the middle of the screen.
    canvas.translate(size.width / 2, bottom - sceneSize.height * scale);
    canvas.scale(scale);
    canvas.translate(-sceneSize.width * (page + 0.5), 0);

    canvas.drawCircle(
      const Offset(1462, 146),
      104,
      Paint()..color = AppColors.statusProGoldSoft, // the sun
    );
    canvas.drawPath(_far, Paint()..color = AppColors.brandMintSoft);
    canvas.drawPath(_near, Paint()..color = AppColors.brandMint);
    for (final (x, y, s) in _clouds) {
      drawCloud(canvas, x, y, s);
    }
    canvas.drawPath(_ground, Paint()..color = AppColors.brandPrimary);
  }

  // x, y, size
  static const _clouds = [
    (40.0, 60.0, 1.0),
    (318.0, 22.0, 0.8),
    (430.0, 28.0, 0.7),
    (800.0, 80.0, 0.9),
    (1106.0, 50.0, 1.0),
    (1204.0, 6.0, 0.7),
  ];

  // The shapes go far past both ends, so wide screens have no empty edge.
  static const _left = -3000.0;
  static const _right = 4500.0;
  static const _deep = 5000.0;

  static final _far = Path()
    ..moveTo(_left, 310)
    ..lineTo(0, 310)
    ..cubicTo(120, 210, 230, 240, 330, 300)
    ..cubicTo(430, 360, 560, 240, 690, 290)
    ..cubicTo(820, 340, 900, 210, 1010, 280)
    ..cubicTo(1120, 350, 1240, 240, 1330, 210)
    ..cubicTo(1420, 180, 1500, 160, 1570, 190)
    ..lineTo(_right, 190)
    ..lineTo(_right, _deep)
    ..lineTo(_left, _deep);

  static final _near = Path()
    ..moveTo(_left, 350)
    ..lineTo(0, 350)
    ..cubicTo(90, 310, 180, 310, 300, 342)
    ..cubicTo(420, 374, 500, 306, 640, 338)
    ..cubicTo(780, 370, 860, 290, 980, 334)
    ..cubicTo(1100, 378, 1200, 290, 1570, 310)
    ..lineTo(_right, 310)
    ..lineTo(_right, _deep)
    ..lineTo(_left, _deep);

  static final _ground = Path()
    ..moveTo(_left, 372)
    ..lineTo(0, 372)
    // Pages 1 and 2: soft hills.
    ..cubicTo(70, 346, 130, 350, 195, 362)
    ..cubicTo(260, 374, 330, 394, 390, 382)
    ..cubicTo(450, 370, 500, 380, 585, 380)
    ..cubicTo(670, 380, 740, 376, 780, 362)
    // Page 3: the gap between Monday and Wednesday.
    ..lineTo(884, 362)
    ..quadraticBezierTo(908, 362, 908, 386)
    ..lineTo(908, 440)
    ..quadraticBezierTo(908, 466, 934, 466)
    ..lineTo(1016, 466)
    ..quadraticBezierTo(1042, 466, 1042, 440)
    ..lineTo(1042, 386)
    ..quadraticBezierTo(1042, 362, 1066, 362)
    ..lineTo(1130, 362)
    ..cubicTo(1160, 362, 1176, 366, 1190, 366)
    // Page 4: the steps.
    ..quadraticBezierTo(1196, 366, 1196, 354)
    ..quadraticBezierTo(1196, 340, 1210, 340)
    ..lineTo(1266, 340)
    ..quadraticBezierTo(1280, 340, 1280, 326)
    ..lineTo(1280, 300)
    ..quadraticBezierTo(1280, 286, 1294, 286)
    ..lineTo(1356, 286)
    ..quadraticBezierTo(1370, 286, 1370, 272)
    ..lineTo(1370, 236)
    ..quadraticBezierTo(1370, 222, 1384, 222)
    ..lineTo(_right, 222)
    ..lineTo(_right, _deep)
    ..lineTo(_left, _deep);

  @override
  bool shouldRepaint(LandPainter old) =>
      bottom != old.bottom || scale != old.scale;
}

// Also used by the pictures on the Today page.
void drawCloud(Canvas canvas, double x, double y, double s) {
  final cloud = Path()
    ..addRRect(
      RRect.fromLTRBR(
        x,
        y + 14 * s,
        x + 78 * s,
        y + 38 * s,
        Radius.circular(12 * s),
      ),
    )
    ..addOval(
      Rect.fromCircle(center: Offset(x + 30 * s, y + 18 * s), radius: 17 * s),
    )
    ..addOval(
      Rect.fromCircle(center: Offset(x + 50 * s, y + 20 * s), radius: 12 * s),
    );
  canvas.drawPath(
    cloud,
    Paint()..color = AppColors.surfaceWhite.withValues(alpha: 0.85),
  );
}

// Page 2: the wheel under the 8 class days.
class WheelPainter extends CustomPainter {
  const WheelPainter();

  static const center = Offset(195, 172);
  static const radius = 126.0;

  // Middle of day [i] of 8, starting at the top.
  static Offset spot(int i) =>
      center + Offset.fromDirection(i * pi / 4 - pi / 2, radius);

  @override
  void paint(Canvas canvas, Size size) {
    Paint line(Color color, double width) => Paint()
      ..color = color
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final leg = line(AppColors.brandPrimaryDark, 12);
    canvas.drawLine(center, const Offset(135, 376), leg);
    canvas.drawLine(center, const Offset(255, 376), leg);
    for (var i = 0; i < 8; i++) {
      canvas.drawLine(center, spot(i), line(AppColors.brandPrimary, 4));
    }
    canvas.drawCircle(center, radius, line(AppColors.brandPrimary, 9));
  }

  @override
  bool shouldRepaint(WheelPainter old) => false;
}

// Page 3: the dotted jump from Monday to Wednesday.
class JumpPainter extends CustomPainter {
  const JumpPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final jump = Path()
      ..moveTo(70, 226)
      ..quadraticBezierTo(195, 50, 322, 226);
    final dot = Paint()..color = AppColors.brandPrimaryDark;
    for (final metric in jump.computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += 12) {
        canvas.drawCircle(metric.getTangentForOffset(d)!.position, 2.4, dot);
      }
    }
  }

  @override
  bool shouldRepaint(JumpPainter old) => false;
}
