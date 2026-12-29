import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tuition_manager/app_services.dart';
import 'package:tuition_manager/theme/app_theme.dart';
import 'package:tuition_manager/screens/today/today_picture.dart';
import 'package:tuition_manager/screens/today/today_plan.dart';
import 'package:tuition_manager/screens/today/today_screen.dart';
import 'package:tuition_manager/services/auth/app_user.dart';
import 'package:tuition_manager/services/store/schedule_store.dart';
import 'package:tuition_manager/widgets/app_widgets.dart';

import 'fake_auth.dart';
import 'memory_store.dart';

final wed23 = DateTime(2026, 12, 23);
final mon21 = DateTime(2026, 12, 21);

const mim = Student(
  id: 'mim',
  name: 'Mim Akter',
  days: ['Sat', 'Mon', 'Wed'],
  time: '3:00 PM',
);
const arafat = Student(
  id: 'arafat',
  name: 'Arafat Hossain',
  days: ['Sat', 'Mon', 'Thu'],
  time: '4:00 PM',
);
const nusrat = Student(
  id: 'nusrat',
  name: 'Nusrat Jahan',
  days: ['Sun', 'Tue', 'Wed'],
  time: '5:30 PM',
);

// Arafat's Monday class was moved to Wednesday.
ClassRecord arafatMoved() =>
    ClassRecord(studentId: 'arafat', date: mon21, movedTo: wed23);

final store = MemoryStore();
final auth = FakeAuth();

