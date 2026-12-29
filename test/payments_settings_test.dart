import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tuition_manager/app_services.dart';
import 'package:tuition_manager/screens/home_screen.dart';
import 'package:tuition_manager/screens/payments/payments_screen.dart';
import 'package:tuition_manager/screens/pro/paywall_screen.dart';
import 'package:tuition_manager/screens/settings/dashboard_screen.dart';
import 'package:tuition_manager/screens/settings/profile_screen.dart';
import 'package:tuition_manager/screens/settings/subscription_screen.dart';
import 'package:tuition_manager/services/auth/app_user.dart';
import 'package:tuition_manager/services/store/app_prefs.dart';
import 'package:tuition_manager/services/store/schedule_store.dart';

import 'fake_auth.dart';
import 'memory_store.dart';

final store = MemoryStore();
final auth = FakeAuth();
final wed23 = DateTime(2026, 12, 23);

const arafat = Student(
  id: 'arafat',
  name: 'Arafat Hossain',
  days: ['Sat'],
  time: '4:00 PM',
  fee: 5000,
);
const mim = Student(
  id: 'mim',
  name: 'Mim Akter',
  days: ['Sun'],
  time: '3:00 PM',
  fee: 3000,
);
// Joins in January, so December leaves him out.
final rafi = Student(
  id: 'rafi',
  name: 'Rafi Islam',
  days: ['Mon'],
  time: '5:00 PM',
  fee: 2000,
  since: DateTime(2027, 1, 5),
);
final mimPaid = Payment(
  studentId: 'mim',
  month: '2026-12',
  amount: 3000,
  paidOn: DateTime(2026, 12, 2),
);

Future<void> show(WidgetTester tester, Widget page) async {
  tester.view.physicalSize = const Size(500, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(home: Scaffold(body: page)));
  await tester.pumpAndSettle();
}

