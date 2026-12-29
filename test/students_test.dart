import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tuition_manager/app_services.dart';
import 'package:tuition_manager/screens/home_screen.dart';
import 'package:tuition_manager/screens/pro/paywall_screen.dart';
import 'package:tuition_manager/screens/students/student_form_screen.dart';
import 'package:tuition_manager/screens/students/students_screen.dart';
import 'package:tuition_manager/screens/today/today_plan.dart';
import 'package:tuition_manager/services/auth/app_user.dart';
import 'package:tuition_manager/services/auth/auth_exception.dart';
import 'package:tuition_manager/services/store/schedule_store.dart';
import 'package:tuition_manager/widgets/app_widgets.dart';

import 'fake_auth.dart';
import 'memory_store.dart';

final wed23 = DateTime(2026, 12, 23);
DateTime dec(int day) => DateTime(2026, 12, day);

const arafat = Student(
  id: 'arafat',
  name: 'Arafat Hossain',
  days: ['Sat', 'Mon', 'Thu'],
  time: '4:00 PM',
  target: 12,
  phone: '01712-345678',
  fee: 5000,
);
const mim = Student(
  id: 'mim',
  name: 'Mim Akter',
  days: ['Sun', 'Tue', 'Wed'],
  time: '3:00 PM',
);

// Arafat's December, like the design: six taught, two notes, Mon 21 moved
// to Wed 23, Thu 10 missed.
List<ClassRecord> arafatDecember() => [
  for (final day in [3, 5, 7, 17])
    ClassRecord(studentId: 'arafat', date: dec(day), done: true),
  ClassRecord(
    studentId: 'arafat',
    date: dec(12),
    done: true,
    note: 'Chapter 5 test — 18/20',
  ),
  ClassRecord(
    studentId: 'arafat',
    date: dec(19),
    done: true,
    note: 'Revision: ratios and percentages',
  ),
  ClassRecord(studentId: 'arafat', date: dec(21), movedTo: wed23),
];

final store = MemoryStore();

