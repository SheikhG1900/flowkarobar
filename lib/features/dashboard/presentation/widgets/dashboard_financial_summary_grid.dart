import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flowpaisa/core/theme/app_colors.dart';
import 'package:flowpaisa/core/utils/amount_formatter.dart';
import 'package:flowpaisa/features/analytics/presentation/providers/analytics_provider.dart';
import 'package:flowpaisa/features/analytics/presentation/screens/analytics_screen.dart';
import 'package:flowpaisa/features/dashboard/domain/models.dart';
import 'package:flowpaisa/features/dashboard/presentation/providers/dashboard_provider.dart';
import 'package:flowpaisa/features/payables/domain/models.dart';
import 'package:flowpaisa/features/payables/presentation/providers/payables_provider.dart';
import 'package:flowpaisa/features/payables/presentation/screens/payables_list_screen.dart';
import 'package:flowpaisa/features/receivables/domain/models.dart';
import 'package:flowpaisa/features/receivables/presentation/providers/receivables_provider.dart';
import 'package:flowpaisa/features/receivables/presentation/screens/receivables_list_screen.dart';
import 'package:flowpaisa/features/transactions/domain/models.dart';
import 'package:flowpaisa/features/transactions/presentation/providers/transactions_provider.dart';
import 'package:flowpaisa/features/transactions/presentation/screens/transactions_list_screen.dart';
import 'package:flowpaisa/l10n/app_localizations.dart';
import 'package:flowpaisa/shared/providers/currency_provider.dart';
import 'package:flowpaisa/shared/widgets/rolling_amount.dart';

/// Cash flow, lending/credit, and P&L boxes used by the dashboard header
/// Financial Summary.
class DashboardFinancialSummaryGrid extends ConsumerWidget {
  final EdgeInsetsGeometry padding;

  const DashboardFinancialSummaryGrid({
    super.key,
    this.padding = const EdgeInsets.symmetric(horizontal: 16),
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currency = ref.watch(currentCurrencyProvider).value;
    if (currency == null) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final l10n = AppLocalizations.of(context)!;

    final dashboardStatsAsync = ref.watch(dashboardStatsProvider);
    final lastStats = ref.watch(lastDashboardStatsProvider);
    dashboardStatsAsync.whenData((s) {
      Future.microtask(() {
        if (context.mounted) {
          ref.read(lastDashboardStatsProvider.notifier).setLast(s);
        }
      });
    });

    // Null = all-time. Receivable/Payable/Net Credit stay current outstanding
    // balances. P&L follows the period, including all-time when cleared.
    final periodFilter = ref.watch(dashboardPeriodProvider);
    final periodIncomeExpense =
        ref.watch(dashboardPeriodIncomeExpenseProvider).value;
    double incomeFor(DashboardStats s) => periodFilter != null
        ? (periodIncomeExpense?.income ?? 0)
        : s.incomeOverall;
    double expenseFor(DashboardStats s) => periodFilter != null
        ? (periodIncomeExpense?.expense ?? 0)
        : s.expenseOverall;
    double netCashFor(DashboardStats s) => incomeFor(s) - expenseFor(s);
    Color netCashColor(double amount) =>
        amount >= 0 ? AppColors.incomeColor : AppColors.expenseColor;
    Color netCreditColor(double amount) =>
        amount >= 0 ? AppColors.receivableColor : AppColors.payableColor;
    final liveStats = dashboardStatsAsync.value ?? lastStats;
    final liveNetCashColor =
        netCashColor(liveStats == null ? 0 : netCashFor(liveStats));
    final liveNetCredit = liveStats == null
        ? 0.0
        : liveStats.receivableOverall - liveStats.payableOverall;
    final liveNetCreditColor = netCreditColor(liveNetCredit);

    final pnlAsync = ref.watch(dashboardPeriodGrossProfitProvider);
    final lastPnl = ref.watch(lastDashboardGrossProfitProvider);
    pnlAsync.whenData((p) {
      Future.microtask(() {
        if (context.mounted) {
          ref.read(lastDashboardGrossProfitProvider.notifier).setLast(p);
        }
      });
    });
    String? marginPercent(DashboardGrossProfitTotals p) {
      if (p.revenue.abs() < 0.001) return null;
      return '${((p.grossProfit / p.revenue) * 100).toStringAsFixed(1)}%';
    }

    Color pnlColor(DashboardGrossProfitTotals p) =>
        p.grossProfit >= 0 ? AppColors.incomeColor : AppColors.error;
    final livePnl = pnlAsync.value ?? lastPnl;
    final profitLabel = (livePnl?.grossProfit ?? 0) >= 0
        ? l10n.categoryGrossProfit
        : l10n.categoryGrossLoss;

    void openPnlAnalytics() {
      final range = periodFilter ?? DateRangeState.year(DateTime.now().year);
      ref.read(selectedDateRangeProvider.notifier).updateRange(range);
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const AnalyticsScreen()),
      );
    }

