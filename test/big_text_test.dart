// Main screens with the phone's text size at 2x (a common accessibility
// setting). Any "overflowed by N pixels" layout error fails the test.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tuition_manager/app_services.dart';
import 'package:tuition_manager/theme/app_theme.dart';
import 'package:tuition_manager/screens/auth/auth_welcome_screen.dart';
import 'package:tuition_manager/screens/auth/verify_email_screen.dart';
import 'package:tuition_manager/screens/home_screen.dart';
import 'package:tuition_manager/screens/payments/payments_screen.dart';
import 'package:tuition_manager/screens/pro/paywall_screen.dart';
import 'package:tuition_manager/screens/settings/dashboard_screen.dart';
import 'package:tuition_manager/screens/settings/profile_screen.dart';
import 'package:tuition_manager/screens/settings/settings_screen.dart';
import 'package:tuition_manager/screens/settings/subscription_screen.dart';
import 'package:tuition_manager/screens/today/today_screen.dart';
import 'package:tuition_manager/services/auth/app_user.dart';
import 'package:tuition_manager/services/store/schedule_store.dart';

import 'app_font.dart';
import 'fake_auth.dart';
import 'memory_store.dart';

final store = MemoryStore();
final auth = FakeAuth();
final wed23 = DateTime(2026, 12, 23);
const user = AppUser(
  id: 'u1',
  name: 'Rahima Sultana',
  email: 'rahima@example.com',
  google: true,
);

Future<void> showBig(WidgetTester tester, Widget page) async {
  tester.view.physicalSize = const Size(412, 915); // a Pixel 8 screen
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = 2;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  await tester.pumpWidget(
    MaterialApp(
      theme: buildAppTheme(),
      home: Scaffold(body: page),
    ),
  );
  await tester.pumpAndSettle();
  expect(tester.takeException(), isNull);
}

void main() {
  scheduleStore = store; // late final: set once for the whole file
  authService = auth;
  setUpAll(loadAppFont);
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    auth.user = user;
    store.studentList = [
      const Student(
        id: 'long',
        name: 'Muhammad Abdullah Al Mamun Chowdhury',
        days: ['Sat', 'Mon', 'Wed'],
        time: '4:00 PM',
        fee: 125000,
      ),
      const Student(
        id: 'mim',
        name: 'Mim Akter',
        days: ['Wed'],
        time: '6:30 PM',
        fee: 3000,
      ),
    ];
    store.paymentList = [
      Payment(
        studentId: 'mim',
        month: '2026-12',
        amount: 3000,
        paidOn: DateTime(2026, 12, 2),
      ),
    ];
  });

  testWidgets('first log-in page', (tester) async {
    await showBig(tester, const AuthWelcomeScreen());
    await tester.ensureVisible(find.text('Log in'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Log in'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome back'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.text('Create account'));
    await tester.tap(find.text('Create account'));
    await tester.pumpAndSettle();
    expect(find.text('Confirm password'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('check your email page', (tester) async {
    await showBig(tester, VerifyEmailScreen(user: user, onVerified: () {}));
    await tester.ensureVisible(find.textContaining('Resend in'));
    expect(tester.takeException(), isNull);
    await tester.pump(const Duration(seconds: 60)); // let the timer end
  });

  testWidgets('home: Students tab with the + button', (tester) async {
    await showBig(tester, const HomeScreen(user: user));
    await tester.tap(find.widgetWithText(InkWell, 'Students'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Add student'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.widgetWithText(InkWell, 'Profile'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('today', (tester) async {
    await showBig(
      tester,
      TodayScreen(
        userId: 'u1',
        today: wed23,
        onAddStudent: () {},
        onShowStudents: () {},
      ),
    );
    await tester.tap(find.text('Mim Akter')); // the class options sheet
    await tester.pumpAndSettle();
    expect(find.text('Change time'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Add note').first); // the note sheet
    await tester.pumpAndSettle();
    await tester.tap(find.text('Math'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('home without students: welcome page', (tester) async {
    store.studentList = [];
    await showBig(tester, const HomeScreen(user: user));
    final button = find.text('Add your first student');
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    // The tab bar must not cover the button.
    expect(
      tester.getBottomLeft(button).dy,
      lessThan(tester.getTopLeft(find.text('Payments').last).dy - 30),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('Students and Payments without students', (tester) async {
    store.studentList = [];
    await showBig(tester, const HomeScreen(user: user));
    for (final (tab, title) in [
      ('Students', 'No students yet'),
      ('Payments', 'No fees yet'),
    ]) {
      await tester.tap(find.widgetWithText(InkWell, tab));
      await tester.pumpAndSettle();
      expect(find.text(title), findsOneWidget);
      // One way to add a student, not two.
      expect(find.text('Add your first student'), findsOneWidget);
      expect(find.byTooltip('Add student'), findsNothing);
      expect(find.byTooltip('Next month'), findsNothing);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('payments and a new PAID stamp', (tester) async {
    await showBig(
      tester,
      PaymentsScreen(userId: 'u1', onAddStudent: () {}, today: wed23),
    );
    await tester.tap(find.byTooltip('Mark paid'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('dashboard', (tester) async {
    await showBig(tester, DashboardScreen(userId: 'u1', today: wed23));
  });

  testWidgets('profile tab', (tester) async {
    await showBig(tester, ProfileScreen(userId: 'u1', today: wed23));
    await tester.scrollUntilVisible(find.text('Subjects'), 200);
    await tester.tap(find.text('Subjects'));
    await tester.pumpAndSettle();
    expect(find.text('Your subjects'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('settings', (tester) async {
    await showBig(tester, const SettingsScreen(userId: 'u1'));
  });

  testWidgets('subscription', (tester) async {
    await showBig(tester, const SubscriptionScreen(userId: 'u1'));
  });

  testWidgets('paywall', (tester) async {
    await showBig(tester, const PaywallScreen());
  });
}
