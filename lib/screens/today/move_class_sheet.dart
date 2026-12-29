import 'package:flutter/material.dart';

import '../../services/store/schedule_store.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_radius.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/app_widgets.dart';
import '../../widgets/page_widgets.dart';
import '../auth/auth_widgets.dart' show showMessage;
import 'class_sheets.dart';
import 'today_plan.dart';

// S23: pick another day for one class. Returns the new day, or null.
Future<DateTime?> showMoveClassSheet(
  BuildContext context, {
  required TodayClass item,
  required DateTime today,
  required List<Student> students,
  required Map<String, ClassRecord> records,
}) => showClassSheet<DateTime>(
  context,
  _MoveSheet(item: item, today: today, students: students, records: records),
);

// How a day looks in the calendar.
enum _DayKind { past, current, busy, free }

class _MoveSheet extends StatefulWidget {
  const _MoveSheet({
    required this.item,
    required this.today,
    required this.students,
    required this.records,
  });

  final TodayClass item;
  final DateTime today;
  final List<Student> students;
  final Map<String, ClassRecord> records;

  @override
  State<_MoveSheet> createState() => _MoveSheetState();
}

class _MoveSheetState extends State<_MoveSheet> {
  late DateTime _month = DateTime(widget.today.year, widget.today.month);
  DateTime? _picked;

  _DayKind _kindOf(DateTime day) {
    if (sameDay(day, widget.item.record.day)) return _DayKind.current;
    if (day.isBefore(widget.today)) return _DayKind.past;
    final student = widget.item.student;
    if (hasClassOn(student, day, widget.students, widget.records)) {
      return _DayKind.busy;
    }
    return _DayKind.free;
  }

  void _changeMonth(int by) =>
      setState(() => _month = DateTime(_month.year, _month.month + by));

  void _move() {
    final picked = _picked;
    if (picked == null) {
      showMessage(context, 'Pick a new day first.');
      return;
    }
    Navigator.of(context).pop(picked);
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final time = item.time;
    final picked = _picked;
    final canGoBack = _month.isAfter(
      DateTime(widget.today.year, widget.today.month),
    );
    final infoStyle = AppTextStyles.bodyParagraph.copyWith(
      color: AppColors.textOnTint,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SheetHeader(
          title: item.student.name,
          subtitle: 'From ${dayAndTime(item.record.day, time)}',
        ),
        const SizedBox(height: 14),
        MonthBar(
          _month,
          onBack: canGoBack ? () => _changeMonth(-1) : null,
          onNext: () => _changeMonth(1),
        ),
        const SizedBox(height: 12),
        _Calendar(
          month: _month,
          picked: picked,
          kindOf: _kindOf,
          onPick: (day) => setState(() => _picked = day),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: AppColors.brandPrimarySofter,
            borderRadius: AppRadius.button,
          ),
          child: picked == null
              ? Text(
                  'Pick a free day (white) to move this class to.',
                  style: infoStyle,
                )
              : Text.rich(
                  TextSpan(
                    text: 'Move to ',
                    children: [
                      TextSpan(
                        text: dayAndTime(picked, time),
                        style: AppTextStyles.labelMedium,
                      ),
                      const TextSpan(
                        text: '.\nCounts only after you mark it taught.',
                      ),
                    ],
                  ),
                  style: infoStyle,
                ),
        ),
        const SizedBox(height: 14),
        BigButton('Move class', onPressed: _move),
      ],
    );
  }
}

// A month, weeks from Saturday to Friday.
class _Calendar extends StatelessWidget {
  const _Calendar({
    required this.month,
    required this.picked,
    required this.kindOf,
    required this.onPick,
  });

  final DateTime month;
  final DateTime? picked;
  final _DayKind Function(DateTime) kindOf;
  final ValueChanged<DateTime> onPick;

  @override
  Widget build(BuildContext context) {
    final offset = calendarOffset(month);
    final days = DateTime(month.year, month.month + 1, 0).day;
    final cells = [
      for (var i = 0; i < offset; i++) null,
      for (var d = 1; d <= days; d++) DateTime(month.year, month.month, d),
    ];
    final weeks = [
      for (var i = 0; i < cells.length; i += 7)
        cells.sublist(i, (i + 7).clamp(0, cells.length)),
    ];

    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3, // seven cells must fit on one row
      child: Column(
        children: [
          Row(
            children: [
              for (final name in satFirstDays)
                Expanded(
                  child: Text(
                    name,
                    textAlign: TextAlign.center,
                    style: AppTextStyles.captionSemibold.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
            ],
          ),
          for (final week in weeks)
            Padding(
              padding: const EdgeInsets.only(top: 7),
              child: Row(
                children: [
                  for (var i = 0; i < 7; i++)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 2),
                        child: i < week.length && week[i] != null
                            ? _DayCell(
                                day: week[i]!,
                                kind: kindOf(week[i]!),
                                picked:
                                    picked != null &&
                                    sameDay(picked!, week[i]!),
                                onPick: onPick,
                              )
                            : const SizedBox(height: 38),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.day,
    required this.kind,
    required this.picked,
    required this.onPick,
  });

  final DateTime day;
  final _DayKind kind;
  final bool picked;
  final ValueChanged<DateTime> onPick;

  @override
  Widget build(BuildContext context) {
    final (background, border, textColor) = switch (kind) {
      _ when picked => (AppColors.brandPrimary, null, AppColors.textOnPrimary),
      _DayKind.past => (null, null, AppColors.textDisabled),
      _DayKind.current => (null, null, AppColors.brandPrimary),
      _DayKind.busy => (AppColors.surfaceSubtle, null, AppColors.textDisabled),
      _DayKind.free => (
        AppColors.surfaceWhite,
        Border.all(color: AppColors.borderSubtle),
        AppColors.textPrimary,
      ),
    };
    final cell = Container(
      height: 38,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: background,
        border: border,
        borderRadius: AppRadius.small,
      ),
      child: Text(
        '${day.day}',
        style: AppTextStyles.bodyMediumStrong.copyWith(color: textColor),
      ),
    );
    final free = kind == _DayKind.free;
    return Semantics(
      button: free,
      selected: picked,
      label: shortDate(day),
      excludeSemantics: true,
      child: GestureDetector(
        onTap: free ? () => onPick(day) : null,
        child: kind == _DayKind.current
            ? CustomPaint(
                foregroundPainter: const DashedBorder(radius: 12),
                child: cell,
              )
            : cell,
      ),
    );
  }
}
