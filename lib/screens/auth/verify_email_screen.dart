import 'package:flutter/material.dart';

import '../../app_services.dart';
import '../../services/auth/app_user.dart';
import '../../services/auth/auth_exception.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_radius.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/app_widgets.dart';
import 'auth_widgets.dart' show showMessage;
import 'picture_page.dart';
import 'sign_up_screen.dart';

// S10: shown by AuthGate after an email sign up, until the user taps the
// link in the email. Back or a tap on the address logs out.
class VerifyEmailScreen extends StatefulWidget {
  const VerifyEmailScreen({
    super.key,
    required this.user,
    required this.onVerified,
  });

  final AppUser user;
  final VoidCallback onVerified;

  @override
  State<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends State<VerifyEmailScreen> {
  bool _checking = false;

  Future<void> _checkVerified() async {
    setState(() => _checking = true);
    try {
      final verified = await authService.checkEmailVerified();
      if (!mounted) return;
      if (verified) {
        widget.onVerified();
      } else {
        showMessage(context, 'Not verified yet. Tap the link in the email.');
      }
    } on AuthException catch (e) {
      if (mounted) showMessage(context, e.message);
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  Future<void> _changeEmail() async {
    final navigator = Navigator.of(context);
    await authService.signOut(); // AuthGate goes back to the welcome screen
    navigator.push(SignUpScreen.route());
  }

  @override
  Widget build(BuildContext context) {
    return PicturePage(
      title: 'Check your email',
      text: 'Tap the link we sent. Check Spam too.',
      withLetter: true,
      onBack: authService.signOut,
      children: [
        const SizedBox(height: 16),
        _buildAddress(),
        const SizedBox(height: 32),
        BigButton(
          "I've verified",
          loading: _checking,
          onPressed: _checkVerified,
        ),
        const SizedBox(height: 4),
        SizedBox(
          height: 44,
          child: Center(
            child: ResendTimer(
              style: AppTextStyles.bodyMediumStrong,
              onResend: authService.sendEmailVerification,
            ),
          ),
        ),
      ],
    );
  }

  // The address with a pencil: a tap changes it.
  Widget _buildAddress() {
    return Tooltip(
      message: 'Change email',
      child: TextButton.icon(
        onPressed: _changeEmail,
        style: TextButton.styleFrom(
          backgroundColor: AppColors.brandPrimarySoft,
          foregroundColor: AppColors.brandPrimaryDark,
          minimumSize: const Size(0, 44),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          shape: const RoundedRectangleBorder(borderRadius: AppRadius.button),
        ),
        iconAlignment: IconAlignment.end,
        icon: const AppIcon('edit', size: 16, color: AppColors.brandPrimary),
        label: Text(
          widget.user.email ?? '',
          overflow: TextOverflow.ellipsis,
          style: AppTextStyles.bodyMediumStrong,
        ),
      ),
    );
  }
}
