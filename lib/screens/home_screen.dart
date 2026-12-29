import 'package:flutter/material.dart';

import '../app_services.dart';
import '../services/store/app_prefs.dart' show tapFeedback;
import '../services/store/schedule_store.dart';
import '../services/auth/app_user.dart';
import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../theme/app_text_styles.dart';
import '../widgets/app_widgets.dart';
import 'auth/auth_widgets.dart' show MaxWidth, showMessage;
import 'payments/payments_screen.dart';
import 'pro/paywall_screen.dart';
import 'settings/profile_screen.dart';
import 'students/student_form_screen.dart';
import 'students/students_screen.dart';
import 'today/today_screen.dart';

// The logged-in app: the tab bar at the bottom and one page per tab.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.user});

  final AppUser user;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const _tabs = [
    ('calendar', 'Today'),
    ('students', 'Students'),
    ('fees', 'Payments'),
    ('user', 'Profile'),
  ];

  int _tab = 0;

  // Free plan: at 3 students, show the Pro page instead of the form.
  // shortcut: no one can buy Pro yet, so everyone is free; check Pro here
  // once Google Play billing is added.
  Future<void> _addStudent() async {
    final List<Student> students;
    try {
      students = await scheduleStore.students(widget.user.id).first;
    } catch (_) {
      if (mounted) showMessage(context, 'Could not load your students.');
      return;
    }
    if (!mounted) return;
    Navigator.of(context).push(
      students.length >= freePlanStudentLimit
          ? PaywallScreen.route()
          : MaterialPageRoute<void>(
              builder: (_) => StudentFormScreen(userId: widget.user.id),
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surfaceBackground,
      body: SafeArea(
        child: MaxWidth(
          child: Stack(
            children: [
              // Keeps each page alive (and its data) while another tab shows.
              IndexedStack(
                index: _tab,
                children: [
                  TodayScreen(
                    userId: widget.user.id,
                    onAddStudent: _addStudent,
                    onShowStudents: () => setState(() => _tab = 1),
                  ),
                  StudentsScreen(
                    userId: widget.user.id,
                    onAddStudent: _addStudent,
                  ),
                  PaymentsScreen(
                    userId: widget.user.id,
                    onAddStudent: _addStudent,
                  ),
                  ProfileScreen(userId: widget.user.id),
                ],
              ),
              Positioned(
                left: 16,
                right: 16,
                bottom: 12,
                child: _TabBar(
                  tabs: _tabs,
                  selected: _tab,
                  onSelect: (i) {
                    tapFeedback();
                    setState(() => _tab = i);
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TabBar extends StatelessWidget {
  const _TabBar({
    required this.tabs,
    required this.selected,
    required this.onSelect,
  });

  final List<(String, String)> tabs;
  final int selected;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: AppColors.surfaceWhite,
        borderRadius: AppRadius.sheet,
        border: Border.all(color: AppColors.borderSubtle),
        boxShadow: const [
          BoxShadow(
            color: AppColors.shadow,
            blurRadius: 18,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          for (var i = 0; i < tabs.length; i++)
            Expanded(
              child: _Tab(
                label: tabs[i].$2,
                selected: i == selected,
                onTap: () => onSelect(i),
                icon: AppIcon(
                  tabs[i].$1,
                  size: 22,
                  color: i == selected
                      ? AppColors.brandPrimary
                      : AppColors.textSecondary,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// One tab: icon on top, name below; the chosen one sits in a soft green pill.
class _Tab extends StatelessWidget {
  const _Tab({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final Widget icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? AppColors.brandPrimarySoft : Colors.transparent,
        borderRadius: AppRadius.sheet,
        child: InkWell(
          onTap: onTap,
          borderRadius: AppRadius.sheet,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                icon,
                const SizedBox(height: 3),
                // The tabs leave no room to grow, so labels keep one size
                // with big phone text (else each shrinks differently).
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    maxLines: 1,
                    textScaler: MediaQuery.textScalerOf(
                      context,
                    ).clamp(maxScaleFactor: 1),
                    style: AppTextStyles.captionBold.copyWith(
                      color: selected
                          ? AppColors.brandPrimaryDark
                          : AppColors.textSecondary,
                    ),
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