Future<void> showStudents(WidgetTester tester) async {
  tester.view.physicalSize = const Size(500, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: StudentsScreen(userId: 'u1', onAddStudent: () {}, today: wed23),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> openArafat(WidgetTester tester) async {
  await showStudents(tester);
  await tester.tap(find.text('Arafat Hossain'));
  await tester.pumpAndSettle();
}

void main() {
  scheduleStore = store; // late final: set once for the whole file
  authService = FakeAuth(); // the Profile tab reads the signed-in user
  setUp(() {
    store.studentList = [mim, arafat];
    store.records
      ..clear()
      ..addAll(recordsById(arafatDecember()));
    store.added.clear();
    store.addError = null;
    store.updated.clear();
  });

  testWidgets('free plan: + opens the form, but the Pro page at 3 students', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(500, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    const user = AppUser(
      id: 'u1',
      name: 'Rahima',
      email: 'rahima@example.com',
      google: true,
    );
    await tester.pumpWidget(const MaterialApp(home: HomeScreen(user: user)));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(InkWell, 'Students'));
    await tester.pumpAndSettle();

    // 2 students: room for one more.
    await tester.tap(find.byTooltip('Add student'));
    await tester.pumpAndSettle();
    expect(find.byType(StudentFormScreen), findsOneWidget);
    Navigator.of(tester.element(find.byType(StudentFormScreen))).pop();
    await tester.pumpAndSettle();

    // 3 students: the free plan is full.
    store.studentList = [
      mim,
      arafat,
      const Student(id: 'rafi', name: 'Rafi', days: ['Mon'], time: '5:00 PM'),
    ];
    await tester.tap(find.byTooltip('Add student'));
    await tester.pumpAndSettle();
    expect(find.byType(PaywallScreen), findsOneWidget);
    expect(find.byType(StudentFormScreen), findsNothing);
  });

  group('attendance logic', () {
    ClassRecord? recordOn(int day) =>
        attendanceRecord(arafat, dec(day), store.records);
    DayMark mark(int day) => markOn(
      recordOn(day),
      classOver: classDayOver(arafat, dec(day), wed23, store.records),
    );

    test('an unmarked class day turns missed once it is over', () {
      expect(mark(3), DayMark.taught);
      expect(mark(10), DayMark.missed); // Thu 10 is over, not marked
      expect(mark(22), DayMark.none); // Tue: no class
      expect(mark(24), DayMark.none); // Thu 24 is not over yet
      expect(mark(21), DayMark.none); // moved away to Wed 23
    });

    test('days before the student was added stay white', () {
      final late = Student(
        id: 'arafat',
        name: 'Arafat Hossain',
        days: const ['Sat', 'Mon', 'Thu'],
        time: '4:00 PM',
        since: dec(12), // added on Sat 12
      );
      DayMark lateMark(int day) => markOn(
        attendanceRecord(late, dec(day), store.records),
        classOver: classDayOver(late, dec(day), wed23, store.records),
      );
      expect(lateMark(10), DayMark.none); // Thu 10: before it was added
      expect(lateMark(14), DayMark.missed); // Mon 14: added, over, unmarked
    });

    test('new class days leave the days before the change as they were', () {
      final changed = Student.fromMap('arafat', {
        'days': ['Sat', 'Mon', 'Wed'], // Thu -> Wed on Fri 18
        'oldDays': {
          '2026-12-18': ['Sat', 'Mon', 'Thu'],
          '2026-12-05': ['Sun'], // and an earlier change on Sat 5
        },
      });
      DayMark newMark(int day) => markOn(
        attendanceRecord(changed, dec(day), const {}),
        classOver: classDayOver(changed, dec(day), dec(26), const {}),
      );
      expect(newMark(17), DayMark.missed); // old Thu keeps its red
      expect(newMark(16), DayMark.none); // Wed was not a class day yet
      expect(newMark(23), DayMark.missed); // new Wed
      expect(newMark(24), DayMark.none); // Thu is off now
      expect(newMark(3), DayMark.none); // before the first change: only Sun
      expect(changed.daysOn(dec(4)), ['Sun']);
      expect(changed.daysOn(dec(5)), ['Sat', 'Mon', 'Thu']); // from that day on
    });

    test('a moved class is marked on its new day', () {
      expect(recordOn(21), isNull); // moved away from Mon 21
      expect(recordOn(23)!.date, dec(21)); // to Wed 23
    });

    test('tapping a day: not marked → taught → missed → not marked', () {
      final fresh = recordOn(25)!;
      final taught = nextMark(fresh);
      final missed = nextMark(taught);
      final cleared = nextMark(missed);
      expect(markOn(taught), DayMark.taught);
      expect(markOn(missed), DayMark.missed);
      expect(markOn(cleared), DayMark.none);
      expect(ClassRecord.fromMap(missed.toMap()).missed, isTrue); // saved
    });

    test('a class day that is over: red by itself, then the same cycle', () {
      final cleared = nextMark(recordOn(10)!, classOver: true); // red by itself
      expect(markOn(cleared, classOver: true), DayMark.none); // stays white
      expect(ClassRecord.fromMap(cleared.toMap()).missed, isFalse); // saved
      final taught = nextMark(cleared, classOver: true);
      expect(markOn(taught, classOver: true), DayMark.taught);
      final missed = nextMark(taught, classOver: true);
      expect(markOn(missed, classOver: true), DayMark.missed);
      final again = nextMark(missed, classOver: true);
      expect(markOn(again, classOver: true), DayMark.none);
    });

    test('lists the month notes in date order', () {
      expect(monthNotes(arafat, wed23, store.records), [
        (dec(12), 'Chapter 5 test — 18/20'),
        (dec(19), 'Revision: ratios and percentages'),
      ]);
      expect(dayAndTime(dec(12), '6:00 PM'), 'Sat, 12 Dec · 6:00 PM');
    });
  });

  testWidgets('list shows each student with this month', (tester) async {
    await showStudents(tester);
    expect(find.text('2 students'), findsOneWidget);
    expect(find.text('6/12'), findsOneWidget); // Arafat's target
  });

  testWidgets('list: the student added first is on top, not A to Z', (
    tester,
  ) async {
    store.studentList = [
      // Added before createdAt was saved: goes by its start day.
      Student(
        id: 'old',
        name: 'Zara Old',
        days: const ['Mon'],
        time: '5:00 PM',
        since: dec(1),
      ),
      Student(
        id: 'later',
        name: 'Arafat Later',
        days: const ['Sun'],
        time: '3:00 PM',
        since: dec(10),
        createdAt: DateTime(2026, 12, 10, 18, 30),
      ),
      Student(
        id: 'first',
        name: 'Mim First',
        days: const ['Sat'],
        time: '4:00 PM',
        since: dec(10),
        createdAt: DateTime(2026, 12, 10, 9, 15),
      ),
    ];
    await showStudents(tester);
    double top(String name) => tester.getTopLeft(find.text(name)).dy;
    expect(top('Zara Old'), lessThan(top('Mim First')));
    expect(top('Mim First'), lessThan(top('Arafat Later')));
  });

  testWidgets('details show the month ring, fee and schedule', (tester) async {
    await openArafat(tester);
    debugPrint(
      tester.getSemantics(find.text('01712-345678').first).toStringDeep(),
    );
    expect(find.text('Tk 5,000'), findsOneWidget);
    expect(find.text('Sat · Mon · Thu'), findsOneWidget);
    expect(find.text('Classes'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Copy phone number 01712-345678'));
    await tester.pump();
    expect(find.text('Phone number copied.'), findsOneWidget);
  });

  testWidgets('attendance calendar and notes', (tester) async {
    await openArafat(tester);
    await tester.tap(find.byTooltip('Attendance'));
    await tester.pumpAndSettle();
    expect(find.text('December 2026'), findsOneWidget);
    expect(find.text('Moved'), findsNothing); // only Taught and Missed
    expect(find.bySemanticsLabel('3, taught'), findsOneWidget);

    // Thu 10 was a class day and is over: red by itself. Then the same
    // cycle as any day: not marked → taught → missed → not marked.
    await tester.tap(find.bySemanticsLabel('10, missed'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('10, not marked'), findsOneWidget);
    expect(store.records['arafat_2026-12-10']!.missed, isFalse);
    await tester.tap(find.bySemanticsLabel('10, not marked'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('10, taught'), findsOneWidget);
    expect(store.records['arafat_2026-12-10']!.done, isTrue);
    await tester.tap(find.bySemanticsLabel('10, taught'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('10, missed'), findsOneWidget);
    expect(store.records['arafat_2026-12-10']!.missed, isTrue);
    await tester.tap(find.bySemanticsLabel('10, missed'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('10, not marked'), findsOneWidget);

    // Tue 22 had no class: taught, then missed, then back to not marked.
    await tester.tap(find.bySemanticsLabel('22, not marked'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('22, taught'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('22, missed'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('22, not marked'), findsOneWidget);

    // Mon 21's class was moved to Wed 23: it is marked there.
    await tester.tap(find.bySemanticsLabel('21, not marked'));
    await tester.pump();
    expect(find.textContaining('moved to Wed, 23 Dec'), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 5));

    // A day after today can't be marked yet.
    final before = store.records.length;
    await tester.tap(find.bySemanticsLabel('26, not marked'));
    await tester.pumpAndSettle();
    expect(store.records.length, before);

    expect(find.text('CLASS NOTES · DECEMBER'), findsOneWidget);
    expect(find.text('Revision: ratios and percentages'), findsOneWidget);
    expect(find.text('Jump to this month'), findsNothing);

    // January has not started, so it is closed.
    await tester.tap(find.byTooltip('Next month'));
    await tester.pumpAndSettle();
    expect(find.text('December 2026'), findsOneWidget);

    await tester.tap(find.byTooltip('Previous month'));
    await tester.pumpAndSettle();
    expect(find.text('November 2026'), findsOneWidget);
    expect(find.text('No notes this month.'), findsOneWidget);
    await tester.tap(find.text('Jump to this month'));
    await tester.pumpAndSettle();
    expect(find.text('December 2026'), findsOneWidget);
  });

  testWidgets('attendance: no months before the student started', (
    tester,
  ) async {
    store.studentList = [
      Student(
        id: 'arafat',
        name: 'Arafat Hossain',
        days: const ['Sat', 'Mon', 'Thu'],
        time: '4:00 PM',
        since: dec(5),
      ),
    ];
    await openArafat(tester);
    await tester.tap(find.byTooltip('Attendance'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Previous month'));
    await tester.pumpAndSettle();
    expect(find.text('December 2026'), findsOneWidget); // stays: started Dec
  });

  testWidgets('edit: new class days keep the old ones for the past', (
    tester,
  ) async {
    await openArafat(tester);
    await tester.tap(find.byTooltip('Edit student'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(InkWell, 'Thu'));
    await tester.tap(find.widgetWithText(InkWell, 'Wed'));
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Save changes'));
    await tester.pumpAndSettle();
    expect(store.updated['arafat']!['days'], ['Sat', 'Mon', 'Wed']);
    expect(store.updated['arafat']!['oldDays'], {
      dayKey(DateTime.now()): ['Sat', 'Mon', 'Thu'],
    });
  });

  testWidgets('edit saves the changed fields', (tester) async {
    await openArafat(tester);
    await tester.tap(find.byTooltip('Edit student'));
    await tester.pumpAndSettle();
    expect(find.text('Edit student'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, 'Arafat H.');
    await tester.tap(find.widgetWithText(FilledButton, 'Save changes'));
    await tester.pumpAndSettle();
    expect(store.updated['arafat'], {
      'name': 'Arafat H.',
      'guardianPhone': '01712-345678',
      'fee': 5000,
      'target': 12,
      'days': ['Sat', 'Mon', 'Thu'],
      'time': '4:00 PM',
    });
  });

  testWidgets('delete asks first, removes the student, and Undo brings back', (
    tester,
  ) async {
    final recordIds = store.records.keys.toList();
    store.paymentList = [
      Payment(
        studentId: 'arafat',
        month: '2026-12',
        amount: 5000,
        paidOn: wed23,
      ),
    ];
    addTearDown(() => store.paymentList = []);
    expect(recordIds, isNotEmpty);
    await openArafat(tester);
    await tester.tap(find.byTooltip('Edit student'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(OutlinedButton, 'Delete student'));
    await tester.pumpAndSettle();
    expect(find.text('Delete Arafat Hossain?'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Delete student'));
    await tester.pumpAndSettle();
    expect(store.studentList.map((s) => s.id), ['mim']);
    expect(store.records, isEmpty); // his classes and notes too
    expect(store.paymentList.single.amount, 5000); // income stays
    expect(find.text('1 student'), findsOneWidget); // back on the list

    // Undo puts the student and his classes back.
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(store.studentList.map((s) => s.id), contains('arafat'));
    expect(store.records.keys, containsAll(recordIds));
    expect(store.paymentList, hasLength(1)); // not counted twice
    expect(find.text('2 students'), findsOneWidget);
  });

  group('add student', () {
    Future<void> openAddStudent(WidgetTester tester) async {
      tester.view.physicalSize = const Size(500, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const StudentFormScreen(userId: 'u1'),
                  ),
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
    }

    Finder addButton() => find.widgetWithText(FilledButton, 'Add student');

    testWidgets('empty form shows what is missing and saves nothing', (
      tester,
    ) async {
      await openAddStudent(tester);
      await tester.tap(addButton());
      await tester.pump();
      expect(find.text('Enter the student name.'), findsOneWidget);
      expect(find.text('Enter the fee.'), findsOneWidget);
      expect(find.text('Enter a number from 1 to 31.'), findsOneWidget);
      expect(find.text('Pick at least one day.'), findsOneWidget);
      expect(store.added, isEmpty);
    });

    testWidgets('a filled form saves the student and closes', (tester) async {
      await openAddStudent(tester);
      final boxes = find.byType(TextField);
      await tester.enterText(boxes.at(0), 'Rafi Islam');
      await tester.enterText(boxes.at(1), 'abc');
      await tester.enterText(boxes.at(2), '3500');
      await tester.enterText(boxes.at(3), '40');
      await tester.tap(find.text('Tue'));
      await tester.tap(find.text('Sun'));
      await tester.tap(addButton());
      await tester.pump();
      expect(find.text('Not a valid phone number.'), findsOneWidget);
      expect(find.text('Enter a number from 1 to 31.'), findsOneWidget);
      expect(store.added, isEmpty);

      await tester.enterText(boxes.at(1), '01712-345678');
      await tester.enterText(boxes.at(3), '16');
      await tester.tap(addButton());
      await tester.pumpAndSettle();
      expect(store.added, [
        {
          'name': 'Rafi Islam',
          'guardianPhone': '01712-345678',
          'fee': 3500,
          'target': 16,
          'days': ['Sun', 'Tue'],
          'time': '6:00 PM',
          'since': dayKey(DateTime.now()),
        },
      ]);
      expect(find.byType(StudentFormScreen), findsNothing);
      expect(find.text('Rafi Islam added.'), findsOneWidget);
    });

    testWidgets('a refused save keeps the form open with the error', (
      tester,
    ) async {
      store.addError = const AuthException('No internet connection.');
      await openAddStudent(tester);
      final boxes = find.byType(TextField);
      await tester.enterText(boxes.at(0), 'Rafi Islam');
      await tester.enterText(boxes.at(2), '3500');
      await tester.enterText(boxes.at(3), '16');
      await tester.tap(find.text('Sun'));
      await tester.tap(addButton());
      await tester.pumpAndSettle();
      expect(find.byType(StudentFormScreen), findsOneWidget);
      expect(find.text('No internet connection.'), findsOneWidget);
      expect(find.text('Rafi Islam added.'), findsNothing);
      // The button works again for a retry.
      expect(tester.widget<FilledButton>(addButton()).onPressed, isNotNull);
    });
  });

  testWidgets('saveAndWait stops waiting when the server never answers', (
    tester,
  ) async {
    late BuildContext context;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (c) {
              context = c;
              return const SizedBox();
            },
          ),
        ),
      ),
    );
    bool? result;
    // Offline: the server's "OK" never comes.
    saveAndWait(
      context,
      Completer<void>().future,
      'Saved.',
    ).then((r) => result = r);
    await tester.pump(serverWait - const Duration(seconds: 1));
    expect(result, isNull); // still waiting
    await tester.pump(const Duration(seconds: 1));
    expect(result, isTrue);
    await tester.pump();
    expect(find.text('Saved.'), findsOneWidget);
  });
}
