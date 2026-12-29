import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart' show SemanticsService;

import '../../app_services.dart';
import '../../services/auth/auth_exception.dart';
import '../../services/store/schedule_store.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_radius.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/app_widgets.dart';
import '../../widgets/page_widgets.dart';
import '../students/student_widgets.dart' show StudentData;
import 'class_sheets.dart';
import 'move_class_sheet.dart';
import 'note_sheet.dart';
import 'today_picture.dart';
import 'today_plan.dart';

// S12-S15: today's classes. Tap the circle to mark a class taught, the card
// to change its time or move it, the page icon for a note.
class TodayScreen extends StatefulWidget {
  const TodayScreen({
    super.key,
    required this.userId,
    required this.onAddStudent,
    required this.onShowStudents,
    this.today,
  });

  final String userId;
  final VoidCallback onAddStudent;
  final VoidCallback onShowStudents;
  final DateTime? today; // fixed day for tests; null = the real today

  @override
  State<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends State<TodayScreen> {
  DateTime get _today => dateOnly(widget.today ?? DateTime.now());
  Timer? _midnightTimer;

  @override
  void initState() {
    super.initState();
    if (widget.today == null) _waitForMidnight();
  }

  @override
  void dispose() {
    _midnightTimer?.cancel();
    super.dispose();
  }

  // Rebuild just after midnight so the page shows the new day's classes.
  void _waitForMidnight() {
    final now = DateTime.now();
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    _midnightTimer = Timer(
      tomorrow.difference(now) + const Duration(seconds: 1),
      () {
        setState(() {});
        _waitForMidnight();
      },
    );
  }

  // Saves without waiting: Firestore shows the change at once (also offline)
  // and only finishes when the server has it. Errors still show.
  Future<void> _save(Future<void> saving) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await saving;
    } on AuthException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  void _saveClass(ClassRecord record) =>
      _save(scheduleStore.saveClass(widget.userId, record));

  void _toggle(TodayClass item, List<TodayClass> classes) {
    final nowDone = !item.record.done;
    _saveClass(item.record.copyWith(done: nowDone, missed: () => null));
    // Screen readers hear the new count once.
    final doneCount =
        classes.where((c) => c.record.done).length + (nowDone ? 1 : -1);
    SemanticsService.sendAnnouncement(
      View.of(context),
      '${item.student.name} ${nowDone ? 'taught' : 'not taught'}. '
      '$doneCount of ${classes.length} done.',
      TextDirection.ltr,
    );
  }

  Future<void> _openNote(TodayClass item) async {
    final note = await showNoteSheet(context, item, widget.userId);
    if (note == null) return;
    _saveClass(item.record.copyWith(note: note));
  }

  Future<void> _openTime(TodayClass item) async {
    final time = await showTimeSheet(context, item);
    if (time == null) return;
    // Back at the usual time means: no time of its own any more.
    final ownTime = time == item.student.time ? '' : time;
    _saveClass(item.record.copyWith(time: ownTime));
  }

  Future<void> _openMove(
    TodayClass item,
    List<Student> students,
    Map<String, ClassRecord> records,
  ) async {
    final day = await showMoveClassSheet(
      context,
      item: item,
      today: _today,
      students: students,
      records: records,
    );
    if (day == null || !mounted) return;
    // Back on its planned day means: not moved any more.
    final movedTo = sameDay(day, item.record.date) ? null : day;
    final before = item.record;
    saveInBackground(
      context,
      scheduleStore.saveClass(
        widget.userId,
        // A moved class has not happened on its new day yet: mark it again.
        before.copyWith(
          movedTo: () => movedTo,
          done: false,
          missed: () => null,
        ),
      ),
      'Class moved to ${shortDate(day)}.',
      undo: () => scheduleStore.saveClass(widget.userId, before),
    );
  }

