import 'package:flowkarobar/features/settings/presentation/providers/settings_provider.dart';
import 'package:flowkarobar/core/database/database.dart';
import 'package:flowkarobar/main.dart';
import 'dart:math';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:collection/collection.dart';
import 'package:flowkarobar/core/utils/localization_helper.dart';
import 'package:flowkarobar/core/theme/app_colors.dart';
import 'package:flowkarobar/core/utils/amount_formatter.dart';
import 'package:flowkarobar/core/utils/toast_utils.dart';
import 'package:flowkarobar/features/dashboard/domain/dashboard_widget_models.dart';
import 'package:flowkarobar/features/dashboard/domain/models.dart';
import 'package:flowkarobar/features/dashboard/presentation/providers/dashboard_provider.dart';
import 'package:flowkarobar/features/dashboard/presentation/providers/dashboard_widget_provider.dart';
import 'package:flowkarobar/features/dashboard/presentation/widgets/dashboard_pinned_items_widget.dart';
import 'package:flowkarobar/features/premium/domain/premium_provider.dart';
import 'package:flowkarobar/features/onboarding/presentation/providers/onboarding_provider.dart';
import 'package:flowkarobar/features/transactions/domain/models.dart';
import 'package:flowkarobar/features/transactions/domain/transaction_related_context.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flowkarobar/features/transactions/presentation/providers/transactions_provider.dart';
import 'package:flowkarobar/features/transactions/presentation/screens/transactions_list_screen.dart';
import 'package:flowkarobar/features/contacts/presentation/screens/contacts_list_screen.dart';
import 'package:flowkarobar/features/categories/presentation/screens/categories_list_screen.dart';
import 'package:flowkarobar/features/contacts/presentation/providers/contacts_provider.dart';
import 'package:flowkarobar/features/categories/presentation/providers/categories_provider.dart';
import 'package:flowkarobar/features/categories/domain/category_budget_models.dart';
import 'package:flowkarobar/features/accounts/domain/models/account_models.dart';
import 'package:flowkarobar/features/accounts/presentation/providers/accounts_provider.dart';
import 'package:flowkarobar/features/accounts/presentation/screens/accounts_screen.dart';
import 'package:flowkarobar/features/analytics/domain/analytics_models.dart';
import 'package:flowkarobar/features/analytics/presentation/providers/analytics_provider.dart';
import 'package:flowkarobar/features/analytics/presentation/screens/analytics_screen.dart';
import 'package:flowkarobar/features/orders/presentation/orders_navigation.dart';
import 'package:flowkarobar/features/premium/domain/premium_gate.dart';
import 'package:flowkarobar/features/voice_command/presentation/screens/voice_add_screen.dart';
import 'package:flowkarobar/features/receipt_scan/presentation/screens/scan_receipt_screen.dart';
import 'package:flowkarobar/features/transactions/presentation/screens/add_transaction_screen.dart';
import 'package:flowkarobar/features/settings/presentation/screens/user_guide_screen.dart';
import 'package:flowkarobar/features/businesses/presentation/providers/business_provider.dart';
import 'package:flowkarobar/core/utils/category_helper.dart';
import 'package:flowkarobar/features/categories/presentation/widgets/category_budget_progress_bar.dart';
import 'package:flowkarobar/core/utils/category_budget_utils.dart';
import 'package:flowkarobar/shared/widgets/dual_amount_progress_bar.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flowkarobar/features/accounts/presentation/widgets/account_slider.dart';
import 'package:flowkarobar/features/accounts/presentation/widgets/account_card_background_patterns.dart';
import 'package:flowkarobar/features/businesses/presentation/widgets/business_slider.dart';
import 'package:flowkarobar/features/orders/domain/order_aging.dart';
import 'package:flowkarobar/features/orders/domain/order_dashboard_metrics.dart';
import 'package:flowkarobar/features/orders/domain/order_refund_status.dart';
import 'package:flowkarobar/features/orders/domain/orders_list_filters.dart';
import 'package:flowkarobar/features/orders/presentation/providers/orders_list_ui_provider.dart';
import 'package:flowkarobar/features/orders/presentation/providers/orders_provider.dart';
import 'package:flowkarobar/features/orders/presentation/screens/add_order_screen.dart';
import 'package:flowkarobar/features/orders/presentation/screens/order_detail_screen.dart';
import 'package:flowkarobar/features/orders/presentation/screens/orders_list_screen.dart';
import 'package:flowkarobar/features/orders/presentation/widgets/order_widgets.dart';
import 'package:flowkarobar/features/inventory/domain/product_stock_filter.dart';
import 'package:flowkarobar/features/inventory/presentation/providers/inventory_provider.dart';
import 'package:flowkarobar/features/inventory/presentation/screens/products_list_screen.dart';
import 'package:flowkarobar/features/catalog/presentation/screens/catalogs_list_screen.dart';
import 'package:flowkarobar/features/production/presentation/screens/production_orders_list_screen.dart';
import 'package:flowkarobar/features/whatsapp/domain/deep_link_service.dart';
import 'package:flowkarobar/l10n/app_localizations.dart';
import 'package:flowkarobar/shared/providers/currency_provider.dart';
import 'package:flowkarobar/shared/models/date_range_state.dart';
import 'package:flowkarobar/shared/widgets/aging_breakdown_card.dart';
import 'package:flowkarobar/shared/widgets/date_range_selector.dart';
import 'package:flowkarobar/shared/widgets/hover_border_card.dart';
import 'package:flowkarobar/core/utils/date_formatter.dart';
import 'package:material_symbols_icons/symbols.dart' show Symbols;

/// A summary-type widget card on the dashboard (balance, cash flow, receivables, etc.).
class DashboardSummaryWidgetCard extends ConsumerWidget {
  final DashboardWidgetConfig config;
  final int layoutIndex;
  final Key? reorderKey;

