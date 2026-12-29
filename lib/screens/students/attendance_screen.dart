import 'package:flutter/material.dart';

import '../../app_services.dart';
import '../../services/auth/auth_exception.dart';
import '../../services/store/schedule_store.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_radius.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/page_widgets.dart';
import '../auth/auth_widgets.dart' show MaxWidth, showMessage;
import '../today/today_plan.dart';
import 'student_widgets.dart';

// S20: a month calendar where the teacher marks each day (taught, missed)
// and that month's class notes.
class AttendanceScreen extends StatefulWidget {
  const AttendanceScreen({
    super.key,
    required this.userId,
    required this.studentId,
    this.today,
  });

  final String userId;
  final String studentId;
  final DateTime? today; // fixed day for tests; null = the real today

  @override
  State<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen> {
  late final DateTime _today = dateOnly(widget.today ?? DateTime.now());
  late DateTime _month = DateTime(_today.year, _today.month);

  void _showMonth(int change) =>
      setState(() => _month = DateTime(_month.year, _month.month + change));

  // Tap a day: see nextMark.
  Future<void> _tapDay(
    Student student,
    DateTime day,
    Map<String, ClassRecord> records,
  ) async {
    final record = attendanceRecord(student, day, records);
    if (record == null) {
      final movedTo = records[ClassRecord.idFor(student.id, day)]!.movedTo!;
      showMessage(
        context,
        'This class was moved to ${shortDate(movedTo)}. Mark it there.',
      );
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    try {
      // Firestore shows the change at once (offline too); waiting here only
      // catches a server refusal.
      await scheduleStore.saveClass(
        widget.userId,
        nextMark(
          record,
          classOver: classDayOver(student, day, _today, records),
        ),
      );
    } on AuthException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surfaceBackground,
      body: SafeArea(
        child: MaxWidth(
          child: StudentData(
            userId: widget.userId,
            // The month before too: classes moved from there into this one.
            since: DateTime(_month.year, _month.month - 1, 1),
            builder: (context, students, records) {
              final student = students
                  .where((s) => s.id == widget.studentId)
                  .firstOrNull;
              if (student == null) return const SizedBox.shrink();
              final atThisMonth =
                  _month.year == _today.year && _month.month == _today.month;
              // No months before the tuition started.
              final start = student.since ?? student.createdAt;
              final canGoBack =
                  start == null ||
                  _month.isAfter(DateTime(start.year, start.month));
              return ListView(
                padding: const EdgeInsets.only(bottom: 24),
                children: [
                  TitleBar(title: student.name),
                  const SizedBox(height: 16),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 22),
                    child: Column(
                      children: [
                        _CalendarCard(
                          month: _month,
                          onMonth: _showMonth,
                          canGoBack: canGoBack,
                          onThisMonth: atThisMonth
                              ? null
                              : () => setState(
                                  () => _month = DateTime(
                                    _today.year,
                                    _today.month,
                                  ),
                                ),
                          markFor: (day) => markOn(
                            attendanceRecord(student, day, records),
                            classOver: classDayOver(
                              student,
                              day,
                              _today,
                              records,
                            ),
                          ),
                          today: _today,
                          onTapDay: (day) => _tapDay(student, day, records),
                        ),
                        const SizedBox(height: 10),
                        _NotesCard(
                          month: _month,
                          notes: monthNotes(student, _month, records),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _CalendarCard extends StatelessWidget {
  const _CalendarCard({
    required this.month,
    required this.onMonth,
    required this.canGoBack,
    required this.onThisMonth,
    required this.markFor,
    required this.today,
    required this.onTapDay,
  });

  final DateTime month;
  final ValueChanged<int> onMonth; // -1 = back, 1 = forward
  final bool canGoBack; // false in the month the tuition started
  final VoidCallback? onThisMonth; // null when already on this month
  final DayMark Function(DateTime day) markFor;
  final DateTime today;
  final ValueChanged<DateTime> onTapDay;

  @override
  Widget build(BuildContext context) {
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final offset = calendarOffset(month);
    final rows = ((offset + daysInMonth) / 7).ceil();
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      decoration: BoxDecoration(
        color: AppColors.surfaceWhite,
        borderRadius: AppRadius.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Attendance calendar',
            textAlign: TextAlign.center,
            style: AppTextStyles.titleBase.copyWith(
              color: AppColors.textPrimary,
            ),
          ),
          if (onThisMonth != null) ...[
            const SizedBox(height: 4),
            Center(
              child: GestureDetector(
                onTap: onThisMonth,
                child: Text(
                  'Jump to this month',
                  style: AppTextStyles.labelSmall.copyWith(
                    color: AppColors.brandPrimary,
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(height: 14),
          MonthBar(
            month,
            onBack: canGoBack ? () => onMonth(-1) : null,
            // Months to come are closed.
            onNext: onThisMonth == null ? null : () => onMonth(1),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              for (final day in satFirstDays)
                Expanded(
                  child: Text(
                    day,
                    textAlign: TextAlign.center,
                    style: AppTextStyles.captionSemibold.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 7),
          for (var row = 0; row < rows; row++)
            Padding(
              padding: const EdgeInsets.only(bottom: 7),
              child: Row(
                children: [
                  for (var col = 0; col < 7; col++)
                    Expanded(
                      child: _cell(row * 7 + col - offset + 1, daysInMonth),
                    ),
                ],
              ),
            ),
          const SizedBox(height: 6),
          const _Legend(),
        ],
      ),
    );
  }

  Widget _cell(int dayNumber, int daysInMonth) {
    if (dayNumber < 1 || dayNumber > daysInMonth) {
      return const SizedBox(height: 38);
    }
    final day = DateTime(month.year, month.month, dayNumber);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: _DayCell(
        number: dayNumber,
        mark: markFor(day),
        isToday: sameDay(day, today),
        // A class can only be marked once its day has come.
        onTap: day.isAfter(today) ? null : () => onTapDay(day),
      ),
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.number,
    required this.mark,
    required this.isToday,
    required this.onTap,
  });

  final int number;
  final DayMark mark;
  final bool isToday;
  final VoidCallback? onTap; // null for days after today

  @override
  Widget build(BuildContext context) {
    final (Color? fill, Color text, String label) = switch (mark) {
      DayMark.taught => (
        AppColors.brandPrimary,
        AppColors.textOnPrimary,
        'taught',
      ),
      DayMark.missed => (
        AppColors.statusError,
        AppColors.textOnPrimary,
        'missed',
      ),
      DayMark.none => (
        null,
        onTap == null ? AppColors.textDisabled : AppColors.textPrimary,
        'not marked',
      ),
    };
    return Semantics(
      container: true,
      button: onTap != null,
      label: '$number, $label',
      onTap: onTap,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          height: 38,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: fill,
            borderRadius: AppRadius.small,
            border: isToday && mark == DayMark.none
                ? Border.all(color: AppColors.brandPrimary)
                : null,
          ),
          child: MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1.3,
            child: Text(
              '$number',
              style: AppTextStyles.bodyMediumStrong.copyWith(color: text),
            ),
          ),
        ),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend();

  @override
  Widget build(BuildContext context) {
    Widget item(Color color, String text) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        const SizedBox(width: 5),
        Text(
          text,
          style: AppTextStyles.captionRegular.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
    return Wrap(
      spacing: 14,
      runSpacing: 6,
      children: [
        item(AppColors.brandPrimary, 'Taught'),
        item(AppColors.statusError, 'Missed'),
      ],
    );
  }
}

class _NotesCard extends StatelessWidget {
  const _NotesCard({required this.month, required this.notes});

  final DateTime month;
  final List<(DateTime, String)> notes;

  @override
  Widget build(BuildContext context) {
    final monthName = monthTitle(month).split(' ').first.toUpperCase();
    final rowStyle = AppTextStyles.bodyLarge.copyWith(
      color: AppColors.textPrimary,
    );
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceWhite,
        borderRadius: AppRadius.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
            child: Text(
              'CLASS NOTES · $monthName',
              style: AppTextStyles.overline.copyWith(color: AppColors.textBody),
            ),
          ),
          if (notes.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
              child: Text(
                'No notes this month.',
                style: rowStyle.copyWith(color: AppColors.textSecondary),
              ),
            ),
          for (var i = 0; i < notes.length; i++) ...[
            if (i > 0) const Divider(height: 1, color: AppColors.surfaceSubtle),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 15, 16, 15),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 96,
                    child: Text(
                      shortDate(notes[i].$1),
                      style: rowStyle.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                  Expanded(child: Text(notes[i].$2, style: rowStyle)),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