    Widget statsAmount({
      required String label,
      required DashboardStats? stats,
      required double Function(DashboardStats s) pick,
      required Color Function(DashboardStats s) colorOf,
      required Color placeholderColor,
      double Function(DashboardStats s)? overdueOf,
    }) {
      Widget content(DashboardStats s) => _SummaryAmountContent(
            amount: pick(s),
            currency: currency,
            isDark: isDark,
            label: label,
            overdue: overdueOf?.call(s),
            amountColor: colorOf(s),
          );
      return dashboardStatsAsync.when(
        skipLoadingOnRefresh: true,
        data: content,
        loading: () => stats != null
            ? content(stats)
            : _AmountPlaceholder(
                isDark: isDark,
                color: placeholderColor,
              ),
        error: (_, __) => _AmountPlaceholder(
          isDark: isDark,
          color: placeholderColor,
        ),
      );
    }

    Widget pnlAmount({
      required String label,
      required double Function(DashboardGrossProfitTotals p) pick,
      required Color Function(DashboardGrossProfitTotals p) colorOf,
      required Color placeholderColor,
      bool showPercent = false,
    }) {
      Widget content(DashboardGrossProfitTotals p) => _SummaryAmountContent(
            amount: pick(p),
            currency: currency,
            isDark: isDark,
            label: label,
            percent: showPercent ? marginPercent(p) : null,
            amountColor: colorOf(p),
          );
      return pnlAsync.when(
        skipLoadingOnRefresh: true,
        data: content,
        loading: () => lastPnl != null
            ? content(lastPnl)
            : _AmountPlaceholder(isDark: isDark, color: placeholderColor),
        error: (_, __) =>
            _AmountPlaceholder(isDark: isDark, color: placeholderColor),
      );
    }

