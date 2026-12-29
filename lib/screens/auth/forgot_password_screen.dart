import 'package:flutter/material.dart';

import '../../app_services.dart';
import '../../services/auth/auth_exception.dart';
import '../../services/auth/validation.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_radius.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/app_widgets.dart';
import 'auth_page.dart';

// S09: email a reset link. The link opens a page where the user sets a new
// password, then they log in again here.
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key, this.email = ''});

  final String email; // typed on the log in screen, if any

  static Route<void> route({String email = ''}) =>
      MaterialPageRoute(builder: (_) => ForgotPasswordScreen(email: email));

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  late final _email = TextEditingController(text: widget.email);
  String? _error;
  bool _busy = false;
  String? _sentTo; // shows the "Link sent" card
  int _sendCount = 0; // a new count restarts the resend timer

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final email = _email.text.trim();
    if (!isValidEmail(email)) {
      setState(() => _error = 'Enter a valid email address.');
      return;
    }
    setState(() => _busy = true);
    try {
      await authService.sendPasswordReset(email);
      if (mounted) {
        setState(() {
          _sentTo = email;
          _sendCount++;
        });
      }
    } on AuthException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final sentTo = _sentTo;
    return AuthPage(
      title: 'Forgot password?',
      note: "Enter your email and we'll send a link to set a new one.",
      link: SmallLink(
        'Back to log in',
        style: AppTextStyles.labelLarge,
        onTap: () => Navigator.pop(context),
      ),
      children: [
        AppField(
          label: 'Email',
          icon: 'mail',
          controller: _email,
          error: _error,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.send,
          autofillHints: const [AutofillHints.email],
          onChanged: (_) => setState(() => _error = null),
          onSubmitted: (_) => _send(),
        ),
        const SizedBox(height: 20),
        BigButton('Send reset link', onPressed: _send, loading: _busy),
        if (sentTo != null) ...[
          const SizedBox(height: 16),
          _SentCard(sentTo),
          const SizedBox(height: 12),
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                "Didn't get it? ",
                style: AppTextStyles.bodyParagraph.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              ResendTimer(
                key: ValueKey(_sendCount),
                onResend: () => authService.sendPasswordReset(sentTo),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

// Grey card: (✓) Link sent to your email ...
class _SentCard extends StatelessWidget {
  const _SentCard(this.email);

  final String email;

  @override
  Widget build(BuildContext context) {
    final small = AppTextStyles.captionRegular.copyWith(
      color: AppColors.textSecondary,
    );
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 16),
      decoration: BoxDecoration(
        color: AppColors.surfaceSubtle,
        border: Border.all(color: AppColors.borderSubtle),
        borderRadius: AppRadius.button,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: AppColors.brandPrimary,
              shape: BoxShape.circle,
            ),
            child: const AppIcon(
              'check',
              size: 15,
              color: AppColors.textOnPrimary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 2),
                Text(
                  'Link sent to your email',
                  style: AppTextStyles.labelMedium.copyWith(
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                Text('Check $email, including Spam.', style: small),
                const SizedBox(height: 2),
                Text('The link works for 1 hour.', style: small),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