  const DashboardSummaryWidgetCard({
    super.key,
    required this.config,
    required this.layoutIndex,
    this.reorderKey,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (config.kind.isEntity) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final currencyAsync = ref.watch(currentCurrencyProvider);
    final currency = currencyAsync.value;
    // Common dashboard period filter (shared with the hero button, the
    // fixed stats grid, and the opt-in Period Filter widget). Null = all
    // time.
    final periodFilter = ref.watch(dashboardPeriodProvider);
    final isPremium = PremiumGate.isPremium(ref);
    final reorderMode = ref.watch(dashboardReorderModeProvider);

    final wrapRemove = reorderMode
        ? (Widget child, VoidCallback? onRemove) =>
            _wrapCard(reorderKey: reorderKey, child: child, onRemove: onRemove)
        : (Widget child, VoidCallback? onRemove) =>
            _wrapCard(reorderKey: reorderKey, child: child);

    switch (config.kind) {
      case DashboardWidgetKind.balance:
        return wrapRemove(
          _buildFromStats(
            context,
            ref,
            theme,
            l10n,
            currency,
            periodFilter,
            title: l10n.availableCash,
            icon: Icons.account_balance_wallet_outlined,
            color: AppColors.dashboardSectionColor,
            builder: (stats) => AmountFormatter.formatWithCurrency(
                stats.totalBalance, currency!),
            onTap: () {},
            onRemove: () => _removeAt(ref, layoutIndex),
          ),
          () => _removeAt(ref, layoutIndex),
        );
      case DashboardWidgetKind.cashFlow:
        return wrapRemove(
          _buildCashFlowWidget(
            context,
            ref,
            theme,
            l10n,
            currency,
            periodFilter,
            onRemove: () => _removeAt(ref, layoutIndex),
          ),
          () => _removeAt(ref, layoutIndex),
        );
      case DashboardWidgetKind.receivablesSummary:
        // Seller POV: trade receivable (what customers owe us on open SALE
        // orders), not classic AR. Tap opens Sales filtered to unpaid/partial.
        return wrapRemove(
          _buildTradeOutstandingWidget(
            context,
            ref,
            theme,
            l10n,
            currency,
            isSale: true,
            onRemove: () => _removeAt(ref, layoutIndex),
          ),
          () => _removeAt(ref, layoutIndex),
        );
      case DashboardWidgetKind.payablesSummary:
        // Seller POV: trade payable (what we owe suppliers on open PURCHASE
        // orders), not classic AP. Tap opens Purchases filtered to unpaid/partial.
        return wrapRemove(
          _buildTradeOutstandingWidget(
            context,
            ref,
            theme,
            l10n,
            currency,
            isSale: false,
            onRemove: () => _removeAt(ref, layoutIndex),
          ),
          () => _removeAt(ref, layoutIndex),
        );
      case DashboardWidgetKind.receivableAging:
        return wrapRemove(
          _buildPortfolioAgingWidget(
            context,
            ref,
            theme,
            l10n,
            currency,
            isSale: true,
            onRemove: () => _removeAt(ref, layoutIndex),
            reorderKey: reorderKey,
          ),
          () => _removeAt(ref, layoutIndex),
        );
      case DashboardWidgetKind.payableAging:
        return wrapRemove(
          _buildPortfolioAgingWidget(
            context,
            ref,
            theme,
            l10n,
            currency,
            isSale: false,
            onRemove: () => _removeAt(ref, layoutIndex),
            reorderKey: reorderKey,
          ),
          () => _removeAt(ref, layoutIndex),
        );
      case DashboardWidgetKind.contactsSummary:
        return wrapRemove(
          _buildCountCard(
            context,
            ref,
            theme,
            l10n,
            title: l10n.contacts,
            icon: Icons.people_outline,
            color: theme.colorScheme.primary,
            onTap: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const ContactsListScreen())),
            onRemove: () => _removeAt(ref, layoutIndex),
          ),
          () => _removeAt(ref, layoutIndex),
        );
      case DashboardWidgetKind.categoriesSummary:
        return wrapRemove(
          _buildCategoriesCountCard(
            context,
            ref,
            theme,
            l10n,
            onRemove: () => _removeAt(ref, layoutIndex),
          ),
          () => _removeAt(ref, layoutIndex),
        );
      case DashboardWidgetKind.netWorth:
        return wrapRemove(
          _buildNetWorthWidget(
            context,
            ref,
            theme,
            l10n,
            currency,
            onRemove: () => _removeAt(ref, layoutIndex),
          ),
          () => _removeAt(ref, layoutIndex),
        );
      case DashboardWidgetKind.netWorthOverview:
        return wrapRemove(
          _buildNetWorthOverviewWidget(
            context,
            ref,
            theme,
            l10n,
            currency,
            onRemove: () => _removeAt(ref, layoutIndex),
          ),
          () => _removeAt(ref, layoutIndex),
        );
      case DashboardWidgetKind.quickActions:
        return wrapRemove(
          _buildQuickActions(
              context, ref, l10n, isPremium, reorderMode, config, layoutIndex),
          () => _removeAt(ref, layoutIndex),
        );
      case DashboardWidgetKind.netCredit:
        return wrapRemove(
          _buildNetCreditWidget(
            context,
            ref,
            theme,
            l10n,
            currency,
            onRemove: () => _removeAt(ref, layoutIndex),
          ),
          () => _removeAt(ref, layoutIndex),
        );
      case DashboardWidgetKind.incomeSummary:
        return wrapRemove(
          _buildIncomeExpenseSummary(
            context,
            ref,
            theme,
            l10n,
            currency,
            isIncome: true,
            onRemove: () => _removeAt(ref, layoutIndex),
          ),
          () => _removeAt(ref, layoutIndex),
        );
      case DashboardWidgetKind.expenseSummary:
        return wrapRemove(
          _buildIncomeExpenseSummary(
            context,
            ref,
            theme,
            l10n,
            currency,
            isIncome: false,
            onRemove: () => _removeAt(ref, layoutIndex),
          ),
          () => _removeAt(ref, layoutIndex),
        );
      case DashboardWidgetKind.financialSummary:
        return wrapRemove(
          _buildFinancialSummaryWidget(
            context,
            ref,
            theme,
            l10n,
            currency,
            periodFilter,
            onRemove: () => _removeAt(ref, layoutIndex),
          ),
          () => _removeAt(ref, layoutIndex),
        );
      case DashboardWidgetKind.recentTransactions:
        return wrapRemove(
          _buildRecentTransactions(
            context,
            ref,
            theme,
            l10n,
            currency,
            onRemove: () => _removeAt(ref, layoutIndex),
          ),
          () => _removeAt(ref, layoutIndex),
        );
      case DashboardWidgetKind.accountsSlider:
        return wrapRemove(
          _buildAccountsSlider(
            context,
            ref,
            theme,
            l10n,
            onRemove: () => _removeAt(ref, layoutIndex),
          ),
          () => _removeAt(ref, layoutIndex),
        );
      case DashboardWidgetKind.cashbooksSlider:
        return wrapRemove(
          _buildCashbooksSlider(
            context,
            ref,
            theme,
            l10n,
            onRemove: () => _removeAt(ref, layoutIndex),
          ),
          () => _removeAt(ref, layoutIndex),
        );
      case DashboardWidgetKind.todaySales:
        return wrapRemove(
          _buildTodaySalesWidget(
            context,
            ref,
            theme,
            l10n,
            currency,
            onRemove: () => _removeAt(ref, layoutIndex),
          ),
          () => _removeAt(ref, layoutIndex),
        );
      case DashboardWidgetKind.lowStockAlert:
        return wrapRemove(
          _buildLowStockAlertWidget(
            context,
            ref,
            theme,
            l10n,
            onRemove: () => _removeAt(ref, layoutIndex),
          ),
          () => _removeAt(ref, layoutIndex),
        );
      case DashboardWidgetKind.todayPurchases:
        return wrapRemove(
          _buildTodayPurchasesWidget(
            context,
            ref,
            theme,
            l10n,
            currency,
            onRemove: () => _removeAt(ref, layoutIndex),
          ),
          () => _removeAt(ref, layoutIndex),
        );
      case DashboardWidgetKind.refundDue:
        return wrapRemove(
          _buildRefundDueWidget(
            context,
            ref,
            theme,
            l10n,
            currency,
            onRemove: () => _removeAt(ref, layoutIndex),
          ),
          () => _removeAt(ref, layoutIndex),
        );
      case DashboardWidgetKind.fulfillmentSales:
        return wrapRemove(
          _buildFulfillmentWidget(
            context,
            ref,
            theme,
            l10n,
            isSale: true,
            onRemove: () => _removeAt(ref, layoutIndex),
          ),
          () => _removeAt(ref, layoutIndex),
        );
      case DashboardWidgetKind.fulfillmentPurchases:
        return wrapRemove(
          _buildFulfillmentWidget(
            context,
            ref,
            theme,
            l10n,
            isSale: false,
            onRemove: () => _removeAt(ref, layoutIndex),
          ),
          () => _removeAt(ref, layoutIndex),
        );
      case DashboardWidgetKind.expiringLots:
        return wrapRemove(
          _buildExpiringLotsWidget(
            context,
            ref,
            theme,
            l10n,
            onRemove: () => _removeAt(ref, layoutIndex),
          ),
          () => _removeAt(ref, layoutIndex),
        );
      case DashboardWidgetKind.stockValue:
        return wrapRemove(
          _buildStockValueWidget(
            context,
            ref,
            theme,
            l10n,
            currency,
            onRemove: () => _removeAt(ref, layoutIndex),
          ),
          () => _removeAt(ref, layoutIndex),
        );
      case DashboardWidgetKind.recentOrders:
        return wrapRemove(
          _buildRecentOrdersWidget(
            context,
            ref,
            theme,
            l10n,
            currency,
            onRemove: () => _removeAt(ref, layoutIndex),
          ),
          () => _removeAt(ref, layoutIndex),
        );
      case DashboardWidgetKind.salesSummary:
        return wrapRemove(
          _buildTradeSummaryWidget(
            context,
            ref,
            theme,
            l10n,
            currency,
            isSale: true,
            onRemove: () => _removeAt(ref, layoutIndex),
          ),
          () => _removeAt(ref, layoutIndex),
        );
      case DashboardWidgetKind.purchasesSummary:
        return wrapRemove(
          _buildTradeSummaryWidget(
            context,
            ref,
            theme,
            l10n,
            currency,
            isSale: false,
            onRemove: () => _removeAt(ref, layoutIndex),
          ),
          () => _removeAt(ref, layoutIndex),
        );
      case DashboardWidgetKind.salesTrend:
        return wrapRemove(
          _buildOrderTrendSummary(
            context,
            ref,
            theme,
            l10n,
            currency,
            isSale: true,
            onRemove: () => _removeAt(ref, layoutIndex),
          ),
          () => _removeAt(ref, layoutIndex),
        );
      case DashboardWidgetKind.purchasesTrend:
        return wrapRemove(
          _buildOrderTrendSummary(
            context,
            ref,
            theme,
            l10n,
            currency,
            isSale: false,
            onRemove: () => _removeAt(ref, layoutIndex),
          ),
          () => _removeAt(ref, layoutIndex),
        );
      case DashboardWidgetKind.stockSummary:
        return wrapRemove(
          _buildStockSummaryWidget(
            context,
            ref,
            theme,
            l10n,
            currency,
            onRemove: () => _removeAt(ref, layoutIndex),
          ),
          () => _removeAt(ref, layoutIndex),
        );
      case DashboardWidgetKind.pnlSummary:
        return wrapRemove(
          _buildPnlSummaryWidget(
            context,
            ref,
            theme,
            l10n,
            currency,
            periodFilter,
            onRemove: () => _removeAt(ref, layoutIndex),
          ),
          () => _removeAt(ref, layoutIndex),
        );
      case DashboardWidgetKind.pnlCollections:
        return wrapRemove(
          _buildPnlCollectionsWidget(
            context,
            ref,
            theme,
            l10n,
            currency,
            periodFilter,
            onRemove: () => _removeAt(ref, layoutIndex),
          ),
          () => _removeAt(ref, layoutIndex),
        );
      case DashboardWidgetKind.profitTrend:
        return wrapRemove(
          _buildProfitTrendWidget(
            context,
            ref,
            theme,
            l10n,
            currency,
            periodFilter,
            onRemove: () => _removeAt(ref, layoutIndex),
          ),
          () => _removeAt(ref, layoutIndex),
        );
      case DashboardWidgetKind.periodFilter:
        return wrapRemove(
          _buildPeriodFilterWidget(
            context,
            ref,
            theme,
            l10n,
            onRemove: () => _removeAt(ref, layoutIndex),
          ),
          () => _removeAt(ref, layoutIndex),
        );
      case DashboardWidgetKind.pinnedItems:
        return wrapRemove(
          const DashboardPinnedItemsWidget(),
          () => _removeAt(ref, layoutIndex),
        );
      case DashboardWidgetKind.presets:
        return const SizedBox.shrink();
      default:
        return const SizedBox.shrink();
    }
  }

  Widget _buildAccountsSlider(
    BuildContext context,
    WidgetRef ref,
    ThemeData theme,
    AppLocalizations l10n, {
    required VoidCallback onRemove,
  }) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AccountSlider(showHeader: true),
        SizedBox(height: 12),
      ],
    );
  }

  Widget _buildCashbooksSlider(
    BuildContext context,
    WidgetRef ref,
    ThemeData theme,
    AppLocalizations l10n, {
    required VoidCallback onRemove,
  }) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BusinessSlider(),
        SizedBox(height: 12),
      ],
    );
  }

  Widget _buildTodaySalesWidget(
    BuildContext context,
    WidgetRef ref,
    ThemeData theme,
    AppLocalizations l10n,
    dynamic currency, {
    required VoidCallback onRemove,
  }) {
    final todayOrdersAsync = ref.watch(todayOrdersStreamProvider);
    return todayOrdersAsync.when(
      data: (orders) {
        final sales = orders.where((o) => o.orderType == 'SALE').toList();
        final totalAmount =
            sales.fold<double>(0.0, (sum, o) => sum + o.totalAmount);
        final count = sales.length;
        final amountStr = currency != null
            ? AmountFormatter.formatWithCurrency(totalAmount, currency)
            : totalAmount.toStringAsFixed(2);
        return _buildSummaryCard(
          context,
          ref,
          theme,
          l10n,
          title: l10n.todaySales,
          subtitle: l10n.ordersCountLabel(count),
          amountLabel: amountStr,
          icon: Icons.point_of_sale_rounded,
          color: AppColors.incomeColor,
          onTap: () => _openOrdersList(
            ref,
            context,
            tab: 0,
            filters: OrdersListFilters(dateRange: _todayOrdersRange()),
          ),
          onRemove: onRemove,
          key: const ValueKey('summary-card-today-sales'),
        );
      },
      loading: () => _buildCardPlaceholder(theme),
      error: (_, __) => const SizedBox.shrink(),
    );
  }

  Widget _buildLowStockAlertWidget(
    BuildContext context,
    WidgetRef ref,
    ThemeData theme,
    AppLocalizations l10n, {
    required VoidCallback onRemove,
  }) {
    final lowStockAsync = ref.watch(lowStockProductsStreamProvider);
    return lowStockAsync.when(
      data: (products) {
        final count = products.length;
        return _buildSummaryCard(
          context,
          ref,
          theme,
          l10n,
          title: l10n.lowStockAlert,
          subtitle:
              count == 0 ? 'All stocks healthy' : '$count items below minimum',
          amountLabel: '$count',
          icon: Icons.warning_amber_rounded,
          color: count > 0 ? AppColors.expenseColor : AppColors.incomeColor,
          onTap: () => _openProductsList(
            context,
            filter: ProductStockAlertFilter.lowStock,
          ),
          onRemove: onRemove,
          key: const ValueKey('summary-card-low-stock-alert'),
        );
      },
      loading: () => _buildCardPlaceholder(theme),
      error: (_, __) => const SizedBox.shrink(),
    );
  }

  Widget _buildTodayPurchasesWidget(
    BuildContext context,
    WidgetRef ref,
    ThemeData theme,
    AppLocalizations l10n,
    dynamic currency, {
    required VoidCallback onRemove,
  }) {
    final todayOrdersAsync = ref.watch(todayOrdersStreamProvider);
    return todayOrdersAsync.when(
      data: (orders) {
        final purchases =
            orders.where((o) => o.orderType == 'PURCHASE').toList();
        final totalAmount =
            purchases.fold<double>(0.0, (sum, o) => sum + o.totalAmount);
        final count = purchases.length;
        final amountStr = currency != null
            ? AmountFormatter.formatWithCurrency(totalAmount, currency)
            : totalAmount.toStringAsFixed(2);
        return _buildSummaryCard(
          context,
          ref,
          theme,
          l10n,
          title: l10n.todayPurchases,
          subtitle: l10n.ordersCountLabel(count),
          amountLabel: amountStr,
          icon: Icons.shopping_cart_outlined,
          color: orderTypeColor('PURCHASE'),
          onTap: () => _openOrdersList(
            ref,
            context,
            tab: 1,
            filters: OrdersListFilters(dateRange: _todayOrdersRange()),
          ),
          onRemove: onRemove,
          key: const ValueKey('summary-card-today-purchases'),
        );
      },
      loading: () => _buildCardPlaceholder(theme),
      error: (_, __) => const SizedBox.shrink(),
    );
  }

  /// Seller POV trade outstanding: what customers owe us (SALE) or what we owe
  /// suppliers (PURCHASE), from open order balances (not classic AR/AP).
  Widget _buildTradeOutstandingWidget(
    BuildContext context,
    WidgetRef ref,
    ThemeData theme,
    AppLocalizations l10n,
    dynamic currency, {
    required bool isSale,
    required VoidCallback onRemove,
  }) {
    final metricsAsync = ref.watch(orderDashboardMetricsProvider);
    return metricsAsync.when(
      data: (metrics) {
        final amount = isSale
            ? metrics.receivableFromCustomers
            : metrics.payableToSuppliers;
        final amountStr = currency != null
            ? AmountFormatter.formatWithCurrency(amount, currency)
            : amount.toStringAsFixed(2);
        return _buildSummaryCard(
          context,
          ref,
          theme,
          l10n,
          title: isSale ? l10n.toCollect : l10n.toPay,
          amountLabel: amountStr,
          icon: isSale ? Icons.call_received : Icons.call_made,
          color: isSale ? AppColors.receivableColor : AppColors.payableColor,
          onTap: () => _openOrdersList(
            ref,
            context,
            tab: isSale ? 0 : 1,
            amountMode: OrdersListAmountMode.outstanding,
          ),
          onRemove: onRemove,
          key: ValueKey(
              'summary-card-trade-${isSale ? "receivable" : "payable"}'),
        );
      },
      loading: () => _buildCardPlaceholder(theme),
      error: (_, __) => const SizedBox.shrink(),
    );
  }

  /// Orders with `refundStatus == DUE`: reverse-cash credit still owed back
  /// after a claimed return / overpayment (separate from invoice collection).
  Widget _buildRefundDueWidget(
    BuildContext context,
    WidgetRef ref,
    ThemeData theme,
    AppLocalizations l10n,
    dynamic currency, {
    required VoidCallback onRemove,
  }) {
    final metricsAsync = ref.watch(orderDashboardMetricsProvider);
    return metricsAsync.when(
      data: (metrics) {
        final amountStr = currency != null
            ? AmountFormatter.formatWithCurrency(
                metrics.refundDueAmount, currency)
            : metrics.refundDueAmount.toStringAsFixed(2);
        return _buildSummaryCard(
          context,
          ref,
          theme,
          l10n,
          title: l10n.refundDue,
          subtitle: l10n.ordersCountLabel(metrics.refundDueCount),
          amountLabel: amountStr,
          icon: Icons.currency_exchange_outlined,
          color: refundStatusColor(OrderRefundStatus.due),
          onTap: () => _openOrdersList(
            ref,
            context,
            tab: 0,
            filters: const OrdersListFilters(
              refundStatuses: {OrderRefundStatus.due},
            ),
            amountMode: OrdersListAmountMode.refundDue,
          ),
          onRemove: onRemove,
          key: const ValueKey('summary-card-refund-due'),
        );
      },
      loading: () => _buildCardPlaceholder(theme),
      error: (_, __) => const SizedBox.shrink(),
    );
  }

  /// Open-to-deliver (SALE) / open-to-receive (PURCHASE) order counts.
  Widget _buildFulfillmentWidget(
    BuildContext context,
    WidgetRef ref,
    ThemeData theme,
    AppLocalizations l10n, {
    required bool isSale,
    required VoidCallback onRemove,
  }) {
    final metricsAsync = ref.watch(orderDashboardMetricsProvider);
    return metricsAsync.when(
      data: (metrics) {
        final count =
            isSale ? metrics.openToDeliverCount : metrics.openToReceiveCount;
        return _buildSummaryCard(
          context,
          ref,
          theme,
          l10n,
          title: isSale ? l10n.openToDeliver : l10n.openToReceive,
          subtitle: l10n.orders,
          amountLabel: '$count',
          icon: isSale
              ? Icons.local_shipping_outlined
              : Icons.move_to_inbox_outlined,
          color: count > 0 ? AppColors.info : AppColors.incomeColor,
          onTap: () => _openOrdersList(
            ref,
            context,
            tab: isSale ? 0 : 1,
            filters: const OrdersListFilters(
              deliveryStatuses: {'PENDING', 'PARTIALLY_DELIVERED'},
            ),
            amountMode: OrdersListAmountMode.billed,
          ),
          onRemove: onRemove,
          key: ValueKey(
              'summary-card-fulfillment-${isSale ? "sales" : "purchases"}'),
        );
      },
      loading: () => _buildCardPlaceholder(theme),
      error: (_, __) => const SizedBox.shrink(),
    );
  }

  Widget _buildExpiringLotsWidget(
    BuildContext context,
    WidgetRef ref,
    ThemeData theme,
    AppLocalizations l10n, {
    required VoidCallback onRemove,
  }) {
    final batchesAsync = ref.watch(
        expiringBatchesStreamProvider(dashboardExpiringLotsDaysThreshold));
    return batchesAsync.when(
      data: (batches) {
        final count = batches.length;
        return _buildSummaryCard(
          context,
          ref,
          theme,
          l10n,
          title: l10n.expiringLots,
          subtitle: l10n.itemsCountLabel(count),
          amountLabel: '$count',
          icon: Icons.hourglass_bottom_rounded,
          color: count > 0 ? AppColors.warning : AppColors.incomeColor,
          onTap: () => _openProductsList(
            context,
            filter: ProductStockAlertFilter.expiring,
          ),
          onRemove: onRemove,
          key: const ValueKey('summary-card-expiring-lots'),
        );
      },
      loading: () => _buildCardPlaceholder(theme),
      error: (_, __) => const SizedBox.shrink(),
    );
  }

  /// Stock value at cost: Σ stockQuantity × purchasePrice.
  Widget _buildStockValueWidget(
    BuildContext context,
    WidgetRef ref,
    ThemeData theme,
    AppLocalizations l10n,
    dynamic currency, {
    required VoidCallback onRemove,
  }) {
    final valueAsync = ref.watch(dashboardStockValueProvider);
    return valueAsync.when(
      data: (value) {
        final amountStr = currency != null
            ? AmountFormatter.formatWithCurrency(value, currency)
            : value.toStringAsFixed(2);
        return _buildSummaryCard(
          context,
          ref,
          theme,
          l10n,
          title: l10n.stockValue,
          amountLabel: amountStr,
          icon: Icons.inventory_2_outlined,
          color: AppColors.dashboardSectionColor,
          onTap: () => _openProductsList(context),
          onRemove: onRemove,
          key: const ValueKey('summary-card-stock-value'),
        );
      },
      loading: () => _buildCardPlaceholder(theme),
      error: (_, __) => const SizedBox.shrink(),
    );
  }

  /// Last few SO/PO (any type), newest first.
  Widget _buildRecentOrdersWidget(
    BuildContext context,
    WidgetRef ref,
    ThemeData theme,
    AppLocalizations l10n,
    dynamic currency, {
    required VoidCallback onRemove,
  }) {
    final ordersAsync = ref.watch(allOrdersStreamProvider);
    return ordersAsync.when(
      skipLoadingOnRefresh: true,
      data: (orders) {
        if (orders.isEmpty) return const SizedBox.shrink();
        final recent = orders.take(5).toList();
        return RepaintBoundary(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: HoverBorderCard(
              key: const ValueKey('recent-orders-list'),
              accent: theme.colorScheme.primary,
              borderRadius: 16,
              padding: const EdgeInsets.all(16),
              onTap: () => _openOrdersList(
                ref,
                context,
                tab: 0,
              ),
              onLongPress: () => _showSummaryActionsSheet(
                context,
                ref,
                onRemove,
                l10n,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Icon(Icons.receipt_long_outlined,
                          color: theme.colorScheme.primary, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        l10n.recentOrders,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const Spacer(),
                      Icon(Icons.arrow_forward_ios,
                          size: 12, color: theme.hintColor),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ...recent.map((order) {
                    final isSale = order.orderType == 'SALE';
                    final color = orderTypeColor(order.orderType);
                    final amountStr = currency != null
                        ? AmountFormatter.formatWithCurrency(
                            order.totalAmount, currency)
                        : order.totalAmount.toStringAsFixed(2);
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: HoverBorderCard(
                        key: ValueKey('recent-order-row-${order.uuid}'),
                        accent: color,
                        borderRadius: 12,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 8),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                OrderDetailScreen(orderUuid: order.uuid),
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              isSale
                                  ? Icons.sell_outlined
                                  : Icons.shopping_cart_outlined,
                              size: 14,
                              color: color,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                order.orderNumber,
                                style: theme.textTheme.bodySmall,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            Text(
                              amountStr,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: color,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),
        );
      },
      loading: () => _buildCardPlaceholder(theme,
          key: const ValueKey('recent-orders-loading')),
      error: (_, __) => const SizedBox.shrink(),
    );
  }

  /// Comprehensive Sales / Purchases Summary: week headline + 2×2 stat grid
  /// (today / avg order / orders this week / open to deliver-receive) + a
  /// 7-day mini bar chart — same multi-field richness as Financial Summary /
  /// Net Worth, but seller-side.
  Widget _buildTradeSummaryWidget(
    BuildContext context,
    WidgetRef ref,
    ThemeData theme,
    AppLocalizations l10n,
    dynamic currency, {
    required bool isSale,
    required VoidCallback onRemove,
  }) {
    final orderType = isSale ? 'SALE' : 'PURCHASE';
    final color = orderTypeColor(orderType);
    final dailyAsync = ref
        .watch(isSale ? dailySalesTotalsProvider : dailyPurchaseTotalsProvider);
    final periodRange = ref.watch(dashboardPeriodProvider);
    final periodTotals =
        ref.watch(dashboardPeriodOrderTotalsProvider(orderType)).value;
    final periodDaily =
        ref.watch(dashboardPeriodDailyOrderTotalsProvider(orderType)).value;

    return dailyAsync.when(
      skipLoadingOnRefresh: true,
      data: (daily) {
        // "Today" and "open to deliver/receive" are always live/current —
        // filtering a backlog or a day-pulse by a past period doesn't make
        // sense, so those two stay unaffected by `dashboardPeriodProvider`.
        final todayOrders = ref.watch(todayOrdersStreamProvider).value ?? [];
        final todayAmount = todayOrders
            .where((o) => o.orderType == orderType)
            .fold<double>(0, (sum, o) => sum + o.totalAmount);
        final metrics = ref.watch(orderDashboardMetricsProvider).value ??
            const OrderDashboardMetrics();
        final openCount =
            isSale ? metrics.openToDeliverCount : metrics.openToReceiveCount;

        final weekTotal = daily.fold<double>(0, (sum, d) => sum + d.total);
        final weekCount = daily.fold<int>(0, (sum, d) => sum + d.count);

        // Headline total / order count / average order value respect the
        // shared period filter (Period Filter widget) when it's active;
        // otherwise they fall back to the default "last 7 days" window.
        final hasPeriod = periodRange != null && periodTotals != null;
        final effectiveTotal = hasPeriod ? periodTotals.total : weekTotal;
        final effectiveCount = hasPeriod ? periodTotals.count : weekCount;
        final avgOrder =
            effectiveCount > 0 ? effectiveTotal / effectiveCount : 0.0;
        final periodLabel = hasPeriod
            ? DateRangeSelector.displayLabel(periodRange, context, l10n)
            : l10n.last7DaysTrend;
        // Trend chart: per-day bars for the selected period (split into one
        // mini chart per calendar month when the range spans more than
        // one), falling back to the trailing-7-days chart when no period
        // is selected.
        final chartData =
            (hasPeriod && periodDaily != null) ? periodDaily : daily;

        final tab = isSale ? 0 : 1;
        final periodFilters = OrdersListFilters(
          dateRange: _tradeSummaryOrdersRange(ref),
        );
        void openPeriodOrders() => _openOrdersList(
              ref,
              context,
              tab: tab,
              filters: periodFilters,
            );

        return _wrapCard(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: HoverBorderCard(
              key: ValueKey(
                  'trade-summary-material-${isSale ? "sale" : "purchase"}'),
              accent: color,
              borderRadius: 16,
              padding: const EdgeInsets.all(12),
              onLongPress: () =>
                  _showSummaryActionsSheet(context, ref, onRemove, l10n),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _wrapTradeSummaryBox(
                    key: ValueKey(
                        'trade-summary-headline-${isSale ? "sale" : "purchase"}'),
                    color: color,
                    borderRadius: 12,
                    onTap: openPeriodOrders,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 10),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                isSale
                                    ? Icons.sell_outlined
                                    : Icons.shopping_cart_outlined,
                                color: color,
                                size: 14,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                isSale
                                    ? l10n.salesSummary
                                    : l10n.purchasesSummary,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 10,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            currency != null
                                ? AmountFormatter.formatWithCurrency(
                                    effectiveTotal, currency)
                                : effectiveTotal.toStringAsFixed(2),
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: color,
                              fontWeight: FontWeight.bold,
                              fontSize: 18,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          Text(
                            periodLabel,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                              fontSize: 9,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: _buildSmallStatItem(
                          key: ValueKey(
                              'trade-summary-today-${isSale ? "sale" : "purchase"}'),
                          theme: theme,
                          color: color,
                          icon: Icons.today_outlined,
                          label: isSale ? l10n.todaySales : l10n.todayPurchases,
                          amount: todayAmount,
                          currency: currency!,
                          onTap: () => _openOrdersList(
                            ref,
                            context,
                            tab: tab,
                            filters: OrdersListFilters(
                              dateRange: _todayOrdersRange(),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _buildSmallStatItem(
                          key: ValueKey(
                              'trade-summary-avg-${isSale ? "sale" : "purchase"}'),
                          theme: theme,
                          color: AppColors.info,
                          icon: Icons.calculate_outlined,
                          label: l10n.avgOrderValue,
                          amount: avgOrder,
                          currency: currency,
                          onTap: openPeriodOrders,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: _buildSmallCountStatItem(
                          key: ValueKey(
                              'trade-summary-orders-${isSale ? "sale" : "purchase"}'),
                          theme: theme,
                          color: theme.colorScheme.primary,
                          icon: Icons.receipt_long_outlined,
                          label: l10n.orders,
                          value: '$effectiveCount',
                          onTap: openPeriodOrders,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _buildSmallCountStatItem(
                          key: ValueKey(
                              'trade-summary-open-${isSale ? "sale" : "purchase"}'),
                          theme: theme,
                          color: openCount > 0
                              ? AppColors.warning
                              : theme.colorScheme.onSurfaceVariant,
                          icon: isSale
                              ? Icons.local_shipping_outlined
                              : Icons.move_to_inbox_outlined,
                          label:
                              isSale ? l10n.openToDeliver : l10n.openToReceive,
                          value: '$openCount',
                          onTap: () => _openOrdersList(
                            ref,
                            context,
                            tab: tab,
                            filters: const OrdersListFilters(
                              deliveryStatuses: {
                                'PENDING',
                                'PARTIALLY_DELIVERED',
                              },
                            ),
                            amountMode: OrdersListAmountMode.billed,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  _PeriodBarChart(
                    key: ValueKey(
                      'trade-summary-chart-${isSale ? "sale" : "purchase"}-${periodRange?.startDate}-${chartData.length}',
                    ),
                    data: chartData,
                    color: color,
                    l10n: l10n,
                    currency: currency,
                    dateFormat: ref.watch(userProfileProvider).dateFormat,
                    detailsIcon: isSale
                        ? Icons.point_of_sale_rounded
                        : Icons.shopping_cart_outlined,
                    onShowDayDetails: (day) => _openOrdersList(
                      ref,
                      context,
                      tab: tab,
                      filters: OrdersListFilters(
                        dateRange: DateRangeState.custom(day, day),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
      loading: () => _buildCardPlaceholder(theme),
      error: (_, __) => const SizedBox.shrink(),
    );
  }

  /// Comprehensive Stock Summary: stock value headline + 2×2 count grid
  /// Attention metrics: low / out-of-stock **products** + damaged **stock**
  /// qty, plus a donut of product stock health.
  Widget _buildStockSummaryWidget(
    BuildContext context,
    WidgetRef ref,
    ThemeData theme,
    AppLocalizations l10n,
    dynamic currency, {
    required VoidCallback onRemove,
  }) {
    final valueAsync = ref.watch(dashboardStockValueProvider);
    final breakdownAsync = ref.watch(dashboardStockBreakdownProvider);
    final damagedAsync = ref.watch(damagedStockSummaryProvider);

    return valueAsync.when(
      skipLoadingOnRefresh: true,
      data: (value) {
        final breakdown =
            breakdownAsync.value ?? const DashboardStockBreakdown();
        final damaged = damagedAsync.value;
        final damagedQty = damaged?.quantity ?? 0;
        final color = AppColors.dashboardSectionColor;

        void openProducts({
          ProductStockAlertFilter filter = ProductStockAlertFilter.all,
        }) =>
            _openProductsList(context, filter: filter);

        return _wrapCard(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: HoverBorderCard(
              key: const ValueKey('stock-summary-material'),
              accent: color,
              borderRadius: 16,
              padding: const EdgeInsets.all(12),
              onLongPress: () =>
                  _showSummaryActionsSheet(context, ref, onRemove, l10n),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _wrapTradeSummaryBox(
                    key: const ValueKey('stock-summary-headline'),
                    color: color,
                    borderRadius: 12,
                    onTap: openProducts,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 10),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.inventory_2_outlined,
                                  color: color, size: 14),
                              const SizedBox(width: 6),
                              Text(
                                l10n.stockSummary,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 10,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            currency != null
                                ? AmountFormatter.formatWithCurrency(
                                    value, currency)
                                : value.toStringAsFixed(2),
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: color,
                              fontWeight: FontWeight.bold,
                              fontSize: 18,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: _buildSmallCountStatItem(
                          key: const ValueKey('stock-summary-low'),
                          theme: theme,
                          color: AppColors.warning,
                          icon: Icons.warning_amber_rounded,
                          label: l10n.lowStockProducts,
                          value: '${breakdown.low}',
                          onTap: () => openProducts(
                            filter: ProductStockAlertFilter.lowStock,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _buildSmallCountStatItem(
                          key: const ValueKey('stock-summary-out'),
                          theme: theme,
                          color: AppColors.expenseColor,
                          icon: Icons.remove_shopping_cart_outlined,
                          label: l10n.outOfStockProducts,
                          value: '${breakdown.outOfStock}',
                          onTap: () => openProducts(
                            filter: ProductStockAlertFilter.outOfStock,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  _buildSmallCountStatItem(
                    key: const ValueKey('stock-summary-damaged'),
                    theme: theme,
                    color: AppColors.warning,
                    icon: Icons.broken_image_outlined,
                    label: l10n.damagedStock,
                    value: AmountFormatter.formatQuantity(damagedQty),
                    onTap: () => openProducts(
                      filter: ProductStockAlertFilter.damaged,
                    ),
                  ),
                  const SizedBox(height: 10),
                  GestureDetector(
                    key: const ValueKey('stock-summary-health'),
                    onTap: openProducts,
                    child: _StockHealthDonut(
                        breakdown: breakdown, l10n: l10n, theme: theme),
                  ),
                ],
              ),
            ),
          ),
        );
      },
      loading: () => _buildCardPlaceholder(theme),
      error: (_, __) => const SizedBox.shrink(),
    );
  }

  /// Shared period filter (month/quarter/year/custom, same model as the
  /// Orders screen). Drives [dashboardPeriodProvider], which the Sales /
  /// Purchases Summary widgets read for their headline total, order count
  /// and average order value.
  Widget _buildPeriodFilterWidget(
    BuildContext context,
    WidgetRef ref,
    ThemeData theme,
    AppLocalizations l10n, {
    required VoidCallback onRemove,
  }) {
    final range = ref.watch(dashboardPeriodProvider);
    final color = AppColors.dashboardSectionColor;

    return _wrapCard(
      child: Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: HoverBorderCard(
          key: const ValueKey('period-filter-material'),
          accent: color,
          borderRadius: 16,
          padding: const EdgeInsets.symmetric(vertical: 4),
          onLongPress: () =>
              _showSummaryActionsSheet(context, ref, onRemove, l10n),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  children: [
                    Icon(Icons.filter_alt_outlined, color: color, size: 16),
                    const SizedBox(width: 6),
                    Text(
                      l10n.periodFilter,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              DateRangeSelector(
                selectedDateRange: range,
                onDateRangeChanged: (next) =>
                    ref.read(dashboardPeriodProvider.notifier).setRange(next),
                onNextPeriod: () =>
                    ref.read(dashboardPeriodProvider.notifier).nextPeriod(),
                onPreviousPeriod: () =>
                    ref.read(dashboardPeriodProvider.notifier).previousPeriod(),
                accentColor: color,
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openPnlAnalytics(WidgetRef ref, BuildContext context) {
    final period = ref.read(dashboardPeriodProvider);
    final range = period ?? DateRangeState.year(DateTime.now().year);
    ref.read(selectedDateRangeProvider.notifier).updateRange(range);
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AnalyticsScreen()),
    );
  }

  String? _pnlMarginPercent(double profit, double revenue) {
    if (revenue.abs() < 0.001) return null;
    return '${((profit / revenue) * 100).toStringAsFixed(1)}%';
  }

  /// Delivery-based P&L: revenue, cost of goods, and gross profit for the
  /// shared dashboard period. Does not mix cash Income / Expense.
  Widget _buildPnlSummaryWidget(
    BuildContext context,
    WidgetRef ref,
    ThemeData theme,
    AppLocalizations l10n,
    dynamic currency,
    DateRangeState? periodFilter, {
    required VoidCallback onRemove,
  }) {
    final pnlAsync = ref.watch(dashboardPeriodGrossProfitProvider);
    final lastPnl = ref.watch(lastDashboardGrossProfitProvider);
    final keySuffix = periodFilter?.type.name ?? 'all';
    final color = AppColors.analyticsSectionColor;

    pnlAsync.whenData((p) {
      Future.microtask(() {
        if (context.mounted) {
          ref.read(lastDashboardGrossProfitProvider.notifier).setLast(p);
        }
      });
    });

    final pnl = pnlAsync.value ?? lastPnl;
    if (pnl == null && pnlAsync.isLoading) {
      return _buildCardPlaceholder(theme);
    }
    final totals = pnl ?? DashboardGrossProfitTotals.empty;
    if (currency == null) return _buildCardPlaceholder(theme);

    final revenue = totals.revenue;
    final cogs = totals.cogs;
    final profit = totals.grossProfit;
    final profitPercent = _pnlMarginPercent(profit, revenue);
    final periodLabel =
        DateRangeSelector.displayLabel(periodFilter, context, l10n);

    return _wrapCard(
      child: Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: HoverBorderCard(
          key: ValueKey('pnl-summary-material-$keySuffix'),
          accent: color,
          borderRadius: 16,
          padding: const EdgeInsets.all(12),
          onTap: () => _openPnlAnalytics(ref, context),
          onLongPress: () =>
              _showSummaryActionsSheet(context, ref, onRemove, l10n),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(Icons.stacked_line_chart, color: color, size: 16),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      l10n.profitAndLoss,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Text(
                    periodLabel,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                l10n.pnlDeliveryHint,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontSize: 10,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _buildSmallStatItem(
                      key: ValueKey('pnl-summary-revenue-$keySuffix'),
                      theme: theme,
                      color: AppColors.incomeColor,
                      icon: Symbols.trending_up,
                      label: l10n.periodRevenue,
                      amount: revenue,
                      currency: currency,
                      onTap: () => _openPnlAnalytics(ref, context),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _buildSmallStatItem(
                      key: ValueKey('pnl-summary-cogs-$keySuffix'),
                      theme: theme,
                      color: AppColors.expenseColor,
                      icon: Symbols.trending_down,
                      label: l10n.periodCogs,
                      amount: cogs,
                      currency: currency,
                      onTap: () => _openPnlAnalytics(ref, context),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              _buildBalanceRow(
                key: ValueKey('pnl-summary-profit-$keySuffix'),
                theme: theme,
                currency: currency,
                isReceivableHigher: profit >= 0,
                amount: profit.abs(),
                percent: profitPercent,
                labelWhenHigher: l10n.categoryGrossProfit,
                labelWhenLower: l10n.categoryGrossLoss,
                gradientWhenHigher: AppColors.incomeGradient,
                gradientWhenLower: AppColors.errorGradient,
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Period sales collected vs still due. Cash and credit, kept separate from
  /// delivery gross profit so unpaid deliveries do not look "matured".
  Widget _buildPnlCollectionsWidget(
    BuildContext context,
    WidgetRef ref,
    ThemeData theme,
    AppLocalizations l10n,
    dynamic currency,
    DateRangeState? periodFilter, {
    required VoidCallback onRemove,
  }) {
    final collectionsAsync = ref.watch(dashboardPeriodSalesCollectionsProvider);
    final last = ref.watch(lastDashboardSalesCollectionsProvider);
    final stats = ref.watch(dashboardStatsProvider).value ??
        ref.watch(lastDashboardStatsProvider);
    final keySuffix = periodFilter?.type.name ?? 'all';
    final color = AppColors.receivableColor;

    collectionsAsync.whenData((value) {
      Future.microtask(() {
        if (context.mounted) {
          ref
              .read(lastDashboardSalesCollectionsProvider.notifier)
              .setLast(value);
        }
      });
    });

    final summary = collectionsAsync.value ?? last;
    if (summary == null && collectionsAsync.isLoading) {
      return _buildCardPlaceholder(theme);
    }
    final trade = summary ?? TradePeriodSummary.empty;
    if (currency == null) return _buildCardPlaceholder(theme);

    final collected = trade.salesCollected;
    final stillDue = trade.salesDue;
    final billed = trade.salesBilled;
    final rate = billed.abs() < 0.001
        ? null
        : '${((collected / billed) * 100).clamp(0, 999).toStringAsFixed(0)}%';
    final outstanding = stats?.receivableOverall ?? 0;
    final periodFilters = periodFilter == null
        ? const OrdersListFilters()
        : OrdersListFilters(dateRange: periodFilter);

    return _wrapCard(
      child: Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: HoverBorderCard(
          key: ValueKey('pnl-collections-material-$keySuffix'),
          accent: color,
          borderRadius: 16,
          padding: const EdgeInsets.all(12),
          onLongPress: () =>
              _showSummaryActionsSheet(context, ref, onRemove, l10n),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(Icons.payments_outlined, color: color, size: 18),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      l10n.pnlCollections,
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: theme.colorScheme.onSurface,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (rate != null)
                    Text(
                      rate,
                      textDirection: TextDirection.ltr,
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: color,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _buildSmallStatItem(
                      key: ValueKey('pnl-collections-collected-$keySuffix'),
                      theme: theme,
                      color: AppColors.incomeColor,
                      icon: Icons.call_received,
                      label: l10n.periodCollected,
                      amount: collected,
                      currency: currency,
                      onTap: () => _openOrdersList(
                        ref,
                        context,
                        tab: 0,
                        filters: periodFilters,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _buildSmallStatItem(
                      key: ValueKey('pnl-collections-due-$keySuffix'),
                      theme: theme,
                      color: AppColors.receivableColor,
                      icon: Icons.schedule_outlined,
                      label: l10n.periodStillDue,
                      amount: stillDue,
                      currency: currency,
                      onTap: () => _openOrdersList(
                        ref,
                        context,
                        tab: 0,
                        filters: periodFilters,
                        amountMode: OrdersListAmountMode.outstanding,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              _buildSmallStatItem(
                key: ValueKey('pnl-collections-outstanding-$keySuffix'),
                theme: theme,
                color: AppColors.receivableColor,
                icon: Icons.call_received,
                label: l10n.outstanding,
                amount: outstanding,
                currency: currency,
                onTap: () => openOutstandingSalesOrders(context),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Monthly revenue vs COGS bars, with period gross profit as the headline.
  Widget _buildProfitTrendWidget(
    BuildContext context,
    WidgetRef ref,
    ThemeData theme,
    AppLocalizations l10n,
    dynamic currency,
    DateRangeState? periodFilter, {
    required VoidCallback onRemove,
  }) {
    final pnlAsync = ref.watch(dashboardPeriodGrossProfitProvider);
    final lastPnl = ref.watch(lastDashboardGrossProfitProvider);
    final trendAsync = ref.watch(dashboardPeriodGrossProfitTrendsProvider);
    final lastTrends = ref.watch(lastDashboardGrossProfitTrendsProvider);
    // Income green keeps white headline text readable even when the user has
    // customized the analytics accent to a light color.
    final color = AppColors.incomeColor;

    pnlAsync.whenData((p) {
      Future.microtask(() {
        if (context.mounted) {
          ref.read(lastDashboardGrossProfitProvider.notifier).setLast(p);
        }
      });
    });
    trendAsync.whenData((t) {
      Future.microtask(() {
        if (context.mounted) {
          ref.read(lastDashboardGrossProfitTrendsProvider.notifier).setLast(t);
        }
      });
    });

    final pnl = pnlAsync.value ?? lastPnl;
    final trends = trendAsync.value ?? lastTrends ?? const <GrossProfitTrend>[];
    if (pnl == null && pnlAsync.isLoading && trends.isEmpty) {
      return _buildCardPlaceholder(theme);
    }
    if (currency == null) return _buildCardPlaceholder(theme);

    final totals = pnl ?? DashboardGrossProfitTotals.empty;
    final profit = totals.grossProfit;
    final profitPercent = _pnlMarginPercent(profit, totals.revenue);
    final periodLabel = periodFilter != null
        ? DateRangeSelector.displayLabel(periodFilter, context, l10n)
        : l10n.last12MonthsTrend;
    final hasData = trends.any(
      (t) => t.revenue.abs() > 0.001 || t.cogs.abs() > 0.001,
    );
    var maxY = 0.0;
    for (final t in trends) {
      if (t.revenue > maxY) maxY = t.revenue;
      if (t.cogs > maxY) maxY = t.cogs;
    }
    if (maxY <= 0) maxY = 1;

    final gradientCardDecoration = BoxDecoration(
      gradient: LinearGradient(
        colors: [color, color.withValues(alpha: 0.82)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      borderRadius: BorderRadius.circular(12),
      boxShadow: [
        BoxShadow(
          color: color.withValues(alpha: 0.28),
          blurRadius: 8,
          offset: const Offset(0, 3),
        ),
      ],
    );

    return _wrapCard(
      child: Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Container(
          clipBehavior: Clip.antiAlias,
          decoration: gradientCardDecoration,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              accountCardDecorativeBackgroundIcon(
                Icons.stacked_line_chart,
                offset: -4,
                size: 220,
                opacity: 0.14,
                mirrorInRtl: false,
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () => _openPnlAnalytics(ref, context),
                      onLongPress: () => _showSummaryActionsSheet(
                          context, ref, onRemove, l10n),
                      hoverColor: Colors.transparent,
                      highlightColor: Colors.transparent,
                      splashColor: Colors.white.withValues(alpha: 0.06),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.stacked_line_chart,
                                  color: Colors.white.withValues(alpha: 0.88),
                                  size: 14,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  profit >= 0
                                      ? l10n.categoryGrossProfit
                                      : l10n.categoryGrossLoss,
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    color: Colors.white.withValues(alpha: 0.88),
                                    fontWeight: FontWeight.w500,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 1),
                            Text(
                              periodLabel,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: Colors.white.withValues(alpha: 0.65),
                                fontWeight: FontWeight.w400,
                                fontSize: 9,
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Directionality(
                              textDirection: TextDirection.ltr,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    AmountFormatter.formatWithCurrency(
                                        profit.abs(), currency),
                                    style: theme.textTheme.titleLarge?.copyWith(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 20,
                                      color: Colors.white,
                                    ),
                                  ),
                                  if (profitPercent != null) ...[
                                    const SizedBox(width: 6),
                                    Text(
                                      profitPercent,
                                      textDirection: TextDirection.ltr,
                                      style:
                                          theme.textTheme.labelSmall?.copyWith(
                                        color: Colors.white
                                            .withValues(alpha: 0.85),
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              l10n.pnlDeliveryHint,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: Colors.white.withValues(alpha: 0.7),
                                fontSize: 9,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  if (!hasData)
                    SizedBox(
                      height: 120,
                      child: Center(
                        child: Text(
                          l10n.noGrossProfitPeriod,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.7),
                          ),
                        ),
                      ),
                    )
                  else
                    _ProfitTrendChart(
                      key: ValueKey(
                        'profit-trend-${periodFilter?.type.name ?? 'all'}-${periodFilter?.startDate}',
                      ),
                      trends: trends,
                      theme: theme,
                      l10n: l10n,
                      currency: currency,
                      maxY: maxY,
                    ),
                  const SizedBox(height: 6),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _wrapTradeSummaryBox({
    required Color color,
    required Widget child,
    required VoidCallback onTap,
    double borderRadius = 10,
    Key? key,
  }) {
    final radius = BorderRadius.circular(borderRadius);
    return Material(
      key: key,
      color: color.withValues(alpha: 0.08),
      borderRadius: radius,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        hoverColor: Colors.transparent,
        highlightColor: Colors.transparent,
        splashColor: color.withValues(alpha: 0.08),
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: radius,
            border: Border.all(color: color.withValues(alpha: 0.2)),
          ),
          child: child,
        ),
      ),
    );
  }

  Widget _buildSmallCountStatItem({
    required ThemeData theme,
    required Color color,
    required IconData icon,
    required String label,
    required String value,
    Key? key,
    VoidCallback? onTap,
  }) {
    final content = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 14),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  label,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                    fontSize: 9,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: theme.textTheme.labelMedium?.copyWith(
              color: color,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
    if (onTap != null) {
      return _wrapTradeSummaryBox(
        key: key,
        color: color,
        onTap: onTap,
        child: content,
      );
    }
    return Container(
      key: key,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: content,
    );
  }

  Widget _buildFinancialSummaryWidget(
    BuildContext context,
    WidgetRef ref,
    ThemeData theme,
    AppLocalizations l10n,
    dynamic currency,
    DateRangeState? periodFilter, {
    required VoidCallback onRemove,
    Key? reorderKey,
  }) {
    final async = ref.watch(dashboardStatsProvider);
    final periodTotals = ref.watch(dashboardPeriodIncomeExpenseProvider).value;
    final pnlAsync = ref.watch(dashboardPeriodGrossProfitProvider);
    final lastPnl = ref.watch(lastDashboardGrossProfitProvider);
    final keySuffix = periodFilter?.type.name ?? 'all';

    // Cache stats for loading state
    async.whenData((s) {
      Future.microtask(() {
        if (context.mounted) {
          ref.read(lastDashboardStatsProvider.notifier).setLast(s);
        }
      });
    });
    pnlAsync.whenData((p) {
      Future.microtask(() {
        if (context.mounted) {
          ref.read(lastDashboardGrossProfitProvider.notifier).setLast(p);
        }
      });
    });

    return async.when(
      skipLoadingOnRefresh: true,
      data: (s) {
        // Income/expense follow the common period filter; receivable/payable
        // stay as current outstanding balances (not period-scoped).
        final income = periodFilter != null
            ? (periodTotals?.income ?? 0)
            : s.incomeOverall;
        final expense = periodFilter != null
            ? (periodTotals?.expense ?? 0)
            : s.expenseOverall;
        final receivable = s.receivableOverall;
        final payable = s.payableOverall;
        final pnl =
            pnlAsync.value ?? lastPnl ?? DashboardGrossProfitTotals.empty;
        final revenue = pnl.revenue;
        final cogs = pnl.cogs;
        final profit = pnl.grossProfit;
        final profitPercent = revenue.abs() < 0.001
            ? null
            : '${((profit / revenue) * 100).toStringAsFixed(1)}%';

        return _wrapCard(
          reorderKey: reorderKey,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: HoverBorderCard(
              key: ValueKey('fin-summary-material-$keySuffix'),
              accent: AppColors.dashboardSectionColor,
              borderRadius: 16,
              padding: const EdgeInsets.all(12),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => const TransactionsListScreen()),
                );
              },
              onLongPress: () => _showSummaryActionsSheet(
                context,
                ref,
                onRemove,
                l10n,
              ),
              child: Column(
                key: ValueKey('fin-summary-column-$keySuffix'),
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    key: ValueKey('fin-summary-row1-$keySuffix'),
                    children: [
                      Expanded(
                        child: _buildSmallStatItem(
                          key: ValueKey('fin-summary-payable-$keySuffix'),
                          theme: theme,
                          color: AppColors.payableColor,
                          icon: Symbols.trending_down,
                          label: l10n.payableTag,
                          amount: payable,
                          currency: currency!,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _buildSmallStatItem(
                          key: ValueKey('fin-summary-receivable-$keySuffix'),
                          theme: theme,
                          color: AppColors.receivableColor,
                          icon: Symbols.trending_up,
                          label: l10n.receivableTag,
                          amount: receivable,
                          currency: currency,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  _buildBalanceRow(
                    key: ValueKey('fin-summary-bal1-$keySuffix'),
                    theme: theme,
                    currency: currency!,
                    isReceivableHigher: receivable >= payable,
                    amount: (receivable - payable).abs(),
                    labelWhenHigher: l10n.netReceivable,
                    labelWhenLower: l10n.netPayable,
                    gradientWhenHigher: AppColors.receivableGradient,
                    gradientWhenLower: AppColors.payableGradient,
                  ),
                  const SizedBox(height: 16),
                  Row(
                    key: ValueKey('fin-summary-row2-$keySuffix'),
                    children: [
                      Expanded(
                        child: _buildSmallStatItem(
                          key: ValueKey('fin-summary-expense-$keySuffix'),
                          theme: theme,
                          color: AppColors.expenseColor,
                          icon: Symbols.trending_down,
                          label: l10n.expenses,
                          amount: expense,
                          currency: currency,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _buildSmallStatItem(
                          key: ValueKey('fin-summary-income-$keySuffix'),
                          theme: theme,
                          color: AppColors.incomeColor,
                          icon: Symbols.trending_up,
                          label: l10n.income,
                          amount: income,
                          currency: currency,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  _buildBalanceRow(
                    key: ValueKey('fin-summary-bal2-$keySuffix'),
                    theme: theme,
                    currency: currency,
                    isReceivableHigher: income >= expense,
                    amount: (income - expense).abs(),
                    labelWhenHigher: l10n.netIncome,
                    labelWhenLower: l10n.netExpenses,
                    gradientWhenHigher: AppColors.incomeGradient,
                    gradientWhenLower: AppColors.expenseGradient,
                  ),
                  const SizedBox(height: 16),
                  Row(
                    key: ValueKey('fin-summary-row3-$keySuffix'),
                    children: [
                      Expanded(
                        child: _buildSmallStatItem(
                          key: ValueKey('fin-summary-revenue-$keySuffix'),
                          theme: theme,
                          color: AppColors.incomeColor,
                          icon: Symbols.trending_up,
                          label: l10n.periodRevenue,
                          amount: revenue,
                          currency: currency,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _buildSmallStatItem(
                          key: ValueKey('fin-summary-cogs-$keySuffix'),
                          theme: theme,
                          color: AppColors.expenseColor,
                          icon: Symbols.trending_down,
                          label: l10n.periodCogs,
                          amount: cogs,
                          currency: currency,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  _buildBalanceRow(
                    key: ValueKey('fin-summary-bal3-$keySuffix'),
                    theme: theme,
                    currency: currency,
                    isReceivableHigher: profit >= 0,
                    amount: profit.abs(),
                    percent: profitPercent,
                    labelWhenHigher: l10n.categoryGrossProfit,
                    labelWhenLower: l10n.categoryGrossLoss,
                    gradientWhenHigher: AppColors.incomeGradient,
                    gradientWhenLower: AppColors.errorGradient,
                  ),
                ],
              ),
            ),
          ),
        );
      },
      loading: () => _buildCardPlaceholder(theme),
      error: (_, __) => const SizedBox.shrink(),
    );
  }

  Widget _buildBalanceRow({
    required ThemeData theme,
    required AppCurrency currency,
    required bool isReceivableHigher,
    required double amount,
    required String labelWhenHigher,
    required String labelWhenLower,
    required LinearGradient gradientWhenHigher,
    required LinearGradient gradientWhenLower,
    String? percent,
    Key? key,
  }) {
    final isHigher = isReceivableHigher;
    final label = isHigher ? labelWhenHigher : labelWhenLower;
    final gradient = isHigher ? gradientWhenHigher : gradientWhenLower;

    final transparentGradient = LinearGradient(
      colors: gradient.colors.map((c) => c.withValues(alpha: .8)).toList(),
      begin: gradient.begin,
      end: gradient.end,
      stops: gradient.stops,
    );

    return Container(
      key: key,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        gradient: transparentGradient,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: gradient.colors.first.withValues(alpha: 0.1),
          width: .5,
        ),
      ),
      child: Row(
        key: key != null ? ValueKey('bal-row-content-${key.toString()}') : null,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w600,
              fontSize: 10,
            ),
          ),
          Directionality(
            textDirection: TextDirection.ltr,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  AmountFormatter.formatWithCurrency(amount, currency),
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
                if (percent != null) ...[
                  const SizedBox(width: 4),
                  Text(
                    percent,
                    textDirection: TextDirection.ltr,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: Colors.white.withValues(alpha: 0.85),
                      fontWeight: FontWeight.w500,
                      fontSize: 8,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecentTransactions(
    BuildContext context,
    WidgetRef ref,
    ThemeData theme,
    AppLocalizations l10n,
    dynamic currency, {
    required VoidCallback onRemove,
    Key? reorderKey,
  }) {
    final transactionsAsync = ref.watch(recentTransactionsProvider);
    final categoriesAsync = ref.watch(categoriesListProvider);
    final symbol = currency?.symbol ?? '';
    final decimals = currency?.decimalPlaces ?? 2;

    return transactionsAsync.when(
      skipLoadingOnRefresh: true,
      data: (transactions) {
        if (transactions.isEmpty) return const SizedBox.shrink();
        final categories = categoriesAsync.value ?? [];

        return RepaintBoundary(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: HoverBorderCard(
              key: const ValueKey('recent-tx-list'),
              accent: theme.colorScheme.primary,
              borderRadius: 16,
              padding: const EdgeInsets.all(16),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => const TransactionsListScreen()),
                );
              },
              onLongPress: () => _showSummaryActionsSheet(
                context,
                ref,
                onRemove,
                l10n,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Icon(Icons.history,
                          color: theme.colorScheme.primary, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        l10n.recentUpdates,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const Spacer(),
                      Icon(Icons.arrow_forward_ios,
                          size: 12, color: theme.hintColor),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ...transactions.take(5).map((tx) {
                    final isIncome = transactionIsCashInflow(tx.type);
                    final category = categories
                        .firstWhereOrNull((c) => c.uuid == tx.categoryUuid);
                    final displayDesc =
                        LocalizationHelper.getSingleLineDisplayDescription(
                      description: tx.description,
                      categoryName: category?.name,
                      isExpense: !isIncome,
                      l10n: l10n,
                      context: context,
                    );
                    return Padding(
                      key: ValueKey('recent-tx-row-${tx.uuid}'),
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        key: ValueKey('recent-tx-row-content-${tx.uuid}'),
                        children: [
                          if (tx.isNotSynced == true) ...[
                            Icon(
                              Icons.cloud_upload_outlined,
                              size: 14,
                              color: Colors.orange.withValues(alpha: 0.7),
                            ),
                            const SizedBox(width: 6),
                          ],
                          Expanded(
                            child: Text(
                              key: ValueKey('recent-tx-desc-${tx.uuid}'),
                              displayDesc,
                              style: theme.textTheme.bodySmall,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Text(
                            key: ValueKey('recent-tx-amount-${tx.uuid}'),
                            AmountFormatter.formatWithCurrency(
                                tx.amount, symbol, decimals),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: isIncome
                                  ? AppColors.incomeColor
                                  : AppColors.expenseColor,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),
        );
      },
      loading: () => _buildCardPlaceholder(theme,
          key: const ValueKey('recent-tx-loading')),
      error: (_, __) => const SizedBox.shrink(),
    );
  }

  Widget _buildIncomeExpenseSummary(
    BuildContext context,
    WidgetRef ref,
    ThemeData theme,
    AppLocalizations l10n,
    dynamic currency, {
    required bool isIncome,
    required VoidCallback onRemove,
    Key? reorderKey,
  }) {
    final type = isIncome ? 'INCOME' : 'EXPENSE';
    final categoriesAsync = ref.watch(categoriesByTypeProvider(type));
    final range = ref.watch(categoryBudgetDateRangeProvider);
    final selectedTags = ref.watch(categoryFilterTagsProvider);
    final tagsAsync = ref.watch(allTagsProvider);
    final amountAsync = ref.watch(amountByTypeProvider(type));
    final uncategorizedAsync =
        ref.watch(uncategorizedAmountByTypeProvider(type));
    final viewModeAsync = ref.watch(summaryViewModeProvider);
    final viewMode = viewModeAsync.value ?? 'list';
    final isPremium = PremiumGate.isPremium(ref);

    final symbol = currency?.symbol ?? '';
    final decimals = currency?.decimalPlaces ?? 2;
    final color = isIncome ? AppColors.incomeColor : AppColors.expenseColor;

    return categoriesAsync.when(
      skipLoadingOnRefresh: true,
      data: (categories) {
        return amountAsync.when(
          skipLoadingOnRefresh: true,
          data: (totalAmount) {
            return uncategorizedAsync.when(
              skipLoadingOnRefresh: true,
              data: (uncategorizedAmt) {
                final tags = tagsAsync.asData?.value ?? const <Tag>[];
                Widget buildSingleTagPillLocal(String name, ThemeData theme,
                    {bool isCount = false}) {
                  return Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 6, vertical: 1.5),
                    decoration: BoxDecoration(
                      color:
                          Colors.white.withValues(alpha: isCount ? 0.25 : 0.12),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: Colors.white
                            .withValues(alpha: isCount ? 0.35 : 0.08),
                        width: 0.5,
                      ),
                    ),
                    child: Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: Colors.white,
                        fontWeight: isCount ? FontWeight.bold : FontWeight.w500,
                        fontSize: 9,
                      ),
                    ),
                  );
                }

                Widget buildSelectedTagsIndicator(
                    List<String> selected, List<Tag> allTags) {
                  final tagNames = <String>[];
                  for (final id in selected) {
                    if (id == 'no_tag') {
                      tagNames.add(l10n.filterWithoutTags);
                    } else {
                      final tag = allTags.firstWhereOrNull((t) => t.uuid == id);
                      if (tag != null) {
                        tagNames.add(tag.name);
                      }
                    }
                  }

                  if (tagNames.isEmpty) return const SizedBox.shrink();

                  final List<Widget> children = [];
                  if (tagNames.length <= 2) {
                    for (final name in tagNames) {
                      children.add(buildSingleTagPillLocal(name, theme));
                    }
                  } else {
                    for (final name in tagNames.take(2)) {
                      children.add(buildSingleTagPillLocal(name, theme));
                    }
                    final moreCount = tagNames.length - 2;
                    children.add(buildSingleTagPillLocal('+$moreCount', theme,
                        isCount: true));
                  }

                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Wrap(
                      spacing: 4,
                      runSpacing: 4,
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: children,
                    ),
                  );
                }

                double totalBudgetCap = 0;
                for (final c in categories) {
                  final isCatLocked = !PremiumGate.isPremium(ref) &&
                      !c.isDefault &&
                      (c.addSeq ?? 0) > PremiumGate.categoryTotalLimit;
                  final isBudgetLocked = !PremiumGate.isPremium(ref) &&
                      (c.budgetSeq ?? 0) > PremiumGate.categoryBudgetTotalLimit;

                  if (!isCatLocked && !isBudgetLocked) {
                    final b = budgetAmountForPeriod(c, range);
                    if (b != null && b > 0) {
                      totalBudgetCap += b;
                    }
                  }
                }

                final totalNet = totalAmount;

                final hasBudget = totalBudgetCap > 0;
                final pr = hasBudget ? totalNet / totalBudgetCap : 0.0;
                final over = hasBudget && pr > 1.0;
                final barFillColor = over ? AppColors.expenseColor : color;

                final netStr = AmountFormatter.formatWithCurrency(
                  totalNet,
                  currency!,
                );
                final budgetStr = AmountFormatter.formatWithCurrency(
                  totalBudgetCap,
                  currency,
                );
                final uncategorizedStr = AmountFormatter.formatWithCurrency(
                  uncategorizedAmt,
                  currency,
                );

                final gradientCardDecoration = BoxDecoration(
                  gradient: LinearGradient(
                    colors: [color, color.withValues(alpha: 0.82)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: color.withValues(alpha: 0.28),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                );

                return _wrapCard(
                  reorderKey: reorderKey,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Column(
                      key: ValueKey('inc-exp-$type'),
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Container(
                          clipBehavior: Clip.antiAlias,
                          decoration: gradientCardDecoration,
                          child: Stack(
                            clipBehavior: Clip.none,
                            children: [
                              accountCardDecorativeBackgroundIcon(
                                isIncome
                                    ? Icons.trending_up
                                    : Icons.trending_down,
                                offset: -4,
                                size: 220,
                                opacity: 0.14,
                                mirrorInRtl: false,
                              ),
                              Column(
                                key: ValueKey('inc-exp-content-$type'),
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Material(
                                    key: ValueKey('inc-exp-material-$type'),
                                    color: Colors.transparent,
                                    child: InkWell(
                                      onTap: null,
                                      onLongPress: () =>
                                          _showSummaryActionsSheet(
                                        context,
                                        ref,
                                        onRemove,
                                        l10n,
                                      ),
                                      hoverColor: Colors.transparent,
                                      highlightColor: Colors.transparent,
                                      splashColor:
                                          Colors.white.withValues(alpha: 0.06),
                                      child: Padding(
                                        padding: const EdgeInsets.fromLTRB(
                                            12, 10, 12, 10),
                                        child: Stack(
                                          alignment: Alignment.center,
                                          children: [
                                            Column(
                                              key: ValueKey(
                                                  'inc-exp-stack-column-$type'),
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Row(
                                                  mainAxisAlignment:
                                                      MainAxisAlignment.center,
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  children: [
                                                    Text(
                                                      key: ValueKey(
                                                          'inc-exp-label-$type'),
                                                      isIncome
                                                          ? l10n.totalIncome
                                                          : l10n.totalExpenses,
                                                      style: theme
                                                          .textTheme.labelMedium
                                                          ?.copyWith(
                                                        color: Colors.white
                                                            .withValues(
                                                                alpha: 0.88),
                                                        fontWeight:
                                                            FontWeight.w500,
                                                        fontSize: 11,
                                                      ),
                                                    ),
                                                    if (selectedTags
                                                        .isNotEmpty) ...[
                                                      const SizedBox(width: 4),
                                                      Container(
                                                        padding:
                                                            const EdgeInsets
                                                                .symmetric(
                                                                horizontal: 4,
                                                                vertical: 1),
                                                        decoration:
                                                            BoxDecoration(
                                                          color: Colors.white
                                                              .withValues(
                                                                  alpha: 0.25),
                                                          borderRadius:
                                                              BorderRadius
                                                                  .circular(4),
                                                        ),
                                                        child: const Icon(
                                                          Icons.filter_list,
                                                          color: Colors.white,
                                                          size: 10,
                                                        ),
                                                      ),
                                                    ],
                                                  ],
                                                ),
                                                const SizedBox(height: 1),
                                                Text(
                                                  key: ValueKey(
                                                      'inc-exp-period-$type'),
                                                  _getPeriodLabel(
                                                      context, range, l10n),
                                                  style: theme
                                                      .textTheme.labelSmall
                                                      ?.copyWith(
                                                    color: Colors.white
                                                        .withValues(
                                                            alpha: 0.65),
                                                    fontWeight: FontWeight.w400,
                                                    fontSize: 9,
                                                    fontStyle: FontStyle.italic,
                                                  ),
                                                ),
                                                const SizedBox(height: 3),
                                                Text(
                                                  key: ValueKey(
                                                      'inc-exp-amount-$type'),
                                                  netStr,
                                                  style: theme
                                                      .textTheme.titleLarge
                                                      ?.copyWith(
                                                    fontWeight: FontWeight.bold,
                                                    fontSize: 20,
                                                    color: Colors.white,
                                                  ),
                                                ),
                                                if (selectedTags.isNotEmpty)
                                                  buildSelectedTagsIndicator(
                                                      selectedTags, tags),
                                                if (hasBudget &&
                                                    viewMode == 'list') ...[
                                                  const SizedBox(height: 6),
                                                  Text(
                                                    key: ValueKey(
                                                        'inc-exp-budget-$type'),
                                                    budgetStr,
                                                    style: theme
                                                        .textTheme.labelLarge
                                                        ?.copyWith(
                                                      fontWeight:
                                                          FontWeight.w600,
                                                      fontSize: 12,
                                                      color: Colors.white
                                                          .withValues(
                                                              alpha: 0.92),
                                                    ),
                                                  ),
                                                ],
                                              ],
                                            ),
                                            PositionedDirectional(
                                              end: 0,
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  if (isPremium)
                                                    IconButton(
                                                      icon: Icon(
                                                        viewMode == 'list'
                                                            ? Icons.show_chart
                                                            : Icons.list,
                                                        color: Colors.white,
                                                        size: 20,
                                                      ),
                                                      onPressed: () {
                                                        ref
                                                            .read(
                                                                summaryViewModeProvider
                                                                    .notifier)
                                                            .setMode(viewMode ==
                                                                    'list'
                                                                ? 'chart'
                                                                : 'list');
                                                      },
                                                      tooltip:
                                                          viewMode == 'list'
                                                              ? l10n.showChart
                                                              : l10n.showList,
                                                    )
                                                  else
                                                    IconButton(
                                                      icon: const Icon(
                                                        Icons.show_chart,
                                                        color: Colors.white54,
                                                        size: 20,
                                                      ),
                                                      onPressed: () =>
                                                          PremiumGate
                                                              .showPremiumDialog(
                                                                  context),
                                                      tooltip:
                                                          l10n.unlockPremium,
                                                    ),
                                                  InkWell(
                                                    onTap: () {
                                                      Navigator.push(
                                                        context,
                                                        MaterialPageRoute(
                                                          builder: (_) =>
                                                              TransactionsListScreen(
                                                            initialFilters:
                                                                TransactionFilters(
                                                              startDate: range
                                                                  .startDate,
                                                              endDate:
                                                                  range.endDate,
                                                              type: type,
                                                              tagUuids: selectedTags
                                                                      .isEmpty
                                                                  ? null
                                                                  : selectedTags,
                                                            ),
                                                          ),
                                                        ),
                                                      );
                                                    },
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            20),
                                                    child: Container(
                                                      padding:
                                                          const EdgeInsets.all(
                                                              7),
                                                      decoration: BoxDecoration(
                                                        color: Colors.white
                                                            .withValues(
                                                                alpha: 0.2),
                                                        shape: BoxShape.circle,
                                                      ),
                                                      child: const Icon(
                                                        Icons.arrow_forward_ios,
                                                        size: 14,
                                                        color: Colors.white,
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                  if (viewMode == 'chart')
                                    _buildIncomeExpenseChart(
                                      context,
                                      ref,
                                      theme,
                                      l10n,
                                      type,
                                      range,
                                      totalBudgetCap,
                                      color,
                                      symbol,
                                      decimals,
                                    ),
                                  Divider(
                                    height: 1,
                                    thickness: 1,
                                    color: Colors.white.withValues(alpha: 0.22),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.fromLTRB(
                                        12, 8, 12, 10),
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.center,
                                      children: [
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                l10n.uncategorized,
                                                style: theme
                                                    .textTheme.labelSmall
                                                    ?.copyWith(
                                                  color: Colors.white
                                                      .withValues(alpha: 0.78),
                                                  fontWeight: FontWeight.w600,
                                                  fontSize: 10,
                                                ),
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                uncategorizedStr,
                                                style: theme
                                                    .textTheme.titleSmall
                                                    ?.copyWith(
                                                  fontWeight: FontWeight.w700,
                                                  color: Colors.white,
                                                  fontSize: 14,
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
                            ],
                          ),
                        ),
                        if (hasBudget && viewMode == 'list') ...[
                          const SizedBox(height: 8),
                          DualAmountProgressBar(
                            leftLabel: isIncome
                                ? l10n.budgetBarProgress
                                : l10n.budgetBarUsed,
                            leftAmount: totalNet > 0 ? totalNet : 0.0,
                            rightLabel: l10n.remaining,
                            rightAmount: (totalBudgetCap - totalNet) > 0
                                ? (totalBudgetCap - totalNet)
                                : 0.0,
                            currency: currency,
                            filledColor: barFillColor,
                            compact: true,
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              },
              loading: () => _buildCardPlaceholder(theme),
              error: (_, __) => const SizedBox.shrink(),
            );
          },
          loading: () => _buildCardPlaceholder(theme),
          error: (_, __) => const SizedBox.shrink(),
        );
      },
      loading: () => _buildCardPlaceholder(theme),
      error: (_, __) => const SizedBox.shrink(),
    );
  }

  Widget _buildIncomeExpenseChart(
    BuildContext context,
    WidgetRef ref,
    ThemeData theme,
    AppLocalizations l10n,
    String type,
    DateRangeState range,
    double budget,
    Color color,
    String symbol,
    int decimals,
  ) {
    final dailyNetsAsync = ref
        .watch(dailyCumulativeNetAmountsProvider((type: type, range: range)));
    final selectedTags = ref.watch(categoryFilterTagsProvider);

    final userProfile = ref.watch(userProfileProvider);
    final dateFormat = userProfile.dateFormat;

    return dailyNetsAsync.when(
      data: (data) {
        if (data.isEmpty) {
          return SizedBox(
            height: 180,
            child: Center(
              child: Text(
                l10n.noTransactionsFound,
                style: TextStyle(color: Colors.white.withValues(alpha: 0.7)),
              ),
            ),
          );
        }

        return _IncomeExpenseTrendChart(
          data: data,
          theme: theme,
          l10n: l10n,
          budget: budget,
          color: color,
          symbol: symbol,
          decimals: decimals,
          dateFormat: dateFormat,
          transactionFilterType: type,
          tagUuids: selectedTags.isEmpty ? null : selectedTags,
        );
      },
      loading: () => const SizedBox(
          height: 180,
          child: Center(child: CircularProgressIndicator(color: Colors.white))),
      error: (e, s) => SizedBox(
          height: 180,
          child: Center(
              child: Text(e.toString(),
                  style: const TextStyle(color: Colors.white)))),
    );
  }

  /// Sales/Purchases Trend — same visual language as
  /// [_buildIncomeExpenseSummary] (gradient hero, big total, period label,
  /// trend chart), driven by order totals instead of transaction
  /// categories. Always chart mode (no list/chart toggle) and no
  /// "uncategorized" concept, since orders don't have categories. Cancelled
  /// orders are excluded at the data source
  /// ([dashboardOrderTrendProvider]/`OrdersRepository`).
  Widget _buildOrderTrendSummary(
    BuildContext context,
    WidgetRef ref,
    ThemeData theme,
    AppLocalizations l10n,
    dynamic currency, {
    required bool isSale,
    required VoidCallback onRemove,
    Key? reorderKey,
  }) {
    final orderType = isSale ? 'SALE' : 'PURCHASE';
    final color = orderTypeColor(orderType);
    final periodRange = ref.watch(dashboardPeriodProvider);
    final trendAsync = ref.watch(dashboardOrderTrendProvider(orderType));
    final userProfile = ref.watch(userProfileProvider);
    final symbol = currency?.symbol ?? '';
    final decimals = currency?.decimalPlaces ?? 2;

    return trendAsync.when(
      skipLoadingOnRefresh: true,
      data: (data) {
        final total = data.isNotEmpty ? data.last.netAmount : 0.0;
        final periodLabel = periodRange != null
            ? DateRangeSelector.displayLabel(periodRange, context, l10n)
            : l10n.last7DaysTrend;
        final totalStr = currency != null
            ? AmountFormatter.formatWithCurrency(total, currency)
            : total.toStringAsFixed(2);

        final gradientCardDecoration = BoxDecoration(
          gradient: LinearGradient(
            colors: [color, color.withValues(alpha: 0.82)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.28),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        );

        return _wrapCard(
          reorderKey: reorderKey,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Container(
              clipBehavior: Clip.antiAlias,
              decoration: gradientCardDecoration,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  accountCardDecorativeBackgroundIcon(
                    isSale
                        ? Icons.point_of_sale_rounded
                        : Icons.shopping_cart_outlined,
                    offset: -4,
                    size: 220,
                    opacity: 0.14,
                    mirrorInRtl: false,
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: () => _openOrdersList(
                            ref,
                            context,
                            tab: isSale ? 0 : 1,
                            filters: OrdersListFilters(
                              dateRange: _tradeSummaryOrdersRange(ref),
                            ),
                          ),
                          onLongPress: () => _showSummaryActionsSheet(
                              context, ref, onRemove, l10n),
                          hoverColor: Colors.transparent,
                          highlightColor: Colors.transparent,
                          splashColor: Colors.white.withValues(alpha: 0.06),
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      isSale
                                          ? Icons.point_of_sale_rounded
                                          : Icons.shopping_cart_outlined,
                                      color:
                                          Colors.white.withValues(alpha: 0.88),
                                      size: 14,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      isSale
                                          ? l10n.totalSales
                                          : l10n.totalPurchases,
                                      style:
                                          theme.textTheme.labelMedium?.copyWith(
                                        color: Colors.white
                                            .withValues(alpha: 0.88),
                                        fontWeight: FontWeight.w500,
                                        fontSize: 11,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 1),
                                Text(
                                  periodLabel,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: Colors.white.withValues(alpha: 0.65),
                                    fontWeight: FontWeight.w400,
                                    fontSize: 9,
                                    fontStyle: FontStyle.italic,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  totalStr,
                                  style: theme.textTheme.titleLarge?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 20,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      if (data.isEmpty)
                        SizedBox(
                          height: 120,
                          child: Center(
                            child: Text(
                              l10n.noOrdersFound,
                              style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.7)),
                            ),
                          ),
                        )
                      else
                        _IncomeExpenseTrendChart(
                          data: data,
                          theme: theme,
                          l10n: l10n,
                          budget: 0,
                          color: color,
                          symbol: symbol,
                          decimals: decimals,
                          dateFormat: userProfile.dateFormat,
                          countLabel: l10n.orders,
                          dailyAmountLabel: l10n.dayTotal,
                          cumulativeAmountLabel: l10n.runningTotal,
                          detailsIcon: isSale
                              ? Icons.point_of_sale_rounded
                              : Icons.shopping_cart_outlined,
                          onShowDayDetails: (day) => _openOrdersList(
                            ref,
                            context,
                            tab: isSale ? 0 : 1,
                            filters: OrdersListFilters(
                              dateRange: DateRangeState.custom(day, day),
                            ),
                          ),
                        ),
                      const SizedBox(height: 6),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
      loading: () => _buildCardPlaceholder(theme),
      error: (_, __) => const SizedBox.shrink(),
    );
  }

  /// Portfolio aging across all contacts (open order balances by due bucket).
  /// Hero total uses the same gradient language as income/expense summaries so
  /// receivable vs payable aging is obvious at a glance.
  Widget _buildPortfolioAgingWidget(
    BuildContext context,
    WidgetRef ref,
    ThemeData theme,
    AppLocalizations l10n,
    dynamic currency, {
    required bool isSale,
    required VoidCallback onRemove,
    Key? reorderKey,
  }) {
    if (currency == null) return _buildCardPlaceholder(theme);

    final ordersAsync = ref.watch(allOrdersStreamProvider);
    final dateFormat = ref.watch(userProfileProvider).dateFormat;
    final orderType = isSale ? orderTypeSale : orderTypePurchase;
    final accent = isSale ? AppColors.receivableColor : AppColors.payableColor;
    final gradient =
        isSale ? AppColors.receivableGradient : AppColors.payableGradient;
    // Hero says Receivable/Payable — the aging grid below makes the type clear.
    final title = isSale ? l10n.receivableTag : l10n.payableTag;
    final icon =
        isSale ? Icons.timelapse_outlined : Icons.hourglass_bottom_outlined;

    return ordersAsync.when(
      skipLoadingOnRefresh: true,
      data: (orders) {
        final breakdown = computeOrderAging(orders, orderType: orderType);
        if (breakdown.isEmpty) return const SizedBox.shrink();

        return _wrapCard(
          reorderKey: reorderKey,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: AgingBreakdownCard(
              title: title,
              breakdown: breakdown,
              accent: accent,
              currency: currency,
              icon: icon,
              orders: orders,
              orderType: orderType,
              dateFormat: dateFormat,
              heroHeader: true,
              heroGradient: gradient,
              onHeroLongPress: () =>
                  _showSummaryActionsSheet(context, ref, onRemove, l10n),
            ),
          ),
        );
      },
      loading: () => _buildCardPlaceholder(theme),
      error: (_, __) => const SizedBox.shrink(),
    );
  }

  /// Dark appearance money colors are pastel so they read on dark surfaces.
  /// Filled hero cards still need a deep fill for white titles.
  Color _heroFillColor(Color color, Brightness brightness) {
    if (brightness != Brightness.dark) return color;
    if (color.computeLuminance() <= 0.38) return color;
    return Color.lerp(color, Colors.black, 0.50)!;
  }

  /// White chips need deeper amount colors when theme tokens are pastel.
  Color _chipInkColor(Color color, Brightness brightness) {
    if (brightness != Brightness.dark) return color;
    if (color.computeLuminance() <= 0.32) return color;
    return Color.lerp(color, Colors.black, 0.45)!;
  }

  Widget _buildNetWorthWidget(
    BuildContext context,
    WidgetRef ref,
    ThemeData theme,
    AppLocalizations l10n,
    dynamic currency, {
    required VoidCallback onRemove,
    Key? reorderKey,
  }) {
    final accountsAsync = ref.watch(accountsWithBalanceProvider);

    return accountsAsync.when(
      skipLoadingOnRefresh: true,
      data: (accounts) {
        // Include negative cash/bank balances (overdrafts) instead of
        // clamping to 0, which hid them and made net worth look higher
        // than it really was. Liabilities (credit card) stay abs()-only.
        final totalAssets = accounts
            .where((a) => !a.type.balanceIsLiability)
            .fold<double>(0, (sum, a) => sum + a.balance);
        final totalLiabilities = accounts
            .where((a) => a.type.balanceIsLiability)
            .fold<double>(0, (sum, a) => sum + a.balance.abs());
        final netWorth = totalAssets - totalLiabilities;

        return _wrapCard(
          reorderKey: reorderKey,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: HoverBorderCard(
              key: const ValueKey('net-worth-summary-material'),
              accent: AppColors.receivableColor,
              borderRadius: 16,
              padding: const EdgeInsets.all(12),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const AccountsScreen()),
                );
              },
              onLongPress: () => _showSummaryActionsSheet(
                context,
                ref,
                onRemove,
                l10n,
              ),
              child: Column(
                key: const ValueKey('net-worth-summary-column'),
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Net Worth Item (Smaller version of _NetWorthItem)
                  Container(
                    key: const ValueKey('net-worth-summary-header'),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: AppColors.receivableColor.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                          color:
                              AppColors.receivableColor.withValues(alpha: 0.2)),
                    ),
                    child: Column(
                      key: const ValueKey('net-worth-summary-header-col'),
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          key: const ValueKey('net-worth-summary-header-row'),
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Symbols.account_balance,
                              color: AppColors.receivableColor,
                              size: 14,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              l10n.netWorth,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                                fontWeight: FontWeight.w600,
                                fontSize: 10,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          key: const ValueKey('net-worth-summary-amount'),
                          AmountFormatter.formatWithCurrency(
                              netWorth, currency!),
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: AppColors.receivableColor,
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  // Assets & Liabilities Row (Smaller version of _StatItem)
                  Row(
                    key: const ValueKey('net-worth-summary-stats-row'),
                    children: [
                      Expanded(
                        child: _buildSmallStatItem(
                          key: const ValueKey('net-worth-summary-assets'),
                          theme: theme,
                          color: AppColors.incomeColor,
                          icon: Symbols.trending_up,
                          label: l10n.totalAssets,
                          amount: totalAssets,
                          currency: currency!,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _buildSmallStatItem(
                          key: const ValueKey('net-worth-summary-liabilities'),
                          theme: theme,
                          color: AppColors.payableColor,
                          icon: Symbols.trending_down,
                          label: l10n.totalLiabilities,
                          amount: totalLiabilities,
                          currency: currency,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
      loading: () => _buildCardPlaceholder(theme),
      error: (_, __) => const SizedBox.shrink(),
    );
  }

  /// Full net worth overview: Account Balance (accounts assets − liabilities)
  /// + Stock Value + Receivable − Payable, i.e. the complete picture the
  /// plain [_buildNetWorthWidget] (accounts-only) doesn't cover.
  ///
  /// Deliberately styled as a gradient hero card — same family as the
  /// Income/Expense and Sales/Purchases Trend widgets — so it reads as the
  /// "bigger, composite" number at a glance, distinct from the plain
  /// bordered [_buildNetWorthWidget] (Account Balance) card.
  Widget _buildNetWorthOverviewWidget(
    BuildContext context,
    WidgetRef ref,
    ThemeData theme,
    AppLocalizations l10n,
    dynamic currency, {
    required VoidCallback onRemove,
    Key? reorderKey,
  }) {
    final accountsAsync = ref.watch(accountsWithBalanceProvider);
    final statsAsync = ref.watch(dashboardStatsProvider);
    final stockValueAsync = ref.watch(dashboardStockValueProvider);

    return accountsAsync.when(
      skipLoadingOnRefresh: true,
      data: (accounts) {
        final accountBalance = dashboardNetWorthFromAccounts(accounts);
        final stockValue = stockValueAsync.value ?? 0;
        final receivable = statsAsync.value?.receivableOverall ?? 0;
        final payable = statsAsync.value?.payableOverall ?? 0;
        final netWorth = accountBalance + stockValue + receivable - payable;
        final isDark = theme.brightness == Brightness.dark;
        final accent =
            netWorth >= 0 ? AppColors.receivableColor : AppColors.payableColor;
        final fill = _heroFillColor(accent, theme.brightness);
        final totalStr = currency != null
            ? AmountFormatter.formatWithCurrency(netWorth, currency)
            : netWorth.toStringAsFixed(2);

        // Frosted white chips (not flat white-on-gradient text) so each
        // stat's own semantic color (receivable green, payable red, etc.)
        // stays legible and recognizable no matter which accent the outer
        // hero card is using.
        Widget whiteStat({
          required Key key,
          required Color color,
          required IconData icon,
          required String label,
          required double amount,
        }) {
          final ink = _chipInkColor(color, theme.brightness);
          return Container(
            key: key,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: isDark ? 0.92 : 0.7),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(icon, color: ink, size: 14),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        label,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: isDark ? Colors.black87 : Colors.black54,
                          fontWeight: FontWeight.bold,
                          fontSize: 10,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  currency != null
                      ? AmountFormatter.formatWithCurrency(amount, currency)
                      : amount.toStringAsFixed(2),
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: ink,
                    fontWeight: FontWeight.w900,
                    fontSize: 14,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          );
        }

        final gradientCardDecoration = BoxDecoration(
          gradient: LinearGradient(
            colors: [fill, fill.withValues(alpha: 0.82)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: fill.withValues(alpha: 0.28),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        );

        return _wrapCard(
          reorderKey: reorderKey,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Container(
              key: const ValueKey('net-worth-overview-material'),
              clipBehavior: Clip.antiAlias,
              decoration: gradientCardDecoration,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  accountCardDecorativeBackgroundIcon(
                    Symbols.account_balance_wallet,
                    offset: -4,
                    size: 220,
                    opacity: 0.14,
                  ),
                  Column(
                    key: const ValueKey('net-worth-overview-column'),
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => const AccountsScreen()),
                            );
                          },
                          onLongPress: () => _showSummaryActionsSheet(
                              context, ref, onRemove, l10n),
                          hoverColor: Colors.transparent,
                          highlightColor: Colors.transparent,
                          splashColor: Colors.white.withValues(alpha: 0.06),
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Symbols.account_balance_wallet,
                                      color:
                                          Colors.white.withValues(alpha: 0.88),
                                      size: 14,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      l10n.netWorthOverview,
                                      style:
                                          theme.textTheme.labelMedium?.copyWith(
                                        color: Colors.white
                                            .withValues(alpha: 0.88),
                                        fontWeight: FontWeight.w500,
                                        fontSize: 11,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  key: const ValueKey(
                                      'net-worth-overview-amount'),
                                  totalStr,
                                  style: theme.textTheme.titleLarge?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 20,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: whiteStat(
                                    key: const ValueKey(
                                        'net-worth-overview-account-balance'),
                                    color: theme.colorScheme.primary,
                                    icon: Symbols.account_balance,
                                    label: l10n.netWorth,
                                    amount: accountBalance,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: whiteStat(
                                    key: const ValueKey(
                                        'net-worth-overview-stock-value'),
                                    color: AppColors.dashboardSectionColor,
                                    icon: Icons.inventory_2_outlined,
                                    label: l10n.stockValue,
                                    amount: stockValue,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  child: whiteStat(
                                    key: const ValueKey(
                                        'net-worth-overview-receivable'),
                                    color: AppColors.receivableColor,
                                    icon: Symbols.call_received,
                                    label: l10n.receivableTag,
                                    amount: receivable,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: whiteStat(
                                    key: const ValueKey(
                                        'net-worth-overview-payable'),
                                    // payableColor (amber) is too light to
                                    // read well on the frosted white chip —
                                    // darken it a bit for this value only.
                                    color: isDark
                                        ? AppColors.payableColor
                                        : Color.lerp(
                                            AppColors.payableColor,
                                            Colors.black,
                                            0.12,
                                          )!,
                                    icon: Symbols.call_made,
                                    label: l10n.payableTag,
                                    amount: payable,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
      loading: () => _buildCardPlaceholder(theme),
      error: (_, __) => const SizedBox.shrink(),
    );
  }

  Widget _buildSmallStatItem({
    required ThemeData theme,
    required Color color,
    required IconData icon,
    required String label,
    required double amount,
    required AppCurrency currency,
    Key? key,
    VoidCallback? onTap,
  }) {
    final content = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      child: Column(
        key: key != null && onTap == null
            ? ValueKey('small-stat-col-${key.toString()}')
            : null,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 14),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  label,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                    fontSize: 9,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            AmountFormatter.formatWithCurrency(amount, currency),
            style: theme.textTheme.labelMedium?.copyWith(
              color: color,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
    if (onTap != null) {
      return _wrapTradeSummaryBox(
        key: key,
        color: color,
        onTap: onTap,
        child: content,
      );
    }
    return Container(
      key: key,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: content,
    );
  }

  Widget _buildNetCreditWidget(
    BuildContext context,
    WidgetRef ref,
    ThemeData theme,
    AppLocalizations l10n,
    dynamic currency, {
    required VoidCallback onRemove,
    Key? reorderKey,
  }) {
    final async = ref.watch(dashboardStatsProvider);

    return async.when(
      skipLoadingOnRefresh: true,
      data: (stats) {
        // Current outstanding balance — not period-scoped (same reasoning
        // as the order-book trade outstanding widgets).
        final netCredit = stats.receivableOverall - stats.payableOverall;
        final isReceivableHigher = netCredit >= 0;
        final amount = netCredit.abs();
        final label = isReceivableHigher ? l10n.netReceivable : l10n.netPayable;
        final gradient = isReceivableHigher
            ? AppColors.receivablesSectionGradient
            : AppColors.payablesSectionGradient;

        final transparentGradient = LinearGradient(
          colors: gradient.colors.map((c) => c.withValues(alpha: .85)).toList(),
          begin: gradient.begin,
          end: gradient.end,
          stops: gradient.stops,
        );

        return _wrapCard(
          reorderKey: reorderKey,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () => _openOrdersList(
                  ref,
                  context,
                  tab: isReceivableHigher ? 0 : 1,
                  amountMode: OrdersListAmountMode.outstanding,
                ),
                onLongPress: () => _showSummaryActionsSheet(
                  context,
                  ref,
                  onRemove,
                  l10n,
                ),
                borderRadius: BorderRadius.circular(16),
                hoverColor: Colors.transparent,
                highlightColor: Colors.transparent,
                splashColor: Colors.white.withValues(alpha: 0.06),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    gradient: transparentGradient,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: gradient.colors.first.withValues(alpha: 0.25),
                        blurRadius: 8,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              label,
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: Colors.white.withValues(alpha: 0.9),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              l10n.allTime,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: Colors.white.withValues(alpha: 0.7),
                                fontSize: 10,
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        AmountFormatter.formatWithCurrency(amount, currency!),
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Icon(
                        Icons.arrow_forward_ios,
                        size: 14,
                        color: Colors.white70,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
      loading: () => _buildCardPlaceholder(theme),
      error: (_, __) => const SizedBox.shrink(),
    );
  }

  Widget _buildCashFlowWidget(
    BuildContext context,
    WidgetRef ref,
    ThemeData theme,
    AppLocalizations l10n,
    dynamic currency,
    DateRangeState? periodFilter, {
    required VoidCallback onRemove,
    Key? reorderKey,
  }) {
    final async = ref.watch(dashboardStatsProvider);
    final periodTotals = ref.watch(dashboardPeriodIncomeExpenseProvider).value;

    return async.when(
      skipLoadingOnRefresh: true,
      data: (stats) {
        final netCash = periodFilter != null
            ? (periodTotals?.income ?? 0) - (periodTotals?.expense ?? 0)
            : stats.incomeOverall - stats.expenseOverall;
        final isIncomeHigher = netCash >= 0;
        final amount = netCash.abs();
        final label = isIncomeHigher ? l10n.netIncome : l10n.netExpenses;
        final gradient = isIncomeHigher
            ? AppColors.incomeGradient
            : AppColors.expenseGradient;

        final transparentGradient = LinearGradient(
          colors: gradient.colors.map((c) => c.withValues(alpha: .85)).toList(),
          begin: gradient.begin,
          end: gradient.end,
          stops: gradient.stops,
        );

        return _wrapCard(
          reorderKey: reorderKey,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () =>
                    _openTransactionsFiltered(ref, context, periodFilter),
                onLongPress: () => _showSummaryActionsSheet(
                  context,
                  ref,
                  onRemove,
                  l10n,
                ),
                borderRadius: BorderRadius.circular(16),
                hoverColor: Colors.transparent,
                highlightColor: Colors.transparent,
                splashColor: Colors.white.withValues(alpha: 0.06),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    gradient: transparentGradient,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: gradient.colors.first.withValues(alpha: 0.25),
                        blurRadius: 8,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              label,
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: Colors.white.withValues(alpha: 0.9),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              periodFilter != null
                                  ? _getPeriodLabel(context, periodFilter, l10n)
                                  : l10n.allTime,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: Colors.white.withValues(alpha: 0.7),
                                fontSize: 10,
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        AmountFormatter.formatWithCurrency(amount, currency!),
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Icon(
                        Icons.arrow_forward_ios,
                        size: 14,
                        color: Colors.white70,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
      loading: () => _buildCardPlaceholder(theme),
      error: (_, __) => const SizedBox.shrink(),
    );
  }

  Widget _buildFromStats(
    BuildContext context,
    WidgetRef ref,
    ThemeData theme,
    AppLocalizations l10n,
    dynamic currency,
    DateRangeState? periodFilter, {
    required String title,
    required IconData icon,
    required Color color,
    required String Function(DashboardStats stats) builder,
    String Function(DashboardStats stats)? subtitle,
    required VoidCallback onTap,
    required VoidCallback onRemove,
    Key? reorderKey,
  }) {
    final async = ref.watch(dashboardStatsProvider);

    // Cache stats for loading state
    async.whenData((s) {
      Future.microtask(() {
        if (context.mounted) {
          ref.read(lastDashboardStatsProvider.notifier).setLast(s);
        }
      });
    });

    return async.when(
      skipLoadingOnRefresh: true,
      data: (stats) => _buildSummaryCard(
        context,
        ref,
        theme,
        l10n,
        title: title,
        subtitle: subtitle != null ? subtitle(stats) : null,
        amountLabel: builder(stats),
        icon: icon,
        color: color,
        onTap: onTap,
        onRemove: onRemove,
        reorderKey: reorderKey,
        key:
            ValueKey('summary-card-$title-${periodFilter?.type.name ?? 'all'}'),
      ),
      loading: () => _buildCardPlaceholder(theme),
      error: (_, __) => const SizedBox.shrink(),
    );
  }

  Widget _buildSummaryCard(
    BuildContext context,
    WidgetRef ref,
    ThemeData theme,
    AppLocalizations l10n, {
    required String title,
    String? subtitle,
    required String amountLabel,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
    required VoidCallback onRemove,
    Key? reorderKey,
    String? copyOpenLinkEntityType,
    String? copyOpenLinkUuid,
    Key? key,
  }) {
    return RepaintBoundary(
      key: key,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: HoverBorderCard(
          accent: color,
          borderRadius: 16,
          padding: const EdgeInsets.all(16),
          onTap: onTap,
          onLongPress: () => _showSummaryActionsSheet(
            context,
            ref,
            onRemove,
            l10n,
            copyOpenLinkEntityType: copyOpenLinkEntityType,
            copyOpenLinkUuid: copyOpenLinkUuid,
          ),
          child: Row(
            key: key != null ? ValueKey('summary-row-${key.toString()}') : null,
            children: [
              Container(
                key: key != null
                    ? ValueKey('summary-icon-container-${key.toString()}')
                    : null,
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Icon(icon, color: color, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  key: key != null
                      ? ValueKey('summary-text-col-${key.toString()}')
                      : null,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      key: key != null
                          ? ValueKey('summary-title-${key.toString()}')
                          : null,
                      title,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        key: key != null
                            ? ValueKey('summary-subtitle-${key.toString()}')
                            : null,
                        subtitle,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
              Text(
                key: key != null
                    ? ValueKey('summary-amount-${key.toString()}')
                    : null,
                amountLabel,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCountCard(
    BuildContext context,
    WidgetRef ref,
    ThemeData theme,
    AppLocalizations l10n, {
    required String title,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
    required VoidCallback onRemove,
    Key? reorderKey,
  }) {
    final async = ref.watch(contactsListProvider);
    return async.when(
      data: (list) => _buildSummaryCard(
        context,
        ref,
        theme,
        l10n,
        title: title,
        amountLabel: '${list.length}',
        icon: icon,
        color: color,
        onTap: onTap,
        onRemove: onRemove,
        reorderKey: reorderKey,
        key: ValueKey('summary-count-$title'),
      ),
      loading: () => _buildCardPlaceholder(theme),
      error: (_, __) => const SizedBox.shrink(),
    );
  }

  Widget _buildCategoriesCountCard(
    BuildContext context,
    WidgetRef ref,
    ThemeData theme,
    AppLocalizations l10n, {
    required VoidCallback onRemove,
    Key? reorderKey,
  }) {
    final async = ref.watch(categoriesListProvider);
    return async.when(
      data: (list) => _buildSummaryCard(
        context,
        ref,
        theme,
        l10n,
        title: l10n.categories,
        amountLabel: '${list.length}',
        icon: Icons.category_outlined,
        color: theme.colorScheme.secondary,
        onTap: () {
          if (context.mounted) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const CategoriesListScreen(),
              ),
            );
          }
        },
        onRemove: onRemove,
        reorderKey: reorderKey,
        key: const ValueKey('summary-categories-count'),
      ),
      loading: () => _buildCardPlaceholder(theme),
      error: (_, __) => const SizedBox.shrink(),
    );
  }

  Widget _wrapCard(
      {Key? reorderKey, required Widget child, VoidCallback? onRemove}) {
    final widget = reorderKey != null
        ? KeyedSubtree(key: reorderKey, child: child)
        : child;
    if (onRemove == null) return widget;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        widget,
        PositionedDirectional(
          top: -10,
          end: -10,
          child: GestureDetector(
            onTap: onRemove,
            child: Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: Colors.red,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2),
                boxShadow: const [
                  BoxShadow(
                    color: Colors.black26,
                    blurRadius: 4,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: const Icon(
                Icons.delete,
                color: Colors.white,
                size: 16,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCardPlaceholder(ThemeData theme, {Key? key}) {
    return Padding(
      key: key,
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        height: 76,
        decoration: BoxDecoration(
          color: theme.cardColor,
          borderRadius: BorderRadius.circular(16),
        ),
        alignment: Alignment.center,
        child: const SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      ),
    );
  }

  void _showSummaryActionsSheet(
    BuildContext context,
    WidgetRef ref,
    VoidCallback onRemove,
    AppLocalizations l10n, {
    String? copyOpenLinkEntityType,
    String? copyOpenLinkUuid,
  }) {
    final copyType = copyOpenLinkEntityType;
    final copyUuid = copyOpenLinkUuid;
    final hasCopy = copyType != null &&
        copyType.isNotEmpty &&
        copyUuid != null &&
        copyUuid.isNotEmpty;
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (hasCopy)
              ListTile(
                leading: const Icon(Icons.link),
                title: Text(l10n.copyLink),
                onTap: () {
                  final link = DeepLinkService().generateEntityOpenLinkHttps(
                    copyType,
                    copyUuid,
                  );
                  Clipboard.setData(ClipboardData(text: link));
                  Navigator.pop(ctx);
                  ToastUtils.showSuccessToast(context, ref, l10n.linkCopied);
                },
              ),
            ListTile(
              leading: const Icon(Icons.push_pin),
              title: Text(l10n.unpinFromDashboard),
              onTap: () {
                Navigator.pop(ctx);
                onRemove();
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _removeAt(WidgetRef ref, int index) async {
    await ref.read(dashboardWidgetLayoutProvider.notifier).removeAt(index);
  }

  Future<void> _showQuickActionSelectionSheetForWidget(
      BuildContext context,
      WidgetRef ref,
      AppLocalizations l10n,
      ThemeData theme,
      DashboardWidgetConfig config,
      int layoutIndex) async {
    // Trade create first; cash entry / legacy AR-AP lists last (demoted).
    final actions = [
      ('new_sale', l10n.newSale, Icons.point_of_sale_rounded),
      ('new_purchase', l10n.newPurchase, Icons.shopping_cart_outlined),
      ('products', l10n.products, Icons.inventory_2_outlined),
      ('catalog', l10n.catalogs, Icons.price_change_outlined),
      (
        'production',
        l10n.productionOrders,
        Icons.precision_manufacturing_outlined
      ),
      ('voice_add', l10n.voiceAdd, Icons.mic_none_rounded),
      if (!Platform.isWindows)
        ('scan_receipt', l10n.scan, Icons.document_scanner_outlined),
      (
        'accounts',
        l10n.accounts,
        Platform.isWindows ? Icons.account_balance : Icons.account_balance
      ),
      ('contacts', l10n.contacts, Icons.people_outline_rounded),
      ('categories', l10n.categories, Icons.category_outlined),
      ('analytics', l10n.analytics, Icons.bar_chart_rounded),
      ('add_transaction', l10n.addTransaction, Icons.swap_vert_rounded),
      (
        'receivables',
        l10n.receivableTag,
        Platform.isWindows
            ? Icons.account_balance_wallet
            : Icons.account_balance_wallet
      ),
      ('payables', l10n.payables, Icons.payment_outlined),
      ('user_guide', l10n.userGuide, Icons.help_outline_rounded),
      ('app_tour', l10n.appTour, Icons.tour_outlined),
    ];

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Consumer(
        builder: (context, ref, _) {
          // Re-watch the layout to get live updates if needed,
          // but we can also just use the local state for the modal.
          final currentLayout = ref.watch(dashboardWidgetLayoutProvider).value;
          if (currentLayout == null || layoutIndex >= currentLayout.length) {
            return const SizedBox.shrink();
          }
          final currentConfig = currentLayout[layoutIndex];
          final selectedCodes = currentConfig.quickActionCodes ?? [];

          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(height: 16),
                  Text(
                    l10n.quickActions,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Flexible(
                    child: SingleChildScrollView(
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: actions.map((e) {
                          final isSelected = selectedCodes.contains(e.$1);
                          return FilterChip(
                            avatar: Icon(
                              e.$3,
                              size: 18,
                              color: isSelected
                                  ? theme.colorScheme.primary
                                  : theme.colorScheme.onSurfaceVariant,
                            ),
                            label: Text(e.$2),
                            selected: isSelected,
                            showCheckmark: false,
                            onSelected: (selected) {
                              final newList = List<String>.from(selectedCodes);
                              if (selected) {
                                if (!newList.contains(e.$1)) {
                                  newList.add(e.$1);
                                }
                              } else {
                                newList.remove(e.$1);
                              }

                              ref
                                  .read(dashboardWidgetLayoutProvider.notifier)
                                  .setQuickActionsOnDashboard(
                                      layoutIndex, newList);
                            },
                            selectedColor: theme.colorScheme.primary
                                .withValues(alpha: 0.15),
                            labelStyle: TextStyle(
                              color: isSelected
                                  ? theme.colorScheme.primary
                                  : theme.colorScheme.onSurface,
                              fontWeight: isSelected
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                            ),
                            side: BorderSide(
                              color: isSelected
                                  ? theme.colorScheme.primary
                                  : theme.dividerColor,
                              width: isSelected ? 2 : 1,
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: Text(l10n.done),
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(height: MediaQuery.paddingOf(context).bottom),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _openTransactionsFiltered(
      WidgetRef ref, BuildContext context, DateRangeState? periodFilter) {
    ref.read(transactionsPaginatedProvider.notifier).applyFilters(
          TransactionFilters(
            startDate: periodFilter?.startDate,
            endDate: periodFilter?.endDate,
          ),
        );
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const TransactionsListScreen()),
    );
  }

  DateRangeState _todayOrdersRange() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return DateRangeState.custom(today, today);
  }

  /// Same window as Sales/Purchases Summary when no Period Filter is set.
  DateRangeState _tradeSummaryOrdersRange(WidgetRef ref) {
    final period = ref.read(dashboardPeriodProvider);
    if (period != null) return period;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return DateRangeState.custom(
      today.subtract(const Duration(days: 6)),
      today,
    );
  }

  void _openProductsList(
    BuildContext context, {
    ProductStockAlertFilter filter = ProductStockAlertFilter.all,
  }) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ProductsListScreen(initialStockFilter: filter),
      ),
    );
  }

  void _openOrdersList(
    WidgetRef ref,
    BuildContext context, {
    required int tab,
    OrdersListFilters filters = const OrdersListFilters(),
    OrdersListAmountMode amountMode = OrdersListAmountMode.billed,
  }) {
    final notifier = ref.read(ordersListUiProvider.notifier);
    notifier.setTabIndex(tab);
    notifier.setFilters(filters);
    notifier.setAmountMode(amountMode);
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => OrdersListScreen(initialTab: tab),
      ),
    );
  }

  String _getPeriodLabel(
      BuildContext context, DateRangeState range, AppLocalizations l10n) {
    switch (range.type) {
      case DateRangeType.month:
        return AppDateFormatter.formatMonthYear(range.startDate,
            context: context);
      case DateRangeType.quarter:
        final quarter = ((range.startDate.month - 1) ~/ 3) + 1;
        return 'Q$quarter ${range.startDate.year}';
      case DateRangeType.year:
        return '${range.startDate.year}';
      case DateRangeType.custom:
        return '${AppDateFormatter.formatDate(range.startDate, pattern: 'MMM dd')} - ${AppDateFormatter.formatDate(range.endDate, pattern: 'MMM dd')}';
    }
  }

  Widget _buildQuickActions(
      BuildContext context,
      WidgetRef ref,
      AppLocalizations l10n,
      bool isPremium,
      bool reorderMode,
      DashboardWidgetConfig config,
      int layoutIndex) {
    final theme = Theme.of(context);
    final activeCashbook = ref.watch(activeBusinessProvider);
    final activeColor = activeCashbook.color;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            decoration: reorderMode
                ? BoxDecoration(
                    border: Border.all(
                      color: theme.colorScheme.primary.withValues(alpha: 0.3),
                      width: 1.5,
                    ),
                    borderRadius: BorderRadius.circular(24),
                    color: theme.colorScheme.primary.withValues(alpha: 0.05),
                  )
                : null,
            padding:
                reorderMode ? const EdgeInsets.symmetric(vertical: 16) : null,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (reorderMode)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          l10n.quickActions,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon:
                                  const Icon(Icons.grid_view_rounded, size: 20),
                              onPressed: () =>
                                  _showQuickActionSelectionSheetForWidget(
                                context,
                                ref,
                                l10n,
                                theme,
                                config,
                                layoutIndex,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                if (reorderMode) const SizedBox(height: 12),
                // Grid layout for quick actions (responsive)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      // Calculate optimal item width based on available space
                      const double minItemWidth = 100; // Minimum width per item
                      final double availableWidth = constraints.maxWidth;

                      // Calculate how many items can fit
                      int crossAxisCount =
                          (availableWidth / minItemWidth).floor();
                      crossAxisCount =
                          crossAxisCount.clamp(2, 6); // Min 2, Max 6 columns

                      // Calculate actual item width
                      final double itemWidth = availableWidth / crossAxisCount;
                      final double childAspectRatio =
                          itemWidth / 110; // Height is fixed at ~110px

                      return GridView.count(
                        shrinkWrap: true,
                        padding: EdgeInsets.zero,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisCount: crossAxisCount,
                        mainAxisSpacing: 10,
                        crossAxisSpacing: 10,
                        childAspectRatio: childAspectRatio,
                        children: [
                          if (config.quickActionCodes != null &&
                              config.quickActionCodes!.contains('new_sale'))
                            _QuickActionButton(
                              icon: Icons.point_of_sale_rounded,
                              label: l10n.newSale,
                              gradient: AppColors.getPrimaryGradient(
                                  AppColors.incomeColor),
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) =>
                                        const AddOrderScreen(orderType: 'SALE'),
                                  ),
                                );
                              },
                            ),
                          if (config.quickActionCodes != null &&
                              config.quickActionCodes!.contains('new_purchase'))
                            _QuickActionButton(
                              icon: Icons.shopping_cart_outlined,
                              label: l10n.newPurchase,
                              gradient: AppColors.getPrimaryGradient(
                                  AppColors.expenseColor),
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => const AddOrderScreen(
                                        orderType: 'PURCHASE'),
                                  ),
                                );
                              },
                            ),
                          if (config.quickActionCodes != null &&
                              config.quickActionCodes!.contains('products'))
                            _QuickActionButton(
                              icon: Icons.inventory_2_outlined,
                              label: l10n.products,
                              gradient: AppColors.dashboardSectionGradient,
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) =>
                                        const ProductsListScreen(),
                                  ),
                                );
                              },
                            ),
                          if (config.quickActionCodes != null &&
                              config.quickActionCodes!.contains('catalog'))
                            _QuickActionButton(
                              icon: Icons.price_change_outlined,
                              label: l10n.catalogs,
                              gradient: AppColors.getPrimaryGradient(
                                  AppColors.incomeColor),
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) =>
                                        const CatalogsListScreen(),
                                  ),
                                );
                              },
                            ),
                          if (config.quickActionCodes != null &&
                              config.quickActionCodes!.contains('production'))
                            _QuickActionButton(
                              icon: Icons.precision_manufacturing_outlined,
                              label: l10n.productionOrders,
                              gradient: AppColors.getPrimaryGradient(
                                  AppColors.dashboardSectionColor),
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) =>
                                        const ProductionOrdersListScreen(),
                                  ),
                                );
                              },
                            ),
                          if (config.quickActionCodes == null ||
                              config.quickActionCodes!.contains('voice_add'))
                            _QuickActionButton(
                              icon: Icons.mic_none_rounded,
                              label: l10n.voiceAdd,
                              gradient: AppColors.transactionsSectionGradient,
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => VoiceAddScreen(),
                                  ),
                                );
                              },
                            ),
                          if (config.quickActionCodes == null ||
                              config.quickActionCodes!
                                  .contains('add_transaction'))
                            _QuickActionButton(
                              icon: Icons.add,
                              label: l10n.add,
                              gradient: AppColors.transactionsSectionGradient,
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) =>
                                        const AddTransactionScreen(),
                                  ),
                                );
                              },
                            ),
                          if (!Platform.isWindows &&
                              (config.quickActionCodes == null ||
                                  config.quickActionCodes!
                                      .contains('scan_receipt')))
                            _QuickActionButton(
                              icon: Icons.document_scanner_outlined,
                              label: l10n.scan,
                              gradient: AppColors.transactionsSectionGradient,
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => ScanReceiptScreen(),
                                  ),
                                );
                              },
                            ),
                          if (config.quickActionCodes == null ||
                              config.quickActionCodes!.contains('accounts'))
                            _QuickActionButton(
                              icon: Symbols.account_balance,
                              label: l10n.accounts,
                              gradient: AppColors.dashboardSectionGradient,
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) =>
                                        const AccountsScreen(),
                                  ),
                                );
                              },
                            ),
                          if (config.quickActionCodes == null ||
                              config.quickActionCodes!.contains('contacts'))
                            _QuickActionButton(
                              icon: Icons.people_outline_rounded,
                              label: l10n.contacts,
                              gradient: AppColors.getPrimaryGradient(
                                  theme.colorScheme.primary),
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) =>
                                        const ContactsListScreen(),
                                  ),
                                );
                              },
                            ),
                          if (config.quickActionCodes == null ||
                              config.quickActionCodes!.contains('receivables'))
                            _QuickActionButton(
                              icon: Symbols.account_balance_wallet,
                              label: l10n.receivableTag,
                              gradient: AppColors.receivablesSectionGradient,
                              onTap: () => _openOrdersList(
                                ref,
                                context,
                                tab: 0,
                                amountMode: OrdersListAmountMode.outstanding,
                              ),
                            ),
                          if (config.quickActionCodes == null ||
                              config.quickActionCodes!.contains('payables'))
                            _QuickActionButton(
                              icon: Icons.payment_outlined,
                              label: l10n.payables,
                              gradient: AppColors.payablesSectionGradient,
                              onTap: () => _openOrdersList(
                                ref,
                                context,
                                tab: 1,
                                amountMode: OrdersListAmountMode.outstanding,
                              ),
                            ),
                          if (config.quickActionCodes == null ||
                              config.quickActionCodes!.contains('categories'))
                            _QuickActionButton(
                              icon: Icons.category_outlined,
                              label: l10n.categories,
                              gradient: AppColors.getSecondaryGradient(
                                  theme.colorScheme.primary),
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) =>
                                        const CategoriesListScreen(),
                                  ),
                                );
                              },
                            ),
                          if (config.quickActionCodes == null ||
                              config.quickActionCodes!.contains('analytics'))
                            _QuickActionButton(
                              icon: Icons.bar_chart_rounded,
                              label: l10n.analytics,
                              gradient: AppColors.analyticsSectionGradient,
                              showLock: !isPremium,
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) =>
                                        const AnalyticsScreen(),
                                  ),
                                );
                              },
                            ),
                          if (config.quickActionCodes == null ||
                              config.quickActionCodes!.contains('user_guide'))
                            _QuickActionButton(
                              icon: Icons.help_outline_rounded,
                              label: l10n.userGuide,
                              gradient: AppColors.getSecondaryGradient(
                                  theme.colorScheme.secondary),
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) =>
                                        const UserGuideScreen(),
                                  ),
                                );
                              },
                            ),
                          if (config.quickActionCodes == null ||
                              config.quickActionCodes!.contains('app_tour'))
                            _QuickActionButton(
                              icon: Icons.tour_outlined,
                              label: l10n.appTour,
                              gradient:
                                  AppColors.getPrimaryGradient(activeColor),
                              onTap: () {
                                // Start the onboarding screen again
                                ref
                                    .read(onboardingCompletedProvider.notifier)
                                    .setCompleted(false);
                              },
                            ),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }
}

class _QuickActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Gradient gradient;
  final VoidCallback onTap;
  final bool showLock;

  const _QuickActionButton({
    required this.icon,
    required this.label,
    required this.gradient,
    required this.onTap,
    this.showLock = false,
  });

  @override
  Widget build(BuildContext context) {
    return _AnimatedPressScale(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 0),
        decoration: BoxDecoration(
          gradient: gradient.withOpacity(0.2),
          border: Border.all(
              color: gradient.colors.first.withValues(alpha: 0.5), width: 1),
          borderRadius: const BorderRadiusDirectional.only(
            topStart: Radius.circular(20),
            bottomEnd: Radius.circular(20),
          ),
          // Diagonal beveled
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Stack(
              alignment: Alignment.topRight,
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    border: Border.all(
                        color: gradient.colors.first.withValues(alpha: 0.8),
                        width: 1),
                    color: gradient.colors.first.withValues(alpha: 0.2 / 1.0),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, size: 24),
                ),
                if (showLock)
                  const Positioned(
                    top: 0,
                    right: 0,
                    child: Icon(Icons.lock, size: 12, color: Colors.white),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 14,
                letterSpacing: 0.5,
                shadows: [
                  Shadow(
                    color: Colors.black26,
                    offset: Offset(0, 1),
                    blurRadius: 2,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Helper widget for press & scale micro-animation
class _AnimatedPressScale extends StatefulWidget {
  final Widget child;
  final VoidCallback onTap;

  const _AnimatedPressScale({required this.child, required this.onTap});

  @override
  State<_AnimatedPressScale> createState() => _AnimatedPressScaleState();
}

class _AnimatedPressScaleState extends State<_AnimatedPressScale>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 100),
      lowerBound: 0.0,
      upperBound: 0.05,
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.95).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => _controller.forward(),
      onTapUp: (_) => _controller.reverse(),
      onTapCancel: () => _controller.reverse(),
      onTap: widget.onTap,
      child: ScaleTransition(
        scale: _scaleAnimation,
        child: widget.child,
      ),
    );
  }
}

/// Horizontally-scrollable trend chart for Sales/Purchases Summary.
///
/// Splits [data] into one mini bar chart per calendar month (so a quarter
/// shows 3 month-labeled charts, a year shows 12, and a custom range
/// crossing a month boundary — e.g. 15 Apr - 3 May — shows 2 partial ones)
/// laid out side by side. Centered when everything fits the available
/// width; scrolls horizontally otherwise.
///
/// Each bar is tinted by weekday (same 7-day color cycle regardless of
/// chart size), and each month block's background is tinted with that
/// month's accent color — the same per-month palette used for date chips
/// on the Transactions list — so months stay visually distinct even when
/// several are shown side by side.
class _PeriodBarChart extends StatefulWidget {
  final List<DailyOrderTotal> data;
  final Color color;
  final AppLocalizations l10n;
  final dynamic currency;
  final String? dateFormat;
  final IconData detailsIcon;
  final ValueChanged<DateTime> onShowDayDetails;

  const _PeriodBarChart({
    super.key,
    required this.data,
    required this.color,
    required this.l10n,
    required this.currency,
    required this.detailsIcon,
    required this.onShowDayDetails,
    this.dateFormat,
  });

  @override
  State<_PeriodBarChart> createState() => _PeriodBarChartState();
}

class _PeriodBarChartState extends State<_PeriodBarChart> {
  DateTime? _selectedDate;
  final ScrollController _scrollController = ScrollController();
  double _viewportWidth = 0;

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant _PeriodBarChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.data.length != widget.data.length ||
        (widget.data.isNotEmpty &&
            oldWidget.data.isNotEmpty &&
            (oldWidget.data.first.date != widget.data.first.date ||
                oldWidget.data.last.date != widget.data.last.date))) {
      _selectedDate = null;
    }
  }

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  bool _dayHasData(DailyOrderTotal day) =>
      day.count > 0 || day.total.abs() > 0.001;

  void _selectDay(DailyOrderTotal day) {
    setState(() {
      if (_selectedDate != null && _sameDay(_selectedDate!, day.date)) {
        _selectedDate = null;
      } else {
        _selectedDate = day.date;
      }
    });
    _scrollSelectedIntoView();
  }

  void _moveSelection(int direction) {
    final dataDays = [
      for (final day in widget.data)
        if (_dayHasData(day)) day,
    ];
    if (dataDays.isEmpty) return;

    final selected = _selectedDate;
    final DailyOrderTotal next;
    if (selected == null) {
      next = direction > 0 ? dataDays.first : dataDays.last;
    } else {
      final currentPos = dataDays.indexWhere((d) => _sameDay(d.date, selected));
      if (currentPos == -1) {
        next = direction > 0 ? dataDays.first : dataDays.last;
      } else {
        var nextPos = currentPos + direction;
        if (nextPos < 0) nextPos = dataDays.length - 1;
        if (nextPos >= dataDays.length) nextPos = 0;
        next = dataDays[nextPos];
      }
    }
    setState(() => _selectedDate = next.date);
    _scrollSelectedIntoView();
  }

  double _offsetForDate(DateTime date) {
    const spacing = 16.0;
    var offset = 0.0;
    final monthGroups = <List<DailyOrderTotal>>[];
    for (final d in widget.data) {
      if (monthGroups.isEmpty ||
          monthGroups.last.last.date.year != d.date.year ||
          monthGroups.last.last.date.month != d.date.month) {
        monthGroups.add([d]);
      } else {
        monthGroups.last.add(d);
      }
    }
    for (var i = 0; i < monthGroups.length; i++) {
      if (i > 0) offset += spacing;
      final days = monthGroups[i];
      final isWeekLike = days.length <= 7;
      final groupWidth = (isWeekLike ? 14.0 : 8.0) + (isWeekLike ? 10.0 : 6.0);
      for (var j = 0; j < days.length; j++) {
        if (_sameDay(days[j].date, date)) {
          return offset + j * groupWidth + groupWidth / 2;
        }
      }
      offset += _MonthBarChartBlock.widthFor(days);
    }
    return offset;
  }

  void _scrollSelectedIntoView() {
    final selected = _selectedDate;
    if (selected == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      final center = _offsetForDate(selected);
      final target = (center - _viewportWidth / 2)
          .clamp(0.0, _scrollController.position.maxScrollExtent);
      _scrollController.animateTo(
        target,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
      );
    });
  }

  DailyOrderTotal? get _selectedDay {
    final selected = _selectedDate;
    if (selected == null) return null;
    for (final day in widget.data) {
      if (_sameDay(day.date, selected)) return day;
    }
    return null;
  }

  double get _runningTotal {
    final selected = _selectedDate;
    if (selected == null) return 0;
    var total = 0.0;
    for (final day in widget.data) {
      total += day.total;
      if (_sameDay(day.date, selected)) break;
    }
    return total;
  }

  @override
  Widget build(BuildContext context) {
    if (widget.data.isEmpty) return const SizedBox.shrink();

    final monthGroups = <List<DailyOrderTotal>>[];
    for (final d in widget.data) {
      if (monthGroups.isEmpty ||
          monthGroups.last.last.date.year != d.date.year ||
          monthGroups.last.last.date.month != d.date.month) {
        monthGroups.add([d]);
      } else {
        monthGroups.last.add(d);
      }
    }
    final isSingleGroup = monthGroups.length == 1;
    const spacing = 16.0;
    final selectedDay = _selectedDay;
    final theme = Theme.of(context);

    final blocks = <Widget>[];
    var totalWidth = 0.0;
    for (var i = 0; i < monthGroups.length; i++) {
      if (i > 0) {
        blocks.add(const SizedBox(width: spacing));
        totalWidth += spacing;
      }
      final days = monthGroups[i];
      totalWidth += _MonthBarChartBlock.widthFor(days);
      blocks.add(_MonthBarChartBlock(
        days: days,
        color: widget.color,
        showLabel: !isSingleGroup,
        selectedDate: _selectedDate,
        onDayTap: _selectDay,
      ));
    }

    return TapRegion(
      onTapOutside: (_) {
        if (_selectedDate != null) {
          setState(() => _selectedDate = null);
        }
      },
      child: LayoutBuilder(
        builder: (context, constraints) {
          _viewportWidth = constraints.maxWidth;
          final row = Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: blocks,
          );
          final chart = totalWidth <= constraints.maxWidth
              ? Align(alignment: Alignment.topCenter, child: row)
              : SingleChildScrollView(
                  controller: _scrollController,
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  child: row,
                );
          final isRtl = Directionality.of(context) == TextDirection.rtl;
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  chart,
                  Positioned(
                    top: isSingleGroup ? 2 : 18,
                    left: 8,
                    right: 8,
                    child: IgnorePointer(
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 220),
                        switchInCurve: Curves.easeOutCubic,
                        switchOutCurve: Curves.easeInCubic,
                        transitionBuilder: (child, animation) {
                          final offset = Tween<Offset>(
                            begin: const Offset(0, -0.08),
                            end: Offset.zero,
                          ).animate(animation);
                          return FadeTransition(
                            opacity: animation,
                            child: SlideTransition(
                              position: offset,
                              child: child,
                            ),
                          );
                        },
                        child: selectedDay == null
                            ? const SizedBox.shrink(
                                key: ValueKey('trade-summary-day-empty'),
                              )
                            : Align(
                                alignment: Alignment.topCenter,
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    maxWidth: 276,
                                  ),
                                  child: _TradeDaySummary(
                                    key: ValueKey(selectedDay.date),
                                    day: selectedDay,
                                    runningTotal: _runningTotal,
                                    theme: theme,
                                    l10n: widget.l10n,
                                    currency: widget.currency,
                                    color: widget.color,
                                    dateFormat: widget.dateFormat,
                                  ),
                                ),
                              ),
                      ),
                    ),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 2, 8, 0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton.filled(
                      key: const ValueKey('trade-summary-day-details'),
                      onPressed: _selectedDate == null
                          ? null
                          : () {
                              final day = _selectedDate!;
                              widget.onShowDayDetails(
                                DateTime(day.year, day.month, day.day),
                              );
                            },
                      tooltip: widget.l10n.showDetails,
                      icon: Icon(widget.detailsIcon, size: 18),
                      style: IconButton.styleFrom(
                        backgroundColor: _selectedDate == null
                            ? theme.colorScheme.onSurface
                                .withValues(alpha: 0.08)
                            : widget.color,
                        foregroundColor: _selectedDate == null
                            ? theme.colorScheme.onSurface
                                .withValues(alpha: 0.35)
                            : Colors.white,
                        disabledBackgroundColor:
                            theme.colorScheme.onSurface.withValues(alpha: 0.08),
                        disabledForegroundColor:
                            theme.colorScheme.onSurface.withValues(alpha: 0.35),
                        padding: const EdgeInsets.all(8),
                        minimumSize: const Size(36, 36),
                      ),
                    ),
                    Row(
                      children: [
                        IconButton(
                          key: const ValueKey('trade-summary-prev-day'),
                          onPressed: () => _moveSelection(isRtl ? 1 : -1),
                          icon: const Icon(Icons.arrow_back_ios_new, size: 18),
                          style: IconButton.styleFrom(
                            foregroundColor: theme.colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton(
                          key: const ValueKey('trade-summary-next-day'),
                          onPressed: () => _moveSelection(isRtl ? -1 : 1),
                          icon: const Icon(Icons.arrow_forward_ios, size: 18),
                          style: IconButton.styleFrom(
                            foregroundColor: theme.colorScheme.onSurface,
                          ),
                        ),
                      ],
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
}

class _TradeDaySummary extends StatelessWidget {
  final DailyOrderTotal day;
  final double runningTotal;
  final ThemeData theme;
  final AppLocalizations l10n;
  final dynamic currency;
  final Color color;
  final String? dateFormat;

  const _TradeDaySummary({
    super.key,
    required this.day,
    required this.runningTotal,
    required this.theme,
    required this.l10n,
    required this.currency,
    required this.color,
    this.dateFormat,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = theme.brightness == Brightness.dark;
    final fill = isDark ? Color.lerp(color, Colors.black, 0.62)! : Colors.white;
    final titleColor = isDark ? Colors.white : Colors.black87;
    final labelColor =
        isDark ? Colors.white.withValues(alpha: 0.72) : Colors.black54;
    final countColor = isDark ? Colors.white : Colors.black87;
    final amountColor = isDark ? Color.lerp(color, Colors.white, 0.28)! : color;

    Widget stat(String label, String value, {bool emphasize = false}) {
      return Expanded(
        child: Column(
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                maxLines: 1,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: labelColor,
                  fontWeight: FontWeight.w600,
                  fontSize: 10,
                ),
              ),
            ),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value,
                maxLines: 1,
                textDirection: TextDirection.ltr,
                style: TextStyle(
                  color: emphasize ? amountColor : countColor,
                  fontWeight: FontWeight.w800,
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ),
      );
    }

    final amount = currency != null
        ? AmountFormatter.formatWithCurrency(day.total, currency)
        : day.total.toStringAsFixed(2);
    final running = currency != null
        ? AmountFormatter.formatWithCurrency(runningTotal, currency)
        : runningTotal.toStringAsFixed(2);

    final radius = BorderRadius.circular(12);
    final card = Material(
      color: fill,
      elevation: isDark ? 0 : 8,
      shadowColor: Colors.black.withValues(alpha: 0.35),
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: isDark
            ? BorderSide(color: color.withValues(alpha: 0.55))
            : BorderSide.none,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              AppDateFormatter.formatDate(day.date, pattern: dateFormat),
              style: theme.textTheme.titleSmall?.copyWith(
                color: titleColor,
                fontWeight: FontWeight.w800,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                stat(l10n.orders, '${day.count}'),
                stat(l10n.dayTotal, amount, emphasize: true),
                stat(l10n.runningTotal, running, emphasize: true),
              ],
            ),
          ],
        ),
      ),
    );

    if (!isDark) return card;

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color:
                Color.lerp(Colors.white, color, 0.28)!.withValues(alpha: 0.38),
            blurRadius: 18,
            spreadRadius: 0.4,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: card,
    );
  }
}

class _MonthBarChartBlock extends StatelessWidget {
  final List<DailyOrderTotal> days;
  final Color color;
  final bool showLabel;
  final DateTime? selectedDate;
  final ValueChanged<DailyOrderTotal> onDayTap;

  const _MonthBarChartBlock({
    required this.days,
    required this.color,
    required this.showLabel,
    required this.selectedDate,
    required this.onDayTap,
  });

  static bool _isWeekLike(List<DailyOrderTotal> days) => days.length <= 7;

  static double widthFor(List<DailyOrderTotal> days) {
    final isWeekLike = _isWeekLike(days);
    final barWidth = isWeekLike ? 14.0 : 8.0;
    final groupWidth = barWidth + (isWeekLike ? 10.0 : 6.0);
    return (days.length * groupWidth).clamp(60.0, 2000.0);
  }

  /// Bar color cycles by weekday (Mon..Sun) — same 7-color treatment no
  /// matter how many days the chart covers — so e.g. every Friday reads the
  /// same shade across the whole row.
  static Color _weekdayVariant(Color base, int weekday) {
    const shifts = [0.0, -0.18, 0.24, -0.32, 0.14, -0.10, 0.32];
    final shift = shifts[(weekday - 1).clamp(0, 6)];
    return shift >= 0
        ? Color.lerp(base, Colors.white, shift)!
        : Color.lerp(base, Colors.black, -shift)!;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final maxVal =
        days.map((d) => d.total).fold<double>(0, (m, v) => v > m ? v : m);
    final maxY = maxVal <= 0 ? 1.0 : maxVal * 1.2;
    // A short (<=7 day) chart — i.e. the trailing-7-days fallback — gets
    // wider bars. A month-length chart gets narrower bars labeled by date
    // number, since there isn't room to label every single day: every 7th
    // day gets its number, the rest get a small tick mark underneath (like
    // inch-tape marks) so the row still reads as "one mark per day" without
    // turning into a wall of digits.
    final isWeekLike = _isWeekLike(days);
    final barWidth = isWeekLike ? 14.0 : 8.0;
    final chartWidth = widthFor(days);
    const labelStep = 7;
    // Background tinted with this month's accent — the same per-month
    // palette used for date chips on the Transactions list — so each
    // month (single or side-by-side) stays visually distinct.
    final monthAccent = AppColors.monthChipAccent(days.first.date.month);
    // Tape-measure tick marks follow the same month accent as the
    // background tint/border, instead of the sale/purchase color — and the
    // same opacity as the block's outline, so they read as one consistent
    // "weight" of line.
    final tickColor = monthAccent.withValues(alpha: isDark ? 0.3 : 0.2);
    final backgroundTint = Color.alphaBlend(
      monthAccent.withValues(alpha: 0.03),
      theme.cardColor,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (showLabel)
          Padding(
            padding: const EdgeInsets.only(bottom: 4, left: 2),
            child: Text(
              AppDateFormatter.formatDate(days.first.date, pattern: 'MMM yyyy'),
              style: theme.textTheme.labelSmall?.copyWith(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: monthAccent,
              ),
            ),
          ),
        Container(
          padding: const EdgeInsets.fromLTRB(4, 6, 4, 0),
          decoration: BoxDecoration(
            color: backgroundTint,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: monthAccent.withValues(alpha: isDark ? 0.3 : 0.2),
              width: 1,
            ),
          ),
          child: SizedBox(
            width: chartWidth.toDouble(),
            height: 248,
            child: BarChart(
              BarChartData(
                alignment: BarChartAlignment.spaceAround,
                maxY: maxY,
                minY: 0,
                // Thin vertical ticks through the chart, like inch-tape marks.
                gridData: FlGridData(
                  show: true,
                  drawHorizontalLine: false,
                  drawVerticalLine: true,
                  verticalInterval: 1,
                  getDrawingVerticalLine: (value) => FlLine(
                      color: tickColor.withValues(alpha: 0.15), strokeWidth: 1),
                ),
                borderData: FlBorderData(show: false),
                barTouchData: BarTouchData(
                  enabled: true,
                  handleBuiltInTouches: false,
                  touchExtraThreshold: const EdgeInsets.all(10),
                  touchCallback: (event, response) {
                    if (event is! FlTapUpEvent) return;
                    final index = response?.spot?.touchedBarGroupIndex;
                    if (index == null || index < 0 || index >= days.length) {
                      return;
                    }
                    onDayTap(days[index]);
                  },
                ),
                titlesData: FlTitlesData(
                  show: true,
                  leftTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 22,
                      getTitlesWidget: (value, meta) {
                        final index = value.toInt();
                        if (index < 0 || index >= days.length) {
                          return const SizedBox.shrink();
                        }
                        Widget label;
                        if (isWeekLike) {
                          final weekday = AppDateFormatter.formatDate(
                              days[index].date,
                              pattern: 'E');
                          final text =
                              weekday.isNotEmpty ? weekday.substring(0, 1) : '';
                          label = Text(
                            text,
                            style: theme.textTheme.labelSmall?.copyWith(
                              fontSize: 9,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          );
                        } else if (index % labelStep == 0) {
                          label = Text(
                            '${days[index].date.day}',
                            style: theme.textTheme.labelSmall?.copyWith(
                              fontSize: 8,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          );
                        } else {
                          label = Container(
                            width: 1,
                            height: 6,
                            color: tickColor,
                          );
                        }
                        return SideTitleWidget(
                          meta: meta,
                          space: 4,
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () => onDayTap(days[index]),
                            child: label,
                          ),
                        );
                      },
                    ),
                  ),
                ),
                barGroups: days.asMap().entries.map((e) {
                  final selected = selectedDate != null &&
                      selectedDate!.year == e.value.date.year &&
                      selectedDate!.month == e.value.date.month &&
                      selectedDate!.day == e.value.date.day;
                  final dimOthers = selectedDate != null && !selected;
                  final base = e.value.total > 0
                      ? _weekdayVariant(color, e.value.date.weekday)
                      : color.withValues(alpha: 0.15);
                  return BarChartGroupData(
                    x: e.key,
                    barRods: [
                      BarChartRodData(
                        toY: e.value.total,
                        color: dimOthers ? base.withValues(alpha: 0.35) : base,
                        width: selected ? barWidth + 2 : barWidth,
                        borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(3)),
                      ),
                    ],
                  );
                }).toList(),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Donut + legend: counts of **products** by stock health (not quantities).
class _StockHealthDonut extends StatelessWidget {
  final DashboardStockBreakdown breakdown;
  final AppLocalizations l10n;
  final ThemeData theme;

  const _StockHealthDonut({
    required this.breakdown,
    required this.l10n,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    if (breakdown.total == 0) return const SizedBox.shrink();

    final sections = <PieChartSectionData>[
      if (breakdown.healthy > 0)
        PieChartSectionData(
          value: breakdown.healthy.toDouble(),
          color: AppColors.incomeColor,
          title: '',
          radius: 14,
        ),
      if (breakdown.low > 0)
        PieChartSectionData(
          value: breakdown.low.toDouble(),
          color: AppColors.warning,
          title: '',
          radius: 14,
        ),
      if (breakdown.outOfStock > 0)
        PieChartSectionData(
          value: breakdown.outOfStock.toDouble(),
          color: AppColors.expenseColor,
          title: '',
          radius: 14,
        ),
    ];

    Widget legendRow(Color color, String label, int count) {
      if (count == 0) return const SizedBox.shrink();
      return Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Row(
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                label,
                style: theme.textTheme.labelSmall?.copyWith(
                    fontSize: 10, color: theme.colorScheme.onSurfaceVariant),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Text(
              '$count',
              style: theme.textTheme.labelSmall?.copyWith(
                fontSize: 10,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.productStockHealth,
          style: theme.textTheme.labelSmall?.copyWith(
            fontSize: 10,
            fontWeight: FontWeight.w600,
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            SizedBox(
              width: 56,
              height: 56,
              child: PieChart(
                PieChartData(
                  sections: sections,
                  centerSpaceRadius: 14,
                  sectionsSpace: 2,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  legendRow(AppColors.incomeColor, l10n.healthyStock,
                      breakdown.healthy),
                  legendRow(
                      AppColors.warning, l10n.lowStockProducts, breakdown.low),
                  legendRow(AppColors.expenseColor, l10n.outOfStockProducts,
                      breakdown.outOfStock),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}

String? _profitTrendMarginPercent(double profit, double revenue) {
  if (revenue.abs() < 0.001) return null;
  return '${((profit / revenue) * 100).toStringAsFixed(1)}%';
}

/// Monthly P&L bars. Tap a month to keep a summary card open, same
/// selection pattern as the Income / Expense trend charts.
class _ProfitTrendChart extends StatefulWidget {
  final List<GrossProfitTrend> trends;
  final ThemeData theme;
  final AppLocalizations l10n;
  final dynamic currency;
  final double maxY;

  const _ProfitTrendChart({
    super.key,
    required this.trends,
    required this.theme,
    required this.l10n,
    required this.currency,
    required this.maxY,
  });

  @override
  State<_ProfitTrendChart> createState() => _ProfitTrendChartState();
}

class _ProfitTrendChartState extends State<_ProfitTrendChart> {
  int? _selectedIndex;

  @override
  void didUpdateWidget(covariant _ProfitTrendChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.trends.length != widget.trends.length ||
        (widget.trends.isNotEmpty &&
            oldWidget.trends.isNotEmpty &&
            oldWidget.trends.first.month != widget.trends.first.month)) {
      _selectedIndex = null;
    } else if (_selectedIndex != null &&
        _selectedIndex! >= widget.trends.length) {
      _selectedIndex = null;
    }
  }

  bool _monthHasData(GrossProfitTrend trend) =>
      trend.revenue.abs() > 0.001 || trend.cogs.abs() > 0.001;

  void _selectIndex(int index) {
    if (index < 0 || index >= widget.trends.length) return;
    setState(() {
      _selectedIndex = _selectedIndex == index ? null : index;
    });
  }

  void _moveSelection(int direction) {
    final dataIndices = <int>[
      for (var i = 0; i < widget.trends.length; i++)
        if (_monthHasData(widget.trends[i])) i,
    ];
    if (dataIndices.isEmpty) return;

    final int newIndex;
    if (_selectedIndex == null) {
      newIndex = direction > 0 ? dataIndices.first : dataIndices.last;
    } else {
      final currentPos = dataIndices.indexOf(_selectedIndex!);
      if (currentPos == -1) {
        newIndex = direction > 0 ? dataIndices.first : dataIndices.last;
      } else {
        var nextPos = currentPos + direction;
        if (nextPos < 0) nextPos = dataIndices.length - 1;
        if (nextPos >= dataIndices.length) nextPos = 0;
        newIndex = dataIndices[nextPos];
      }
    }
    setState(() => _selectedIndex = newIndex);
  }

  @override
  Widget build(BuildContext context) {
    final selected = (_selectedIndex != null &&
            _selectedIndex! >= 0 &&
            _selectedIndex! < widget.trends.length)
        ? widget.trends[_selectedIndex!]
        : null;
    final isRtl = Directionality.of(context) == TextDirection.rtl;

    return TapRegion(
      onTapOutside: (_) {
        if (_selectedIndex != null) {
          setState(() => _selectedIndex = null);
        }
      },
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _profitTrendLegendDot(
                  Colors.white.withValues(alpha: 0.92),
                  widget.l10n.periodRevenue,
                ),
                const SizedBox(width: 12),
                _profitTrendLegendDot(
                  Colors.white.withValues(alpha: 0.45),
                  widget.l10n.periodCogs,
                ),
              ],
            ),
            const SizedBox(height: 6),
            SizedBox(
              height: 188,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(
                    child: widget.trends.length <= 6
                        ? BarChart(_chartData())
                        : SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: SizedBox(
                              width: widget.trends.length * 48.0,
                              child: BarChart(_chartData()),
                            ),
                          ),
                  ),
                  Positioned(
                    top: 2,
                    left: 4,
                    right: 4,
                    child: IgnorePointer(
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 220),
                        switchInCurve: Curves.easeOutCubic,
                        switchOutCurve: Curves.easeInCubic,
                        transitionBuilder: (child, animation) {
                          final offset = Tween<Offset>(
                            begin: const Offset(0, -0.08),
                            end: Offset.zero,
                          ).animate(animation);
                          return FadeTransition(
                            opacity: animation,
                            child: SlideTransition(
                              position: offset,
                              child: child,
                            ),
                          );
                        },
                        child: selected == null
                            ? const SizedBox.shrink(
                                key: ValueKey('profit-trend-summary-empty'),
                              )
                            : Align(
                                alignment: Alignment.topCenter,
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    maxWidth: 276,
                                  ),
                                  child: _ProfitTrendMonthSummary(
                                    key: ValueKey(selected.month),
                                    trend: selected,
                                    theme: widget.theme,
                                    l10n: widget.l10n,
                                    currency: widget.currency,
                                  ),
                                ),
                              ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  IconButton(
                    onPressed: () => _moveSelection(isRtl ? 1 : -1),
                    icon: const Icon(Icons.arrow_back_ios_new, size: 18),
                    style: IconButton.styleFrom(
                      foregroundColor: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    onPressed: () => _moveSelection(isRtl ? -1 : 1),
                    icon: const Icon(Icons.arrow_forward_ios, size: 18),
                    style: IconButton.styleFrom(
                      foregroundColor: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  BarChartData _chartData() {
    return BarChartData(
      alignment: BarChartAlignment.spaceAround,
      maxY: widget.maxY * 1.15,
      barTouchData: BarTouchData(
        handleBuiltInTouches: false,
        touchCallback: (FlTouchEvent event, BarTouchResponse? response) {
          if (event is! FlTapUpEvent) return;
          final index = response?.spot?.touchedBarGroupIndex;
          if (index == null) return;
          _selectIndex(index);
        },
      ),
      titlesData: FlTitlesData(
        show: true,
        bottomTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 22,
            getTitlesWidget: (value, meta) {
              final index = value.toInt();
              if (index < 0 || index >= widget.trends.length) {
                return const SizedBox.shrink();
              }
              final isSelected = _selectedIndex == index;
              return SideTitleWidget(
                meta: meta,
                space: 4,
                child: GestureDetector(
                  onTap: () => _selectIndex(index),
                  child: Text(
                    AppDateFormatter.formatMonth(
                      widget.trends[index].month,
                      context: context,
                    ),
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight:
                          isSelected ? FontWeight.bold : FontWeight.normal,
                      color: Colors.white.withValues(
                        alpha: isSelected ? 1 : 0.8,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        leftTitles: const AxisTitles(
          sideTitles: SideTitles(showTitles: false),
        ),
        topTitles: const AxisTitles(
          sideTitles: SideTitles(showTitles: false),
        ),
        rightTitles: const AxisTitles(
          sideTitles: SideTitles(showTitles: false),
        ),
      ),
      gridData: const FlGridData(show: false),
      borderData: FlBorderData(show: false),
      barGroups: widget.trends.asMap().entries.map((entry) {
        final data = entry.value;
        final isSelected = _selectedIndex == entry.key;
        final dimOthers = _selectedIndex != null && !isSelected;
        Color barColor(double alpha) => Colors.white.withValues(
              alpha: dimOthers ? alpha * 0.4 : alpha,
            );
        return BarChartGroupData(
          x: entry.key,
          barsSpace: 2,
          barRods: [
            BarChartRodData(
              toY: data.revenue,
              width: isSelected ? 10 : 8,
              color: barColor(0.92),
              borderRadius: BorderRadius.circular(3),
            ),
            BarChartRodData(
              toY: data.cogs,
              width: isSelected ? 10 : 8,
              color: barColor(0.45),
              borderRadius: BorderRadius.circular(3),
            ),
          ],
        );
      }).toList(),
    );
  }

  Widget _profitTrendLegendDot(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.88),
            fontSize: 10,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _ProfitTrendMonthSummary extends StatelessWidget {
  final GrossProfitTrend trend;
  final ThemeData theme;
  final AppLocalizations l10n;
  final dynamic currency;

  const _ProfitTrendMonthSummary({
    super.key,
    required this.trend,
    required this.theme,
    required this.l10n,
    required this.currency,
  });

  @override
  Widget build(BuildContext context) {
    final profit = trend.grossProfit;
    final percent = _profitTrendMarginPercent(profit, trend.revenue);
    final profitLabel =
        profit >= 0 ? l10n.categoryGrossProfit : l10n.categoryGrossLoss;
    final profitColor =
        profit >= 0 ? AppColors.incomeColor : AppColors.expenseColor;

    Widget stat(String label, String value, Color color, {String? extra}) {
      return Expanded(
        child: Column(
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                maxLines: 1,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: Colors.black54,
                  fontWeight: FontWeight.w600,
                  fontSize: 10,
                ),
              ),
            ),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value,
                maxLines: 1,
                textDirection: TextDirection.ltr,
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.w800,
                  fontSize: 12,
                ),
              ),
            ),
            if (extra != null)
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  extra,
                  maxLines: 1,
                  textDirection: TextDirection.ltr,
                  style: TextStyle(
                    color: color.withValues(alpha: 0.85),
                    fontWeight: FontWeight.w600,
                    fontSize: 10,
                  ),
                ),
              ),
          ],
        ),
      );
    }

    return Material(
      color: Colors.white,
      elevation: 8,
      shadowColor: Colors.black.withValues(alpha: 0.35),
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              AppDateFormatter.formatMonthYear(trend.month, context: context),
              style: theme.textTheme.titleSmall?.copyWith(
                color: Colors.black87,
                fontWeight: FontWeight.w800,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                stat(
                  l10n.periodRevenue,
                  AmountFormatter.formatWithCurrency(trend.revenue, currency),
                  AppColors.incomeColor,
                ),
                stat(
                  l10n.periodCogs,
                  AmountFormatter.formatWithCurrency(trend.cogs, currency),
                  AppColors.expenseColor,
                ),
                stat(
                  profitLabel,
                  AmountFormatter.formatWithCurrency(profit.abs(), currency),
                  profitColor,
                  extra: percent,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _IncomeExpenseTrendChart extends StatefulWidget {
  final List<DailyNetAmount> data;
  final ThemeData theme;
  final AppLocalizations l10n;
  final double budget;
  final Color color;
  final String symbol;
  final int decimals;
  final String? dateFormat;
  // Tooltip row labels — default to the Income/Expense wording
  // ("Transactions" / "Net Balance" / "Total Balance"); other callers
  // (e.g. the Sales/Purchases Trend widgets) override these since "order
  // count" / "day total" / "running total" read more naturally there.
  final String? countLabel;
  final String? dailyAmountLabel;
  final String? cumulativeAmountLabel;

  /// When set, day details open the transaction list filtered to this type
  /// (`INCOME` / `EXPENSE`, including cash-in / cash-out aliases).
  final String? transactionFilterType;
  final List<String>? tagUuids;

  /// When set, day details open this callback instead of the transaction list.
  /// Sales/Purchases Trend widgets use it to open that day's orders.
  final ValueChanged<DateTime>? onShowDayDetails;

  /// Icon for the day-details button. Defaults to the transaction receipt icon.
  final IconData? detailsIcon;

  const _IncomeExpenseTrendChart({
    required this.data,
    required this.theme,
    required this.l10n,
    required this.budget,
    required this.color,
    required this.symbol,
    required this.decimals,
    this.dateFormat,
    this.countLabel,
    this.dailyAmountLabel,
    this.cumulativeAmountLabel,
    this.transactionFilterType,
    this.tagUuids,
    this.onShowDayDetails,
    this.detailsIcon,
  });

  @override
  State<_IncomeExpenseTrendChart> createState() =>
      _IncomeExpenseTrendChartState();
}

class _IncomeExpenseTrendChartState extends State<_IncomeExpenseTrendChart> {
  int? _touchedIndex;

  void _moveSelection(int direction) {
    // direction: -1 for left (previous), 1 for right (next)
    final dataIndices = <int>[];
    for (int i = 0; i < widget.data.length; i++) {
      if (widget.data[i].hasData) {
        dataIndices.add(i);
      }
    }

    if (dataIndices.isEmpty) return;

    int newIndex;
    if (_touchedIndex == null) {
      // If nothing selected, select first or last based on direction
      newIndex = direction > 0 ? dataIndices.first : dataIndices.last;
    } else {
      int currentPos = dataIndices.indexOf(_touchedIndex!);
      if (currentPos == -1) {
        // Fallback if current index somehow not in dataIndices
        newIndex = direction > 0 ? dataIndices.first : dataIndices.last;
      } else {
        // Move to next/previous and wrap around
        int nextPos = currentPos + direction;
        if (nextPos < 0) {
          nextPos = dataIndices.length - 1;
        } else if (nextPos >= dataIndices.length) {
          nextPos = 0;
        }
        newIndex = dataIndices[nextPos];
      }
    }

    setState(() {
      _touchedIndex = newIndex;
    });
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    // Grid/axis labels always span the full requested range (month/year/
    // custom), but the line itself only extends through today — a future
    // day only joins the line if it already has real data (e.g. a
    // forward-dated order/transaction), so an otherwise-empty future
    // doesn't draw a flat, misleading line all the way to the period end.
    final plotIndices = <int>[];
    for (int i = 0; i < widget.data.length; i++) {
      final d = widget.data[i];
      final dayOnly = DateTime(d.date.year, d.date.month, d.date.day);
      if (!dayOnly.isAfter(today) || d.hasData) {
        plotIndices.add(i);
      }
    }

    final spots = plotIndices
        .map((i) => FlSpot(i.toDouble(), widget.data[i].netAmount))
        .toList();
    final totalCount = widget.data.length;

    double minY = spots.isNotEmpty ? spots.map((s) => s.y).reduce(min) : 0;
    double maxY = spots.isNotEmpty ? spots.map((s) => s.y).reduce(max) : 10;

    if (widget.budget > 0) {
      minY = min(minY, widget.budget);
      maxY = max(maxY, widget.budget);
    }

    final yRange = maxY - minY;
    final yPadding = yRange == 0 ? 10.0 : yRange * 0.15;
    minY -= yPadding;
    maxY += yPadding;

    final barData = LineChartBarData(
      spots: spots,
      isCurved: false,
      color: Colors.white,
      barWidth: 1,
      isStrokeCapRound: true,
      dotData: FlDotData(
        show: true,
        getDotPainter: (spot, percent, barData, index) {
          // `index` is the dot's position within this bar's (possibly
          // filtered) spots list, not its day index — read the day index
          // back from the spot's x value instead.
          final dayIndex = spot.x.toInt();
          final isSelected = dayIndex == _touchedIndex;
          final hasData = widget.data[dayIndex].hasData;
          return FlDotCirclePainter(
            radius: isSelected ? 4.5 : (hasData ? 1.5 : 0),
            color:
                isSelected ? Colors.white : Colors.white.withValues(alpha: 0.8),
            strokeWidth: isSelected ? 2 : 0,
            strokeColor: widget.color,
          );
        },
      ),
      belowBarData: BarAreaData(
        show: true,
        gradient: LinearGradient(
          colors: [
            Colors.white.withValues(alpha: 0.3),
            Colors.white.withValues(alpha: 0.0),
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
    );

    final isRtl = Directionality.of(context) == TextDirection.rtl;

    return TapRegion(
      onTapOutside: (event) {
        if (_touchedIndex != null) {
          setState(() {
            _touchedIndex = null;
          });
        }
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          LayoutBuilder(builder: (context, constraints) {
            return Container(
              height: 220,
              padding: const EdgeInsets.fromLTRB(12, 24, 24, 12),
              child: LineChart(
                LineChartData(
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: true,
                    horizontalInterval: yRange > 0 ? yRange / 4 : 1,
                    verticalInterval: totalCount > 1 ? (totalCount - 1) / 4 : 1,
                    getDrawingHorizontalLine: (value) {
                      return FlLine(
                        color: Colors.white.withValues(alpha: 0.1),
                        strokeWidth: 1,
                      );
                    },
                    getDrawingVerticalLine: (value) {
                      return FlLine(
                        color: Colors.white.withValues(alpha: 0.1),
                        strokeWidth: 1,
                      );
                    },
                  ),
                  titlesData: FlTitlesData(
                    show: true,
                    rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 24,
                        interval: totalCount > 1 ? (totalCount - 1) / 3 : 1,
                        getTitlesWidget: (value, meta) {
                          final index = value.toInt();
                          if (index < 0 || index >= widget.data.length) {
                            return const SizedBox.shrink();
                          }
                          final date = widget.data[index].date;
                          return Padding(
                            padding: const EdgeInsets.only(top: 8.0),
                            child: Text(
                              AppDateFormatter.formatDate(date,
                                  pattern: 'dd/MM'),
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.7),
                                fontSize: 9,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        interval: yRange > 0 ? yRange / 3 : 1,
                        reservedSize: 42,
                        getTitlesWidget: (value, meta) {
                          return Text(
                            AmountFormatter.formatCompactAmount(value),
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.7),
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                            ),
                            textAlign: TextAlign.center,
                          );
                        },
                      ),
                    ),
                  ),
                  borderData: FlBorderData(
                    show: true,
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.1),
                      width: 1,
                    ),
                  ),
                  minX: 0,
                  maxX: (totalCount - 1).toDouble(),
                  minY: minY,
                  maxY: maxY,
                  showingTooltipIndicators: _touchedIndex != null &&
                          spots.any((s) => s.x.toInt() == _touchedIndex)
                      ? [
                          ShowingTooltipIndicators([
                            LineBarSpot(
                              barData,
                              0,
                              spots.firstWhere(
                                  (s) => s.x.toInt() == _touchedIndex),
                            ),
                          ])
                        ]
                      : [],
                  lineBarsData: [barData],
                  extraLinesData: ExtraLinesData(
                    horizontalLines: [
                      if (widget.budget > 0)
                        HorizontalLine(
                          y: widget.budget,
                          color: Colors.white.withValues(alpha: 0.6),
                          strokeWidth: 2,
                          dashArray: [5, 5],
                          label: HorizontalLineLabel(
                            show: true,
                            alignment: Alignment.topRight,
                            padding: const EdgeInsets.only(right: 8, bottom: 4),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w900,
                            ),
                            labelResolver: (line) =>
                                '${widget.l10n.budget}: ${AmountFormatter.formatWithCurrency(widget.budget, widget.symbol, widget.decimals)}',
                          ),
                        ),
                    ],
                  ),
                  lineTouchData: LineTouchData(
                    handleBuiltInTouches: false,
                    touchCallback:
                        (FlTouchEvent event, LineTouchResponse? touchResponse) {
                      if (event is FlTapDownEvent ||
                          event is FlPanStartEvent ||
                          event is FlPanUpdateEvent) {
                        if (touchResponse != null &&
                            touchResponse.lineBarSpots != null &&
                            touchResponse.lineBarSpots!.isNotEmpty) {
                          final index =
                              touchResponse.lineBarSpots!.first.x.toInt();
                          if (widget.data[index].hasData &&
                              _touchedIndex != index) {
                            setState(() => _touchedIndex = index);
                          }
                        }
                        return;
                      }

                      if (event is FlTapUpEvent) {
                        if (touchResponse != null &&
                            touchResponse.lineBarSpots != null &&
                            touchResponse.lineBarSpots!.isNotEmpty) {
                          final index =
                              touchResponse.lineBarSpots!.first.x.toInt();
                          if (widget.data[index].hasData) {
                            setState(() => _touchedIndex = index);
                          }
                        }
                      }
                    },
                    getTouchedSpotIndicator:
                        (LineChartBarData barData, List<int> spotIndexes) {
                      return spotIndexes.map((index) {
                        // `index` is a position within this (possibly
                        // filtered) bar's spots list, not the day index.
                        final dayIndex = barData.spots[index].x.toInt();
                        if (!widget.data[dayIndex].hasData) {
                          return TouchedSpotIndicatorData(
                            const FlLine(
                                color: Colors.transparent, strokeWidth: 0),
                            const FlDotData(show: false),
                          );
                        }
                        return TouchedSpotIndicatorData(
                          FlLine(
                              color: Colors.white.withValues(alpha: 0.3),
                              strokeWidth: 2),
                          FlDotData(
                            show: true,
                            getDotPainter: (spot, percent, barData, index) {
                              return FlDotCirclePainter(
                                radius: 5,
                                color: Colors.white,
                                strokeWidth: 2,
                                strokeColor: widget.color,
                              );
                            },
                          ),
                        );
                      }).toList();
                    },
                    touchTooltipData: LineTouchTooltipData(
                      getTooltipColor: (_) => Colors.white,
                      tooltipBorderRadius: BorderRadius.circular(12),
                      maxContentWidth: 300,
                      fitInsideHorizontally: true,
                      tooltipPadding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 10),
                      getTooltipItems: (touchedSpots) {
                        return touchedSpots.map((spot) {
                          final dayData = widget.data[spot.x.toInt()];
                          if (!dayData.hasData) return null;

                          final dateStr = AppDateFormatter.formatDate(
                              dayData.date,
                              pattern: widget.dateFormat ?? 'dd MMM yyyy');
                          final incrementalStr =
                              AmountFormatter.formatWithCurrency(
                                  spot.y, widget.symbol, widget.decimals);
                          final netStr = AmountFormatter.formatWithCurrency(
                              dayData.dailyNet, widget.symbol, widget.decimals);
                          final count = dayData.transactionCount;

                          return LineTooltipItem(
                            '',
                            const TextStyle(),
                            textAlign: TextAlign.center,
                            textDirection:
                                isRtl ? TextDirection.rtl : TextDirection.ltr,
                            children: [
                              TextSpan(
                                text: '$dateStr\n',
                                style:
                                    widget.theme.textTheme.titleSmall?.copyWith(
                                  color: Colors.black87,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 13,
                                ),
                              ),
                              TextSpan(
                                text:
                                    '${widget.countLabel ?? widget.l10n.transactions}: ',
                                style: const TextStyle(
                                  color: Colors.black54,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 11,
                                ),
                              ),
                              TextSpan(
                                text: '$count\n',
                                style: const TextStyle(
                                  color: Colors.black87,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 11,
                                ),
                              ),
                              TextSpan(
                                text:
                                    '${widget.dailyAmountLabel ?? widget.l10n.netBalance}: ',
                                style: const TextStyle(
                                  color: Colors.black54,
                                  fontWeight: FontWeight.w500,
                                  fontSize: 11,
                                ),
                              ),
                              TextSpan(
                                text: '$netStr\n',
                                style: TextStyle(
                                  color: widget.color,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 12,
                                ),
                              ),
                              TextSpan(
                                text:
                                    '${widget.cumulativeAmountLabel ?? widget.l10n.totalBalance}: ',
                                style: const TextStyle(
                                  color: Colors.black54,
                                  fontWeight: FontWeight.w500,
                                  fontSize: 11,
                                ),
                              ),
                              TextSpan(
                                text: '$incrementalStr',
                                style: TextStyle(
                                  color: widget.color,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          );
                        }).toList();
                      },
                    ),
                  ),
                ),
              ),
            );
          }),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton.filled(
                  onPressed: () {
                    if (_touchedIndex == null) return;
                    final dayData = widget.data[_touchedIndex!];
                    final startOfDay = DateTime(
                      dayData.date.year,
                      dayData.date.month,
                      dayData.date.day,
                    );
                    final endOfDay = DateTime(
                      dayData.date.year,
                      dayData.date.month,
                      dayData.date.day,
                      23,
                      59,
                      59,
                    );
                    final onShowDayDetails = widget.onShowDayDetails;
                    if (onShowDayDetails != null) {
                      onShowDayDetails(startOfDay);
                      return;
                    }
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => TransactionsListScreen(
                          initialFilters: TransactionFilters(
                            startDate: startOfDay,
                            endDate: endOfDay,
                            type: widget.transactionFilterType,
                            tagUuids: widget.tagUuids,
                          ),
                        ),
                      ),
                    );
                  },
                  icon: Icon(
                    widget.detailsIcon ?? Icons.receipt_long,
                    size: 18,
                  ),
                  style: IconButton.styleFrom(
                    backgroundColor: _touchedIndex == null
                        ? Colors.white.withValues(alpha: 0.15)
                        : widget.color,
                    foregroundColor: Colors.white
                        .withValues(alpha: _touchedIndex == null ? 0.3 : 1.0),
                    padding: const EdgeInsets.all(8),
                    minimumSize: const Size(36, 36),
                  ),
                  tooltip: widget.l10n.showDetails,
                ),
                Row(
                  children: [
                    IconButton(
                      onPressed: () {
                        _moveSelection(isRtl ? 1 : -1);
                      },
                      icon: const Icon(Icons.arrow_back_ios_new, size: 18),
                      style: IconButton.styleFrom(
                        foregroundColor: Colors.white,
                        disabledForegroundColor:
                            Colors.white.withValues(alpha: 0.3),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      onPressed: () {
                        _moveSelection(isRtl ? -1 : 1);
                      },
                      icon: const Icon(Icons.arrow_forward_ios, size: 18),
                      style: IconButton.styleFrom(
                        foregroundColor: Colors.white,
                        disabledForegroundColor:
                            Colors.white.withValues(alpha: 0.3),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