    return RepaintBoundary(
      child: Padding(
        padding: padding,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _SummaryRow(
              isDark: isDark,
              title: l10n.cashFlow,
              items: [
                _SummaryItem(
                  label: l10n.income,
                  amountContent: statsAmount(
                    label: l10n.income,
                    stats: lastStats,
                    pick: incomeFor,
                    colorOf: (_) => AppColors.incomeColor,
                    placeholderColor: AppColors.incomeColor,
                  ),
                  color: AppColors.incomeColor,
                  icon: Icons.south_west,
                  onTap: () {
                    ref
                        .read(transactionsPaginatedProvider.notifier)
                        .applyFilters(
                          TransactionFilters(
                            type: 'INCOME',
                            startDate: periodFilter?.startDate,
                            endDate: periodFilter?.endDate,
                          ),
                        );
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const TransactionsListScreen(),
                      ),
                    );
                  },
                ),
                _SummaryItem(
                  label: l10n.expense,
                  amountContent: statsAmount(
                    label: l10n.expense,
                    stats: lastStats,
                    pick: expenseFor,
                    colorOf: (_) => AppColors.expenseColor,
                    placeholderColor: AppColors.expenseColor,
                  ),
                  color: AppColors.expenseColor,
                  icon: Icons.north_east,
                  onTap: () {
                    ref
                        .read(transactionsPaginatedProvider.notifier)
                        .applyFilters(
                          TransactionFilters(
                            type: 'EXPENSE',
                            startDate: periodFilter?.startDate,
                            endDate: periodFilter?.endDate,
                          ),
                        );
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const TransactionsListScreen(),
                      ),
                    );
                  },
                ),
                _SummaryItem(
                  label: l10n.netCash,
                  amountContent: statsAmount(
                    label: l10n.netCash,
                    stats: lastStats,
                    pick: netCashFor,
                    colorOf: (s) => netCashColor(netCashFor(s)),
                    placeholderColor: liveNetCashColor,
                  ),
                  color: liveNetCashColor,
                  icon: Icons.account_balance_wallet,
                  onTap: () {
                    ref
                        .read(transactionsPaginatedProvider.notifier)
                        .applyFilters(
                          TransactionFilters(
                            startDate: periodFilter?.startDate,
                            endDate: periodFilter?.endDate,
                          ),
                        );
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const TransactionsListScreen(),
                      ),
                    );
                  },
                ),
              ],
            ),
            const SizedBox(height: 8),
            _SummaryRow(
              isDark: isDark,
              title: l10n.lendingCredit,
              items: [
                _SummaryItem(
                  label: l10n.receivableTag,
                  amountContent: statsAmount(
                    label: l10n.receivableTag,
                    stats: lastStats,
                    pick: (s) => s.receivableOverall,
                    colorOf: (_) => AppColors.receivableColor,
                    placeholderColor: AppColors.receivableColor,
                    overdueOf: (s) => s.overdueReceivable,
                  ),
                  color: AppColors.receivableColor,
                  icon: Icons.call_received,
                  onTap: () {
                    ref
                        .read(receivablesPaginatedProvider('PENDING').notifier)
                        .applyFilters(ReceivableFilters());
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const ReceivablesListScreen(),
                      ),
                    );
                  },
                ),
                _SummaryItem(
                  label: l10n.payableTag,
                  amountContent: statsAmount(
                    label: l10n.payableTag,
                    stats: lastStats,
                    pick: (s) => s.payableOverall,
                    colorOf: (_) => AppColors.payableColor,
                    placeholderColor: AppColors.payableColor,
                    overdueOf: (s) => s.overduePayable,
                  ),
                  color: AppColors.payableColor,
                  icon: Icons.call_made,
                  onTap: () {
                    ref
                        .read(payablesPaginatedProvider('PENDING').notifier)
                        .applyFilters(PayableFilters());
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const PayablesListScreen(),
                      ),
                    );
                  },
                ),
                _SummaryItem(
                  label: l10n.netCredit,
                  amountContent: statsAmount(
                    label: l10n.netCredit,
                    stats: lastStats,
                    pick: (s) => s.receivableOverall - s.payableOverall,
                    colorOf: (s) => netCreditColor(
                        s.receivableOverall - s.payableOverall),
                    placeholderColor: liveNetCreditColor,
                  ),
                  color: liveNetCreditColor,
                  icon: Icons.swap_horiz,
                ),
              ],
            ),
            const SizedBox(height: 8),
            _SummaryRow(
              isDark: isDark,
              title: l10n.profitAndLoss,
              items: [
                _SummaryItem(
                  label: l10n.periodRevenue,
                  amountContent: pnlAmount(
                    label: l10n.periodRevenue,
                    pick: (p) => p.revenue,
                    colorOf: (_) => AppColors.incomeColor,
                    placeholderColor: AppColors.incomeColor,
                  ),
                  color: AppColors.incomeColor,
                  icon: Icons.south_west,
                  onTap: openPnlAnalytics,
                ),
                _SummaryItem(
                  label: l10n.periodCogs,
                  amountContent: pnlAmount(
                    label: l10n.periodCogs,
                    pick: (p) => p.cogs,
                    colorOf: (_) => AppColors.expenseColor,
                    placeholderColor: AppColors.expenseColor,
                  ),
                  color: AppColors.expenseColor,
                  icon: Icons.north_east,
                  onTap: openPnlAnalytics,
                ),
                _SummaryItem(
                  label: profitLabel,
                  amountContent: pnlAmount(
                    label: profitLabel,
                    pick: (p) => p.grossProfit,
                    colorOf: pnlColor,
                    placeholderColor: livePnl != null
                        ? pnlColor(livePnl)
                        : AppColors.incomeColor,
                    showPercent: true,
                  ),
                  color: livePnl != null
                      ? pnlColor(livePnl)
                      : AppColors.incomeColor,
                  icon: Icons.stacked_line_chart,
                  onTap: openPnlAnalytics,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

Color _summaryValueColor(Color color, bool isDark) {
  if (isDark) return color;
  return Color.lerp(color, Colors.black, 0.16) ?? color;
}

class _AmountPlaceholder extends StatelessWidget {
  final bool isDark;
  final Color? color;

  const _AmountPlaceholder({required this.isDark, this.color});

  @override
  Widget build(BuildContext context) {
    return Text(
      '—',
      style: TextStyle(
        color: color != null
            ? _summaryValueColor(color!, isDark).withValues(alpha: 0.55)
            : isDark
                ? Colors.white.withValues(alpha: 0.5)
                : AppColors.lightTextSecondary,
        fontSize: 16,
        fontWeight: FontWeight.bold,
      ),
    );
  }
}

class _SummaryAmountContent extends StatelessWidget {
  final double amount;
  final dynamic currency;
  final bool isDark;
  final double? overdue;
  final String label;
  final String? percent;
  final Color? amountColor;

  const _SummaryAmountContent({
    required this.amount,
    required this.currency,
    required this.isDark,
    this.overdue,
    required this.label,
    this.percent,
    this.amountColor,
  });

  @override
  Widget build(BuildContext context) {
    final valueColor = amountColor != null
        ? _summaryValueColor(amountColor!, isDark)
        : (isDark ? Colors.white : AppColors.lightText);
    final style = TextStyle(
      color: valueColor,
      fontSize: 16,
      fontWeight: FontWeight.bold,
    );
    return Column(
      key: ValueKey('summary-amount-col-$label'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FittedBox(
          key: ValueKey('summary-amount-fitted-$label'),
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: RollingAmount(
            key: ValueKey('summary-amount-rolling-$label'),
            amount: amount,
            currency: currency,
            style: style,
          ),
        ),
        if (percent != null) ...[
          const SizedBox(height: 2),
          Text(
            percent!,
            textDirection: TextDirection.ltr,
            style: TextStyle(
              color: valueColor,
              fontSize: 10,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
        if (overdue != null && overdue! > 0) ...[
          const SizedBox(height: 2),
          FittedBox(
            key: ValueKey('summary-overdue-fitted-$label'),
            fit: BoxFit.scaleDown,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
              decoration: BoxDecoration(
                color: AppColors.error.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.calendar_today, size: 12, color: AppColors.error),
                  const SizedBox(width: 4),
                  Text(
                    AmountFormatter.formatWithCurrency(
                        overdue!, currency.symbol, currency.decimalPlaces),
                    style: TextStyle(
                      color: isDark ? Colors.redAccent : AppColors.error,
                      fontSize: 9,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final String title;
  final List<_SummaryItem> items;
  final bool isDark;

  const _SummaryRow({
    required this.title,
    required this.items,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      key: ValueKey('summary-row-$title'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 5),
          child: Text(
            title,
            style: TextStyle(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.8)
                  : AppColors.lightTextSecondary,
              fontSize: 12,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.5,
            ),
          ),
        ),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: items.map((item) {
              final isLast = items.indexOf(item) == items.length - 1;
              return Expanded(
                child: Padding(
                  padding: EdgeInsetsDirectional.only(end: isLast ? 0 : 8),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      key: ValueKey('summary-item-${item.label}'),
                      onTap: item.onTap,
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        alignment: AlignmentDirectional.topStart,
                        padding: const EdgeInsets.symmetric(
                            vertical: 7, horizontal: 8),
                        decoration: BoxDecoration(
                          color: item.color
                              .withValues(alpha: isDark ? 0.16 : 0.10),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: item.color
                                .withValues(alpha: isDark ? 0.45 : 0.35),
                          ),
                          boxShadow: [
                            if (!isDark)
                              BoxShadow(
                                color: item.color.withValues(alpha: 0.08),
                                blurRadius: 4,
                                offset: const Offset(0, 2),
                              ),
                          ],
                        ),
                        child: Column(
                          key: ValueKey('summary-item-content-${item.label}'),
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(item.icon, color: item.color, size: 14),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: Text(
                                    item.label,
                                    style: TextStyle(
                                      color: isDark
                                          ? Colors.white70
                                          : AppColors.lightTextSecondary,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w500,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 3),
                            item.amountContent,
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }
}

class _SummaryItem {
  final String label;
  final Widget amountContent;
  final Color color;
  final IconData icon;
  final VoidCallback? onTap;

  _SummaryItem({
    required this.label,
    required this.amountContent,
    required this.color,
    required this.icon,
    this.onTap,
  });
}
