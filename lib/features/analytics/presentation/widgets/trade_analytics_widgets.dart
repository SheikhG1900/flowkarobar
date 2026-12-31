import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flowkarobar/core/database/database.dart';
import 'package:flowkarobar/core/theme/app_colors.dart';
import 'package:flowkarobar/core/utils/amount_formatter.dart';
import 'package:flowkarobar/core/utils/date_formatter.dart';
import 'package:flowkarobar/core/utils/localization_helper.dart';
import 'package:flowkarobar/features/analytics/presentation/providers/analytics_provider.dart';
import 'package:flowkarobar/features/categories/presentation/providers/categories_provider.dart';
import 'package:flowkarobar/features/categories/presentation/screens/category_details_screen.dart';
import 'package:flowkarobar/features/orders/domain/orders_list_filters.dart';
import 'package:flowkarobar/features/orders/presentation/providers/orders_list_ui_provider.dart';
import 'package:flowkarobar/features/orders/presentation/screens/orders_list_screen.dart';
import 'package:flowkarobar/l10n/app_localizations.dart';
import 'package:flowkarobar/shared/providers/currency_provider.dart';
import 'package:flowkarobar/shared/widgets/aging_breakdown_card.dart';
import 'package:material_symbols_icons/symbols.dart';

void openAnalyticsOrders(
  BuildContext context,
  WidgetRef ref, {
  required int tab,
  DateRangeState? dateRange,
  bool allTime = false,
  OrdersListAmountMode amountMode = OrdersListAmountMode.billed,
}) {
  final range = allTime
      ? null
      : (dateRange ?? ref.read(selectedDateRangeProvider));
  final notifier = ref.read(ordersListUiProvider.notifier);
  notifier.setTabIndex(tab);
  notifier.setFilters(OrdersListFilters(dateRange: range));
  notifier.setAmountMode(amountMode);
  Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => OrdersListScreen(initialTab: tab),
    ),
  );
}

void openAnalyticsCategoryDetails(
  BuildContext context,
  WidgetRef ref, {
  required String categoryUuid,
  DateRangeState? dateRange,
}) {
  final DateRangeState range =
      dateRange ?? ref.read(selectedDateRangeProvider);
  ref.read(categoryBudgetDateRangeProvider.notifier).updateRange(range);
  Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => CategoryDetailsScreen(categoryUuid: categoryUuid),
    ),
  );
}

class TradeSalesPurchasesCard extends ConsumerWidget {
  const TradeSalesPurchasesCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trendsAsync = ref.watch(payableReceivableTrendsProvider);
    final currency = ref.watch(currentCurrencyProvider).value;
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final selectedIndex = ref.watch(selectedSalesPurchasesTrendIndexProvider);
    if (currency == null) return const SizedBox.shrink();