  Future<void> _openOptions(
    TodayClass item,
    List<Student> students,
    Map<String, ClassRecord> records,
  ) async {
    final action = await showClassOptions(context, item);
    if (!mounted) return;
    switch (action) {
      case ClassAction.time:
        await _openTime(item);
      case ClassAction.move:
        await _openMove(item, students, records);
      case null:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return StudentData(
      userId: widget.userId,
      // From the start of last month: enough for this month's counts and for
      // classes moved here from last month.
      since: DateTime(_today.year, _today.month - 1, 1),
      builder: (_, students, records) => _buildPage(students, records),
    );
  }

  Widget _buildPage(List<Student> students, Map<String, ClassRecord> records) {
    final today = _today;
    final classes = classesOn(today, students, records);
    final nextClass = nextClassText(today, students, records);
    final name = authService.currentUser?.name ?? '';

    final page = ListView(
      // Room at the bottom for the tab bar and the +.
      padding: const EdgeInsets.fromLTRB(22, 22, 22, 168),
      children: [
        TabTitle(name.isEmpty ? 'Hi!' : 'Hi, $name'),
        const SizedBox(height: 12),
        _WeekStrip(
          today: today,
          hasClass: (day) => classesOn(day, students, records).isNotEmpty,
        ),
        const SizedBox(height: 28),
        if (students.isNotEmpty) ...[
          Text(
            "Today's activity",
            style: AppTextStyles.titleMedium.copyWith(
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
        ],
        if (students.isEmpty) ...[
          const DayOffPicture(
            title: 'Welcome!',
            message: 'Add your first student.\nYour classes will show up here.',
            withTia: true,
          ),
          const SizedBox(height: 20),
          AddFirstStudentButton(onPressed: widget.onAddStudent),
        ] else if (classes.isEmpty) ...[
          DayOffPicture(
            title: anyMovedAway(today, students, records)
                ? 'All classes moved\nfor today'
                : 'No classes\nscheduled today',
            message: nextClass == null
                ? 'No classes in the next 2 weeks.'
                : 'Next class: $nextClass',
          ),
        ] else ...[
          ClassDayPicture(
            done: classes.where((c) => c.record.done).length,
            total: classes.length,
          ),
          const SizedBox(height: 18),
          _ClassList(
            classes: classes,
            countFor: (s) => monthCount(s, today, students, records),
            onToggle: (c) => _toggle(c, classes),
            onOpen: (c) => _openOptions(c, students, records),
            onNote: _openNote,
          ),
        ],
      ],
    );
    // The big button on the welcome page adds a student already.
    if (students.isEmpty) return page;
    return Stack(
      children: [
        page,
        Positioned(
          left: 22,
          right: 16,
          bottom: 96, // just above the tab bar
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              if (classes.isEmpty) ...[
                Expanded(
                  child: BigButton(
                    'View students',
                    style: BigButtonStyle.outline,
                    onPressed: widget.onShowStudents,
                  ),
                ),
                const SizedBox(width: 12),
              ],
              AddFab(onPressed: widget.onAddStudent),
            ],
          ),
        ),
      ],
    );
  }
}

// 7 days with today in the middle. A dot under a day: someone has a class.
class _WeekStrip extends StatelessWidget {
  const _WeekStrip({required this.today, required this.hasClass});

  final DateTime today;
  final bool Function(DateTime) hasClass;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        for (final day in daysAround(today))
          Flexible(
            child: _WeekDay(
              day: day,
              isToday: sameDay(day, today),
              hasClass: hasClass(day),
            ),
          ),
      ],
    );
  }
}

class _WeekDay extends StatelessWidget {
  const _WeekDay({
    required this.day,
    required this.isToday,
    required this.hasClass,
  });