void main() {
  scheduleStore = store; // late final: set once for the whole file
  authService = auth;
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    store.studentList = [mim, arafat, rafi];
    store.paymentList = [mimPaid];
    auth.calls.clear();
    auth.user = AppUser(
      id: 'u1',
      name: 'Rahima Sultana',
      email: 'rahima@example.com',
      google: true,
      joined: DateTime(2026, 7, 20),
    );
    showAmounts.value = false;
  });

  test('monthFees: students of that month, by name, with their payment', () {
    final december = monthFees(
      store.studentList,
      store.paymentList,
      DateTime(2026, 12),
    );
    expect(
      [for (final f in december) f.$1.name],
      ['Arafat Hossain', 'Mim Akter'],
    );
    expect(december[0].$2, isNull);
    expect(december[1].$2!.amount, 3000);
    final january = monthFees(
      store.studentList,
      store.paymentList,
      DateTime(2027, 1),
    );
    expect(january.length, 3);
    expect(january.every((f) => f.$2 == null), isTrue); // new month: all due
  });

  testWidgets('tab bar: Profile comes last and has no Back', (tester) async {
    await show(tester, HomeScreen(user: auth.user!));
    Finder tab(String label) => find.widgetWithText(InkWell, label);
    final labels = ['Today', 'Students', 'Payments', 'Profile'];
    final xs = [for (final l in labels) tester.getCenter(tab(l)).dx];
    expect(xs, [...xs]..sort()); // left to right in this order

    await tester.tap(tab('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Your details').hitTestable(), findsOneWidget);
    expect(find.byTooltip('Back').hitTestable(), findsNothing);
  });

  testWidgets('payments: a tap on the circle stamps PAID, Undo takes it back', (
    tester,
  ) async {
    await show(
      tester,
      PaymentsScreen(userId: 'u1', onAddStudent: () {}, today: wed23),
    );
    expect(find.text('December 2026'), findsOneWidget);
    expect(find.text('PAID'), findsOneWidget); // Mim
    expect(find.text('2 Dec'), findsOneWidget);
    expect(find.text('Tk 5,000'), findsNWidgets(2)); // his fee, still to get

    await tester.tap(find.byTooltip('Mark paid'));
    await tester.pumpAndSettle();
    final payment = store.paymentList.last;
    expect(payment.id, 'arafat_2026-12');
    expect(payment.amount, 5000);
    expect(payment.paidOn, wed23);
    expect(find.text('PAID'), findsNWidgets(2));
    expect(find.text('23 Dec'), findsOneWidget);
    expect(find.text('Tk 0'), findsOneWidget);
    expect(find.text('Arafat Hossain paid for December'), findsOneWidget);

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(store.paymentList, [mimPaid]);
    expect(find.byTooltip('Mark paid'), findsOneWidget);
  });

  testWidgets('payments: due comes first, a just ticked one keeps its place', (
    tester,
  ) async {
    store.studentList = [arafat, mim];
    store.paymentList = [
      Payment(
        studentId: 'arafat',
        month: '2026-12',
        amount: 5000,
        paidOn: DateTime(2026, 12, 5),
      ),
    ];
    await show(
      tester,
      PaymentsScreen(userId: 'u1', onAddStudent: () {}, today: wed23),
    );
    bool mimIsFirst() =>
        tester.getTopLeft(find.text('Mim Akter')).dy <
        tester.getTopLeft(find.text('Arafat Hossain')).dy;
    expect(mimIsFirst(), isTrue);

    await tester.tap(find.byTooltip('Mark paid'));
    await tester.pumpAndSettle();
    expect(mimIsFirst(), isTrue);

    await tester.tap(find.byTooltip('Previous month'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Next month'));
    await tester.pumpAndSettle();
    expect(mimIsFirst(), isFalse); // all paid: by name again
  });

  testWidgets('payments: the next month opens only when it starts', (
    tester,
  ) async {
    Future<void> swipe(double x) async {
      await tester.fling(find.byType(ListView), Offset(x, 0), 1000);
      await tester.pumpAndSettle();
    }

    final next = find.ancestor(
      of: find.byTooltip('Next month'),
      matching: find.byType(IconButton),
    );
    await show(
      tester,
      PaymentsScreen(userId: 'u1', onAddStudent: () {}, today: wed23),
    );
    expect(tester.widget<IconButton>(next).onPressed, isNull);
    await swipe(-300);
    expect(find.text('December 2026'), findsOneWidget); // no swipe either

    await swipe(300);
    expect(find.text('November 2026'), findsOneWidget);
    await swipe(-300);
    expect(find.text('December 2026'), findsOneWidget);

    // The app stayed open until January: now it can go there.
    await show(
      tester,
      PaymentsScreen(
        userId: 'u1',
        onAddStudent: () {},
        today: DateTime(2027, 1, 1),
      ),
    );
    expect(find.text('December 2026'), findsOneWidget);
    await swipe(-300);
    expect(find.text('January 2027'), findsOneWidget);
    expect(find.byTooltip('Mark paid'), findsNWidgets(3)); // Rafi joined
    expect(tester.widget<IconButton>(next).onPressed, isNull);
  });

  testWidgets('payments: a tap on the stamp asks, then removes it', (
    tester,
  ) async {
    await show(
      tester,
      PaymentsScreen(userId: 'u1', onAddStudent: () {}, today: wed23),
    );
    await tester.tap(find.byTooltip('Remove payment'));
    await tester.pumpAndSettle();
    expect(find.text('Remove this payment?'), findsOneWidget);
    expect(store.paymentList, [mimPaid]); // not yet

    await tester.tap(find.text('Remove payment'));
    await tester.pumpAndSettle();
    expect(store.paymentList, isEmpty);
    expect(find.text('PAID'), findsNothing);
  });

  testWidgets('payments: no months before the first student started', (
    tester,
  ) async {
    store.studentList = [
      Student(
        id: 'arafat',
        name: 'Arafat Hossain',
        days: const ['Sat'],
        time: '4:00 PM',
        since: DateTime(2026, 12, 10),
      ),
    ];
    await show(
      tester,
      PaymentsScreen(userId: 'u1', onAddStudent: () {}, today: wed23),
    );
    final previous = find.ancestor(
      of: find.byTooltip('Previous month'),
      matching: find.byType(IconButton),
    );
    expect(tester.widget<IconButton>(previous).onPressed, isNull);

    await tester.fling(find.byType(ListView), const Offset(300, 0), 1000);
    await tester.pumpAndSettle();
    expect(find.text('December 2026'), findsOneWidget); // no swipe either
  });

  testWidgets('dashboard hides the month total until it is tapped', (
    tester,
  ) async {
    store.paymentList = [
      mimPaid,
      Payment(
        studentId: 'arafat',
        month: '2026-12',
        amount: 5000,
        paidOn: DateTime(2026, 12, 5),
      ),
      Payment(
        studentId: 'arafat',
        month: '2026-11',
        amount: 5000,
        paidOn: DateTime(2026, 11, 5),
      ),
    ];
    await show(tester, DashboardScreen(userId: 'u1', today: wed23));
    expect(find.text('●●●●●●'), findsOneWidget);
    // The card hides it, the graph always shows its amounts.
    expect(find.text('8,000'), findsOneWidget);
    expect(find.text('5,000'), findsOneWidget);
    expect(
      find.text('Tap the amount or the eye to show total monthly income'),
      findsOneWidget,
    );
    await tester.tap(find.bySemanticsLabel('Amount hidden'));
    await tester.pump();
    // On the card and on December's bar; November has its own bar.
    expect(find.text('8,000'), findsNWidgets(2));
    expect(find.text('5,000'), findsOneWidget);
    expect(find.text('0'), findsNWidgets(4)); // July to October
    expect(
      find.text('Tap the amount or the eye to hide total monthly income'),
      findsOneWidget,
    );

    showAmounts.value = true; // Settings: always show
    await tester.pump();
    expect(find.text('8,000'), findsNWidgets(2));
    expect(find.textContaining('Tap the amount'), findsNothing);
  });

  testWidgets(
    'dashboard graph: from the joining month, taller bar = more money',
    (tester) async {
      Payment paid(String month, int amount) => Payment(
        studentId: 'mim',
        month: month,
        amount: amount,
        paidOn: DateTime(2027, 2, 3),
      );
      store.paymentList = [
        paid('2026-08', 99000), // before joining, must not show
        paid('2026-12', 10000),
        paid('2027-01', 15000),
        paid('2027-02', 8000),
      ];
      showAmounts.value = true;
      auth.user = AppUser(id: 'u1', joined: DateTime(2026, 9, 30));
      await show(
        tester,
        DashboardScreen(userId: 'u1', today: DateTime(2027, 2, 9)),
      );
      final months = [
        'Sep 26',
        'Oct 26',
        'Nov 26',
        'Dec 26',
        'Jan 27',
        'Feb 27',
      ];
      final xs = [for (final m in months) tester.getCenter(find.text(m)).dx];
      expect(xs, [...xs]..sort()); // across the new year, oldest first
      expect(find.text('Aug 26'), findsNothing);
      expect(find.text('99,000'), findsNothing);

      double height(String month) =>
          tester.getSize(find.byKey(ValueKey(month))).height;
      expect(height('January 2027'), greaterThan(height('December 2026')));
      expect(height('December 2026'), greaterThan(height('February 2027')));
      expect(find.bySemanticsLabel('January 2027, Tk 15,000'), findsOneWidget);
      // The month's total is under its name.
      expect(
        tester.getCenter(find.text('15,000')).dy,
        greaterThan(tester.getCenter(find.text('Jan 27')).dy),
      );
    },
  );

  testWidgets('dashboard graph: only this month for a new user', (
    tester,
  ) async {
    auth.user = AppUser(id: 'u1', joined: wed23);
    await show(tester, DashboardScreen(userId: 'u1', today: wed23));
    expect(find.text('Tk, since December 2026'), findsOneWidget);
    expect(find.text('Dec 26'), findsOneWidget);
    expect(find.text('Nov 26'), findsNothing);
  });

  testWidgets('dashboard graph: the bar grows and shrinks with the money', (
    tester,
  ) async {
    auth.user = AppUser(id: 'u1', joined: wed23);
    await show(tester, DashboardScreen(userId: 'u1', today: wed23));
    double height() =>
        tester.getSize(find.byKey(const ValueKey('December 2026'))).height;
    // Mim paid 3,000; Arafat's 5,000 is still due.
    expect(height(), closeTo(190 * 3 / 8, 0.1));

    final arafatPaid = Payment(
      studentId: 'arafat',
      month: '2026-12',
      amount: 5000,
      paidOn: wed23,
    );
    await store.savePayment('u1', arafatPaid);
    await tester.pumpAndSettle();
    expect(height(), 190); // everyone paid: full height

    await store.deletePayment('u1', arafatPaid.id);
    await tester.pumpAndSettle();
    expect(height(), closeTo(190 * 3 / 8, 0.1));
  });

  testWidgets('dashboard graph: older months are a swipe away', (tester) async {
    auth.user = AppUser(id: 'u1', joined: DateTime(2026, 3));
    await show(tester, DashboardScreen(userId: 'u1', today: wed23));
    // 10 months: it opens at December, March is off to the left.
    expect(find.text('Dec 26').hitTestable(), findsOneWidget);
    expect(find.text('Mar 26').hitTestable(), findsNothing);
    await tester.drag(find.text('Sep 26'), const Offset(500, 0));
    await tester.pumpAndSettle();
    expect(find.text('Mar 26').hitTestable(), findsOneWidget);
  });

  testWidgets('settings: switches and restore purchases', (tester) async {
    await show(tester, ProfileScreen(userId: 'u1', today: wed23));
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    // The name and email are on the Profile tab only.
    expect(find.text('Rahima Sultana'), findsNothing);
    expect(find.text('Free'), findsOneWidget);

    await tester.tap(find.text('Show income on Dashboard'));
    await tester.pump();
    expect(showAmounts.value, isTrue);
    await tester.tap(find.text('Haptic feedback'));
    await tester.pump();
    expect(hapticFeedback.value, isFalse);
    hapticFeedback.value = true;

    await tester.tap(find.text('Subscription'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Restore purchases'));
    await tester.pump();
    expect(find.text('No purchases to restore.'), findsOneWidget);
  });

  testWidgets('Settings and Pro are on the Profile tab, not the Dashboard', (
    tester,
  ) async {
    await show(tester, DashboardScreen(userId: 'u1', today: wed23));
    expect(find.byTooltip('Settings'), findsNothing);
    expect(find.text('Upgrade to Pro'), findsNothing);

    await show(tester, ProfileScreen(userId: 'u1', today: wed23));
    expect(find.byTooltip('Settings'), findsOneWidget);
    await tester.tap(find.text('Upgrade to Pro'));
    await tester.pumpAndSettle();
    expect(find.byType(PaywallScreen), findsOneWidget);
  });

  testWidgets('profile: students and classes taught this month', (
    tester,
  ) async {
    ClassRecord on(DateTime date, {bool done = true, DateTime? movedTo}) =>
        ClassRecord(studentId: 'mim', date: date, done: done, movedTo: movedTo);
    for (final record in [
      on(DateTime(2026, 12, 6)),
      on(DateTime(2026, 11, 29), movedTo: DateTime(2026, 12, 1)),
      on(DateTime(2026, 11, 22)), // last month
      on(DateTime(2026, 12, 20), done: false), // not taught
    ]) {
      store.records[record.id] = record;
    }
    addTearDown(store.records.clear);

    await show(tester, ProfileScreen(userId: 'u1', today: wed23));
    // The texts in one small card.
    List<String?> stat(String label) => [
      for (final text in tester.widgetList<Text>(
        find.descendant(
          of: find
              .ancestor(of: find.text(label), matching: find.byType(Column))
              .first,
          matching: find.byType(Text),
        ),
      ))
        text.data,
    ];
    expect(stat('Students'), ['3', 'Students']);
    expect(stat('Classes in Dec'), ['2', 'Classes in Dec']);
    expect(find.text('July 2026'), findsOneWidget);
    expect(find.text('3 of 3 free students used'), findsOneWidget);
  });

  testWidgets('profile: the Dashboard card opens it, Back returns', (
    tester,
  ) async {
    await show(tester, ProfileScreen(userId: 'u1', today: wed23));
    await tester.tap(find.text('Dashboard'));
    await tester.pumpAndSettle();
    expect(find.text('Monthly income'), findsOneWidget);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Your details'), findsOneWidget);
  });

  testWidgets('profile: add and remove subjects', (tester) async {
    addTearDown(() => store.subjectList = ['Math', 'English']);
    await show(tester, ProfileScreen(userId: 'u1', today: wed23));
    Future<void> add(String name) async {
      await tester.tap(find.text('Add a subject'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), name);
      await tester.tap(find.text('Add'));
      await tester.pumpAndSettle();
    }

    // The note sheet reads this same list.
    await tester.tap(find.text('Subjects'));
    await tester.pumpAndSettle();
    await add('History');
    await add('history'); // the same subject, written differently
    expect(store.subjectList, ['Math', 'English', 'History']);

    await tester.tap(find.byTooltip('Remove English'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Remove English'), findsNothing);
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(find.text('Math, History'), findsOneWidget);

    // With none left, the row asks for one right away.
    store.subjectList = [];
    await show(tester, const SizedBox());
    await show(tester, ProfileScreen(userId: 'u1', today: wed23));
    await add('Physics');
    expect(find.text('Physics'), findsOneWidget);
  });

  testWidgets('profile: asks for a missing name', (tester) async {
    auth.user = const AppUser(id: 'u1', email: 'rahima@example.com');
    await show(tester, ProfileScreen(userId: 'u1', today: wed23));
    await tester.tap(find.text('Add your name'));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsOneWidget);
  });

  testWidgets('profile: edit the name', (tester) async {
    await show(tester, ProfileScreen(userId: 'u1', today: wed23));
    expect(find.text('Google'), findsOneWidget);
    expect(find.text('Log out'), findsNothing); // moved to Settings

    await tester.tap(find.byTooltip('Edit name'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '   ');
    await tester.tap(find.text('Save'));
    await tester.pump();
    expect(find.text('Enter your name.'), findsOneWidget);
    await tester.enterText(find.byType(TextField), ' Rahima Begum ');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(auth.calls, contains('updateName Rahima Begum'));
    expect(find.text('Rahima Begum'), findsWidgets);
  });

  Future<void> openSettings(WidgetTester tester) async {
    await show(tester, ProfileScreen(userId: 'u1', today: wed23));
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
  }

  testWidgets('settings: log out asks, then goes to the first page', (
    tester,
  ) async {
    await openSettings(tester);
    await tester.tap(find.text('Log out'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(auth.calls, isNot(contains('signOut')));

    await tester.tap(find.text('Log out'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Log out'));
    await tester.pumpAndSettle();
    expect(auth.calls, contains('signOut'));
    expect(find.text('PREFERENCES'), findsNothing);
  });

  testWidgets('settings: delete the account, with 15 seconds to undo', (
    tester,
  ) async {
    await openSettings(tester);
    Future<void> delete() async {
      await tester.tap(find.text('Delete account'));
      await tester.pumpAndSettle();
      expect(find.text('Delete your account?'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Delete account'));
      await tester.pumpAndSettle();
      expect(find.text('Deleting…'), findsOneWidget);
    }

    await delete();
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(auth.calls, isNot(contains('deleteAccount')));

    // Another message takes its place, so there is no Undo: keep the account.
    await delete();
    await tester.tap(find.text('Subscription'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Restore purchases'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(auth.calls, isNot(contains('deleteAccount')));
    expect(find.text('Deleting…'), findsNothing);

    // No Undo: deleted after 15 seconds, even after leaving Settings.
    await delete();
    await tester.tap(find.byTooltip('Back'));
    for (var second = 1; second <= 20; second++) {
      await tester.pump(const Duration(seconds: 1));
      if (second == 13) expect(auth.calls, isNot(contains('deleteAccount')));
    }
    expect(auth.calls, contains('deleteAccount'));
  });

  testWidgets('subscription shows the free plan use', (tester) async {
    await show(tester, const SubscriptionScreen(userId: 'u1'));
    expect(find.text('Free'), findsOneWidget);
    expect(find.text('3 of 3 students used'), findsOneWidget);
    await tester.tap(find.text('Restore purchases'));
    await tester.pump();
    expect(find.text('No purchases to restore.'), findsOneWidget);
  });

  test('loadPrefs reads the saved switches and saves changes', () async {
    SharedPreferences.setMockInitialValues({'showAmounts': true});
    await loadPrefs();
    expect(showAmounts.value, isTrue);
    expect(hapticFeedback.value, isTrue);
    hapticFeedback.value = false;
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('hapticFeedback'), isFalse);
  });
}