    return trendsAsync.when(
      data: (trends) {
        if (trends.every(
            (t) => t.totalReceivable == 0 && t.totalPayable == 0)) {
          return _empty(theme, Symbols.receipt_long, l10n.noSalesOrPurchases);
        }

        double maxY = 0;
        for (final t in trends) {
          if (t.totalReceivable > maxY) maxY = t.totalReceivable;
          if (t.totalPayable > maxY) maxY = t.totalPayable;
        }
        maxY = maxY * 1.2;
        if (maxY == 0) maxY = 100;

        const barGroupWidth = 64.0;
        const chartHeight = 220.0;
        final selectedData = (selectedIndex != null &&
                selectedIndex >= 0 &&
                selectedIndex < trends.length)
            ? trends[selectedIndex]
            : null;

        final salesBilled = selectedData?.totalReceivable ??
            trends.fold<double>(0, (s, t) => s + t.totalReceivable);
        final salesCollected = selectedData?.receivedReceivable ??
            trends.fold<double>(0, (s, t) => s + t.receivedReceivable);
        final salesDue = selectedData?.pendingReceivable ??
            trends.fold<double>(0, (s, t) => s + t.pendingReceivable);
        final purchasesBilled = selectedData?.totalPayable ??
            trends.fold<double>(0, (s, t) => s + t.totalPayable);
        final purchasesPaid = selectedData?.paidPayable ??
            trends.fold<double>(0, (s, t) => s + t.paidPayable);
        final purchasesDue = selectedData?.pendingPayable ??
            trends.fold<double>(0, (s, t) => s + t.pendingPayable);

        final isDark = theme.brightness == Brightness.dark;
        final dullBlend = isDark ? Colors.black : Colors.white;
        final salesDull =
            Color.lerp(AppColors.receivableColor, dullBlend, 0.6)!;
        final purchasesDull =
            Color.lerp(AppColors.payableColor, dullBlend, 0.6)!;

        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 16, left: 8, right: 8),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest
                      .withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: theme.colorScheme.outlineVariant),
                ),
                child: Column(
                  children: [
                    if (selectedData == null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text(
                          l10n.all,
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                      )
                    else
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text(
                          AppDateFormatter.formatMonth(selectedData.month,
                              context: context),
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                      ),
                    Row(
                      children: [
                        Expanded(
                          child: _progressSummary(
                            context,
                            title: l10n.sales,
                            color: AppColors.receivableColor,
                            billed: salesBilled,
                            settled: salesCollected,
                            due: salesDue,
                            settledLabel: l10n.txRelatedCollection,
                            rateLabel: l10n.collectionRate,
                            currency: currency,
                            onTap: () => openAnalyticsOrders(
                              context,
                              ref,
                              tab: 0,
                              allTime: selectedData == null,
                              dateRange: selectedData == null
                                  ? null
                                  : DateRangeState.month(selectedData.month),
                            ),
                          ),
                        ),
                        Container(
                          width: 1,
                          height: 88,
                          color: theme.colorScheme.outlineVariant,
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: _progressSummary(
                            context,
                            title: l10n.purchases,
                            color: AppColors.payableColor,
                            billed: purchasesBilled,
                            settled: purchasesPaid,
                            due: purchasesDue,
                            settledLabel: l10n.txRelatedPayment,
                            rateLabel: l10n.paymentRate,
                            currency: currency,
                            onTap: () => openAnalyticsOrders(
                              context,
                              ref,
                              tab: 1,
                              allTime: selectedData == null,
                              dateRange: selectedData == null
                                  ? null
                                  : DateRangeState.month(selectedData.month),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            Center(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: SizedBox(
                  width: trends.length <= 6
                      ? (MediaQuery.of(context).size.width - 32)
                          .clamp(0.0, 600.0)
                      : trends.length * barGroupWidth,
                  height: chartHeight,
                  child: BarChart(
                    BarChartData(
                      alignment: BarChartAlignment.spaceAround,
                      maxY: maxY,
                      barTouchData: BarTouchData(
                        enabled: true,
                        handleBuiltInTouches: true,
                        touchCallback:
                            (FlTouchEvent event, BarTouchResponse? response) {
                          if (event is FlTapUpEvent &&
                              response?.spot != null) {
                            final index =
                                response!.spot!.touchedBarGroupIndex;
                            ref
                                .read(selectedSalesPurchasesTrendIndexProvider
                                    .notifier)
                                .setIndex(
                                    selectedIndex == index ? null : index);
                          }
                        },
                        touchTooltipData: BarTouchTooltipData(
                          getTooltipColor: (_) => Colors.transparent,
                          getTooltipItem: (_, __, ___, ____) => null,
                        ),
                      ),
                      titlesData: FlTitlesData(
                        show: true,
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 40,
                            getTitlesWidget: (value, meta) {
                              final index = value.toInt();
                              if (index < 0 || index >= trends.length) {
                                return const Text('');
                              }
                              final isSelected = selectedIndex == index;
                              return SideTitleWidget(
                                meta: meta,
                                space: 8,
                                child: GestureDetector(
                                  onTap: () {
                                    ref
                                        .read(
                                            selectedSalesPurchasesTrendIndexProvider
                                                .notifier)
                                        .setIndex(isSelected ? null : index);
                                  },
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 200),
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: isSelected
                                          ? theme.colorScheme.primaryContainer
                                          : Colors.transparent,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      AppDateFormatter.formatMonth(
                                          trends[index].month,
                                          context: context),
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: isSelected
                                            ? FontWeight.bold
                                            : FontWeight.normal,
                                        color: isSelected
                                            ? theme.colorScheme
                                                .onPrimaryContainer
                                            : theme.textTheme.bodySmall?.color,
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        leftTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false)),
                        topTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false)),
                        rightTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false)),
                      ),
                      gridData: const FlGridData(show: false),
                      borderData: FlBorderData(show: false),
                      barGroups: trends.asMap().entries.map((entry) {
                        final index = entry.key;
                        final data = entry.value;
                        final isSelected = selectedIndex == index;
                        return BarChartGroupData(
                          x: index,
                          barRods: [
                            _progressRod(
                              billed: data.totalReceivable,
                              settled: data.receivedReceivable,
                              dark: AppColors.receivableColor,
                              dull: salesDull,
                              isSelected: isSelected,
                            ),
                            _progressRod(
                              billed: data.totalPayable,
                              settled: data.paidPayable,
                              dark: AppColors.payableColor,
                              dull: purchasesDull,
                              isSelected: isSelected,
                            ),
                          ],
                        );
                      }).toList(),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            _centeredLegendWrap([
              _legendDot(AppColors.receivableColor, l10n.sales),
              _legendDot(AppColors.payableColor, l10n.purchases),
            ]),
          ],
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text(l10n.errorOccurred(e.toString()))),
    );
  }
}

BarChartRodData _progressRod({
  required double billed,
  required double settled,
  required Color dark,
  required Color dull,
  required bool isSelected,
}) {
  final filled = settled.clamp(0, billed).toDouble();
  final stack = <BarChartRodStackItem>[
    if (filled > 0) BarChartRodStackItem(0, filled, dark),
    if (billed > filled) BarChartRodStackItem(filled, billed, dull),
  ];
  if (stack.isEmpty) {
    stack.add(BarChartRodStackItem(0, billed, dull));
  }
  return BarChartRodData(
    toY: billed,
    width: 14,
    color: isSelected ? null : dark.withValues(alpha: 0.4),
    borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
    rodStackItems: stack.map((item) {
      if (!isSelected) {
        return BarChartRodStackItem(
          item.fromY,
          item.toY,
          (item.color ?? dark).withValues(alpha: 0.4),
        );
      }
      return item;
    }).toList(),
  );
}

Widget _progressSummary(
  BuildContext context, {
  required String title,
  required Color color,
  required double billed,
  required double settled,
  required double due,
  required String settledLabel,
  required String rateLabel,
  required AppCurrency currency,
  required VoidCallback onTap,
}) {
  final l10n = AppLocalizations.of(context)!;
  final theme = Theme.of(context);
  final percent = billed <= 0 ? 0.0 : (settled / billed) * 100;
  return InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 8),
            Text(title, style: theme.textTheme.labelSmall),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          AmountFormatter.formatWithCurrency(billed, currency),
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        Text(
          '$settledLabel: ${AmountFormatter.formatWithCurrency(settled, currency)}',
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        Text(
          '$rateLabel: ${percent.toStringAsFixed(0)}%',
          textDirection: TextDirection.ltr,
          style: theme.textTheme.labelSmall?.copyWith(
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        if (due > 0)
          Text(
            '${l10n.balanceDue}: ${AmountFormatter.formatWithCurrency(due, currency)}',
            style: theme.textTheme.labelSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.bold,
            ),
          ),
      ],
    ),
  );
}

Widget _legendDot(Color color, String label) {
  return Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 10,
        height: 10,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
      const SizedBox(width: 6),
      Text(label, style: const TextStyle(fontSize: 12)),
    ],
  );
}