  final DateTime day;
  final bool isToday;
  final bool hasClass;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label:
          '${shortDate(day)}${isToday ? ', today' : ''}, '
          '${hasClass ? 'class day' : 'no class'}',
      excludeSemantics: true,
      child: SizedBox(
        width: 44,
        child: Column(
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                dayName(day),
                style: isToday
                    ? AppTextStyles.labelMedium.copyWith(
                        color: AppColors.textPrimary,
                      )
                    : AppTextStyles.bodyParagraph.copyWith(
                        fontSize: 14,
                        color: AppColors.textSecondary,
                      ),
              ),
            ),
            const SizedBox(height: 7),
            AspectRatio(
              aspectRatio: 1,
              child: Container(
                // Keeps the circles apart on a narrow phone.
                margin: const EdgeInsets.all(1.5),
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isToday
                      ? AppColors.brandPrimary
                      : AppColors.surfaceWhite,
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    '${day.day}',
                    style: AppTextStyles.labelLarge.copyWith(
                      color: isToday
                          ? AppColors.textOnPrimary
                          : AppColors.textPrimary,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 6),
            Container(
              key: hasClass ? ValueKey('dot${dayName(day)}') : null,
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: hasClass ? AppColors.brandPrimary : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// S13 / S14: today's classes.
class _ClassList extends StatelessWidget {
  const _ClassList({
    required this.classes,
    required this.countFor,
    required this.onToggle,
    required this.onOpen,
    required this.onNote,
  });

  final List<TodayClass> classes;
  final (int, int) Function(Student) countFor;
  final void Function(TodayClass) onToggle;
  final void Function(TodayClass) onOpen;
  final void Function(TodayClass) onNote;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final item in classes) ...[
          _ClassCard(
            item: item,
            count: countFor(item.student),
            isNext: item == classes.where((c) => !c.record.done).firstOrNull,
            onToggle: () => onToggle(item),
            onOpen: () => onOpen(item),
            onNote: () => onNote(item),
          ),
          const SizedBox(height: 14),
        ],
      ],
    );
  }
}

class _ClassCard extends StatelessWidget {
  const _ClassCard({
    required this.item,
    required this.count,
    required this.isNext,
    required this.onToggle,
    required this.onOpen,
    required this.onNote,
  });

  final TodayClass item;
  final (int, int) count;
  final bool isNext; // the first class not taught yet
  final VoidCallback onToggle;
  final VoidCallback onOpen;
  final VoidCallback onNote;

