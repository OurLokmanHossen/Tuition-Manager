import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../services/store/schedule_store.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_radius.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/app_widgets.dart';
import '../../widgets/page_widgets.dart';
import '../auth/auth_widgets.dart' show MaxWidth, showMessage;
import '../../widgets/amounts.dart' show withCommas;
import '../today/today_plan.dart';
import 'attendance_screen.dart';
import 'student_form_screen.dart';
import 'student_widgets.dart';

// S17: one student's month at a glance, fee and schedule.
class StudentDetailsScreen extends StatelessWidget {
  const StudentDetailsScreen({
    super.key,
    required this.userId,
    required this.studentId,
    this.today,
  });

  final String userId;
  final String studentId;
  final DateTime? today; // fixed day for tests; null = the real today

  @override
  Widget build(BuildContext context) {
    final now = dateOnly(today ?? DateTime.now());
    return Scaffold(
      backgroundColor: AppColors.surfaceBackground,
      body: SafeArea(
        child: MaxWidth(
          child: StudentData(
            userId: userId,
            since: DateTime(now.year, now.month - 1, 1),
            builder: (context, students, records) {
              final student = students
                  .where((s) => s.id == studentId)
                  .firstOrNull;
              // Deleted: the edit page already goes back to the list.
              if (student == null) return const SizedBox.shrink();
              final (taught, planned) = monthCount(
                student,
                now,
                students,
                records,
              );
              return ListView(
                padding: const EdgeInsets.fromLTRB(22, 20, 22, 24),
                children: [
                  _TopBar(
                    student: student,
                    onCalendar: () => _open(
                      context,
                      AttendanceScreen(
                        userId: userId,
                        studentId: studentId,
                        today: today,
                      ),
                    ),
                    onEdit: () => _open(
                      context,
                      StudentFormScreen(userId: userId, student: student),
                    ),
                  ),
                  const SizedBox(height: 18),
                  _MonthCard(taught: taught, planned: planned),
                  const SizedBox(height: 10),
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: _InfoCard(
                            label: 'MONTHLY FEE',
                            value: student.fee == null
                                ? '—'
                                : 'Tk ${withCommas(student.fee!)}',
                            note: student.phone.isEmpty
                                ? 'No phone'
                                : student.phone,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _InfoCard(
                            label: 'CLASS SCHEDULE',
                            value: student.time,
                            note: [
                              for (final d in satFirstDays)
                                if (student.days.contains(d)) d,
                            ].join(' · '),
                          ),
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

  void _open(BuildContext context, Widget page) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.student,
    required this.onCalendar,
    required this.onEdit,
  });

  final Student student;
  final VoidCallback onCalendar;
  final VoidCallback onEdit;

  void _copyPhone(BuildContext context) {
    Clipboard.setData(ClipboardData(text: student.phone));
    showMessage(context, 'Phone number copied.');
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const BackSquareButton(),
        Expanded(
          child: Column(
            children: [
              Text(
                student.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.titleLarge.copyWith(
                  color: AppColors.textPrimary,
                ),
              ),
              if (student.phone.isNotEmpty)
                Semantics(
                  container: true,
                  button: true,
                  label: 'Copy phone number ${student.phone}',
                  onTap: () => _copyPhone(context),
                  excludeSemantics: true,
                  child: InkWell(
                    onTap: () => _copyPhone(context),
                    borderRadius: BorderRadius.circular(6),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 2,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            student.phone,
                            style: AppTextStyles.captionRegular.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(width: 4),
                          const AppIcon(
                            'copy',
                            size: 13,
                            color: AppColors.borderEmphasis,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        SquareButton(
          icon: 'calendar',
          tooltip: 'Attendance',
          onPressed: onCalendar,
        ),
        const SizedBox(width: 8),
        SquareButton(icon: 'edit', tooltip: 'Edit student', onPressed: onEdit),
      ],
    );
  }
}

// The big ring: classes taught out of this month's plan, with Tia.
class _MonthCard extends StatelessWidget {
  const _MonthCard({required this.taught, required this.planned});

  final int taught;
  final int planned;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 240,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.surfaceWhite,
        borderRadius: AppRadius.card,
      ),
      child: Stack(
        children: [
          Center(
            child: Semantics(
              container: true,
              label: '$taught of $planned classes this month',
              excludeSemantics: true,
              child: ProgressRing(
                size: 180,
                stroke: 16,
                value: planned == 0 ? 0 : taught / planned,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text.rich(
                      TextSpan(
                        text: '$taught',
                        style: const TextStyle(color: AppColors.textPrimary),
                        children: [
                          TextSpan(
                            text: '/$planned',
                            style: const TextStyle(
                              color: AppColors.textTertiary,
                            ),
                          ),
                        ],
                      ),
                      style: AppTextStyles.displayNumberLarge,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Classes',
                      style: AppTextStyles.bodySmallStrong.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          // Tia peeks in at the bottom-right corner.
          Positioned(
            right: 6,
            bottom: -24,
            child: Image.asset(
              'assets/images/tia_happy.png',
              width: 76,
              height: 85.12,
              excludeFromSemantics: true,
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.label,
    required this.value,
    required this.note,
  });

  final String label;
  final String value;
  final String note;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      decoration: BoxDecoration(
        color: AppColors.surfaceWhite,
        borderRadius: AppRadius.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: AppTextStyles.overline.copyWith(color: AppColors.textBody),
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: AppTextStyles.headingH4.copyWith(
                color: AppColors.textPrimary,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            note,
            style: AppTextStyles.captionRegular.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
