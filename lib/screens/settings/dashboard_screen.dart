import 'dart:math' show max;

import 'package:flutter/material.dart';

import '../../app_services.dart';
import '../../services/store/app_prefs.dart' show showAmounts;
import '../../services/store/schedule_store.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_radius.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/app_widgets.dart';
import '../../widgets/page_widgets.dart';
import '../payments/payments_screen.dart' show monthFees;
import '../../widgets/amounts.dart' show withCommas;
import '../today/today_plan.dart';
import 'settings_widgets.dart' show SubPage;

// S26, opened from Profile: this month's money and a graph of every month
// since the user joined.
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key, required this.userId, this.today});

  final String userId;
  final DateTime? today; // fixed day for tests; null = the real today

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  // Made once: a new stream on every rebuild would flash the spinner.
  late var _payments = scheduleStore.payments(widget.userId);
  late var _students = scheduleStore.students(widget.userId);
  bool _revealed = false; // amount tapped to show it this time

  void _retry() => setState(() {
    _payments = scheduleStore.payments(widget.userId);
    _students = scheduleStore.students(widget.userId);
  });

  @override
  Widget build(BuildContext context) {
    final month = widget.today ?? DateTime.now();
    return SubPage(
      title: 'Dashboard',
      children: [
        const SizedBox(height: 10),
        StreamBuilder<List<Payment>>(
          stream: _payments,
          builder: (context, snapshot) {
            if (snapshot.hasError) return LoadError(onRetry: _retry);
            final payments = snapshot.data ?? const <Payment>[];
            // From the month the account was made to this one.
            final joined = authService.currentUser?.joined ?? month;
            final since =
                (month.year - joined.year) * 12 + month.month - joined.month;
            final months = [
              for (var ago = max(since, 0); ago >= 0; ago--)
                DateTime(month.year, month.month - ago),
            ];
            final totals = [for (final m in months) _total(payments, m)];
            return ValueListenableBuilder<bool>(
              valueListenable: showAmounts,
              builder: (context, alwaysShow, _) {
                final shown = alwaysShow || _revealed;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _MoneyCard(
                      month: monthTitle(month),
                      total: totals.last,
                      loading: !snapshot.hasData,
                      shown: shown,
                      // With "Show amounts" on, it always shows.
                      onToggle: alwaysShow
                          ? null
                          : () => setState(() => _revealed = !_revealed),
                    ),
                    if (snapshot.hasData) ...[
                      const SizedBox(height: 28),
                      StreamBuilder<List<Student>>(
                        stream: _students,
                        builder: (context, students) => _IncomeGraph(
                          months: months,
                          totals: totals,
                          due: _due(students.data ?? const [], payments, month),
                        ),
                      ),
                    ],
                  ],
                );
              },
            );
          },
        ),
      ],
    );
  }
}

// All fees paid for one month.
int _total(List<Payment> payments, DateTime month) => payments
    .where((p) => p.month == monthKey(month))
    .fold(0, (sum, p) => sum + p.amount);

// Fees not paid yet for one month.
int _due(List<Student> students, List<Payment> payments, DateTime month) => [
  for (final (student, payment) in monthFees(students, payments, month))
    if (payment == null) student.fee ?? 0,
].fold(0, (sum, fee) => sum + fee);

// One bar per month. This month, the last one, is dark green.
class _IncomeGraph extends StatelessWidget {
  const _IncomeGraph({
    required this.months,
    required this.totals,
    required this.due,
  });

  final List<DateTime> months;
  final List<int> totals;
  final int due; // still to come this month

