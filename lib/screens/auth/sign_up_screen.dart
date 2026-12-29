import 'package:flutter/material.dart';

import '../../app_services.dart';
import '../../services/auth/auth_exception.dart';
import '../../services/auth/validation.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/app_widgets.dart';
import 'auth_page.dart';
import 'auth_widgets.dart' show goHome, showMessage;
import 'login_screen.dart';

// S08: create an account with name, email and password.
// After it, AuthGate shows the "check your inbox" screen.
class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  static Route<void> route() =>
      MaterialPageRoute(builder: (_) => const SignUpScreen());

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  String? _nameError;
  String? _emailError;
  String? _passwordError;
  String? _confirmError;
  bool _agreed = false;
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    final email = _email.text.trim();
    setState(() {
      _nameError = _name.text.trim().isEmpty ? 'Enter your name.' : null;
      _emailError = isValidEmail(email) ? null : 'Enter a valid email address.';
      _passwordError = isStrongPassword(_password.text)
          ? null
          : 'Use 8+ characters with a number.';
      _confirmError = _confirm.text == _password.text
          ? null
          : "Passwords don't match.";
    });
    if ([
      _nameError,
      _emailError,
      _passwordError,
      _confirmError,
    ].any((e) => e != null)) {
      return;
    }
    if (!_agreed) {
      showMessage(context, 'Please agree to the Terms and Privacy Policy.');
      return;
    }

    setState(() => _busy = true);
    try {
      await authService.signUp(
        name: _name.text.trim(),
        email: email,
        password: _password.text,
      );
      if (mounted) goHome(context);
    } on AuthException catch (e) {
      if (mounted) showMessage(context, e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthPage(
      title: 'Create your account',
      note: 'Keep your records safe if you change phones.',
      link: LinkRow(
        'Already have an account?',
        'Log in',
        onTap: () => Navigator.pushReplacement(context, LoginScreen.route()),
      ),
      children: [
        AppField(
          label: 'Your name',
          icon: 'user',
          controller: _name,
          error: _nameError,
          keyboardType: TextInputType.name,
          textInputAction: TextInputAction.next,
          autofillHints: const [AutofillHints.name],
          onChanged: (_) => setState(() => _nameError = null),
        ),
        const SizedBox(height: 14),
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
          textInputAction: TextInputAction.next,
          autofillHints: const [AutofillHints.newPassword],
          // Redraw the strength bars on every key.
          onChanged: (_) => setState(() => _passwordError = null),
        ),
        const SizedBox(height: 9),
        _StrengthMeter(_password.text),
        const SizedBox(height: 14),
        AppField(
          label: 'Confirm password',
          icon: 'lock',
          controller: _confirm,
          error: _confirmError,
          isPassword: true,
          textInputAction: TextInputAction.done,
          onChanged: (_) => setState(() => _confirmError = null),
        ),
        const SizedBox(height: 16),
        _AgreeBox(
          checked: _agreed,
          onChanged: () => setState(() => _agreed = !_agreed),
        ),
        const SizedBox(height: 14),
        BigButton('Create account', onPressed: _create, loading: _busy),
      ],
    );
  }
}

// 4 bars + "8+ characters, with a number" + Weak/Fair/Good/Strong.
class _StrengthMeter extends StatelessWidget {
  const _StrengthMeter(this.password);

  final String password;

  static const _labels = ['', 'Weak', 'Fair', 'Good', 'Strong'];

  @override
  Widget build(BuildContext context) {
    final score = passwordScore(password);
    final color = switch (score) {
      <= 1 => AppColors.statusError,
      2 => AppColors.statusProGoldText,
      _ => AppColors.brandPrimary,
    };
    return Column(
      children: [
        Row(
          spacing: 5,
          children: [
            for (var i = 0; i < 4; i++)
              Expanded(
                child: Container(
                  height: 5,
                  decoration: BoxDecoration(
                    color: i < score ? color : AppColors.brandPrimarySoft,
                    borderRadius: BorderRadius.circular(2.5),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: Text(
                '8+ characters, with a number',
                style: AppTextStyles.captionRegular.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ),
            Text(
              _labels[score],
              style: AppTextStyles.captionBold.copyWith(color: color),
            ),
          ],
        ),
      ],
    );
  }
}

// [✓] I agree to the Terms and Privacy Policy
class _AgreeBox extends StatelessWidget {
  const _AgreeBox({required this.checked, required this.onChanged});

  final bool checked;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    const link = TextStyle(
      fontFamily: AppTextStyles.fontFamily,
      fontSize: 13,
      fontWeight: FontWeight.w700,
      color: AppColors.brandPrimary,
    );
    return Semantics(
      checked: checked,
      child: InkWell(
        onTap: onChanged,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            children: [
              Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  color: checked
                      ? AppColors.brandPrimary
                      : AppColors.surfaceWhite,
                  borderRadius: BorderRadius.circular(6),
                  border: checked
                      ? null
                      : Border.all(color: AppColors.borderDefault, width: 1.5),
                ),
                child: checked
                    ? const Center(
                        child: AppIcon(
                          'check',
                          size: 14,
                          color: AppColors.textOnPrimary,
                        ),
                      )
                    : null,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text.rich(
                  const TextSpan(
                    text: 'I agree to the ',
                    children: [
                      TextSpan(text: 'Terms', style: link),
                      TextSpan(text: ' and '),
                      TextSpan(text: 'Privacy Policy', style: link),
                    ],
                  ),
                  style: AppTextStyles.captionRegular.copyWith(
                    color: AppColors.textStrong,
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
