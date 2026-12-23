import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flowpaisa/core/database/database.dart';
import 'package:flowpaisa/core/theme/app_colors.dart';
import 'package:flowpaisa/core/utils/amount_formatter.dart';
import 'package:flowpaisa/core/utils/localization_helper.dart';
import 'package:flowpaisa/core/utils/toast_utils.dart';
import 'package:flowpaisa/features/categories/domain/category_catalog.dart';
import 'package:flowpaisa/features/categories/domain/category_stock_models.dart';
import 'package:flowpaisa/features/categories/presentation/providers/categories_provider.dart';
import 'package:flowpaisa/features/categories/presentation/screens/edit_category_screen.dart';
import 'package:flowpaisa/features/categories/presentation/widgets/category_budget_date_range_selector.dart';
import 'package:flowpaisa/features/dashboard/domain/dashboard_widget_models.dart';
import 'package:flowpaisa/features/dashboard/presentation/providers/dashboard_widget_provider.dart';
import 'package:flowpaisa/features/inventory/presentation/screens/product_details_screen.dart';
import 'package:flowpaisa/features/orders/presentation/widgets/order_entity_pickers.dart';
import 'package:flowpaisa/features/orders/presentation/widgets/order_widgets.dart';
import 'package:flowpaisa/features/transactions/presentation/widgets/transaction_list_item.dart';
import 'package:flowpaisa/features/whatsapp/domain/deep_link_service.dart';
import 'package:flowpaisa/l10n/app_localizations.dart';
import 'package:flowpaisa/shared/providers/currency_provider.dart';
import 'package:flowpaisa/shared/widgets/hover_border_card.dart';
import 'package:flowpaisa/shared/widgets/pending_sync_badge.dart';
import 'package:material_symbols_icons/symbols.dart';

class CategoryDetailsScreen extends ConsumerWidget {
  final String categoryUuid;

  const CategoryDetailsScreen({super.key, required this.categoryUuid});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final snapshotAsync = ref.watch(categoryDetailSnapshotProvider(categoryUuid));
    final currency = ref.watch(currentCurrencyProvider).value;
    final range = ref.watch(categoryBudgetDateRangeProvider);
    final isUncategorized = CategoryCatalog.isUncategorized(categoryUuid);

