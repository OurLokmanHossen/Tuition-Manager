import 'package:flutter/material.dart';

import '../../widgets/app_widgets.dart';
import 'login_screen.dart';
import 'picture_page.dart';
import 'sign_up_screen.dart';

// S06: first screen for a logged-out user (after onboarding).
class AuthWelcomeScreen extends StatefulWidget {
  const AuthWelcomeScreen({super.key});

  @override
  State<AuthWelcomeScreen> createState() => _AuthWelcomeScreenState();
}

class _AuthWelcomeScreenState extends State<AuthWelcomeScreen> {
  bool _googleBusy = false;

  Future<void> _google() async {
    setState(() => _googleBusy = true);
    await continueWithGoogle(context);
    if (mounted) setState(() => _googleBusy = false);
  }

  @override
  Widget build(BuildContext context) {
    return PicturePage(
      title: 'Tuition Manager',
      text: 'Classes and fees in one place',
      children: [
        const SizedBox(height: 48),
        BigButton(
          'Continue with Google',
          style: BigButtonStyle.outline,
          icon: googleIcon,
          loading: _googleBusy,
          onPressed: _google,
        ),
        const SizedBox(height: 12),
        Row(
          spacing: 12,
          children: [
            Expanded(
              child: BigButton(
                'Sign up',
                onPressed: () =>
                    Navigator.of(context).push(SignUpScreen.route()),
              ),
            ),
            Expanded(
              child: BigButton(
                'Log in',
                style: BigButtonStyle.soft,
                onPressed: () =>
                    Navigator.of(context).push(LoginScreen.route()),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
