import 'package:flutter/material.dart';

import '../app_services.dart';
import '../services/auth/app_user.dart';
import 'home_screen.dart';
import 'onboarding/onboarding_screen.dart';
import 'onboarding/splash_screen.dart';
import 'auth/auth_welcome_screen.dart';
import 'auth/verify_email_screen.dart';

// Splash first. Logged out: onboarding once, then AuthWelcomeScreen.
// Logged in: confirm email, then HomeScreen.
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  // Made once: a new stream on every rebuild would flash the spinner.
  final _users = authService.authStateChanges();
  bool? _seenOnboarding; // null while the splash shows
  String? _verifiedUserId; // confirmed on the Verify screen

  // Splash stays at least this long, so it does not just flash.
  static const _splashTime = Duration(milliseconds: 1200);

  @override
  void initState() {
    super.initState();
    _loadOnboarding();
  }

  Future<void> _loadOnboarding() async {
    final seen = await onboardingSeen();
    await Future.delayed(_splashTime);
    if (mounted) setState(() => _seenOnboarding = seen);
  }

  @override
  Widget build(BuildContext context) {
    if (_seenOnboarding == null) return const SplashScreen();
    return StreamBuilder<AppUser?>(
      stream: _users,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SplashScreen();
        }
        final user = snapshot.data;
        if (user == null) {
          if (_seenOnboarding!) return const AuthWelcomeScreen();
          return OnboardingScreen(
            onDone: () => setState(() => _seenOnboarding = true),
          );
        }
        if (!user.emailVerified && user.id != _verifiedUserId) {
          return VerifyEmailScreen(
            key: ValueKey(user.id),
            user: user,
            onVerified: () => setState(() => _verifiedUserId = user.id),
          );
        }
        return HomeScreen(user: user);
      },
    );
  }
}