    if (currency == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return snapshotAsync.when(
      loading: () => Scaffold(
        appBar: AppBar(title: Text(l10n.categoryDetails)),
        body: const Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => Scaffold(
        appBar: AppBar(title: Text(l10n.categoryDetails)),
        body: Center(child: Text(l10n.errorOccurred(e.toString()))),
      ),
      data: (snapshot) {
        final category = snapshot.category;
        if (!isUncategorized && category == null) {
          return Scaffold(
            appBar: AppBar(title: Text(l10n.categoryDetails)),
            body: Center(child: Text(l10n.noCategoriesYet)),
          );
        }

        final color = isUncategorized
            ? theme.colorScheme.onSurfaceVariant
            : parseCategoryColor(category?.color, theme.colorScheme.primary);
        final name = isUncategorized
            ? l10n.uncategorized
            : LocalizationHelper.getLocalizedCategoryName(
                context, category!.name);
        final isSystemCash =
            CategoryCatalog.isSystemCashCategory(categoryUuid);
        final isCash = snapshot.isCashCategory;

        return Scaffold(
          appBar: AppBar(
            title: Text(l10n.categoryDetails),
            actions: [
              if (!isUncategorized) ...[
                IconButton(
                  icon: const Icon(Icons.link),
                  tooltip: l10n.copyLink,
                  onPressed: () {
                    final link = DeepLinkService().generateEntityOpenLinkHttps(
                      'category',
                      category!.uuid,
                    );
                    Clipboard.setData(ClipboardData(text: link));
                    ToastUtils.showSuccessToast(context, ref, l10n.linkCopied);
                  },
                ),
                Builder(
                  builder: (context) {
                    ref.watch(dashboardWidgetLayoutProvider);
                    final notifier =
                        ref.read(dashboardWidgetLayoutProvider.notifier);
                    final isPinned = notifier.isPinned(
                      DashboardWidgetKind.category,
                      category!.uuid,
                    );
                    return IconButton(
                      icon: Icon(
                        isPinned ? Icons.push_pin : Icons.push_pin_outlined,
                        color: isPinned
                            ? Theme.of(context).colorScheme.primary
                            : null,
                      ),
                      tooltip: isPinned
                          ? l10n.unpinFromDashboard
                          : l10n.pinToDashboard,
                      onPressed: () async {
                        if (isPinned) {
                          final layout =
                              ref.read(dashboardWidgetLayoutProvider).value ??
                                  [];
                          final idx = layout.indexWhere((c) =>
                              c.kind == DashboardWidgetKind.category &&
                              c.categoryUuid == category.uuid);
                          if (idx >= 0) {
                            await ref
                                .read(dashboardWidgetLayoutProvider.notifier)
                                .removeAt(idx);
                            if (context.mounted) {
                              ToastUtils.showSuccessToast(
                                context,
                                ref,
                                l10n.unpinnedFromDashboard,
                              );
                            }
                          }
                        } else {
                          await ref
                              .read(dashboardWidgetLayoutProvider.notifier)
                              .addWidget(DashboardWidgetConfig(
                                kind: DashboardWidgetKind.category,
                                categoryUuid: category.uuid,
                              ));
                          if (context.mounted) {
                            ToastUtils.showSuccessToast(
                              context,
                              ref,
                              l10n.pinnedToDashboard,
                            );
                          }
                        }
                      },
                    );
                  },
                ),
                if (!isSystemCash)
                  IconButton(
                    icon: const Icon(Icons.edit_outlined),
                    onPressed: () async {
                      final mapped = await ref
                          .read(categoriesRepositoryProvider)
                          .getCategoryByUuid(category!.uuid);
                      if (mapped == null || !context.mounted) return;
                      await Navigator.push<bool>(
                        context,
                        MaterialPageRoute(
                          builder: (_) => EditCategoryScreen(category: mapped),
                        ),
                      );
                    },
                  ),
              ],
            ],
          ),
          body: ListView(
            padding: EdgeInsets.fromLTRB(
              16,
              8,
              16,
              24 + MediaQuery.viewPaddingOf(context).bottom,
            ),
            children: [
              if (isCash)
                _CashCategoryHero(
                  name: name,
                  color: color,
                  icon: categoryIconData(category),
                  cash: snapshot.cashOverall,
                  currency: currency,
                  isNotSynced: category?.isNotSynced == true,
                  heroTag: 'category_icon_$categoryUuid',
                )
              else
                _CategoryHero(
                  name: name,
                  color: color,
                  icon: isUncategorized
                      ? Symbols.category
                      : categoryIconData(category),
                  stock: snapshot.stock,
                  currency: currency,
                  isNotSynced: category?.isNotSynced == true,
                  heroTag: 'category_icon_$categoryUuid',
                ),
              const SizedBox(height: 16),
              CategoryBudgetDateRangeSelector(
                selectedDateRange: range,
                onDateRangeChanged: (dateRange) {
                  ref
                      .read(categoryBudgetDateRangeProvider.notifier)
                      .updateRange(dateRange);
                },
                onNextPeriod: () {
                  ref.read(categoryBudgetDateRangeProvider.notifier).nextPeriod();
                },
                onPreviousPeriod: () {
                  ref
                      .read(categoryBudgetDateRangeProvider.notifier)
                      .previousPeriod();
                },
              ),
              const SizedBox(height: 12),
              if (isCash) ...[
                _CashPeriodCard(
                  cash: snapshot.cashPeriod,
                  currency: currency,
                ),
                const SizedBox(height: 16),
                Text(
                  l10n.transactions,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                if (snapshot.transactions.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    child: Text(
                      l10n.noTransactions,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  )
                else
                  ...snapshot.transactions.map(
                    (item) => TransactionListItem(item: item),
                  ),
              ] else ...[
                _PeriodPerformanceCard(
                  period: snapshot.period,
                  currency: currency,
                ),
                const SizedBox(height: 16),
                Text(
                  l10n.products,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                if (snapshot.products.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    child: Text(
                      l10n.noProductsYet,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  )
                else
                  ...snapshot.products.map(
                    (product) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _CategoryProductTile(
                        product: product,
                        category: category,
                        currency: currency,
                        period: snapshot.productPeriod[product.uuid] ??
                            CategoryPeriodPerformance.empty,
                      ),
                    ),
                  ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _CashCategoryHero extends StatelessWidget {
  final String name;
  final Color color;
  final IconData icon;
  final CategoryCashPeriod cash;
  final dynamic currency;
  final bool isNotSynced;
  final String heroTag;

  const _CashCategoryHero({
    required this.name,
    required this.color,
    required this.icon,
    required this.cash,
    required this.currency,
    required this.isNotSynced,
    required this.heroTag,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final net = cash.net;
    final netColor =
        net >= 0 ? AppColors.incomeColor : AppColors.expenseColor;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          colors: [
            color.withValues(alpha: isDark ? 0.28 : 0.16),
            theme.cardColor,
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        border: Border.all(color: color.withValues(alpha: 0.28)),
      ),
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
            child: Column(
              children: [
                Hero(
                  tag: heroTag,
                  child: Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: isDark ? 0.22 : 0.14),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: color.withValues(alpha: 0.35),
                        width: 1.5,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Icon(icon, color: color, size: 38),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  name,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  l10n.categoryTransactionCount(cash.transactionCount),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: _HeroStat(
                        label: l10n.income,
                        value: AmountFormatter.formatWithCurrency(
                          cash.income,
                          currency,
                        ),
                        valueColor: AppColors.incomeColor,
                      ),
                    ),
                    Container(
                      width: 1,
                      height: 52,
                      color: theme.dividerColor.withValues(alpha: 0.4),
                    ),
                    Expanded(
                      child: _HeroStat(
                        label: l10n.expense,
                        value: AmountFormatter.formatWithCurrency(
                          cash.expense,
                          currency,
                        ),
                        valueColor: AppColors.expenseColor,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  l10n.netCash,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  AmountFormatter.formatWithCurrency(net, currency),
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: netColor,
                  ),
                ),
              ],
            ),
          ),
          if (isNotSynced)
            const Positioned(
              top: 10,
              right: 10,
              child: PendingSyncDetailBadge(),
            ),
        ],
      ),
    );
  }
}

class _CategoryHero extends StatelessWidget {
  final String name;
  final Color color;
  final IconData icon;
  final CategoryStockStats stock;
  final dynamic currency;
  final bool isNotSynced;
  final String heroTag;

  const _CategoryHero({
    required this.name,
    required this.color,
    required this.icon,
    required this.stock,
    required this.currency,
    required this.isNotSynced,
    required this.heroTag,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final lowCount = stock.lowStockCount + stock.outOfStockCount;
    final lowColor = lowCount > 0 ? AppColors.warning : theme.colorScheme.onSurface;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          colors: [
            color.withValues(alpha: isDark ? 0.28 : 0.16),
            theme.cardColor,
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        border: Border.all(color: color.withValues(alpha: 0.28)),
      ),
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
            child: Column(
              children: [
                Hero(
                  tag: heroTag,
                  child: Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: isDark ? 0.22 : 0.14),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: color.withValues(alpha: 0.35),
                        width: 1.5,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Icon(icon, color: color, size: 38),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  name,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  l10n.categoryProductCount(stock.productCount),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: _HeroStat(
                        label: l10n.stockValue,
                        value: AmountFormatter.formatWithCurrency(
                          stock.stockValue,
                          currency,
                        ),
                        valueColor: AppColors.receivableColor,
                        badge: l10n.overall,
                      ),
                    ),
                    Container(
                      width: 1,
                      height: 52,
                      color: theme.dividerColor.withValues(alpha: 0.4),
                    ),
                    Expanded(
                      child: _HeroStat(
                        label: l10n.lowStock,
                        value: '$lowCount',
                        valueColor: lowColor,
                        ltrValue: true,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (isNotSynced)
            const Positioned(
              top: 10,
              right: 10,
              child: PendingSyncDetailBadge(),
            ),
        ],
      ),
    );
  }
}

class _HeroStat extends StatelessWidget {
  final String label;
  final String value;
  final Color valueColor;
  final String? badge;
  final bool ltrValue;

  const _HeroStat({
    required this.label,
    required this.value,
    required this.valueColor,
    this.badge,
    this.ltrValue = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            if (badge != null) ...[
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  badge!,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w700,
                    fontSize: 10,
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 6),
        Text(
          value,
          textAlign: TextAlign.center,
          textDirection: ltrValue ? TextDirection.ltr : null,
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w800,
            color: valueColor,
          ),
        ),
      ],
    );
  }
}

class _CashPeriodCard extends StatelessWidget {
  final CategoryCashPeriod cash;
  final dynamic currency;

  const _CashPeriodCard({
    required this.cash,
    required this.currency,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final net = cash.net;
    final netColor =
        net >= 0 ? AppColors.incomeColor : AppColors.expenseColor;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.dividerColor.withValues(alpha: 0.5)),
      ),
      child: Column(
        children: [
          _MetricRow(
            label: l10n.income,
            value: AmountFormatter.formatWithCurrency(cash.income, currency),
            valueColor: AppColors.incomeColor,
            labelColor: AppColors.incomeColor,
          ),
          _MetricRow(
            label: l10n.expense,
            value: AmountFormatter.formatWithCurrency(cash.expense, currency),
            valueColor: AppColors.expenseColor,
            labelColor: AppColors.expenseColor,
          ),
          Divider(
            height: 20,
            color: theme.dividerColor.withValues(alpha: 0.5),
          ),
          _MetricRow(
            label: l10n.netCash,
            value: AmountFormatter.formatWithCurrency(net, currency),
            valueColor: netColor,
          ),
        ],
      ),
    );
  }
}

class _PeriodPerformanceCard extends StatelessWidget {
  final CategoryPeriodPerformance period;
  final dynamic currency;

  const _PeriodPerformanceCard({
    required this.period,
    required this.currency,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final profit = period.grossProfit;
    final profitColor =
        profit >= 0 ? AppColors.incomeColor : AppColors.expenseColor;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.dividerColor.withValues(alpha: 0.5)),
      ),
      child: Column(
        children: [
          _MetricRow(
            label: l10n.categoryRevenue,
            value: AmountFormatter.formatWithCurrency(period.revenue, currency),
            valueColor: AppColors.incomeColor,
            labelColor: AppColors.incomeColor,
          ),
          _MetricRow(
            label: l10n.categoryCogs,
            value: AmountFormatter.formatWithCurrency(period.cogs, currency),
            valueColor: AppColors.expenseColor,
            labelColor: AppColors.expenseColor,
          ),
          Divider(
            height: 20,
            color: theme.dividerColor.withValues(alpha: 0.5),
          ),
          _MetricRow(
            label: profit >= 0 ? l10n.categoryGrossProfit : l10n.categoryGrossLoss,
            value: AmountFormatter.formatWithCurrency(profit.abs(), currency),
            valueColor: profitColor,
            percent: period.revenue.abs() < 0.001
                ? null
                : '${((profit / period.revenue) * 100).toStringAsFixed(1)}%',
          ),
        ],
      ),
    );
  }
}

class _MetricRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;
  final Color? labelColor;
  final bool ltrValue;
  final String? percent;

  const _MetricRow({
    required this.label,
    required this.value,
    this.valueColor,
    this.labelColor,
    this.ltrValue = false,
    this.percent,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: labelColor ?? theme.colorScheme.onSurfaceVariant,
                fontWeight: labelColor != null ? FontWeight.w600 : null,
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                value,
                textDirection: ltrValue ? TextDirection.ltr : null,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: valueColor,
                ),
              ),
              if (percent != null)
                Text(
                  percent!,
                  textDirection: TextDirection.ltr,
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: valueColor,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CategoryProductTile extends StatelessWidget {
  final Product product;
  final ProductCategory? category;
  final dynamic currency;
  final CategoryPeriodPerformance period;

  const _CategoryProductTile({
    required this.product,
    required this.category,
    required this.currency,
    required this.period,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final minAlert = product.minStockAlert;
    final isLowStock = !product.isService &&
        minAlert != null &&
        product.stockQuantity <= minAlert;
    final accent = isLowStock
        ? AppColors.warning
        : parseCategoryColor(
            category?.color,
            theme.colorScheme.primary,
          );
    final stockColor =
        isLowStock ? AppColors.warning : theme.colorScheme.onSurface;
    final unitColor = isLowStock
        ? AppColors.warning
        : theme.colorScheme.onSurfaceVariant;
    final profit = period.grossProfit;
    final profitColor =
        profit >= 0 ? AppColors.incomeColor : AppColors.expenseColor;

    return HoverBorderCard(
      accent: accent,
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ProductDetailsScreen(productUuid: product.uuid),
          ),
        );
      },
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              productLeadingAvatar(product: product, category: category),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (isLowStock) ...[
                      const SizedBox(height: 6),
                      OrderStatusChip(
                        label: l10n.lowStock,
                        color: AppColors.warning,
                        icon: Icons.warning_amber_rounded,
                      ),
                    ],
                  ],
                ),
              ),
              if (!product.isService) ...[
                const SizedBox(width: 8),
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        AmountFormatter.formatQuantity(product.stockQuantity),
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: stockColor,
                          fontWeight: FontWeight.w700,
                          height: 1,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        product.unit,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: unitColor,
                          fontWeight: FontWeight.w600,
                          height: 1,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _ProductMoney(
                  label: l10n.categoryRevenue,
                  value: AmountFormatter.formatWithCurrency(
                    period.revenue,
                    currency,
                  ),
                  color: AppColors.incomeColor,
                ),
              ),
              Container(
                width: 1,
                height: 32,
                color: theme.dividerColor.withValues(alpha: 0.45),
              ),
              Expanded(
                child: _ProductMoney(
                  label: l10n.categoryCogs,
                  value: AmountFormatter.formatWithCurrency(
                    period.cogs,
                    currency,
                  ),
                  color: AppColors.expenseColor,
                ),
              ),
              Container(
                width: 1,
                height: 32,
                color: theme.dividerColor.withValues(alpha: 0.45),
              ),
              Expanded(
                child: _ProductMoney(
                  label: profit >= 0
                      ? l10n.categoryGrossProfit
                      : l10n.categoryGrossLoss,
                  value: AmountFormatter.formatWithCurrency(
                    profit.abs(),
                    currency,
                  ),
                  color: profitColor,
                  percent: period.revenue.abs() < 0.001
                      ? null
                      : '${((profit / period.revenue) * 100).toStringAsFixed(1)}%',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ProductMoney extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final String? percent;

  const _ProductMoney({
    required this.label,
    required this.value,
    required this.color,
    this.percent,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Text(
          label,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.labelSmall?.copyWith(
            color: color,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.labelMedium?.copyWith(
            color: color,
            fontWeight: FontWeight.w700,
          ),
        ),
        if (percent != null)
          Text(
            percent!,
            textAlign: TextAlign.center,
            textDirection: TextDirection.ltr,
            style: theme.textTheme.labelSmall?.copyWith(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
      ],
    );
  }
}