Future<void> showToday(WidgetTester tester, DateTime today) async {
  tester.view.physicalSize = const Size(500, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: buildAppTheme(),
      home: Scaffold(
        body: TodayScreen(
          userId: 'u1',
          today: today,
          onAddStudent: () {},
          onShowStudents: () {},
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  scheduleStore = store; // late final: set once for the whole file
  authService = auth;
  setUp(() {
    auth.user = const AppUser(id: 'u1', name: 'Rahima Sultana');
    store.studentList = [mim, arafat, nusrat];
    store.records.clear();
    store.subjectList = ['Math', 'English'];
  });

  group('today plan', () {
    test('lists regular and moved-in classes by time', () {
      final records = recordsById([arafatMoved()]);
      final today = classesOn(wed23, [nusrat, arafat, mim], records);
      expect(
        [for (final c in today) c.student.name],
        ['Mim Akter', 'Arafat Hossain', 'Nusrat Jahan'],
      );
      expect(today[1].record.date, mon21);

      final monday = classesOn(mon21, [mim, arafat, nusrat], records);
      expect([for (final c in monday) c.student.id], ['mim']);
      expect(anyMovedAway(mon21, [arafat], records), isTrue);
    });

    test('counts taught and planned classes in the month', () {
      final records = recordsById([
        arafatMoved().copyWith(done: true),
        ClassRecord(
          studentId: 'arafat',
          date: DateTime(2026, 12, 19),
          done: true,
        ),
      ]);
      // Dec 2026: 4 Saturdays + 4 Mondays + 5 Thursdays; one Monday moved
      // to a Wednesday, so still 13.
      expect(monthCount(arafat, wed23, [arafat], records), (2, 13));
    });

    test('a monthly target replaces the counted class days', () {
      const withTarget = Student(
        id: 'mim',
        name: 'Mim Akter',
        days: ['Sat', 'Mon', 'Wed'],
        time: '3:00 PM',
        target: 12,
      );
      expect(monthCount(withTarget, wed23, [withTarget], {}), (0, 12));
    });

    test('reads the hour and minute boxes', () {
      expect(timeFromBoxes('6', '00', true), '6:00 PM');
      expect(timeFromBoxes('12', '05', false), '12:05 AM');
      expect(timeFromBoxes('13', '00', true), isNull);
      expect(timeFromBoxes('5', '60', true), isNull);
      expect(timeFromBoxes('', '00', true), isNull);
    });

    test('reads and writes class times', () {
      expect(parseTime('4:00 PM'), 16 * 60);
      expect(parseTime('4:00 PM'), 16 * 60);
      expect(parseTime('12:05 AM'), 5);
      expect(parseTime('12:00 PM'), 12 * 60);
      expect(parseTime('16:30'), 16 * 60 + 30);
      expect(parseTime('13:00 PM'), isNull);
      expect(parseTime('abc'), isNull);
      expect(formatTime(17, 0), '5:00 PM');
      expect(formatTime(0, 5), '12:05 AM');
    });

    test('today is in the middle of the 7 days, also at the new year', () {
      expect(
        [for (final d in daysAround(DateTime(2026, 12, 30))) d.day],
        [27, 28, 29, 30, 31, 1, 2],
      );
    });

    test('date text and the Saturday-first calendar', () {
      expect(shortDate(wed23), 'Wed, 23 Dec');
      expect(monthTitle(wed23), 'December 2026');
      expect(calendarOffset(wed23), 3); // 1 Dec 2026 is a Tuesday
      expect(
        nextClassText(DateTime(2026, 12, 25), [arafat], {}),
        'Sat, 26 Dec · 4:00 PM',
      );
    });
  });

  testWidgets('no students: welcome picture', (tester) async {
    store.studentList = [];
    await showToday(tester, wed23);
    expect(find.text('Welcome!'), findsOneWidget);
    expect(
      find.text('Add your first student.\nYour classes will show up here.'),
      findsOneWidget,
    );
    expect(find.text('Add your first student'), findsOneWidget);
    expect(find.text("Today's activity"), findsNothing);

    // The first student is saved: the normal page takes over.
    await store.restoreData('u1', {
      'students': [
        {'id': 'mim', 'name': mim.name, 'days': mim.days, 'time': mim.time},
      ],
    });
    await tester.pumpAndSettle();
    expect(find.text('Add your first student'), findsNothing);
    expect(find.text("You've\n1 class today"), findsOneWidget);
  });

  testWidgets('marking a class taught updates the plan', (tester) async {
    store.records[arafatMoved().id] = arafatMoved();
    await store.saveClass(
      'u1',
      ClassRecord(studentId: 'mim', date: wed23, done: true),
    );
    await showToday(tester, wed23);
    expect(find.text('Hi, Rahima Sultana'), findsOneWidget);
    // A moved class looks like any other class.
    expect(find.textContaining('From Mon'), findsNothing);
    expect(find.text("You've\n3 classes today"), findsOneWidget);
    expect(find.bySemanticsLabel('1 of 3 taught'), findsOneWidget);
    // The picture keeps one height, so the list below never jumps.
    double listTop() => tester.getTopLeft(find.text('Mim Akter')).dy;
    final busyTop = listTop();

    await tester.tap(find.bySemanticsLabel('Mark as taught').first);
    await tester.pumpAndSettle();
    expect(store.records[ClassRecord.idFor('arafat', mon21)]!.done, isTrue);
    expect(find.bySemanticsLabel('2 of 3 taught'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Mark as taught'));
    await tester.pumpAndSettle();
    expect(find.text('All done!'), findsOneWidget);
    expect(find.bySemanticsLabel('3 of 3 taught'), findsOneWidget);
    expect(listTop(), busyTop);
  });

  testWidgets('sheets of a moved class do not say where it came from', (
    tester,
  ) async {
    store.records[arafatMoved().id] = arafatMoved();
    await showToday(tester, wed23);
    await tester.tap(find.text('Arafat Hossain'));
    await tester.pumpAndSettle();
    expect(find.text('Wed, 23 Dec · 4:00 PM'), findsOneWidget);

    await tester.tap(find.text('Move class'));
    await tester.pumpAndSettle();
    expect(find.text('From Wed, 23 Dec · 4:00 PM'), findsOneWidget);
  });

  testWidgets('no internet: Try again loads the page', (tester) async {
    store.loadFails = true;
    await showToday(tester, wed23);
    expect(find.text('Mim Akter'), findsNothing);
    store.loadFails = false;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('Mim Akter'), findsOneWidget);
  });

  testWidgets('a day off shows the next class', (tester) async {
    await showToday(tester, DateTime(2026, 12, 25)); // a Friday
    expect(find.text('No classes\nscheduled today'), findsOneWidget);
    expect(find.text('Next class: Sat, 26 Dec · 3:00 PM'), findsOneWidget);
    expect(find.text('View students'), findsOneWidget);
    // The + sits beside the button, not on it.
    expect(
      tester.getTopLeft(find.byTooltip('Add student')).dx,
      greaterThan(
        tester.getTopRight(find.widgetWithText(BigButton, 'View students')).dx,
      ),
    );
  });

  testWidgets('week: a dot under each day someone has a class', (tester) async {
    Finder dot(String day) => find.byKey(ValueKey('dot$day'));
    store.studentList = [arafat]; // Sat, Mon, Thu
    await showToday(tester, wed23);
    for (final day in ['Sat', 'Mon', 'Thu']) {
      expect(dot(day), findsOneWidget);
    }
    for (final day in ['Sun', 'Tue', 'Wed', 'Fri']) {
      expect(dot(day), findsNothing);
    }

    // The dot goes with a moved class.
    await store.saveClass('u1', arafatMoved());
    await tester.pumpAndSettle();
    expect(dot('Mon'), findsNothing);
    expect(dot('Wed'), findsOneWidget);
    expect(
      find.bySemanticsLabel('Wed, 23 Dec, today, class day'),
      findsOneWidget,
    );
  });

  // How far the ring is filled: 1.0 = one class.
  double ringTaught(WidgetTester tester) =>
      (tester.widget<CustomPaint>(find.byKey(const Key('classRing'))).painter!
              as ClassRingPainter)
          .taught;

  testWidgets('marking taught: the ring fills smoothly, cards stay put', (
    tester,
  ) async {
    await showToday(tester, wed23); // Mim 3:00 PM, Nusrat 5:30 PM
    double top(String name) => tester.getTopLeft(find.text(name)).dy;
    final mimTop = top('Mim Akter');

    await tester.tap(find.bySemanticsLabel('Mark as taught').first);
    await tester.pump(); // saved, animation starts
    await tester.pump(const Duration(milliseconds: 100));
    expect(ringTaught(tester), greaterThan(0));
    expect(ringTaught(tester), lessThan(1)); // still on its way

    await tester.pumpAndSettle();
    expect(ringTaught(tester), 1);
    expect(top('Mim Akter'), mimTop); // the taught card did not move
    expect(top('Mim Akter'), lessThan(top('Nusrat Jahan')));
  });

  testWidgets('reduced motion: the plan changes at once', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await showToday(tester, wed23);

    await tester.tap(find.bySemanticsLabel('Mark as taught').first);
    await tester.pump();
    await tester.pump(); // one more frame, no animation time

    expect(ringTaught(tester), 1);
  });

  testWidgets('screen reader hears the new count once', (tester) async {
    await showToday(tester, wed23);
    tester.takeAnnouncements(); // forget anything before the tap

    await tester.tap(find.bySemanticsLabel('Mark as taught').first);
    await tester.pumpAndSettle();
    expect(tester.takeAnnouncements().map((a) => a.message), [
      'Mim Akter taught. 1 of 2 done.',
    ]);

    await tester.tap(find.bySemanticsLabel('Taught. Tap to undo.'));
    await tester.pumpAndSettle();
    expect(tester.takeAnnouncements().map((a) => a.message), [
      'Mim Akter not taught. 0 of 2 done.',
    ]);
  });

  testWidgets('note: tap a subject, write the topic, save', (tester) async {
    await showToday(tester, wed23);
    await tester.tap(find.byTooltip('Add note').first); // Mim, 3:00 PM
    await tester.pumpAndSettle();
    await tester.tap(find.text('Math'));
    await tester.pump();
    expect(find.text('Math — '), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Math — Algebra');
    await tester.ensureVisible(find.text('English')); // swipe to it
    await tester.pumpAndSettle();
    await tester.tap(find.text('English')); // a second subject, new line
    await tester.pump();
    expect(find.text('Math — Algebra\nEnglish — '), findsOneWidget);
    await tester.ensureVisible(find.text('Math'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Math')); // already there: not added again
    await tester.pump();
    expect(find.text('Math — Algebra\nEnglish — '), findsOneWidget);

    await tester.enterText(
      find.byType(TextField),
      'Math — Algebra\nEnglish — Tense',
    );
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(
      store.records[ClassRecord.idFor('mim', wed23)]!.note,
      'Math — Algebra\nEnglish — Tense',
    );
    // The card shows it on one line.
    expect(find.text('Math — Algebra, English — Tense'), findsOneWidget);
  });

  testWidgets('note: default subjects are there, one tap adds one', (
    tester,
  ) async {
    store.subjectList = ['History', 'physics']; // the teacher's own
    await showToday(tester, wed23);
    await tester.tap(find.byTooltip('Add note').first);
    await tester.pumpAndSettle();
    var left = tester.getTopLeft(find.text('Subject')).dx;
    for (final subject in [
      'Math',
      'Physics',
      'Chemistry',
      'Biology',
      'Higher Math',
      'English',
      'Bangla',
      'ICT',
      'History',
    ]) {
      final x = tester.getTopLeft(find.text(subject)).dx;
      expect(x, greaterThan(left)); // in this order
      left = x;
    }
    expect(find.text('physics'), findsNothing); // not shown twice

    await tester.ensureVisible(find.text('ICT')); // swipe to the last one
    await tester.pumpAndSettle();
    await tester.tap(find.text('ICT'));
    await tester.pump();
    expect(find.text('ICT — '), findsOneWidget);
  });

  testWidgets('note: + adds a subject that is not in the list', (tester) async {
    Future<void> addSubject(String name) async {
      await tester.tap(find.text('Subject'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, name);
      await tester.tap(find.text('Add'));
      await tester.pumpAndSettle();
    }

    store.subjectList = ['Math'];
    await showToday(tester, wed23);
    await tester.tap(find.byTooltip('Add note').first);
    await tester.pumpAndSettle();

    await addSubject(' History ');
    expect(find.text('History — '), findsOneWidget); // its line is started
    expect(find.text('History'), findsOneWidget); // and it has a button
    expect(store.subjectList, ['Math', 'History']); // there next time

    await addSubject('math'); // the same subject, written differently
    expect(find.text('History —\nMath — '), findsOneWidget);
    expect(store.subjectList, ['Math', 'History']);
  });

  testWidgets('note: Clear empties the page, Save removes the note', (
    tester,
  ) async {
    final id = ClassRecord.idFor('mim', wed23);
    store.records[id] = ClassRecord(
      studentId: 'mim',
      date: wed23,
      note: 'Math — Algebra',
    );
    await showToday(tester, wed23);
    await tester.tap(find.byTooltip('Edit note'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Clear'));
    await tester.pump();
    expect(store.records[id]!.note, 'Math — Algebra'); // not saved yet
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(store.records[id]!.note, '');
  });

  testWidgets('change time: only this class, not the usual time', (
    tester,
  ) async {
    final id = ClassRecord.idFor('mim', wed23);
    await showToday(tester, wed23);
    await tester.tap(find.text('3:00')); // the time box opens the options too
    await tester.pumpAndSettle();
    expect(find.text('Wed, 23 Dec · 3:00 PM'), findsOneWidget);
    expect(find.textContaining('note'), findsNothing); // the card has it
    await tester.tap(find.text('Change time'));
    await tester.pumpAndSettle();

    final boxes = find.byType(TextField);
    await tester.enterText(boxes.at(0), '13');
    await tester.tap(find.text('Save time'));
    await tester.pump();
    expect(find.text('Enter a time like 5 : 00.'), findsOneWidget);

    await tester.enterText(boxes.at(0), '5');
    await tester.enterText(boxes.at(1), '30');
    await tester.tap(find.text('Save time'));
    await tester.pumpAndSettle();
    expect(store.records[id]!.time, '5:30 PM');
    expect(store.studentList.first.time, '3:00 PM');
    expect(find.text('3:00'), findsNothing);

    // A tick keeps the new time.
    await tester.tap(find.bySemanticsLabel('Mark as taught').first);
    await tester.pumpAndSettle();
    expect(store.records[id]!.time, '5:30 PM');

    // Back at the usual time: the class follows the student again.
    await tester.tap(find.text('Mim Akter'));
    await tester.pumpAndSettle();
    expect(find.text('Wed, 23 Dec · 5:30 PM'), findsOneWidget);
    await tester.tap(find.text('Change time'));
    await tester.pumpAndSettle();
    await tester.enterText(boxes.at(0), '3');
    await tester.enterText(boxes.at(1), '00');
    await tester.tap(find.text('Save time'));
    await tester.pumpAndSettle();
    expect(store.records[id]!.time, '');
  });

  testWidgets('move sheet moves only this class to a free day', (tester) async {
    // Already marked taught: after the move it must be marked again.
    final taught = ClassRecord(studentId: 'nusrat', date: wed23, done: true);
    store.records[taught.id] = taught;
    await showToday(tester, wed23);
    await tester.tap(find.text('Nusrat Jahan')); // Sun, Tue, Wed
    await tester.pumpAndSettle();
    await tester.tap(find.text('Move class'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Close'), findsOneWidget);

    await tester.tap(find.text('27')); // a Sunday: Nusrat already has a class
    await tester.tap(find.text('Move class'));
    await tester.pump();
    expect(find.text('Pick a new day first.'), findsOneWidget);

    // Saturday: free for Nusrat. The last 26: the page behind shows one too.
    await tester.tap(find.text('26').last);
    await tester.pump();
    expect(
      find.textContaining('Move to Sat, 26 Dec · 5:30 PM'),
      findsOneWidget,
    );
    await tester.tap(find.text('Move class'));
    await tester.pumpAndSettle();

    final saved = store.records[ClassRecord.idFor('nusrat', wed23)]!;
    expect(saved.movedTo, DateTime(2026, 12, 26));
    expect(saved.done, isFalse);
    expect(saved.missed, isNull);
    expect(find.text('Nusrat Jahan'), findsNothing);

    // Undo puts the class back on today.
    expect(find.text('Class moved to Sat, 26 Dec.'), findsOneWidget);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(store.records[ClassRecord.idFor('nusrat', wed23)]!.movedTo, isNull);
    expect(store.records[ClassRecord.idFor('nusrat', wed23)]!.done, isTrue);
    expect(find.text('Nusrat Jahan'), findsOneWidget);
  });
}
