import 'dart:math';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../auth/auth_widgets.dart';
import 'onboarding_land.dart';
import 'onboarding_pages.dart';

const _seenKey = 'onboarding_seen';

// True once onboarding was finished or skipped on this phone.
Future<bool> onboardingSeen() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_seenKey) ?? false;
  } catch (e) {
    debugPrint('Could not read onboarding flag: $e');
    return false; // just show onboarding again
  }
}

// S02–S05: swipe through 4 pages, then onDone.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, required this.onDone});

  final VoidCallback onDone;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _controller = PageController();
  int _page = 0;

  bool get _isLast => _page == onboardingPages.length - 1;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_seenKey, true);
    } finally {
      widget.onDone(); // go on even if saving failed
    }
  }

  void _next() {
    if (_isLast) {
      _finish();
      return;
    }
    _goTo(_page + 1);
  }

  void _goTo(int page) {
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.jumpToPage(page); // reduced motion: no sliding
      return;
    }
    _controller.animateToPage(
      page,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOut,
    );
  }

  // 1 on page i, 0 half a swipe away: old text fades out, new fades in.
  double _textOpacity(int i) {
    if (!_controller.hasClients || !_controller.position.haveDimensions) {
      return 1;
    }
    final distance = (_controller.page! - i).abs();
    return (1 - distance * 2).clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    // Back button: previous page first, leave only from page 1.
    return PopScope(
      canPop: _page == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _goTo(_page - 1);
      },
      child: _buildScaffold(),
    );
  }

  Widget _buildScaffold() {
    return Scaffold(
      backgroundColor: AppColors.brandPrimary,
      body: Builder(builder: _buildBody),
    );
  }

  static const _skipHeight = 48.0;
  static const _buttonHeight = 62.0;

  Widget _buildBody(BuildContext context) {
    final screen = MediaQuery.sizeOf(context);
    final safe = MediaQuery.paddingOf(context);
    final width = min(screen.width, MaxWidth.width);
    final bottomSpace = max(safe.bottom, 20.0) + 8;

    // Same text height on every page, so the ground never jumps.
    // Very big text scrolls instead of pushing the picture away.
    final textHeight = min(
      _tallestText(context, width - 2 * _textPadding),
      screen.height * 0.45,
    );
    final sceneBottom =
        screen.height - bottomSpace - _buttonHeight - textHeight;
    final scale = min(
      width / sceneSize.width,
      (sceneBottom - safe.top - _skipHeight) / sceneSize.height,
    );

    return CustomPaint(
      painter: LandPainter(_controller, bottom: sceneBottom, scale: scale),
      child: Padding(
        padding: EdgeInsets.only(top: safe.top, bottom: bottomSpace),
        child: Column(
          children: [
            _buildSkip(),
            Expanded(
              child: PageView.builder(
                controller: _controller,
                itemCount: onboardingPages.length,
                onPageChanged: (i) => setState(() => _page = i),
                itemBuilder: (_, i) => AnimatedBuilder(
                  animation: _controller,
                  builder: (_, _) => _PageBody(
                    onboardingPages[i],
                    textHeight: textHeight,
                    textOpacity: _textOpacity(i),
                  ),
                ),
              ),
            ),
            _buildBottomRow(),
          ],
        ),
      ),
    );
  }

  Widget _buildSkip() {
    // Fixed height, so the page does not jump when Skip hides.
    return SizedBox(
      height: _skipHeight,
      child: MaxWidth(
        child: Align(
          alignment: Alignment.centerRight,
          child: _isLast
              ? null
              : TextButton(
                  onPressed: _finish,
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.brandPrimaryDark,
                    padding: const EdgeInsets.symmetric(
                      horizontal: _textPadding,
                    ),
                  ),
                  child: const Text('Skip', style: AppTextStyles.titleBase),
                ),
        ),
      ),
    );
  }

  Widget _buildBottomRow() {
    return SizedBox(
      height: _buttonHeight,
      child: MaxWidth(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: _textPadding),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _Dots(count: onboardingPages.length, current: _page),
              if (_isLast)
                Flexible(
                  child: FilledButton(
                    onPressed: _next,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.surfaceWhite,
                      foregroundColor: AppColors.brandPrimary,
                      minimumSize: const Size(0, _buttonHeight),
                      padding: const EdgeInsets.symmetric(horizontal: 28),
                      shape: const StadiumBorder(),
                      textStyle: AppTextStyles.titleBase,
                    ),
                    // Shrinks on a tiny phone with very big text.
                    child: const FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text('Get started'),
                    ),
                  ),
                )
              else
                IconButton.filled(
                  onPressed: _next,
                  tooltip: 'Next',
                  style: IconButton.styleFrom(
                    backgroundColor: AppColors.surfaceWhite,
                    foregroundColor: AppColors.brandPrimary,
                    fixedSize: const Size.square(_buttonHeight),
                  ),
                  icon: const Icon(Icons.arrow_forward_rounded, size: 28),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

const _textPadding = 24.0;
const _textTopGap = 14.0;
const _titleGap = 9.0;

final _titleStyle = AppTextStyles.headingH2.copyWith(
  color: AppColors.textOnPrimary,
);
final _bodyStyle = AppTextStyles.bodyParagraph.copyWith(
  fontSize: 16,
  letterSpacing: 0,
  color: AppColors.brandPrimarySoft,
);

// Height of the longest title + body on this screen and text size.
double _tallestText(BuildContext context, double width) {
  double heightOf(String text, TextStyle style) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
    )..layout(maxWidth: width);
    final height = painter.height;
    painter.dispose();
    return height;
  }

  final heights = onboardingPages.map(
    (page) =>
        heightOf(page.title, _titleStyle) + heightOf(page.body, _bodyStyle),
  );
  return _textTopGap + _titleGap + heights.reduce(max) + 12;
}

class _PageBody extends StatelessWidget {
  const _PageBody(
    this.page, {
    required this.textHeight,
    required this.textOpacity,
  });

  final OnboardingPage page;
  final double textHeight;
  final double textOpacity;

  @override
  Widget build(BuildContext context) {
    return MaxWidth(
      child: Column(
        children: [
          Expanded(
            // The picture is like an image: it scales with the box, not with
            // the phone's text size, and screen readers skip it.
            child: FittedBox(
              alignment: Alignment.bottomCenter,
              child: ExcludeSemantics(
                child: MediaQuery.withNoTextScaling(
                  child: SizedBox.fromSize(size: sceneSize, child: page.art),
                ),
              ),
            ),
          ),
          SizedBox(
            height: textHeight,
            width: double.infinity,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                _textPadding,
                _textTopGap,
                _textPadding,
                0,
              ),
              child: Opacity(
                opacity: textOpacity,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(page.title, style: _titleStyle),
                    const SizedBox(height: _titleGap),
                    Text(page.body, style: _bodyStyle),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Dots extends StatelessWidget {
  const _Dots({required this.count, required this.current});

  final int count;
  final int current;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Semantics(
      label: 'Page ${current + 1} of $count',
      excludeSemantics: true,
      child: Row(
        spacing: 6,
        children: [
          for (var i = 0; i < count; i++)
            AnimatedContainer(
              duration: reduceMotion
                  ? Duration.zero
                  : const Duration(milliseconds: 200),
              width: i == current ? 24 : 7,
              height: 7,
              decoration: BoxDecoration(
                color: i == current
                    ? AppColors.surfaceWhite
                    : AppColors.whiteHalf,
                borderRadius: BorderRadius.circular(3.5),
              ),
            ),
        ],
      ),
    );
  }
}
