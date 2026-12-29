import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tuition_manager/app_services.dart';
import 'package:tuition_manager/screens/auth/auth_welcome_screen.dart';
import 'package:tuition_manager/screens/auth/forgot_password_screen.dart';
import 'package:tuition_manager/screens/auth/login_screen.dart';
import 'package:tuition_manager/screens/auth/sign_up_screen.dart';
import 'package:tuition_manager/screens/auth/verify_email_screen.dart';
import 'package:tuition_manager/screens/pro/paywall_screen.dart';
import 'package:tuition_manager/services/auth/app_user.dart';
import 'package:tuition_manager/services/auth/validation.dart';
import 'package:tuition_manager/widgets/app_widgets.dart';

import 'app_font.dart';
import 'fake_auth.dart';

final _auth = FakeAuth();

Finder _field(String label) => find.descendant(
  of: find.widgetWithText(AppField, label),
  matching: find.byType(TextField),
);

Future<void> _show(WidgetTester tester, Widget screen) async {
  tester.view.physicalSize = const Size(1200, 2600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(home: screen));
}

void main() {
  authService = _auth; // late final: set once for the whole file
  setUpAll(loadAppFont);
  setUp(() {
    _auth.calls.clear();
    _auth.verified = false;
  });

  test('password score grows with length, numbers, case and symbols', () {
    expect(passwordScore(''), 0);
    expect(passwordScore('abcdefgh'), 1);
    expect(passwordScore('abcdefg1'), 2);
    expect(passwordScore('Abcdefg1'), 3);
    expect(passwordScore('Abcdefg1!'), 4);
  });

  testWidgets('welcome page opens sign up and log in', (tester) async {
    await _show(tester, const AuthWelcomeScreen());
    expect(find.text('Continue with Google'), findsOneWidget);

    await tester.tap(find.text('Sign up'));
    await tester.pumpAndSettle();
    expect(find.byType(SignUpScreen), findsOneWidget);
    Navigator.pop(tester.element(find.byType(SignUpScreen)));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Log in'));
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);
  });

  testWidgets('log in checks fields and shows a wrong password inline', (
    tester,
  ) async {
    await _show(tester, const LoginScreen());

    await tester.tap(find.text('Log in'));
    await tester.pump();
    expect(find.text('Enter a valid email address.'), findsOneWidget);
    expect(find.text('Enter your password.'), findsOneWidget);
    expect(_auth.calls, isEmpty);

    await tester.enterText(_field('Email'), 'a@b.com');
    await tester.enterText(_field('Password'), 'wrong999');
    await tester.tap(find.text('Log in'));
    await tester.pumpAndSettle();
    expect(_auth.calls, ['signIn a@b.com']);
    expect(find.text('Wrong email or password. Try again.'), findsOneWidget);
  });

  testWidgets('sign up checks fields, needs the terms box, then signs up', (
    tester,
  ) async {
    await _show(tester, const SignUpScreen());
    await tester.enterText(_field('Your name'), 'Rahima');
    await tester.enterText(_field('Email'), 'r@b.com');
    await tester.enterText(_field('Password'), 'secret123');
    await tester.enterText(_field('Confirm password'), 'secret124');
    await tester.tap(find.text('Create account'));
    await tester.pump();
    expect(find.text("Passwords don't match."), findsOneWidget);

    await tester.enterText(_field('Confirm password'), 'secret123');
    await tester.tap(find.text('Create account'));
    await tester.pump();
    expect(
      find.text('Please agree to the Terms and Privacy Policy.'),
      findsOneWidget,
    );
    expect(_auth.calls, isEmpty);

    await tester.tap(find.textContaining('I agree', findRichText: true));
    await tester.tap(find.text('Create account'));
    await tester.pumpAndSettle();
    expect(_auth.calls, ['signUp Rahima r@b.com']);
  });

  testWidgets('forgot password sends the link and waits before resend', (
    tester,
  ) async {
    await _show(tester, const ForgotPasswordScreen(email: 'a@b.com'));
    await tester.tap(find.text('Send reset link'));
    await tester.pump();
    expect(_auth.calls, ['reset a@b.com']);
    expect(find.text('Link sent to your email'), findsOneWidget);
    expect(find.text('Resend in 1:00'), findsOneWidget);

    await tester.pump(const Duration(seconds: 60));
    await tester.tap(find.text('Resend'));
    await tester.pump();
    expect(_auth.calls, ['reset a@b.com', 'reset a@b.com']);
  });

  testWidgets('verify email: not verified shows a hint, verified moves on', (
    tester,
  ) async {
    var done = false;
    await _show(
      tester,
      VerifyEmailScreen(
        user: const AppUser(id: 'u1', email: 'a@b.com', emailVerified: false),
        onVerified: () => done = true,
      ),
    );
    expect(find.text('Check your email'), findsOneWidget);
    expect(find.text('a@b.com'), findsOneWidget);

    await tester.tap(find.text("I've verified"));
    await tester.pump();
    expect(find.textContaining('Not verified yet'), findsOneWidget);
    expect(done, isFalse);

    _auth.verified = true;
    await tester.tap(find.text("I've verified"));
    await tester.pump();
    expect(done, isTrue);

    await tester.pump(const Duration(seconds: 60)); // let the resend timer end
  });

  testWidgets('paywall button follows the chosen plan and charges nothing', (
    tester,
  ) async {
    await _show(tester, const PaywallScreen());
    expect(find.text('Start Pro for Tk 499'), findsOneWidget);

    await tester.tap(find.text('Tk 49'));
    await tester.pump();
    expect(find.text('Start Pro for Tk 49'), findsOneWidget);

    await tester.tap(find.text('Start Pro for Tk 49'));
    await tester.pump();
    expect(find.textContaining('Nothing was charged'), findsOneWidget);
  });
}
