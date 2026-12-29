import 'package:flutter/foundation.dart' show setEquals;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app_services.dart';
import '../../services/auth/auth_exception.dart';
import '../../services/auth/validation.dart';
import '../../services/store/schedule_store.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_radius.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/app_widgets.dart';
import '../../widgets/page_widgets.dart';
import '../auth/auth_widgets.dart' show MaxWidth, showMessage;
import '../../widgets/amounts.dart'
    show ThousandsFormatter, parseAmount, withCommas;
import '../today/class_sheets.dart' show AmPmToggle, NumberBox, timeError;
import '../today/today_plan.dart' show parseTime, timeFromBoxes;

// S18 Add student, and S19 Edit student when [student] is given.
class StudentFormScreen extends StatefulWidget {
  const StudentFormScreen({super.key, required this.userId, this.student});

  final String userId;
  final Student? student; // null = a new student

  @override
  State<StudentFormScreen> createState() => _StudentFormScreenState();
}

class _StudentFormScreenState extends State<StudentFormScreen> {
  static const _dayOrder = ['Sat', 'Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri'];

  late final Student? _old = widget.student;
  late final _name = TextEditingController(text: _old?.name);
  late final _phone = TextEditingController(text: _old?.phone);
  late final _fee = TextEditingController(
    text: _old?.fee == null ? null : withCommas(_old!.fee!),
  );
  late final _target = TextEditingController(text: _old?.target?.toString());
  // A new student starts at 6:00 PM, like the design.
  late final int _start = parseTime(_old?.time ?? '') ?? 18 * 60;
  late final _hour = TextEditingController(
    text: '${(_start ~/ 60) % 12 == 0 ? 12 : (_start ~/ 60) % 12}',
  );
  late final _minute = TextEditingController(
    text: (_start % 60).toString().padLeft(2, '0'),
  );
  late bool _pm = _start >= 12 * 60;
  late final Set<String> _days = {...?_old?.days};
  Map<String, String> _errors = {};
  bool _saving = false;

  @override
  void dispose() {
    for (final c in [_name, _phone, _fee, _target, _hour, _minute]) {
      c.dispose();
    }
    super.dispose();
  }

  void _toggleDay(String day) => setState(() {
    _days.contains(day) ? _days.remove(day) : _days.add(day);
  });

  Map<String, String> _check(String? time) {
    final target = int.tryParse(_target.text);
    return {
      if (_name.text.trim().isEmpty) 'name': 'Enter the student name.',
      if (_phone.text.trim().isNotEmpty && !isValidPhone(_phone.text))
        'phone': 'Not a valid phone number.',
      if ((parseAmount(_fee.text) ?? 0) <= 0) 'fee': 'Enter the fee.',
      if (target == null || target < 1 || target > 31)
        'target': 'Enter a number from 1 to 31.',
      if (_days.isEmpty) 'days': 'Pick at least one day.',
      if (time == null) 'time': timeError,
    };
  }

  Future<void> _save() async {
    final time = timeFromBoxes(_hour.text, _minute.text, _pm);
    final errors = _check(time);
    setState(() => _errors = errors);
    if (errors.isNotEmpty) return;

    final fields = {
      'name': _name.text.trim(),
      'guardianPhone': _phone.text.trim(),
      'fee': parseAmount(_fee.text),
      'target': int.parse(_target.text),
      'days': [
        for (final d in _dayOrder)
          if (_days.contains(d)) d,
      ],
      'time': time,
    };
    final old = _old;
    if (old != null && !setEquals(_days, old.days.toSet())) {
      // The new days count from today. The first change of a day is kept.
      fields['oldDays'] = {dayKey(DateTime.now()): old.days, ...old.oldDays};
    }
    setState(() => _saving = true);
    final saved = await saveAndWait(
      context,
      old == null
          ? scheduleStore.addStudent(widget.userId, {
              ...fields,
              'since': dayKey(DateTime.now()),
            })
          : scheduleStore.updateStudent(widget.userId, old.id, fields),
      old == null ? '${fields['name']} added.' : 'Changes saved.',
    );
    if (!mounted) return;
    if (!saved) {
      // Stay on the page so the tutor can try again.
      setState(() => _saving = false);
      return;
    }
    Navigator.of(context).pop();
  }

