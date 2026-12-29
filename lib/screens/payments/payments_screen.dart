import 'dart:math' show pi;

import 'package:flutter/material.dart';

import '../../app_services.dart';
import '../../services/store/app_prefs.dart' show tapFeedback;
import '../../services/store/schedule_store.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_radius.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/app_widgets.dart';
import '../../widgets/page_widgets.dart';
import '../../widgets/amounts.dart' show withCommas;
import '../students/no_students_page.dart';
import '../today/today_plan.dart';

// The colours of the register page.

// Students who had tuition in [month], by name, each with the payment of
// that month (null = still due). Students who joined later are left out.
List<(Student, Payment?)> monthFees(
  List<Student> students,
  List<Payment> payments,
  DateTime month,
) {
  final key = monthKey(month);
  final nextMonth = DateTime(month.year, month.month + 1, 1);
  final paid = {
    for (final p in payments)
      if (p.month == key) p.studentId: p,
  };
  final active = [
    for (final s in students)
      if (s.since == null || s.since!.isBefore(nextMonth)) s,
  ]..sort((a, b) => a.name.compareTo(b.name));
  return [for (final s in active) (s, paid[s.id])];
}

// S24: the fee register. Due students have a circle to tick, paid ones a
// PAID stamp with the date.
class PaymentsScreen extends StatefulWidget {
  const PaymentsScreen({
    super.key,
    required this.userId,
    required this.onAddStudent,
    this.today,
  });

  final String userId;
  final VoidCallback onAddStudent;
  final DateTime? today; // fixed day for tests; null = the real today

  @override
  State<PaymentsScreen> createState() => _PaymentsScreenState();
}

class _PaymentsScreenState extends State<PaymentsScreen> {
  // Made once: a new stream on every rebuild would flash the spinner.
  late var _students = scheduleStore.students(widget.userId);
  late var _payments = scheduleStore.payments(widget.userId);
  late DateTime _month = DateTime(_today.year, _today.month, 1);
  int _moved = 0; // 1 = went to the next month, -1 = back
  // Ticked since this month was opened: they keep their place in the list,
  // so it does not jump under the finger.
  Set<String> _justPaid = {};

  DateTime get _today => dateOnly(widget.today ?? DateTime.now());
  // A month opens when it starts, not before.
  bool get _canGoForward =>
      _month.isBefore(DateTime(_today.year, _today.month, 1));

  void _retry() => setState(() {
    _students = scheduleStore.students(widget.userId);
    _payments = scheduleStore.payments(widget.userId);
  });

  void _moveMonth(int by) => setState(() {
    _month = DateTime(_month.year, _month.month + by, 1);
    _moved = by;
    _justPaid = {};
  });

  void _markPaid(Student student) {
    final payment = Payment(
      studentId: student.id,
      month: monthKey(_month),
      amount: student.fee ?? 0,
      paidOn: _today,
    );
    tapFeedback();
    setState(() => _justPaid = {..._justPaid, student.id});
    saveInBackground(
      context,
      scheduleStore.savePayment(widget.userId, payment),
      '${student.name} paid for ${monthTitle(_month).split(' ').first}',
      undo: () => scheduleStore.deletePayment(widget.userId, payment.id),
    );
  }