Widget _centeredLegendWrap(List<Widget> children) {
  return SizedBox(
    width: double.infinity,
    child: Wrap(
      spacing: 16,
      runSpacing: 8,
      alignment: WrapAlignment.center,
      children: children,
    ),
  );
}

Color _grossProfitColor(double profit) =>
    profit >= 0 ? AppColors.incomeColor : AppColors.error;

String? _grossMarginPercent(double profit, double revenue) {
  if (revenue.abs() < 0.001) return null;
  return '${((profit / revenue) * 100).toStringAsFixed(1)}%';
}

Widget _profitAmountWithPercent({
  required String amount,
  required String? percent,
  required Color color,
  required TextStyle? amountStyle,
  TextAlign textAlign = TextAlign.start,
  CrossAxisAlignment crossAxisAlignment = CrossAxisAlignment.start,
}) {
  return Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: crossAxisAlignment,
    children: [
      Text(amount, textAlign: textAlign, style: amountStyle),
      if (percent != null)
        Text(
          percent,
          textAlign: textAlign,
          textDirection: TextDirection.ltr,
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w600,
            color: color,
          ),
        ),
    ],
  );
}

class GrossProfitSection extends ConsumerWidget {
  const GrossProfitSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(grossProfitSummaryProvider);
    final currency = ref.watch(currentCurrencyProvider).value;
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    if (currency == null) return const SizedBox.shrink();