  @override
  Widget build(BuildContext context) {
    final note = item.record.note;
    final done = item.record.done;

    return Stack(
      alignment: Alignment.centerRight,
      children: [
        Padding(
          // Half of the tick circle hangs outside the card.
          padding: const EdgeInsets.only(right: _DoneCircle.size / 2),
          child: ClipPath(
            clipper: _ClassShape(),
            child: Material(
              color: done ? AppColors.brandPrimaryTint : AppColors.surfaceWhite,
              child: InkWell(
                onTap: onOpen,
                child: Container(
                  constraints: const BoxConstraints(
                    minHeight: _ClassShape.minHeight,
                  ),
                  padding: const EdgeInsets.fromLTRB(12, 11, 36, 11),
                  child: Row(
                    children: [
                      _TimeBox(
                        item.time,
                        background: done
                            ? AppColors.surfaceWhite
                            : isNext
                            ? AppColors.brandPrimary
                            : AppColors.brandPrimarySoft,
                        color: isNext
                            ? AppColors.textOnPrimary
                            : AppColors.brandPrimaryDark,
                      ),
                      const SizedBox(width: 12),
                      Expanded(child: _details()),
                      const SizedBox(width: 8),
                      IconButton(
                        tooltip: note.isEmpty ? 'Add note' : 'Edit note',
                        onPressed: onNote,
                        style: IconButton.styleFrom(
                          fixedSize: const Size(44, 44),
                          backgroundColor: done
                              ? AppColors.surfaceWhite
                              : AppColors.surfaceSubtle,
                        ),
                        icon: AppIcon(
                          'note',
                          size: 20,
                          color: note.isEmpty
                              ? AppColors.textSecondary
                              : AppColors.brandPrimaryDark,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        _DoneCircle(done: done, onTap: onToggle),
      ],
    );
  }

  // Name, this month's bar and note.
  Widget _details() {
    final note = item.record.note;
    final (taught, planned) = count;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          item.student.name,
          overflow: TextOverflow.ellipsis,
          style: AppTextStyles.titleBase.copyWith(color: AppColors.textPrimary),
        ),
        const SizedBox(height: 6),
        _MonthBar(
          taught: taught,
          planned: planned,
          empty: item.record.done
              ? AppColors.surfaceWhite
              : AppColors.brandPrimarySoft,
        ),
        if (note.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            note.replaceAll('\n', ', '), // one line per subject
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.captionRegular.copyWith(
              color: AppColors.brandPrimaryDark,
            ),
          ),
        ],
      ],
    );
  }
}

// Rounded card with a round bite in the middle of its right side.
class _ClassShape extends CustomClipper<Path> {
  static const minHeight = 88.0; // shorter would squeeze the bite

  @override
  Path getClip(Size size) {
    final w = size.width;
    final h = size.height;
    final middle = h / 2;
    const left = Radius.circular(20);
    const right = Radius.circular(12);
    const lip = Radius.circular(5); // softens the two ends of the bite
    return Path()
      ..moveTo(0, 20)
      ..arcToPoint(const Offset(20, 0), radius: left)
      ..lineTo(w - 12, 0)
      ..arcToPoint(Offset(w, 12), radius: right)
      ..lineTo(w, middle - 32.6)
      ..arcToPoint(Offset(w - 4.2, middle - 27.7), radius: lip)
      ..arcToPoint(
        Offset(w - 4.2, middle + 27.7),
        radius: const Radius.circular(28),
        clockwise: false,
      )
      ..arcToPoint(Offset(w, middle + 32.6), radius: lip)
      ..lineTo(w, h - 12)
      ..arcToPoint(Offset(w - 12, h), radius: right)
      ..lineTo(20, h)
      ..arcToPoint(Offset(0, h - 20), radius: left)
      ..close();
  }

  @override
  bool shouldReclip(_ClassShape old) => false;
}

// This month's classes: one small part per planned class.
class _MonthBar extends StatelessWidget {
  const _MonthBar({
    required this.taught,
    required this.planned,
    required this.empty,
  });

  final int taught;
  final int planned;
  final Color empty;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$taught of $planned classes this month',
      excludeSemantics: true,
      child: Row(
        children: [
          for (var i = 0; i < planned; i++)
            Expanded(
              child: Container(
                height: 5,
                margin: const EdgeInsets.only(right: 2),
                decoration: BoxDecoration(
                  color: i < taught ? AppColors.brandPrimary : empty,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// The class time in a square box.
class _TimeBox extends StatelessWidget {
  const _TimeBox(this.time, {required this.background, required this.color});

  final String time;
  final Color background;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Ink(
      // Ink, not Container: the card's tap ripple shows on it too.
      decoration: BoxDecoration(
        color: background,
        borderRadius: AppRadius.button,
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 66, minHeight: 66),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // '3:00' with a smaller 'PM' under it.
                for (final (i, part) in time.split(' ').indexed)
                  Text(
                    part,
                    style:
                        (i == 0
                                ? AppTextStyles.titleMedium
                                : AppTextStyles.captionBold)
                            .copyWith(color: color, height: 1.2),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// Outlined circle with a tick; it fills green when taught.
class _DoneCircle extends StatelessWidget {
  const _DoneCircle({required this.done, required this.onTap});

  static const size = 46.0;

  final bool done;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final duration = motionTime(context, 250);
    return Semantics(
      button: true,
      checked: done,
      label: done ? 'Taught. Tap to undo.' : 'Mark as taught',
      child: InkResponse(
        onTap: onTap,
        radius: 26,
        // The ring stays put; green grows from the middle, then the tick pops.
        child: SizedBox(
          width: size,
          height: size,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Container(
                decoration: BoxDecoration(
                  color: AppColors.surfaceWhite,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.brandPrimary, width: 2),
                ),
              ),
              const AppIcon('check', size: 20, color: AppColors.brandMint),
              AnimatedScale(
                scale: done ? 1 : 0,
                duration: duration,
                curve: Curves.easeOut,
                child: const DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.brandPrimary,
                  ),
                  child: SizedBox.expand(),
                ),
              ),
              AnimatedScale(
                scale: done ? 1 : 0,
                duration: duration,
                curve: Curves.easeOutBack, // small overshoot, then settles
                child: const AppIcon(
                  'check',
                  size: 20,
                  color: AppColors.textOnPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
