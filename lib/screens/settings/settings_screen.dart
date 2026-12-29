import 'package:flutter/material.dart';

import '../../app_services.dart';
import '../../services/auth/auth_exception.dart';
import '../../services/store/app_prefs.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/app_widgets.dart';
import 'settings_widgets.dart';
import 'subscription_screen.dart';

// Keep in step with "version:" in pubspec.yaml.
const appVersion = '1.0.0';

// S27.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, required this.userId});

  final String userId;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _deleting = false;

  Future<void> _logOut() async {
    final sure = await confirmDanger(
      context,
      icon: 'user',
      title: 'Log out?',
      message:
          'Your students and payments stay safe in your account. '
          'Log in again to see them.',
      action: 'Log out',
    );
    if (!sure || !mounted) return;
    // Pages opened on top of home close first, so the login page shows.
    Navigator.of(context).popUntil((route) => route.isFirst);
    authService.signOut();
  }

  Future<void> _deleteAccount() async {
    final sure = await confirmDanger(
      context,
      title: 'Delete your account?',
      message:
          'Your sign-in account and all your students, classes and payments '
          'will be deleted. You can undo for 15 seconds.',
      action: 'Delete account',
    );
    if (!sure || !mounted) return;
    setState(() => _deleting = true);
    // A deleted account can't come back, so wait first and offer Undo.
    // Both are kept, as the user may leave this page while waiting.
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    final closed = await messenger
        .showSnackBar(
          SnackBar(
            content: const Text('Deleting your account in 15 seconds…'),
            duration: const Duration(seconds: 15),
            persist: false,
            action: SnackBarAction(label: 'Undo', onPressed: () {}),
          ),
        )
        .closed;
    // Undo, a swipe or another message closed it early: keep the account.
    if (closed != SnackBarClosedReason.timeout) {
      if (mounted) setState(() => _deleting = false);
      return;
    }
    try {
      await authService.deleteAccount();
      // Signed out now: back to the first page, which shows the login.
      navigator.popUntil((route) => route.isFirst);
    } on AuthException catch (e) {
      if (mounted) setState(() => _deleting = false);
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return SubPage(
      title: 'Settings',
      children: [
        const SectionLabel('PREFERENCES'),
        SettingsCard(
          children: [
            SwitchRow(title: 'Haptic feedback', setting: hapticFeedback),
            SwitchRow(title: 'Mascot animations', setting: mascotAnimations),
            SwitchRow(title: 'Show income on Dashboard', setting: showAmounts),
          ],
        ),
        const SectionLabel('ACCOUNT'),
        SettingsCard(
          children: [
            SettingsRow(
              title: 'Subscription',
              value: 'Free',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => SubscriptionScreen(userId: widget.userId),
                ),
              ),
            ),
            SettingsRow(title: 'Log out', chevron: false, onTap: _logOut),
            SettingsRow(
              title: 'Delete account',
              value: _deleting ? 'Deleting…' : null,
              bold: true,
              color: AppColors.statusError,
              chevron: false,
              onTap: _deleting ? null : _deleteAccount,
            ),
          ],
        ),
        const SizedBox(height: 14),
        Text(
          'Version $appVersion',
          textAlign: TextAlign.center,
          style: AppTextStyles.microRegular.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}