  static const _tallestBar = 190.0;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 20, 14, 18),
      decoration: BoxDecoration(
        color: AppColors.surfaceWhite,
        borderRadius: AppRadius.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(6, 0, 6, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Monthly income',
                  style: AppTextStyles.titleLarge.copyWith(
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Tk, since ${monthTitle(months.first)}',
                  style: AppTextStyles.captionRegular.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          // 6 months fit; older ones are a swipe away.
          LayoutBuilder(
            builder: (context, card) => SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              reverse: true, // opens at this month
              child: ConstrainedBox(
                constraints: BoxConstraints(minWidth: card.maxWidth),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (var i = 0; i < months.length; i++)
                      SizedBox(width: card.maxWidth / 6, child: _buildBar(i)),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBar(int i) {
    final thisMonth = i == months.length - 1;
    // Full height = the best month, or this month once everyone has paid.
    // So this month's bar grows with each payment, even when it is alone.
    final most = max(totals.reduce(max), totals.last + due);
    final name = monthTitle(months[i]); // 'December 2026'
    final amount = withCommas(totals[i]);
    return Semantics(
      label: '$name, Tk $amount',
      container: true,
      excludeSemantics: true,
      child: Column(
        children: [
          // Always the same room, so a short bar looks short.
          Container(
            height: _tallestBar,
            alignment: Alignment.bottomCenter,
            child: Container(
              key: ValueKey(name),
              width: 32,
              height: most == 0 ? 0 : _tallestBar * totals[i] / most,
              decoration: BoxDecoration(
                color: thisMonth ? AppColors.brandPrimary : AppColors.brandMint,
                borderRadius: BorderRadius.vertical(
                  top: AppRadius.small.topLeft,
                ),
              ),
            ),
          ),
          const Divider(height: 2, thickness: 2, color: AppColors.borderSubtle),
          const SizedBox(height: 9),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              // 'Dec 26'
              '${name.substring(0, 3)} ${name.substring(name.length - 2)}',
              style: AppTextStyles.labelSmall.copyWith(
                color: thisMonth
                    ? AppColors.brandPrimary
                    : AppColors.textSecondary,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            // A big amount shrinks to fit instead of being cut.
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                amount,
                style: AppTextStyles.captionBold.copyWith(
                  color: thisMonth
                      ? AppColors.textPrimary
                      : AppColors.textSecondary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MoneyCard extends StatelessWidget {
  const _MoneyCard({
    required this.month,
    required this.total,
    required this.loading,
    required this.shown,
    required this.onToggle,
  });

  final String month;
  final int total;
  final bool loading;
  final bool shown;
  final VoidCallback? onToggle;

  @override
  Widget build(BuildContext context) {
    const white = AppColors.textOnPrimary;
    final note = loading
        ? 'Loading…'
        : onToggle == null
        ? '' // always shown, nothing to tap
        : 'Tap the amount or the eye to ${shown ? 'hide' : 'show'} '
              'total monthly income';
    return Container(
      // At least the design height; grows with big phone text.
      constraints: const BoxConstraints(minHeight: 160),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.brandPrimary, AppColors.brandPrimaryDeep],
        ),
        borderRadius: AppRadius.card,
      ),
      child: Stack(
        children: [
          const Positioned(
            right: 6,
            bottom: -6,
            child: Image(
              image: AssetImage('assets/images/tia_wallet.png'),
              width: 92,
              height: 103.04,
              excludeFromSemantics: true,
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  month,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.titleBase.copyWith(color: white),
                ),
                const SizedBox(height: 18),
                Padding(
                  // Room for Tia, so no text goes under her.
                  padding: const EdgeInsets.only(right: 86),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Semantics(
                        container: true,
                        button: onToggle != null,
                        label: shown
                            ? 'Tk ${withCommas(total)}'
                            : 'Amount hidden',
                        onTap: onToggle,
                        excludeSemantics: true,
                        child: GestureDetector(
                          onTap: onToggle,
                          // A big amount shrinks to fit instead of being cut.
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'Tk ',
                                  style: AppTextStyles.headingH1.copyWith(
                                    color: white,
                                  ),
                                ),
                                Text(
                                  shown ? withCommas(total) : '●●●●●●',
                                  style: shown
                                      ? AppTextStyles.headingH1.copyWith(
                                          color: white,
                                        )
                                      : AppTextStyles.codeOtp.copyWith(
                                          color: white,
                                        ),
                                ),
                                if (onToggle != null) ...[
                                  const SizedBox(width: 12),
                                  AppIcon(
                                    shown ? 'eye' : 'eye_off',
                                    size: 18,
                                    color: white,
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        note,
                        style: AppTextStyles.captionRegular.copyWith(
                          color: AppColors.brandPrimarySoft,
                        ),
                      ),
                    ],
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
