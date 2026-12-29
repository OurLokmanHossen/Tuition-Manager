import 'package:flutter/material.dart';

import '../screens/today/today_plan.dart' show monthTitle;
import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../theme/app_text_styles.dart';
import 'app_widgets.dart';

// The top of a page: its title, its buttons and the month. Also what shows
// when the page could not load.

// The square button with an icon: back, close, edit, a month arrow.
// Null [onPressed] = greyed out.
class SquareButton extends StatelessWidget {
  const SquareButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.background = AppColors.surfaceWhite,
    this.color = AppColors.neutralBlack,
  });

  static const size = 44.0;

  final String icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final Color background;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      style: IconButton.styleFrom(
        backgroundColor: background,
        disabledBackgroundColor: Colors.transparent,
        fixedSize: const Size.square(size),
        minimumSize: const Size.square(size),
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.small),
      ),
      icon: AppIcon(
        icon,
        size: 20,
        color: onPressed == null ? AppColors.textDisabled : color,
      ),
    );
  }
}

class BackSquareButton extends StatelessWidget {
  const BackSquareButton({super.key, this.onPressed});

  final VoidCallback? onPressed; // default: go back one page

  @override
  Widget build(BuildContext context) => SquareButton(
    icon: 'back',
    tooltip: 'Back',
    onPressed: onPressed ?? () => Navigator.maybePop(context),
  );
}

// The big title of the four tabs, maybe with something on the right.
class TabTitle extends StatelessWidget {
  const TabTitle(this.text, {super.key, this.trailing});

  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      // The same height with and without a button, so no tab jumps.
      constraints: const BoxConstraints(minHeight: 48),
      child: Row(
        children: [
          Expanded(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.headingH1.copyWith(
                color: AppColors.textPrimary,
              ),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

// The top of every other page: a button on the left, the title in the middle.
class TitleBar extends StatelessWidget {
  const TitleBar({
    super.key,
    required this.title,
    this.leading = const BackSquareButton(),
  });

  final String title;
  final Widget leading;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 20, 22, 0),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Align(alignment: Alignment.centerLeft, child: leading),
          // Room for the button on both sides, so a long name never hides it.
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 52),
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.titleLarge.copyWith(
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// '< December 2026 >'. A null callback closes that side.
class MonthBar extends StatelessWidget {
  const MonthBar(
    this.month, {
    super.key,
    required this.onBack,
    required this.onNext,
  });

  final DateTime month;
  final VoidCallback? onBack;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _arrow('chevron_left', 'Previous month', onBack),
        Expanded(
          child: Text(
            monthTitle(month),
            textAlign: TextAlign.center,
            style: AppTextStyles.titleLarge.copyWith(
              color: AppColors.textPrimary,
            ),
          ),
        ),
        _arrow('chevron_right', 'Next month', onNext),
      ],
    );
  }

  Widget _arrow(String icon, String tooltip, VoidCallback? onPressed) =>
      SquareButton(
        icon: icon,
        tooltip: tooltip,
        onPressed: onPressed,
        background: AppColors.brandPrimarySoft,
        color: AppColors.brandPrimaryDark,
      );
}

// Shown instead of a page that could not load.
class LoadError extends StatelessWidget {
  const LoadError({super.key, required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Could not load your data.\nCheck the internet and try again.',
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyParagraph.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: 160,
              child: BigButton('Try again', onPressed: onRetry),
            ),
          ],
        ),
      ),
    );
  }
}