  Future<void> _delete() async {
    final student = _old!;
    final firstName = student.name.split(' ').first;
    final sure = await confirmDanger(
      context,
      title: 'Delete ${student.name}?',
      message:
          "This also removes $firstName's attendance, class notes and moved "
          "classes. Fees already paid stay in your income. You can undo it "
          "right after.",
      action: 'Delete student',
    );
    if (!sure || !mounted) return;
    // Copy first, so Undo can put everything back.
    final Map<String, List<Map<String, dynamic>>> copy;
    try {
      copy = await scheduleStore.studentData(widget.userId, student.id);
    } on AuthException catch (e) {
      if (mounted) showMessage(context, e.message);
      return;
    }
    if (!mounted) return;
    saveInBackground(
      context,
      scheduleStore.deleteStudent(widget.userId, student.id),
      '${student.name} deleted.',
      undo: () => scheduleStore.restoreData(widget.userId, copy),
    );
    // Back to the list: the details page of a deleted student has nothing.
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final editing = _old != null;
    return Scaffold(
      backgroundColor: AppColors.surfaceBackground,
      body: SafeArea(
        child: MaxWidth(
          child: Column(
            children: [
              TitleBar(
                title: editing ? 'Edit student' : 'Add student',
                leading: SquareButton(
                  icon: 'close',
                  tooltip: 'Close',
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(22, 20, 22, 24),
                  children: [
                    ..._fields(),
                    if (editing) ...[
                      const SizedBox(height: 24),
                      _DeleteButton(onPressed: _delete),
                    ],
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 8, 22, 20),
                child: Row(
                  children: [
                    SizedBox(
                      width: 120,
                      child: BigButton(
                        'Cancel',
                        style: BigButtonStyle.outline,
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: BigButton(
                        editing ? 'Save changes' : 'Add student',
                        onPressed: _save,
                        loading: _saving,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _fields() => [
    AppField(
      label: 'Student name',
      controller: _name,
      hint: 'Rafi Islam',
      textCapitalization: TextCapitalization.words,
      error: _errors['name'],
    ),
    const SizedBox(height: 14),
    AppField(
      label: 'Phone (optional)',
      controller: _phone,
      hint: '01XXXXXXXXX',
      keyboardType: TextInputType.phone,
      error: _errors['phone'],
    ),
    const SizedBox(height: 14),
    Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: AppField(
            label: 'Monthly fee',
            controller: _fee,
            hint: '3,500',
            prefixText: 'Tk ',
            keyboardType: TextInputType.number,
            inputFormatters: [ThousandsFormatter()],
            error: _errors['fee'],
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: AppField(
            label: 'Monthly target',
            controller: _target,
            hint: 'e.g. 16 days',
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(2),
            ],
            error: _errors['target'],
          ),
        ),
      ],
    ),
    const SizedBox(height: 14),
    const _Label('Weekly class days'),
    const SizedBox(height: 7),
    Wrap(
      spacing: 5, // all seven fit on one line of a narrow phone
      runSpacing: 6,
      children: [
        for (final day in _dayOrder)
          _DayChip(
            day,
            selected: _days.contains(day),
            onTap: () => _toggleDay(day),
          ),
      ],
    ),
    if (_errors['days'] case final error?) ...[
      const SizedBox(height: 8),
      ErrorLine(error),
    ],
    const SizedBox(height: 14),
    const _Label('Class time'),
    const SizedBox(height: 7),
    Row(
      children: [
        Expanded(child: NumberBox(_hour, label: 'Hour')),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Text(
            ':',
            style: AppTextStyles.titleBase.copyWith(
              color: AppColors.textPrimary,
            ),
          ),
        ),
        Expanded(child: NumberBox(_minute, label: 'Minute')),
        const SizedBox(width: 8),
        AmPmToggle(pm: _pm, onChanged: (pm) => setState(() => _pm = pm)),
      ],
    ),
    if (_errors['time'] case final error?) ...[
      const SizedBox(height: 8),
      ErrorLine(error),
    ],
  ];
}

class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: AppTextStyles.bodySmallStrong.copyWith(
        color: AppColors.textStrong,
      ),
    );
  }
}

class _DayChip extends StatelessWidget {
  const _DayChip(this.day, {required this.selected, required this.onTap});

  final String day;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      button: true,
      selected: selected,
      child: Material(
        color: selected ? AppColors.brandPrimary : AppColors.surfaceWhite,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.small,
          side: BorderSide(
            color: selected ? AppColors.brandPrimary : AppColors.borderSubtle,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: AppRadius.small,
          child: Container(
            constraints: const BoxConstraints(minWidth: 40, minHeight: 36),
            padding: const EdgeInsets.symmetric(horizontal: 6),
            // widthFactor 1: as wide as the word, not the whole row.
            child: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: Text(
                day,
                style: AppTextStyles.bodySmallStrong.copyWith(
                  color: selected
                      ? AppColors.textOnPrimary
                      : AppColors.textPrimary,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// S19: the red outline "Delete student" button.
class _DeleteButton extends StatelessWidget {
  const _DeleteButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: const AppIcon('trash', size: 18, color: AppColors.statusError),
      label: const Text('Delete student'),
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.statusError,
        minimumSize: const Size.fromHeight(52),
        side: BorderSide(color: AppColors.statusError.withValues(alpha: 0.35)),
        shape: RoundedRectangleBorder(borderRadius: AppRadius.button),
        textStyle: AppTextStyles.titleSmall,
      ),
    );
  }
}

// S19: "Delete <name>?" Returns true when the teacher is sure.