  Future<void> _removePayment(Student student, Payment payment) async {
    final sure = await confirmDanger(
      context,
      title: 'Remove this payment?',
      message:
          '${student.name} will show as due for ${monthTitle(_month)} again.',
      action: 'Remove payment',
    );
    if (!sure || !mounted) return;
    saveInBackground(
      context,
      scheduleStore.deletePayment(widget.userId, payment.id),
      'Payment removed.',
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Student>>(
      stream: _students,
      builder: (context, students) => StreamBuilder<List<Payment>>(
        stream: _payments,
        builder: (context, payments) {
          if (students.hasError || payments.hasError) {
            return LoadError(onRetry: _retry);
          }
          if (!students.hasData || !payments.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          if (students.data!.isEmpty) {
            return NoStudentsPage.payments(onAddStudent: widget.onAddStudent);
          }
          final lastMonth = DateTime(_month.year, _month.month - 1, 1);
          return _list(
            monthFees(students.data!, payments.data!, _month),
            // No months before the first student started.
            canGoBack: monthFees(
              students.data!,
              payments.data!,
              lastMonth,
            ).isNotEmpty,
          );
        },
      ),
    );
  }

  Widget _list(List<(Student, Payment?)> fees, {required bool canGoBack}) {
    bool onTop((Student, Payment?) fee) =>
        fee.$2 == null || _justPaid.contains(fee.$1.id);
    final rows = [...fees.where(onTop), ...fees.where((fee) => !onTop(fee))];
    return GestureDetector(
      // Swipe left for the next month, right for the one before.
      onHorizontalDragEnd: (drag) {
        final speed = drag.primaryVelocity ?? 0;
        if (speed < 0 && _canGoForward) _moveMonth(1);
        if (speed > 0 && canGoBack) _moveMonth(-1);
      },
      child: ListView(
        // Room at the bottom for the tab bar.
        padding: const EdgeInsets.fromLTRB(22, 22, 22, 120),
        children: [
          const TabTitle('Payments'),
          const SizedBox(height: 8),
          MonthBar(
            _month,
            onBack: canGoBack ? () => _moveMonth(-1) : null,
            onNext: _canGoForward ? () => _moveMonth(1) : null,
          ),
          const SizedBox(height: 14),
          if (rows.isEmpty)
            const _Message('No students this month.')
          else
            _SlideIn(
              key: ValueKey(_month), // a new month slides in again
              from: 40.0 * _moved,
              child: _RegisterPage(
                children: [
                  for (final (i, (student, payment)) in rows.indexed)
                    _FeeRow(
                      key: ValueKey(student.id),
                      student: student,
                      payment: payment,
                      tilt: const [-5, 3, -3][i % 3],
                      justPaid: _justPaid.contains(student.id),
                      onMarkPaid: () => _markPaid(student),
                      onRemove: () => _removePayment(student, payment!),
                    ),
                  _StillToGet(
                    rows
                        .where((fee) => fee.$2 == null)
                        .fold(0, (sum, fee) => sum + (fee.$1.fee ?? 0)),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

// Fades in while sliding from [from] pixels to its place.
class _SlideIn extends StatelessWidget {
  const _SlideIn({super.key, required this.from, required this.child});

  final double from;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: motionTime(context, 220),
      curve: Curves.easeOut,
      child: child,
      builder: (_, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(
          offset: Offset(from * (1 - t), 0),
          child: child,
        ),
      ),
    );
  }
}

// White paper with a red margin line; two more pages show under it.
class _RegisterPage extends StatelessWidget {
  const _RegisterPage({required this.children});

  final List<Widget> children;

  static const marginX = 41.0;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        const _PageEdge(
          inset: 20,
          bottom: 0,
          color: AppColors.brandPrimarySofter,
        ),
        const _PageEdge(inset: 10, bottom: 7, color: AppColors.surfaceMuted),
        Container(
          margin: const EdgeInsets.only(bottom: 14),
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: AppColors.surfaceWhite,
            borderRadius: AppRadius.card,
          ),
          child: Stack(
            children: [
              const Positioned(
                left: marginX,
                top: 0,
                bottom: 0,
                child: SizedBox(
                  width: 1.5,
                  child: ColoredBox(color: AppColors.paperMargin),
                ),
              ),
              Column(children: children),
            ],
          ),
        ),
      ],
    );
  }
}

class _PageEdge extends StatelessWidget {
  const _PageEdge({
    required this.inset,
    required this.bottom,
    required this.color,
  });

  final double inset;
  final double bottom;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: inset,
      right: inset,
      bottom: bottom,
      height: 40,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: color,
          border: Border.all(color: AppColors.brandPrimarySofter),
          borderRadius: BorderRadius.vertical(bottom: AppRadius.card.topLeft),
        ),
      ),
    );
  }
}

class _FeeRow extends StatelessWidget {
  const _FeeRow({
    super.key,
    required this.student,
    required this.payment,
    required this.tilt,
    required this.justPaid,
    required this.onMarkPaid,
    required this.onRemove,
  });

