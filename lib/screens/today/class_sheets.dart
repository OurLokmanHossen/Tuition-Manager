import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_radius.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/app_widgets.dart';
import '../../widgets/page_widgets.dart';
import 'today_plan.dart';

// The sheet from the bottom with the grab bar. [child] is its content.
Future<T?> showClassSheet<T>(
  BuildContext context,
  Widget child, {
  Color color = AppColors.surfaceWhite,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true, // tall sheets and the keyboard need the room
    backgroundColor: color,
    barrierColor: AppColors.overlayScrim,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: AppRadius.sheet.topLeft),
    ),
    builder: (context) => Padding(
      // Lifts the sheet above the keyboard.
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 14, 22, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 5,
                  decoration: BoxDecoration(
                    color: AppColors.borderSubtle,
                    borderRadius: BorderRadius.circular(2.5),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              child,
            ],
          ),
        ),
      ),
    ),
  );
}

// The top of every class sheet: the student, one line under it and close.
class SheetHeader extends StatelessWidget {
  const SheetHeader({
    super.key,
    required this.title,
    required this.subtitle,
    this.onGreen = false,
  });

  final String title;
  final String subtitle;
  final bool onGreen; // light text for a green sheet

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.headingH4.copyWith(
                  color: onGreen
                      ? AppColors.textOnPrimary
                      : AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: AppTextStyles.labelSmall.copyWith(
                  color: onGreen
                      ? AppColors.brandPrimarySoft
                      : AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        SquareButton(
          icon: 'close',
          tooltip: 'Close',
          background: onGreen
              ? AppColors.brandPrimaryDark
              : AppColors.surfaceSubtle,
          color: onGreen ? AppColors.textOnPrimary : AppColors.textPrimary,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }
}

enum ClassAction { time, move }

// S13a: change the time or the day of this one class.
Future<ClassAction?> showClassOptions(BuildContext context, TodayClass item) {
  return showClassSheet<ClassAction>(
    context,
    Builder(
      builder: (context) {
        void pick(ClassAction action) => Navigator.of(context).pop(action);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SheetHeader(
              title: item.student.name,
              subtitle: dayAndTime(item.record.day, item.time),
            ),
            const SizedBox(height: 20),
            // Both tiles get the height of the taller one.
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: _OptionTile(
                      icon: 'clock',
                      title: 'Change time',
                      now: 'Now ${item.time}',
                      onTap: () => pick(ClassAction.time),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _OptionTile(
                      icon: 'calendar',
                      title: 'Move class',
                      now: shortDate(item.record.day),
                      onTap: () => pick(ClassAction.move),
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    ),
  );
}

// A soft green tile with a round arrow in its cut-out corner.
class _OptionTile extends StatelessWidget {
  const _OptionTile({
    required this.icon,
    required this.title,
    required this.now,
    required this.onTap,
  });

  final String icon;
  final String title;
  final String now; // the time or day the class has now
  final VoidCallback onTap;

  static const _cut = 56.0; // room for the arrow

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.passthrough,
      children: [
        ClipPath(
          clipper: const CutCorner(Size(_cut, _cut)),
          child: Material(
            color: AppColors.brandPrimarySoft,
            child: InkWell(
              onTap: onTap,
              child: Container(
                constraints: const BoxConstraints(minHeight: 158),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AppIcon(icon, size: 22, color: AppColors.brandPrimary),
                        const SizedBox(height: 10),
                        Text(
                          title,
                          style: AppTextStyles.titleBase.copyWith(
                            color: AppColors.textPrimary,
                          ),
                        ),
                        Text(
                          now,
                          style: AppTextStyles.labelSmall.copyWith(
                            color: AppColors.brandPrimaryDark,
                          ),
                        ),
                      ],
                    ),
                    Padding(
                      // Keeps the text out of the cut-out corner.
                      padding: const EdgeInsets.only(top: 12, right: _cut - 12),
                      child: Text(
                        'This class only',
                        style: AppTextStyles.captionRegular.copyWith(
                          color: AppColors.textBody,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        Positioned(
          right: 0,
          bottom: 0,
          // Same tap as the tile, so screen readers can skip it.
          child: ExcludeSemantics(
            child: IconButton(
              onPressed: onTap,
              style: IconButton.styleFrom(
                fixedSize: const Size(48, 48),
                backgroundColor: AppColors.brandPrimaryDark,
              ),
              icon: const AppIcon(
                'chevron_right',
                size: 18,
                color: AppColors.textOnPrimary,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// Rounded card with its bottom-right corner cut out.
class CutCorner extends CustomClipper<Path> {
  const CutCorner(this.cut);

  final Size cut;

  @override
  Path getClip(Size size) {
    final w = size.width;
    final h = size.height;
    final x = w - cut.width; // the inner corner
    final y = h - cut.height;
    const big = Radius.circular(20);
    const small = Radius.circular(18);
    return Path()
      ..moveTo(0, 20)
      ..arcToPoint(const Offset(20, 0), radius: big)
      ..lineTo(w - 20, 0)
      ..arcToPoint(Offset(w, 20), radius: big)
      ..lineTo(w, y - 18)
      ..arcToPoint(Offset(w - 18, y), radius: small)
      ..lineTo(x + 18, y)
      // The inner corner bends the other way.
      ..arcToPoint(Offset(x, y + 18), radius: small, clockwise: false)
      ..lineTo(x, h - 18)
      ..arcToPoint(Offset(x - 18, h), radius: small)
      ..lineTo(20, h)
      ..arcToPoint(Offset(0, h - 20), radius: big)
      ..close();
  }

  @override
  bool shouldReclip(CutCorner old) => cut != old.cut;
}

// S22: returns the new time of this class, like '5:00 PM', or null.
Future<String?> showTimeSheet(BuildContext context, TodayClass item) =>
    showClassSheet<String>(context, _TimeSheet(item));

class _TimeSheet extends StatefulWidget {
  const _TimeSheet(this.item);

  final TodayClass item;

  @override
  State<_TimeSheet> createState() => _TimeSheetState();
}

class _TimeSheetState extends State<_TimeSheet> {
  // Starts at the time the class has now.
  late final int _start = parseTime(widget.item.time) ?? 16 * 60;
  late final _hour = TextEditingController(
    text: '${(_start ~/ 60) % 12 == 0 ? 12 : (_start ~/ 60) % 12}',
  );
  late final _minute = TextEditingController(
    text: (_start % 60).toString().padLeft(2, '0'),
  );
  late bool _pm = _start >= 12 * 60;
  String? _error;

  @override
  void dispose() {
    _hour.dispose();
    _minute.dispose();
    super.dispose();
  }

  void _save() {
    final time = timeFromBoxes(_hour.text, _minute.text, _pm);
    if (time == null) {
      setState(() => _error = timeError);
      return;
    }
    Navigator.of(context).pop(time);
  }

  @override
  Widget build(BuildContext context) {
    final student = widget.item.student;
    final error = _error;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SheetHeader(
          title: student.name,
          subtitle: 'Usual time: ${student.time} · ${student.days.join(', ')}',
        ),
        const SizedBox(height: 14),
        Text(
          'New time',
          style: AppTextStyles.bodySmallStrong.copyWith(
            color: AppColors.textStrong,
          ),
        ),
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
        if (error != null) ...[const SizedBox(height: 8), ErrorLine(error)],
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: AppColors.brandPrimarySofter,
            borderRadius: AppRadius.button,
          ),
          child: Text(
            'Only for this class. To change the usual time, edit the student.',
            style: AppTextStyles.bodyParagraph.copyWith(
              color: AppColors.textOnTint,
            ),
          ),
        ),
        const SizedBox(height: 16),
        BigButton('Save time', onPressed: _save),
      ],
    );
  }
}

const timeError = 'Enter a time like 5 : 00.';

// A big box for the hour or the minute.
class NumberBox extends StatelessWidget {
  const NumberBox(this.controller, {super.key, required this.label});

  final TextEditingController controller;
  final String label;

  @override
  Widget build(BuildContext context) {
    final border = OutlineInputBorder(
      borderRadius: AppRadius.button,
      borderSide: const BorderSide(color: AppColors.brandPrimary),
    );
    return SizedBox(
      height: 62,
      child: TextField(
        controller: controller,
        textAlign: TextAlign.center,
        keyboardType: TextInputType.number,
        inputFormatters: [
          FilteringTextInputFormatter.digitsOnly,
          LengthLimitingTextInputFormatter(2),
        ],
        style: AppTextStyles.headingH2.copyWith(color: AppColors.textPrimary),
        decoration: InputDecoration(
          semanticCounterText: label,
          contentPadding: const EdgeInsets.symmetric(vertical: 13),
          enabledBorder: border,
          focusedBorder: border.copyWith(
            borderSide: const BorderSide(
              color: AppColors.brandPrimary,
              width: 2,
            ),
          ),
        ),
      ),
    );
  }
}

class AmPmToggle extends StatelessWidget {
  const AmPmToggle({super.key, required this.pm, required this.onChanged});

  final bool pm;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    Widget option(String text, bool isPm) {
      final selected = pm == isPm;
      return Semantics(
        button: true,
        selected: selected,
        child: GestureDetector(
          onTap: () => onChanged(isPm),
          child: Container(
            width: 54,
            height: 52,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selected ? AppColors.brandPrimary : null,
              borderRadius: AppRadius.small,
            ),
            child: Text(
              text,
              style: AppTextStyles.titleBase.copyWith(
                color: selected
                    ? AppColors.textOnPrimary
                    : AppColors.textSecondary,
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      height: 62,
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: AppColors.brandPrimarySoft,
        borderRadius: AppRadius.button,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [option('AM', false), option('PM', true)],
      ),
    );
  }
}
