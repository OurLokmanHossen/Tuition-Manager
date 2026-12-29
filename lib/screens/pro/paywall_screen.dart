import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_radius.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/app_widgets.dart';
import '../../widgets/page_widgets.dart';
import '../auth/auth_page.dart';
import '../auth/auth_widgets.dart' show showMessage;

// One Pro plan on the paywall.
class _Plan {
  const _Plan(this.months, this.price, {this.badge});
  final int months;
  final int price; // in taka
  final String? badge;
}

const _plans = [
  _Plan(1, 49),
  _Plan(6, 289),
  _Plan(12, 499, badge: 'Save 15%'), // 12 x 49 = 588
];

// S11: Pro upgrade. UI only: no payments are set up yet.
class PaywallScreen extends StatefulWidget {
  const PaywallScreen({super.key});

  static Route<void> route() =>
      MaterialPageRoute(builder: (_) => const PaywallScreen());

  @override
  State<PaywallScreen> createState() => _PaywallScreenState();
}

class _PaywallScreenState extends State<PaywallScreen> {
  _Plan _selected = _plans.last;

  @override
  Widget build(BuildContext context) {
    return AuthPage(
      title: 'Teach more\nstudents',
      goldCard: true,
      leading: SquareButton(
        icon: 'close',
        tooltip: 'Close',
        onPressed: () => Navigator.of(context).pop(),
      ),
      trailing: SmallLink(
        'Restore',
        color: AppColors.brandPrimaryDark,
        onTap: () => showMessage(context, 'No purchases to restore.'),
      ),
      children: [
        const _Feature('Unlimited students', 'The free plan stops at 3'),
        const SizedBox(height: 14),
        const _Feature(
          'Everything you use now',
          'Attendance, notes, fees and moving classes',
        ),
        const SizedBox(height: 32),
        Row(
          children: [
            for (final plan in _plans) ...[
              if (plan != _plans.first) const SizedBox(width: 10),
              Expanded(
                child: _PlanTile(
                  plan: plan,
                  selected: plan == _selected,
                  onTap: () => setState(() => _selected = plan),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 24),
        BigButton(
          'Start Pro for Tk ${_selected.price}',
          style: BigButtonStyle.gold,
          onPressed: () => showMessage(
            context,
            'Payments are not set up yet. Nothing was charged.',
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Cancel anytime in Google Play',
          textAlign: TextAlign.center,
          style: AppTextStyles.captionRegular.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 4),
        Center(
          child: SmallLink(
            'Continue with Free',
            style: AppTextStyles.labelLarge,
            onTap: () => Navigator.of(context).pop(),
          ),
        ),
      ],
    );
  }
}

// A green tick with what Pro gives.
class _Feature extends StatelessWidget {
  const _Feature(this.title, this.note);

  final String title;
  final String note;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 24,
          height: 24,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.brandPrimary,
          ),
          child: const AppIcon(
            'check',
            size: 14,
            color: AppColors.textOnPrimary,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: AppTextStyles.titleBase.copyWith(
                  color: AppColors.textPrimary,
                ),
              ),
              Text(
                note,
                style: AppTextStyles.bodyParagraph.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// '12 months, Tk 499', maybe with a gold badge on the top edge.
class _PlanTile extends StatelessWidget {
  const _PlanTile({
    required this.plan,
    required this.selected,
    required this.onTap,
  });

  final _Plan plan;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final badge = plan.badge;
    return Semantics(
      selected: selected,
      button: true,
      child: GestureDetector(
        onTap: onTap,
        // Three tiles share the width, so their text can not grow much.
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.3,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.topCenter,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(4, 20, 4, 16),
                decoration: BoxDecoration(
                  color: AppColors.surfaceWhite,
                  borderRadius: AppRadius.card,
                  border: Border.all(
                    color: selected
                        ? AppColors.brandPrimary
                        : AppColors.borderSubtle,
                    width: 2,
                  ),
                ),
                child: Column(
                  children: [
                    Text(
                      '${plan.months}',
                      style: AppTextStyles.pictureTitle.copyWith(fontSize: 38),
                    ),
                    Text(
                      plan.months == 1 ? 'month' : 'months',
                      style: AppTextStyles.bodyMediumStrong.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const Divider(
                      height: 24,
                      indent: 12,
                      endIndent: 12,
                      color: AppColors.borderSubtle,
                    ),
                    Text(
                      'Tk ${plan.price}',
                      style: AppTextStyles.titleLarge.copyWith(
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              if (badge != null)
                Positioned(
                  top: -12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: const BoxDecoration(
                      color: AppColors.statusProGold,
                      borderRadius: AppRadius.small,
                    ),
                    child: Text(
                      badge,
                      style: AppTextStyles.captionBold.copyWith(
                        color: AppColors.textOnGold,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
