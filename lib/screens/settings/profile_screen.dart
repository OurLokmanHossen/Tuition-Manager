import 'package:flutter/material.dart';

import '../../app_services.dart';
import '../../services/auth/auth_exception.dart';
import '../../services/store/schedule_store.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_radius.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/app_widgets.dart';
import '../../widgets/page_widgets.dart';
import '../auth/auth_widgets.dart' show showMessage;
import '../pro/paywall_screen.dart';
import '../today/note_sheet.dart' show addSubject;
import '../today/today_plan.dart' show monthTitle;
import 'dashboard_screen.dart';
import 'settings_screen.dart';
import 'settings_widgets.dart';
import 'subjects_dialog.dart';

// S28: the Profile tab: the tutor's name, numbers and subjects.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, required this.userId, this.today});

  final String userId;
  final DateTime? today; // fixed day for tests; null = the real today

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  // Made once: a new stream on every rebuild would flash the numbers.
  late final _students = scheduleStore.students(widget.userId);
  late final _subjects = scheduleStore.subjects(widget.userId);
  // From last month: a class moved into this month keeps its old date.
  late final _classes = scheduleStore.classes(
    widget.userId,
    since: _lastMonth(widget.today ?? DateTime.now()),
  );

  static DateTime _lastMonth(DateTime d) => DateTime(d.year, d.month - 1);

  Future<void> _editName(String name) async {
    final newName = await askText(
      context,
      title: name.isEmpty ? 'Add your name' : 'Edit name',
      label: 'Your name',
      action: 'Save',
      emptyError: 'Enter your name.',
      maxLength: 40,
      text: name,
    );
    if (newName == null || newName == name || !mounted) return;
    try {
      await authService.updateName(newName);
      if (mounted) setState(() {}); // shows the new name
    } on AuthException catch (e) {
      if (mounted) showMessage(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = authService.currentUser;
    final joined = user?.joined;
    return ListView(
      // Room at the bottom for the tab bar.
      padding: const EdgeInsets.fromLTRB(22, 22, 22, 120),
      children: [
        TabTitle(
          'Profile',
          trailing: SquareButton(
            icon: 'settings',
            tooltip: 'Settings',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => SettingsScreen(userId: widget.userId),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        _NameHeader(name: user?.name ?? '', onEdit: _editName),
        Text(
          user?.email ?? '',
          textAlign: TextAlign.center,
          style: AppTextStyles.bodyLarge.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 20),
        StreamBuilder(
          stream: _students,
          builder: (context, snapshot) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildStats(snapshot.data),
              const SizedBox(height: 14),
              SettingsCard(
                children: [
                  Container(
                    alignment: Alignment.centerLeft,
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
                    child: Text(
                      'Your details',
                      style: AppTextStyles.titleLarge.copyWith(
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  StreamBuilder(
                    stream: _subjects,
                    builder: (context, snapshot) =>
                        _buildSubjects(snapshot.data ?? const []),
                  ),
                  if (joined != null) _DetailRow('Joined', monthTitle(joined)),
                  _DetailRow(
                    'Signed in with',
                    user?.google ?? false ? 'Google' : 'Email',
                  ),
                ],
              ),
              const SizedBox(height: 14),
              _ProRow(snapshot.data?.length ?? 0),
            ],
          ),
        ),
      ],
    );
  }

  // Students, classes taught this month, and the way to the Dashboard.
  // [students] is null until they load.
  Widget _buildStats(List<Student>? students) {
    final month = widget.today ?? DateTime.now();
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 11,
        children: [
          Expanded(child: _Stat('students', students?.length, 'Students')),
          Expanded(
            child: StreamBuilder(
              stream: _classes,
              builder: (context, snapshot) => _Stat(
                'check',
                snapshot.data
                    ?.where((c) => c.done && monthKey(c.day) == monthKey(month))
                    .length,
                'Classes in ${monthTitle(month).substring(0, 3)}',
              ),
            ),
          ),
          Expanded(child: _DashboardButton(widget.userId)),
        ],
      ),
    );
  }

  // The same list the note sheet uses, so changes show there too.
  Widget _buildSubjects(List<String> subjects) => _DetailRow(
    'Subjects',
    subjects.isEmpty ? 'Add a subject' : subjects.join(', '),
    onEdit: () => subjects.isEmpty
        ? addSubject(context, widget.userId, subjects)
        : showDialog<void>(
            context: context,
            builder: (_) =>
                SubjectsDialog(userId: widget.userId, subjects: subjects),
          ),
  );
}

// Tia in a circle with the name under it. Tap to change the name.
class _NameHeader extends StatelessWidget {
  const _NameHeader({required this.name, required this.onEdit});

  final String name;
  final ValueChanged<String> onEdit;

  @override
  Widget build(BuildContext context) {
    final hasName = name.trim().isNotEmpty;
    return Center(
      child: Tooltip(
        message: 'Edit name',
        child: InkWell(
          onTap: () => onEdit(name),
          borderRadius: AppRadius.card,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 2),
            child: Column(
              children: [
                Stack(
                  children: [
                    Container(
                      width: 124,
                      height: 124,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.brandMintSoft,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColors.surfaceWhite,
                          width: 5,
                        ),
                        boxShadow: const [
                          BoxShadow(
                            color: AppColors.shadow,
                            blurRadius: 18,
                            offset: Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Image.asset(
                        'assets/images/${hasName ? 'tia_happy' : 'tia_neutral'}.png',
                        excludeFromSemantics: true,
                      ),
                    ),
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: Container(
                        width: 40,
                        height: 40,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: AppColors.brandPrimary,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AppColors.surfaceWhite,
                            width: 3,
                          ),
                        ),
                        child: const AppIcon(
                          'edit',
                          size: 18,
                          color: AppColors.textOnPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  hasName ? name : 'Add your name',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.headingH3.copyWith(
                    color: hasName
                        ? AppColors.textPrimary
                        : AppColors.brandPrimary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// A white card with an icon, a number and its name. '–' until it loads.
class _Stat extends StatelessWidget {
  const _Stat(this.icon, this.count, this.label);

  final String icon;
  final int? count;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(4, 16, 4, 14),
      decoration: BoxDecoration(
        color: AppColors.surfaceWhite,
        borderRadius: AppRadius.card,
      ),
      child: Column(
        children: [
          CircleAvatar(
            radius: 23,
            backgroundColor: AppColors.brandPrimarySoft,
            child: AppIcon(icon, size: 23, color: AppColors.brandPrimaryDark),
          ),
          const SizedBox(height: 9),
          Text(
            '${count ?? '–'}',
            style: AppTextStyles.headingH4.copyWith(
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 1),
          Text(
            label,
            textAlign: TextAlign.center,
            style: AppTextStyles.captionRegular.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

// The card beside the numbers. Opens the Dashboard.
class _DashboardButton extends StatelessWidget {
  const _DashboardButton(this.userId);

  final String userId;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surfaceWhite,
      borderRadius: AppRadius.card,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => DashboardScreen(userId: userId),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(6, 16, 6, 14),
          child: Column(
            children: [
              const CircleAvatar(
                radius: 23,
                backgroundColor: AppColors.brandPrimarySoft,
                child: AppIcon(
                  'reports',
                  size: 23,
                  color: AppColors.brandPrimaryDark,
                ),
              ),
              const Spacer(),
              FittedBox(
                child: Text(
                  'Dashboard',
                  style: AppTextStyles.titleBase.copyWith(
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              const SizedBox(height: 1),
              Text(
                'See income',
                textAlign: TextAlign.center,
                style: AppTextStyles.captionRegular.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// A grey name and its bold value. With [onEdit] it has a pencil and can be tapped.
class _DetailRow extends StatelessWidget {
  const _DetailRow(this.label, this.value, {this.onEdit});

  final String label;
  final String value;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onEdit,
      child: Container(
        constraints: const BoxConstraints(minHeight: 51),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            // A long value goes on its own line.
            Expanded(
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                spacing: 12,
                children: [
                  Text(
                    label,
                    style: AppTextStyles.bodyLarge.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  Text(
                    value,
                    style: AppTextStyles.labelLarge.copyWith(
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
            if (onEdit != null) ...[
              const SizedBox(width: 10),
              const AppIcon('edit', size: 18, color: AppColors.brandPrimary),
            ],
          ],
        ),
      ),
    );
  }
}

class _ProRow extends StatelessWidget {
  const _ProRow(this.students);

  final int students;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.statusProGoldSoft,
      borderRadius: AppRadius.card,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(context).push(PaywallScreen.route()),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Upgrade to Pro',
                      style: AppTextStyles.titleBase.copyWith(
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$students of $freePlanStudentLimit free students used',
                      style: AppTextStyles.captionRegular.copyWith(
                        color: AppColors.statusProGoldText,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppColors.statusProGold,
                  borderRadius: AppRadius.small,
                ),
                child: Text(
                  'PRO',
                  style: AppTextStyles.captionBold.copyWith(
                    color: AppColors.textOnGold,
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
