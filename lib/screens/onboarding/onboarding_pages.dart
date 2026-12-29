import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import 'onboarding_land.dart';

// The 4 onboarding pages: Tia walks through one long landscape.
// The things standing in it are drawn on a 390 x 474 box (sceneSize);
// the sky, hills and ground are in onboarding_land.dart.
class OnboardingPage {
  const OnboardingPage(this.title, this.body, this.art);

  final String title;
  final String body;
  final Widget art;
}

const onboardingPages = [
  OnboardingPage(
    'Your Tuition, Simplified.',
    "Add your students and their class days. Today's classes appear automatically.",
    _TodayArt(),
  ),
  OnboardingPage(
    'Never Lose Count Again.',
    'Mark each class done with one tap. Unmarked class days are recorded as missed.',
    _WheelArt(),
  ),
  OnboardingPage(
    'Plans Change. Stay Organized.',
    'Move any class to a free day in seconds.',
    _MoveArt(),
  ),
  OnboardingPage(
    "Know What You've Earned.",
    'Record monthly fees and see who has paid and who is due.',
    _EarnedArt(),
  ),
];

// Page 1: a big calendar with today's classes.
class _TodayArt extends StatelessWidget {
  const _TodayArt();

  @override
  Widget build(BuildContext context) {
    return const Stack(
      children: [
        _Post(left: 66, top: 270, bottom: 358),
        _Post(left: 236, top: 270, bottom: 374),
        Positioned(
          left: 20,
          top: 18,
          child: _Sheet(
            width: 292,
            height: 266,
            rings: 7,
            child: Padding(
              padding: EdgeInsets.fromLTRB(20, 28, 20, 0),
              child: Column(
                children: [
                  SizedBox(
                    height: 76,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _Word('25', 68, color: AppColors.brandPrimary),
                        SizedBox(width: 20),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SizedBox(height: 10),
                            _Word('Friday', 22),
                            SizedBox(height: 5),
                            _Word(
                              '3 classes today',
                              14,
                              weight: FontWeight.w400,
                              color: AppColors.textSecondary,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  _ClassRow('3:00 PM', 'Mim Akter', taught: true),
                  _ClassRow('4:30 PM', 'Arafat'),
                  _ClassRow('6:00 PM', 'Nadia Khan'),
                ],
              ),
            ),
          ),
        ),
        Positioned(left: 270, top: 260, child: _Tia('happy', 108)),
      ],
    );
  }
}

// Page 2: the first 8 of 16 class days on a big wheel:
// 3 taught, 1 missed, 4 still to come.
class _WheelArt extends StatelessWidget {
  const _WheelArt();

  static const _days = [4, 5, 6, 7, 11, 12, 13, 14];
  static const _taught = [4, 5, 7];
  static const _missed = 6;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        const Positioned.fill(child: CustomPaint(painter: WheelPainter())),
        for (final (i, day) in _days.indexed)
          Positioned(
            left: WheelPainter.spot(i).dx - 27,
            top: WheelPainter.spot(i).dy - 27,
            child: _DaySheet(
              day,
              taught: _taught.contains(day),
              missed: day == _missed,
            ),
          ),
        Positioned.fromRect(
          rect: Rect.fromCircle(center: WheelPainter.center, radius: 54),
          child: const DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.brandPrimaryDark,
              shape: BoxShape.circle,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    _Word('3', 42, color: AppColors.textOnPrimary),
                    _Word('/16', 20, color: AppColors.textOnPrimary),
                  ],
                ),
                SizedBox(height: 3),
                _Word('taught', 13, color: AppColors.brandPrimarySoft),
              ],
            ),
          ),
        ),
        const Positioned(left: 288, top: 280, child: _Tia('cheer', 92)),
      ],
    );
  }
}

// Page 3: Tia jumps from Monday to Wednesday with the class.
class _MoveArt extends StatelessWidget {
  const _MoveArt();