    return async.when(
      data: (summary) {
        if (summary.isEmpty) {
          return _empty(theme, Symbols.trending_up, l10n.noGrossProfitPeriod);
        }
        final profit = summary.grossProfit;
        return Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: theme.cardColor,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                    color: theme.dividerColor.withValues(alpha: 0.5)),
              ),
              child: _GrossProfitMetricBars(
                revenue: summary.revenue,
                cogs: summary.cogs,
                profit: profit,
                currency: currency,
              ),
            ),
            const SizedBox(height: 12),
            ...summary.byCategory.map((row) {
              final name = row.isUncategorized
                  ? l10n.uncategorized
                  : LocalizationHelper.getLocalizedCategoryName(
                      context, row.name);
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: InkWell(
                  onTap: row.uuid.isEmpty
                      ? null
                      : () => openAnalyticsCategoryDetails(
                            context,
                            ref,
                            categoryUuid: row.uuid,
                          ),
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: theme.cardColor,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                          color: theme.dividerColor.withValues(alpha: 0.5)),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(name,
                              style: theme.textTheme.titleSmall
                                  ?.copyWith(fontWeight: FontWeight.w600)),
                        ),
                        _profitAmountWithPercent(
                          amount: AmountFormatter.formatWithCurrency(
                              row.period.grossProfit, currency),
                          percent: _grossMarginPercent(
                              row.period.grossProfit, row.period.revenue),
                          color: _grossProfitColor(row.period.grossProfit),
                          amountStyle: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: _grossProfitColor(row.period.grossProfit),
                          ),
                          textAlign: TextAlign.end,
                          crossAxisAlignment: CrossAxisAlignment.end,
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ],
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text(l10n.errorOccurred(e.toString()))),
    );
  }
}

class _GrossProfitMetricBars extends StatelessWidget {
  final double revenue;
  final double cogs;
  final double profit;
  final AppCurrency currency;

  const _GrossProfitMetricBars({
    required this.revenue,
    required this.cogs,
    required this.profit,
    required this.currency,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final maxValue = [
      revenue.abs(),
      cogs.abs(),
      profit.abs(),
    ].reduce((a, b) => a > b ? a : b);
    final profitLabel =
        profit >= 0 ? l10n.categoryGrossProfit : l10n.categoryGrossLoss;

    return Column(
      children: [
        SizedBox(
          height: 184,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: _GrossProfitBarColumn(
                  label: l10n.periodRevenue,
                  amount: revenue,
                  magnitude: revenue.abs(),
                  maxValue: maxValue,
                  color: AppColors.incomeColor,
                  currency: currency,
                ),
              ),
              Expanded(
                child: _GrossProfitBarColumn(
                  label: l10n.periodCogs,
                  amount: cogs,
                  magnitude: cogs.abs(),
                  maxValue: maxValue,
                  color: AppColors.expenseColor,
                  currency: currency,
                ),
              ),
              Expanded(
                child: _GrossProfitBarColumn(
                  label: profitLabel,
                  amount: profit,
                  magnitude: profit.abs(),
                  maxValue: maxValue,
                  color: _grossProfitColor(profit),
                  currency: currency,
                  percent: _grossMarginPercent(profit, revenue),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        _centeredLegendWrap([
          _legendDot(AppColors.incomeColor, l10n.periodRevenue),
          _legendDot(AppColors.expenseColor, l10n.periodCogs),
          _legendDot(_grossProfitColor(profit), profitLabel),
        ]),
        if (profit < 0) ...[
          const SizedBox(height: 8),
          _profitAmountWithPercent(
            amount:
                '${l10n.categoryGrossLoss}: ${AmountFormatter.formatWithCurrency(profit.abs(), currency)}',
            percent: _grossMarginPercent(profit, revenue),
            color: AppColors.error,
            amountStyle: theme.textTheme.labelSmall?.copyWith(
              color: AppColors.error,
              fontWeight: FontWeight.w600,
            ),
            textAlign: TextAlign.center,
            crossAxisAlignment: CrossAxisAlignment.center,
          ),
        ],
      ],
    );
  }
}

class _GrossProfitBarColumn extends StatelessWidget {
  final String label;
  final double amount;
  final double magnitude;
  final double maxValue;
  final Color color;
  final AppCurrency currency;
  final String? percent;

  const _GrossProfitBarColumn({
    required this.label,
    required this.amount,
    required this.magnitude,
    required this.maxValue,
    required this.color,
    required this.currency,
    this.percent,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final fraction = maxValue <= 0 ? 0.0 : (magnitude / maxValue).clamp(0.0, 1.0);
    const maxBarHeight = 96.0;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          _profitAmountWithPercent(
            amount: AmountFormatter.formatWithCurrency(amount.abs(), currency),
            percent: percent,
            color: color,
            amountStyle: theme.textTheme.labelSmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: color,
            ),
            textAlign: TextAlign.center,
            crossAxisAlignment: CrossAxisAlignment.center,
          ),
          const SizedBox(height: 6),
          AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            width: 28,
            height: (maxBarHeight * fraction).clamp(4.0, maxBarHeight),
            decoration: BoxDecoration(
              color: color,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelSmall,
          ),
        ],
      ),
    );
  }
}

