import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app_services.dart';
import '../../services/store/schedule_store.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_radius.dart';
import '../../theme/app_text_styles.dart';
import '../auth/auth_widgets.dart' show showMessage;
import '../pro/paywall_screen.dart';
import 'settings_widgets.dart';

// Google Play's own page where a user changes or cancels a subscription.
final _playSubscriptions = Uri.parse(
  'https://play.google.com/store/account/subscriptions',
);

// S30: the plan and how many students it allows.
class SubscriptionScreen extends StatefulWidget {
  const SubscriptionScreen({super.key, required this.userId});

  final String userId;

  @override
  State<SubscriptionScreen> createState() => _SubscriptionScreenState();
}

class _SubscriptionScreenState extends State<SubscriptionScreen> {
  // Made once: a new stream on every rebuild would flash the count.
  late final _students = scheduleStore.students(widget.userId);

  Future<void> _openPlay() async {
    final opened = await launchUrl(
      _playSubscriptions,
      mode: LaunchMode.externalApplication,
    );
    if (!opened && mounted) {
      showMessage(context, 'Could not open Google Play.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return SubPage(
      title: 'Subscription',
      children: [
        const SizedBox(height: 12),
        StreamBuilder<List<Student>>(
          stream: _students,
          builder: (context, snapshot) =>
              _PlanCard(count: snapshot.data?.length ?? 0),
        ),
        const SectionLabel('PRO'),
        SettingsCard(
          children: [
            IconRow(
              icon: 'reports',
              title: 'Upgrade to Pro',
              subtitle: 'Unlimited students',
              onTap: () => Navigator.of(context).push(PaywallScreen.route()),
            ),
            IconRow(
              icon: 'download',
              title: 'Restore purchases',
              subtitle: 'Bought Pro before? Get it back.',
              onTap: () => showMessage(context, 'No purchases to restore.'),
            ),
            IconRow(
              icon: 'settings',
              title: 'Manage in Google Play',
              subtitle: 'Change or cancel your plan',
              onTap: _openPlay,
            ),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          decoration: BoxDecoration(
            color: AppColors.brandPrimarySofter,
            borderRadius: AppRadius.button,
          ),
          child: Text(
            'If Pro ends, all your students and records stay. You just '
            "can't add more than $freePlanStudentLimit students.",
            style: AppTextStyles.captionRegular.copyWith(
              color: AppColors.textOnTint,
            ),
          ),
        ),
      ],
    );
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final full = count >= freePlanStudentLimit;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.surfaceWhite,
        borderRadius: AppRadius.card,
      ),
      child: Stack(
        children: [
          Positioned(
            right: 8,
            bottom: -10,
            child: Image.asset(
              full
                  ? 'assets/images/tia_sleepy.png'
                  : 'assets/images/tia_happy.png',
              width: 80,
              height: 89.6,
              excludeFromSemantics: true,
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'CURRENT PLAN',
                  style: AppTextStyles.overline.copyWith(
                    color: AppColors.textBody,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Free',
                  style: AppTextStyles.headingH3.copyWith(
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '$count of $freePlanStudentLimit students used',
                  style: AppTextStyles.captionRegular.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: 195,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: count / freePlanStudentLimit,
                      minHeight: 8,
                      backgroundColor: AppColors.brandPrimarySoft,
                      color: full
                          ? AppColors.statusProGold
                          : AppColors.brandPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