  static const _tilt = -0.09;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        const Positioned.fill(child: CustomPaint(painter: JumpPainter())),
        Positioned(
          left: 12,
          top: 236,
          child: Transform.rotate(angle: _tilt, child: const _TornMonday()),
        ),
        const Positioned(
          left: 268,
          top: 230,
          child: _Sheet(
            width: 110,
            height: 126,
            rings: 4,
            child: Column(
              children: [
                SizedBox(height: 28),
                _Word('Wednesday', 14),
                SizedBox(height: 6),
                _Word('23', 62, color: AppColors.brandPrimary),
              ],
            ),
          ),
        ),
        Positioned(
          left: 105,
          top: 150,
          child: Transform.rotate(
            angle: _tilt,
            child: Container(
              width: 180,
              height: 58,
              decoration: BoxDecoration(
                color: AppColors.surfaceWhite,
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Column(
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: 6,
                children: [
                  _Word('Arafat Hossain', 15.5),
                  _Word('4:00 PM', 14, color: AppColors.brandPrimary),
                ],
              ),
            ),
          ),
        ),
        Positioned(
          left: 136,
          top: 18,
          child: Transform.rotate(
            angle: _tilt,
            child: const _Tia('cheer', 122),
          ),
        ),
      ],
    );
  }
}

// Page 4: who paid, and the money growing like steps.
class _EarnedArt extends StatelessWidget {
  const _EarnedArt();

  @override
  Widget build(BuildContext context) {
    return const Stack(
      children: [
        _Post(left: 56, top: 190, bottom: 345),
        _Post(left: 150, top: 190, bottom: 291),
        Positioned(
          left: 16,
          top: 22,
          child: _Sheet(
            width: 204,
            height: 196,
            rings: 6,
            child: Padding(
              padding: EdgeInsets.fromLTRB(16, 26, 16, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(height: 32, child: _Word('December', 18)),
                  _FeeRow('Mim Akter', paid: true),
                  _FeeRow('Arafat', paid: true),
                  _FeeRow('Nadia Khan', paid: false),
                ],
              ),
            ),
          ),
        ),
        Positioned(left: 34, top: 356, child: _Income('Oct', 'Tk 6,000', 16)),
        Positioned(left: 118, top: 302, child: _Income('Nov', 'Tk 9,000', 16)),
        Positioned(
          left: 222,
          top: 240,
          child: _Income('December', 'Tk 12,000', 28),
        ),
        Positioned(left: 238, top: 86, child: _Tia('wallet', 124)),
      ],
    );
  }
}

// ---- Small pieces shared by the pictures ----

// One line of text in a picture. No extra space above or below the letters.
class _Word extends StatelessWidget {
  const _Word(
    this.text,
    this.size, {
    this.color = AppColors.textPrimary,
    this.weight = FontWeight.w700,
  });

  final String text;
  final double size;
  final Color color;
  final FontWeight weight;

  @override
  Widget build(BuildContext context) {
    final big = size >= 28;
    return Text(
      text,
      maxLines: 1,
      style: TextStyle(
        fontFamily: AppTextStyles.fontFamily,
        fontSize: size,
        height: 1.1,
        letterSpacing: big ? -size * 0.04 : 0,
        fontWeight: big ? FontWeight.w800 : weight,
        color: color,
      ),
    );
  }
}

class _Tia extends StatelessWidget {
  const _Tia(this.mood, this.width);

  final String mood;
  final double width;

  @override
  Widget build(BuildContext context) {
    return Image.asset('assets/images/tia_$mood.png', width: width);
  }
}

// A calendar sheet with rings on top and one more sheet behind it.
class _Sheet extends StatelessWidget {
  const _Sheet({
    required this.width,
    required this.height,
    required this.rings,
    required this.child,
  });

  final double width;
  final double height;
  final int rings;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: AppColors.surfaceWhite,
        borderRadius: BorderRadius.circular(22),
        boxShadow: const [
          // Not a soft shadow: the edge of the sheet behind.
          BoxShadow(
            color: AppColors.surfaceMuted,
            offset: Offset(0, 12),
            spreadRadius: -5,
          ),
        ],
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(child: child),
          Positioned(
            left: 20,
            right: 20,
            top: -8,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [for (var i = 0; i < rings; i++) const _Ring()],
            ),
          ),
        ],
      ),
    );
  }
}

class _Ring extends StatelessWidget {
  const _Ring({this.width = 4.5, this.height = 21});

  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: AppColors.brandPrimaryDark,
        borderRadius: BorderRadius.circular(width / 2),
      ),
    );
  }
}

// A leg that holds a calendar up.
class _Post extends StatelessWidget {
  const _Post({required this.left, required this.top, required this.bottom});

  final double left;
  final double top;
  final double bottom;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: left,
      top: top,
      child: _Ring(width: 10, height: bottom - top),
    );
  }
}

const _rowLine = BoxDecoration(
  border: Border(top: BorderSide(color: AppColors.surfaceSubtle, width: 1.5)),
);