class GrossProfitTrendChart extends ConsumerWidget {
  const GrossProfitTrendChart({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trendsAsync = ref.watch(grossProfitTrendsProvider);
    final currency = ref.watch(currentCurrencyProvider).value;
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final selectedIndex = ref.watch(selectedGrossProfitTrendIndexProvider);
    if (currency == null) return const SizedBox.shrink();

    return trendsAsync.when(
      data: (trends) {
        if (trends.every((t) => t.revenue == 0 && t.cogs == 0)) {
          return _empty(theme, Symbols.bar_chart, l10n.noGrossProfitPeriod);
        }

        double maxY = 0;
        for (final t in trends) {
          if (t.revenue > maxY) maxY = t.revenue;
          if (t.cogs > maxY) maxY = t.cogs;
          if (t.grossProfit.abs() > maxY) maxY = t.grossProfit.abs();
        }
        maxY = maxY * 1.2;
        if (maxY == 0) maxY = 100;

        const barGroupWidth = 72.0;
        const chartHeight = 220.0;
        final selectedData = (selectedIndex != null &&
                selectedIndex >= 0 &&
                selectedIndex < trends.length)
            ? trends[selectedIndex]
            : null;
        final headerRevenue = selectedData?.revenue ??
            trends.fold<double>(0, (s, t) => s + t.revenue);
        final headerCogs =
            selectedData?.cogs ?? trends.fold<double>(0, (s, t) => s + t.cogs);
        final headerProfit = headerRevenue - headerCogs;

        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 16, left: 8, right: 8),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest
                      .withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: theme.colorScheme.outlineVariant),
                ),
                child: Column(
                  children: [
                    Text(
                      selectedData == null
                          ? l10n.all
                          : AppDateFormatter.formatMonth(selectedData.month,
                              context: context),
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: _miniStat(
                            l10n.periodRevenue,
                            AmountFormatter.formatWithCurrency(
                                headerRevenue, currency),
                            AppColors.incomeColor,
                          ),
                        ),
                        Expanded(
                          child: _miniStat(
                            l10n.periodCogs,
                            AmountFormatter.formatWithCurrency(
                                headerCogs, currency),
                            AppColors.expenseColor,
                          ),
                        ),
                        Expanded(
                          child: _miniStat(
                            headerProfit >= 0
                                ? l10n.categoryGrossProfit
                                : l10n.categoryGrossLoss,
                            AmountFormatter.formatWithCurrency(
                                headerProfit.abs(), currency),
                            _grossProfitColor(headerProfit),
                            percent: _grossMarginPercent(
                                headerProfit, headerRevenue),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            Center(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: SizedBox(
                  width: trends.length <= 6
                      ? (MediaQuery.of(context).size.width - 32)
                          .clamp(0.0, 600.0)
                      : trends.length * barGroupWidth,
                  height: chartHeight,
                  child: BarChart(
                    BarChartData(
                      alignment: BarChartAlignment.spaceAround,
                      maxY: maxY,
                      barTouchData: BarTouchData(
                        handleBuiltInTouches: true,
                        touchCallback:
                            (FlTouchEvent event, BarTouchResponse? response) {
                          if (event is FlTapUpEvent &&
                              response?.spot != null) {
                            final index =
                                response!.spot!.touchedBarGroupIndex;
                            ref
                                .read(selectedGrossProfitTrendIndexProvider
                                    .notifier)
                                .setIndex(
                                    selectedIndex == index ? null : index);
                          }
                        },
                        touchTooltipData: BarTouchTooltipData(
                          getTooltipColor: (_) => Colors.transparent,
                          getTooltipItem: (_, __, ___, ____) => null,
                        ),
                      ),
                      titlesData: FlTitlesData(
                        show: true,
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            getTitlesWidget: (value, meta) {
                              final index = value.toInt();
                              if (index < 0 || index >= trends.length) {
                                return const Text('');
                              }
                              final isSelected = selectedIndex == index;
                              return SideTitleWidget(
                                meta: meta,
                                space: 8,
                                child: GestureDetector(
                                  onTap: () {
                                    ref
                                        .read(
                                            selectedGrossProfitTrendIndexProvider
                                                .notifier)
                                        .setIndex(
                                            isSelected ? null : index);
                                  },
                                  child: AnimatedContainer(
                                    duration:
                                        const Duration(milliseconds: 200),
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: isSelected
                                          ? theme
                                              .colorScheme.primaryContainer
                                          : Colors.transparent,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      AppDateFormatter.formatMonth(
                                          trends[index].month,
                                          context: context),
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: isSelected
                                            ? FontWeight.bold
                                            : FontWeight.normal,
                                        color: isSelected
                                            ? theme.colorScheme
                                                .onPrimaryContainer
                                            : theme
                                                .textTheme.bodySmall?.color,
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            },
                            reservedSize: 40,
                          ),
                        ),
                        leftTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false)),
                        topTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false)),
                        rightTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false)),
                      ),
                      gridData: const FlGridData(show: false),
                      borderData: FlBorderData(show: false),
                      barGroups: trends.asMap().entries.map((entry) {
                        final index = entry.key;
                        final data = entry.value;
                        final isSelected = selectedIndex == index;
                        Color barColor(Color color) => isSelected
                            ? color
                            : color.withValues(alpha: 0.4);
                        return BarChartGroupData(
                          x: index,
                          barRods: [
                            BarChartRodData(
                              toY: data.revenue,
                              color: barColor(AppColors.incomeColor),
                              width: 10,
                              borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(4)),
                            ),
                            BarChartRodData(
                              toY: data.cogs,
                              color: barColor(AppColors.expenseColor),
                              width: 10,
                              borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(4)),
                            ),
                            BarChartRodData(
                              toY: data.grossProfit.abs(),
                              color: barColor(
                                  _grossProfitColor(data.grossProfit)),
                              width: 10,
                              borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(4)),
                            ),
                          ],
                        );
                      }).toList(),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            _centeredLegendWrap([
              _legendDot(AppColors.incomeColor, l10n.periodRevenue),
              _legendDot(AppColors.expenseColor, l10n.periodCogs),
              _legendDot(AppColors.incomeColor, l10n.categoryGrossProfit),
              _legendDot(AppColors.error, l10n.categoryGrossLoss),
            ]),
          ],
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text(l10n.errorOccurred(e.toString()))),
    );
  }
}

