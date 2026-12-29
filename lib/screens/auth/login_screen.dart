import 'package:flutter/material.dart';

import '../../app_services.dart';
import '../../services/auth/auth_exception.dart';
import '../../services/auth/validation.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/app_widgets.dart';
import 'auth_page.dart';
import 'auth_widgets.dart' show goHome, showMessage;
import 'forgot_password_screen.dart';
import 'sign_up_screen.dart';

// Used by the Google buttons on the welcome and log in screens.
// Closing the Google popup is not an error, so then nothing is shown.
Future<void> continueWithGoogle(BuildContext context) async {
  try {
    await authService.signInWithGoogle();
    if (context.mounted) goHome(context);
  } on AuthException catch (e) {
    if (!e.isCanceled && context.mounted) showMessage(context, e.message);
  }
}

// S07: log in with email and password, or Google.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  static Route<void> route() =>
      MaterialPageRoute(builder: (_) => const LoginScreen());

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  String? _emailError;
  String? _passwordError;
  bool _busy = false;
  bool _googleBusy = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _logIn() async {
    final email = _email.text.trim();
    setState(() {
      _emailError = isValidEmail(email) ? null : 'Enter a valid email address.';
      _passwordError = _password.text.isEmpty ? 'Enter your password.' : null;
    });
    if (_emailError != null || _passwordError != null) return;

    setState(() => _busy = true);
    try {
      await authService.signIn(email, _password.text);
      if (mounted) goHome(context);
    } on AuthException catch (e) {
      if (mounted) setState(() => _passwordError = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _google() async {
    setState(() => _googleBusy = true);
    await continueWithGoogle(context);
    if (mounted) setState(() => _googleBusy = false);
  }

  @override
  Widget build(BuildContext context) {
    return AuthPage(
      title: 'Welcome back',
      note: 'Log in to keep your students safe, even if you change devices.',
      link: LinkRow(
        'New here?',
        'Create account',
        onTap: () => Navigator.pushReplacement(context, SignUpScreen.route()),
      ),
      children: [
        AppField(
          label: 'Email',
          icon: 'mail',
          controller: _email,
          error: _emailError,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          autofillHints: const [AutofillHints.email],
          onChanged: (_) => setState(() => _emailError = null),
        ),
        const SizedBox(height: 14),
        AppField(
          label: 'Password',
          icon: 'lock',
          controller: _password,
          error: _passwordError,
          isPassword: true,
          textInputAction: TextInputAction.done,
          autofillHints: const [AutofillHints.password],
          onChanged: (_) => setState(() => _passwordError = null),
          onSubmitted: (_) => _logIn(),
        ),
        const SizedBox(height: 6),
        Align(
          alignment: Alignment.centerRight,
          child: SmallLink(
            'Forgot password?',
            onTap: () => Navigator.push(
              context,
              ForgotPasswordScreen.route(email: _email.text.trim()),
            ),
          ),
        ),
        const SizedBox(height: 11),
        BigButton('Log in', onPressed: _logIn, loading: _busy),
        const SizedBox(height: 18),
        const _OrDivider(),
        const SizedBox(height: 18),
        BigButton(
          'Continue with Google',
          style: BigButtonStyle.outline,
          icon: googleIcon,
          loading: _googleBusy,
          onPressed: _google,
        ),
      ],
    );
  }
}

// ——— or ———
class _OrDivider extends StatelessWidget {
  const _OrDivider();

  @override
  Widget build(BuildContext context) {
    const line = Expanded(
      child: Divider(height: 1, color: AppColors.borderSubtle),
    );
    return Row(
      children: [
        line,
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text(
            'or',
            style: AppTextStyles.bodySmallStrong.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ),
        line,
      ],
    );
  }
}
