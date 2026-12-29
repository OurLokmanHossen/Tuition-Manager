import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_radius.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/app_widgets.dart';
import '../../widgets/page_widgets.dart';
import '../auth/auth_widgets.dart' show MaxWidth;

// Pieces shared by Settings, Profile, Subscription (S27-S30).

// 'ACCOUNT' above a card.
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 16, 4, 6),
      child: Text(
        text,
        style: AppTextStyles.overline.copyWith(color: AppColors.textBody),
      ),
    );
  }
}

// The white card with a thin line between its rows.
class SettingsCard extends StatelessWidget {
  const SettingsCard({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surfaceWhite,
      borderRadius: AppRadius.card,
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) const Divider(height: 1, color: AppColors.surfaceSubtle),
            children[i],
          ],
        ],
      ),
    );
  }
}

// A row with a title, maybe a grey value on the right, and a chevron when
// it opens something.
class SettingsRow extends StatelessWidget {
  const SettingsRow({
    super.key,
    required this.title,
    this.value,
    this.onTap,
    this.chevron = true,
    this.color = AppColors.textPrimary,
    this.bold = false,
  });

  final String title;
  final String? value;
  final VoidCallback? onTap;
  final bool chevron;
  final Color color;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final style = bold ? AppTextStyles.labelLarge : AppTextStyles.bodyLarge;
    // Its own node, so a screen reader reads and taps each row alone.
    return Semantics(
      container: true,
      button: onTap != null,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 50),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                Text(title, style: style.copyWith(color: color)),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    value ?? '',
                    textAlign: TextAlign.right,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.captionRegular.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
                if (onTap != null && chevron) ...[
                  const SizedBox(width: 2),
                  const AppIcon(
                    'chevron_right',
                    size: 16,
                    color: AppColors.borderStrong,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// A row with an on/off switch.
class SwitchRow extends StatelessWidget {
  const SwitchRow({super.key, required this.title, required this.setting});

  final String title;
  final ValueNotifier<bool> setting;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: setting,
      builder: (context, on, _) => MergeSemantics(
        child: InkWell(
          onTap: () => setting.value = !on,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 10, 6),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: AppTextStyles.bodyLarge.copyWith(
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                Switch(
                  value: on,
                  onChanged: (value) => setting.value = value,
                  thumbColor: const WidgetStatePropertyAll(
                    AppColors.surfaceWhite,
                  ),
                  trackColor: WidgetStateProperty.resolveWith(
                    (states) => states.contains(WidgetState.selected)
                        ? AppColors.brandPrimary
                        : AppColors.borderDefault,
                  ),
                  trackOutlineColor: const WidgetStatePropertyAll(
                    Colors.transparent,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// A row with a green icon tile, a title, a line under it and a chevron.
class IconRow extends StatelessWidget {
  const IconRow({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final String icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(13),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: AppColors.brandPrimarySofter,
                borderRadius: AppRadius.small,
              ),
              child: Center(
                child: AppIcon(icon, size: 18, color: AppColors.brandPrimary),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTextStyles.labelLarge.copyWith(
                      color: AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: AppTextStyles.captionRegular.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const AppIcon(
              'chevron_right',
              size: 18,
              color: AppColors.borderStrong,
            ),
          ],
        ),
      ),
    );
  }
}

// A page with a back button, a centred title and scrolling content.
class SubPage extends StatelessWidget {
  const SubPage({super.key, required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surfaceBackground,
      body: SafeArea(
        child: MaxWidth(
          child: ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              TitleBar(title: title),
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 4, 22, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: children,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