class _ClassRow extends StatelessWidget {
  const _ClassRow(this.time, this.name, {this.taught = false});

  final String time;
  final String name;
  final bool taught;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 52,
      decoration: _rowLine,
      child: Row(
        children: [
          SizedBox(
            width: 78,
            child: _Word(time, 15, color: AppColors.brandPrimary),
          ),
          Expanded(child: _Word(name, 15.5)),
          Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: taught ? AppColors.brandPrimary : null,
              border: taught
                  ? null
                  : Border.all(color: AppColors.brandMint, width: 2),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.check_rounded,
              size: 20,
              color: taught ? AppColors.textOnPrimary : AppColors.brandMint,
            ),
          ),
        ],
      ),
    );
  }
}

class _FeeRow extends StatelessWidget {
  const _FeeRow(this.name, {required this.paid});

  final String name;
  final bool paid;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 44,
      decoration: _rowLine,
      child: Row(
        children: [
          Expanded(child: _Word(name, 15)),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: paid
                  ? AppColors.brandPrimaryTint
                  : AppColors.statusProGoldSoft,
              borderRadius: BorderRadius.circular(13),
            ),
            child: _Word(
              paid ? 'Paid' : 'Due',
              12.5,
              color: paid
                  ? AppColors.brandPrimaryDark
                  : AppColors.statusProGoldText,
            ),
          ),
        ],
      ),
    );
  }
}

class _Income extends StatelessWidget {
  const _Income(this.month, this.amount, this.size);

  final String month;
  final String amount;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 5,
      children: [
        _Word(month, 13, color: AppColors.brandPrimarySoft),
        _Word(amount, size, color: AppColors.textOnPrimary),
      ],
    );
  }
}

// One class day on the wheel.
class _DaySheet extends StatelessWidget {
  const _DaySheet(this.day, {required this.taught, required this.missed});

  final int day;
  final bool taught;
  final bool missed;

  @override
  Widget build(BuildContext context) {
    final color = missed ? AppColors.statusError : AppColors.brandPrimary;
    return Container(
      width: 54,
      height: 58,
      decoration: BoxDecoration(
        color: missed ? AppColors.statusErrorSoft : AppColors.surfaceWhite,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: color,
          width: 3,
          strokeAlign: BorderSide.strokeAlignOutside,
        ),
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          const Positioned(
            left: 16,
            right: 16,
            top: -4,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _Ring(width: 3, height: 13),
                _Ring(width: 3, height: 13),
                _Ring(width: 3, height: 13),
              ],
            ),
          ),
          Positioned.fill(
            top: 13,
            child: Column(
              children: [
                _Word(
                  '$day',
                  17,
                  color: missed ? color : AppColors.textPrimary,
                ),
                Icon(
                  missed ? Icons.close_rounded : Icons.check_rounded,
                  size: 21,
                  color: taught || missed ? color : AppColors.brandMint,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TornMonday extends StatelessWidget {
  const _TornMonday();

  @override
  Widget build(BuildContext context) {
    return ClipPath(
      clipper: const _TornEdge(),
      child: Container(
        width: 108,
        height: 130,
        color: AppColors.statusProGoldSoft,
        padding: const EdgeInsets.fromLTRB(14, 16, 0, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _Word('Monday', 14, color: AppColors.statusProGoldText),
            const SizedBox(height: 6),
            Stack(
              alignment: Alignment.center,
              children: [
                const Opacity(
                  opacity: 0.6,
                  child: _Word('21', 60, color: AppColors.statusProGoldText),
                ),
                Transform.rotate(
                  angle: -0.25,
                  child: Container(
                    width: 80,
                    height: 5,
                    color: AppColors.statusProGoldText,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// Round corners on top, zigzag at the bottom.
class _TornEdge extends CustomClipper<Path> {
  const _TornEdge();

  @override
  Path getClip(Size size) {
    const teeth = 10;
    final path = Path()
      ..moveTo(0, size.height)
      ..lineTo(0, 16)
      ..quadraticBezierTo(0, 0, 16, 0)
      ..lineTo(size.width - 16, 0)
      ..quadraticBezierTo(size.width, 0, size.width, 16);
    for (var i = 0; i < teeth; i++) {
      final up = i.isOdd ? 8 : 0;
      path.lineTo(size.width * (1 - i / teeth), size.height - up);
    }
    return path;
  }

  @override
  bool shouldReclip(_TornEdge oldClipper) => false;
}