class TradeAgingSection extends ConsumerWidget {
  const TradeAgingSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(tradeAgingSnapshotProvider);
    final currency = ref.watch(currentCurrencyProvider).value;
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    if (currency == null) return const SizedBox.shrink();

    return async.when(
      data: (snapshot) {
        if (snapshot.isEmpty) {
          return _empty(theme, Symbols.schedule, l10n.noPayableReceivableData);
        }
        return Column(
          children: [
            if (!snapshot.receivable.isEmpty)
              AgingBreakdownCard(
                title: l10n.receivableAging,
                breakdown: snapshot.receivable,
                accent: AppColors.receivableColor,
                currency: currency,
                orders: snapshot.saleOrders,
                orderType: 'SALE',
              ),
            if (!snapshot.receivable.isEmpty && !snapshot.payable.isEmpty)
              const SizedBox(height: 12),
            if (!snapshot.payable.isEmpty)
              AgingBreakdownCard(
                title: l10n.payableAging,
                breakdown: snapshot.payable,
                accent: AppColors.payableColor,
                currency: currency,
                orders: snapshot.purchaseOrders,
                orderType: 'PURCHASE',
              ),
          ],
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text(l10n.errorOccurred(e.toString()))),
    );
  }
}

Widget _empty(ThemeData theme, IconData icon, String message) {
  return Padding(
    padding: const EdgeInsets.all(32),
    child: Center(
      child: Column(
        children: [
          Icon(icon, size: 48, color: theme.disabledColor),
          const SizedBox(height: 8),
          Text(message, style: TextStyle(color: theme.disabledColor)),
        ],
      ),
    ),
  );
}

Widget _miniStat(String label, String value, Color color, {String? percent}) {
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: TextStyle(fontSize: 12, color: color)),
      const SizedBox(height: 2),
      Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
      if (percent != null)
        Text(
          percent,
          textDirection: TextDirection.ltr,
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w600,
            color: color,
          ),
        ),
    ],
  );
}
