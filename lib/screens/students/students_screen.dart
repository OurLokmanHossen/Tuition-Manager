import 'package:flutter/material.dart';

import '../../services/store/schedule_store.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_radius.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/app_widgets.dart';
import '../../widgets/page_widgets.dart';
import '../today/today_plan.dart';
import 'no_students_page.dart';
import 'student_details_screen.dart';
import 'student_widgets.dart';

// S16: every student with their time, class days and this month's classes.
class StudentsScreen extends StatelessWidget {
  const StudentsScreen({
    super.key,
    required this.userId,
    required this.onAddStudent,
    this.today,
  });

  final String userId;
  final VoidCallback onAddStudent;
  final DateTime? today; // fixed day for tests; null = the real today

  @override
  Widget build(BuildContext context) {
    final now = dateOnly(today ?? DateTime.now());
    return StudentData(
      userId: userId,
      // Last month too: classes moved from there into this month.
      since: DateTime(now.year, now.month - 1, 1),
      builder: (context, students, records) {
        if (students.isEmpty) {
          return NoStudentsPage.students(onAddStudent: onAddStudent);
        }
        final sorted = [...students]..sort(byAdded);
        final list = ListView(
          // Room at the bottom for the tab bar and the + above it.
          padding: const EdgeInsets.fromLTRB(22, 22, 22, 170),
          children: [
            TabTitle(
              'Students',
              trailing: Text(
                '${students.length} '
                '${students.length == 1 ? 'student' : 'students'}',
                style: AppTextStyles.bodySmallStrong.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ),
            const SizedBox(height: 12),
            for (final student in sorted) ...[
              _StudentCard(
                student: student,
                count: monthCount(student, now, students, records),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => StudentDetailsScreen(
                      userId: userId,
                      studentId: student.id,
                      today: today,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
            ],
          ],
        );
        return Stack(
          children: [
            list,
            Positioned(
              right: 16,
              bottom: 96, // just above the tab bar
              child: AddFab(onPressed: onAddStudent),
            ),
          ],
        );
      },
    );
  }
}

class _StudentCard extends StatelessWidget {
  const _StudentCard({
    required this.student,
    required this.count,
    required this.onTap,
  });

  final Student student;
  final (int, int) count; // (taught, planned) this month
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (taught, planned) = count;
    return Material(
      color: AppColors.surfaceWhite,
      borderRadius: AppRadius.card,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.card,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      student.name,
                      style: AppTextStyles.titleBase.copyWith(
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      student.time,
                      style: AppTextStyles.captionRegular.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    _DayLetters(student.days),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Semantics(
                container: true,
                label: '$taught of $planned classes this month',
                excludeSemantics: true,
                child: ProgressRing(
                  size: 56,
                  stroke: 5,
                  value: planned == 0 ? 0 : taught / planned,
                  child: Text(
                    '$taught/$planned',
                    style: AppTextStyles.labelSmall.copyWith(
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// 'Sat Sun Mon ...' with the class days in green boxes.
class _DayLetters extends StatelessWidget {
  const _DayLetters(this.days);

  final List<String> days;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label:
          'Class days: ${[for (final d in satFirstDays)
            if (days.contains(d)) d].join(', ')}',
      excludeSemantics: true,
      // Always on one line: shrinks a little on a narrow phone.
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          spacing: 2,
          children: [
            for (final day in satFirstDays)
              Container(
                constraints: const BoxConstraints(minHeight: 18),
                padding: const EdgeInsets.symmetric(horizontal: 5),
                decoration: days.contains(day)
                    ? BoxDecoration(
                        color: AppColors.brandPrimarySoft,
                        borderRadius: BorderRadius.circular(6),
                      )
                    : null,
                // widthFactor 1: as wide as the letters, not the whole row.
                child: Center(
                  widthFactor: 1,
                  heightFactor: 1,
                  child: Text(
                    day,
                    style: days.contains(day)
                        ? AppTextStyles.microBold.copyWith(
                            color: AppColors.brandPrimaryDark,
                          )
                        : AppTextStyles.microRegular.copyWith(
                            color: AppColors.textSecondary,
                          ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// List order: the student added first comes first. Students saved before
// createdAt existed go by their start day; same time goes A to Z.
int byAdded(Student a, Student b) {
  final early = DateTime(2000);
  final byTime = (a.createdAt ?? a.since ?? early).compareTo(
    b.createdAt ?? b.since ?? early,
  );
  return byTime != 0 ? byTime : a.name.compareTo(b.name);
}