  final Student student;
  final Payment? payment; // null = due
  final int tilt; // of the stamp, in degrees
  final bool justPaid;
  final VoidCallback onMarkPaid;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final paid = payment;
    final due = paid == null;
    return Container(
      constraints: const BoxConstraints(minHeight: 77),
      padding: const EdgeInsets.only(right: 14),
      decoration: const BoxDecoration(
        border: Border(
          bottom: BorderSide(color: AppColors.brandMintSoft, width: 1.5),
        ),
      ),
      child: Row(
        children: [
          const SizedBox(
            width: _RegisterPage.marginX,
            child: Center(child: _PunchedHole()),
          ),
          const SizedBox(width: 7),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    decoration: BoxDecoration(
                      color: due ? AppColors.paperHighlighter : null,
                      borderRadius: BorderRadius.circular(5),
                    ),
                    child: Text(
                      student.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.titleMedium.copyWith(
                        color: AppColors.textPrimary,
                        height: 1.15,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: Text(
                      'Tk ${withCommas(paid?.amount ?? student.fee ?? 0)}',
                      style: due
                          ? AppTextStyles.labelLarge.copyWith(
                              color: AppColors.textPrimary,
                            )
                          : AppTextStyles.bodyLarge.copyWith(
                              color: AppColors.textSecondary,
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          // The stamp comes down onto the paper.
          AnimatedSwitcher(
            duration: motionTime(context, 250),
            switchInCurve: Curves.easeOut,
            transitionBuilder: (child, animation) => FadeTransition(
              opacity: animation,
              child: ScaleTransition(
                scale: Tween(begin: 1.4, end: 1.0).animate(animation),
                child: child,
              ),
            ),
            child: due
                ? _TickCircle(onTap: onMarkPaid)
                : _PaidStamp(
                    date: dayMonth(paid.paidOn),
                    tilt: tilt,
                    fresh: justPaid,
                    onTap: onRemove,
                  ),
          ),
        ],
      ),
    );
  }
}

class _PunchedHole extends StatelessWidget {
  const _PunchedHole();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 15,
      height: 15,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        // Darker at the top, like a shadow inside the hole.
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: [0, 0.35],
          colors: [AppColors.borderSubtle, AppColors.surfaceBackground],
        ),
      ),
    );
  }
}

class _TickCircle extends StatelessWidget {
  const _TickCircle({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: _PaidStamp.width, // so the circle sits where the stamp will be
      child: Center(
        child: IconButton(
          tooltip: 'Mark paid',
          onPressed: onTap,
          style: IconButton.styleFrom(
            backgroundColor: AppColors.surfaceWhite,
            fixedSize: const Size.square(50),
            side: const BorderSide(color: AppColors.brandPrimary, width: 2.5),
          ),
          icon: const AppIcon('check', size: 24, color: AppColors.brandMint),
        ),
      ),
    );
  }
}

class _PaidStamp extends StatelessWidget {
  const _PaidStamp({
    required this.date,
    required this.tilt,
    required this.fresh,
    required this.onTap,
  });

  static const width = 92.0;

  final String date;
  final int tilt;
  final bool fresh; // just stamped: soft green inside
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: Tooltip(
        message: 'Remove payment',
        child: GestureDetector(
          onTap: onTap,
          child: Transform.rotate(
            angle: tilt * pi / 180,
            child: Container(
              constraints: const BoxConstraints(minWidth: width, minHeight: 48),
              padding: const EdgeInsets.all(2.5),
              decoration: BoxDecoration(
                color: fresh
                    ? AppColors.brandPrimarySoft
                    : AppColors.surfaceWhite,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.brandPrimary, width: 2.5),
              ),
              child: Container(
                constraints: const BoxConstraints(
                  minWidth: width - 10,
                  minHeight: 38,
                ),
                padding: const EdgeInsets.symmetric(horizontal: 6),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: AppColors.brandPrimary, width: 1.2),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'PAID',
                      style: AppTextStyles.labelLarge.copyWith(
                        color: AppColors.brandPrimary,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.5,
                        height: 1.1,
                      ),
                    ),
                    Text(
                      date,
                      style: AppTextStyles.microBold.copyWith(
                        color: AppColors.brandPrimary,
                        height: 1.1,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// The last line of the page: fees not paid yet.
class _StillToGet extends StatelessWidget {
  const _StillToGet(this.amount);

  final int amount;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 62),
      padding: const EdgeInsets.fromLTRB(54, 8, 18, 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              'Still to get',
              style: AppTextStyles.bodyLarge.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ),
          Text(
            'Tk ${withCommas(amount)}',
            style: AppTextStyles.titleMedium.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 40, 24, 24),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: AppTextStyles.bodyParagraph.copyWith(
          color: AppColors.textSecondary,
        ),
      ),
    );
  }
}
