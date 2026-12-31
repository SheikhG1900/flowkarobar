import 'package:flutter/material.dart';
import 'package:flowkarobar/core/theme/app_colors.dart';
import 'package:flowkarobar/features/dashboard/domain/dashboard_widget_models.dart';
import 'package:flowkarobar/l10n/app_localizations.dart';

class DashboardWidgetKindMeta {
  final DashboardWidgetKind kind;
  final String label;
  final IconData icon;
  final Color color;

  const DashboardWidgetKindMeta({
    required this.kind,
    required this.label,
    required this.icon,
    required this.color,
  });
}

Color dashboardWidgetModuleColor(DashboardWidgetKind kind) {
  switch (kind) {
    case DashboardWidgetKind.incomeSummary:
    case DashboardWidgetKind.todaySales:
    case DashboardWidgetKind.salesSummary:
    case DashboardWidgetKind.salesTrend:
    case DashboardWidgetKind.fulfillmentSales:
      return AppColors.incomeColor;
    case DashboardWidgetKind.expenseSummary:
    case DashboardWidgetKind.todayPurchases:
    case DashboardWidgetKind.purchasesSummary:
    case DashboardWidgetKind.purchasesTrend:
    case DashboardWidgetKind.fulfillmentPurchases:
      return AppColors.expenseColor;
    case DashboardWidgetKind.receivablesSummary:
    case DashboardWidgetKind.receivableAging:
    case DashboardWidgetKind.refundDue:
      return AppColors.receivableColor;
    case DashboardWidgetKind.payablesSummary:
    case DashboardWidgetKind.payableAging:
      return AppColors.payableColor;
    case DashboardWidgetKind.netWorth:
    case DashboardWidgetKind.accountsSlider:
    case DashboardWidgetKind.balance:
    case DashboardWidgetKind.netCredit:
      return AppColors.transactionsSectionColor;
    case DashboardWidgetKind.netWorthOverview:
    case DashboardWidgetKind.financialSummary:
    case DashboardWidgetKind.cashFlow:
    case DashboardWidgetKind.quickActions:
    case DashboardWidgetKind.presets:
    case DashboardWidgetKind.pinnedItems:
      return AppColors.dashboardSectionColor;
    case DashboardWidgetKind.lowStockAlert:
    case DashboardWidgetKind.expiringLots:
      return AppColors.warning;
    case DashboardWidgetKind.stockValue:
    case DashboardWidgetKind.stockSummary:
      return AppColors.dashboardSectionColor;
    case DashboardWidgetKind.pnlSummary:
    case DashboardWidgetKind.profitTrend:
      return AppColors.analyticsSectionColor;
    case DashboardWidgetKind.pnlCollections:
      return AppColors.receivableColor;
    case DashboardWidgetKind.recentOrders:
    case DashboardWidgetKind.recentTransactions:
      return AppColors.transactionsSectionColor;
    case DashboardWidgetKind.periodFilter:
      return AppColors.analyticsSectionColor;
    case DashboardWidgetKind.cashbooksSlider:
    case DashboardWidgetKind.contactsSummary:
    case DashboardWidgetKind.categoriesSummary:
      return AppColors.settingsSectionColor;
    default:
      return AppColors.settingsSectionColor;
  }
}

List<DashboardWidgetKindMeta> dashboardSummaryKindMetas(AppLocalizations l10n) {
  return [
    DashboardWidgetKindMeta(
      kind: DashboardWidgetKind.pinnedItems,
      label: l10n.pinnedItems,
      icon: Icons.push_pin_outlined,
      color: dashboardWidgetModuleColor(DashboardWidgetKind.pinnedItems),
    ),
    DashboardWidgetKindMeta(
      kind: DashboardWidgetKind.incomeSummary,
      label: l10n.income,
      icon: Icons.trending_up,
      color: dashboardWidgetModuleColor(DashboardWidgetKind.incomeSummary),
    ),
    DashboardWidgetKindMeta(
      kind: DashboardWidgetKind.expenseSummary,
      label: l10n.expense,
      icon: Icons.trending_down,
      color: dashboardWidgetModuleColor(DashboardWidgetKind.expenseSummary),
    ),
    DashboardWidgetKindMeta(
      kind: DashboardWidgetKind.netWorth,
      label: l10n.netWorth,
      icon: Icons.pie_chart_outline,
      color: dashboardWidgetModuleColor(DashboardWidgetKind.netWorth),
    ),
    DashboardWidgetKindMeta(
      kind: DashboardWidgetKind.netWorthOverview,
      label: l10n.netWorthOverview,
      icon: Icons.account_balance,
      color: dashboardWidgetModuleColor(DashboardWidgetKind.netWorthOverview),
    ),
    DashboardWidgetKindMeta(
      kind: DashboardWidgetKind.financialSummary,
      label: l10n.financialSummary,
      icon: Icons.summarize_outlined,
      color: dashboardWidgetModuleColor(DashboardWidgetKind.financialSummary),
    ),
    DashboardWidgetKindMeta(
      kind: DashboardWidgetKind.quickActions,
      label: l10n.quickActions,
      icon: Icons.flash_on_outlined,
      color: dashboardWidgetModuleColor(DashboardWidgetKind.quickActions),
    ),
    DashboardWidgetKindMeta(
      kind: DashboardWidgetKind.accountsSlider,
      label: l10n.accounts,
      icon: Icons.account_balance_wallet_outlined,
      color: dashboardWidgetModuleColor(DashboardWidgetKind.accountsSlider),
    ),
    DashboardWidgetKindMeta(
      kind: DashboardWidgetKind.cashbooksSlider,
      label: l10n.businesses,
      icon: Icons.menu_book_outlined,
      color: dashboardWidgetModuleColor(DashboardWidgetKind.cashbooksSlider),
    ),
    DashboardWidgetKindMeta(
      kind: DashboardWidgetKind.todaySales,
      label: l10n.todaySales,
      icon: Icons.point_of_sale_rounded,
      color: dashboardWidgetModuleColor(DashboardWidgetKind.todaySales),
    ),
    DashboardWidgetKindMeta(
      kind: DashboardWidgetKind.todayPurchases,
      label: l10n.todayPurchases,
      icon: Icons.shopping_cart_outlined,
      color: dashboardWidgetModuleColor(DashboardWidgetKind.todayPurchases),
    ),
    DashboardWidgetKindMeta(
      kind: DashboardWidgetKind.lowStockAlert,
      label: l10n.lowStockAlert,
      icon: Icons.warning_amber_outlined,
      color: dashboardWidgetModuleColor(DashboardWidgetKind.lowStockAlert),
    ),
    DashboardWidgetKindMeta(
      kind: DashboardWidgetKind.refundDue,
      label: l10n.refundDue,
      icon: Icons.currency_exchange_outlined,
      color: dashboardWidgetModuleColor(DashboardWidgetKind.refundDue),
    ),
    DashboardWidgetKindMeta(
      kind: DashboardWidgetKind.fulfillmentSales,
      label: l10n.openToDeliver,
      icon: Icons.local_shipping_outlined,
      color: dashboardWidgetModuleColor(DashboardWidgetKind.fulfillmentSales),
    ),
    DashboardWidgetKindMeta(
      kind: DashboardWidgetKind.fulfillmentPurchases,
      label: l10n.openToReceive,
      icon: Icons.move_to_inbox_outlined,
      color:
          dashboardWidgetModuleColor(DashboardWidgetKind.fulfillmentPurchases),
    ),
    DashboardWidgetKindMeta(
      kind: DashboardWidgetKind.expiringLots,
      label: l10n.expiringLots,
      icon: Icons.hourglass_bottom_rounded,
      color: dashboardWidgetModuleColor(DashboardWidgetKind.expiringLots),
    ),
    DashboardWidgetKindMeta(
      kind: DashboardWidgetKind.stockValue,
      label: l10n.stockValue,
      icon: Icons.inventory_2_outlined,
      color: dashboardWidgetModuleColor(DashboardWidgetKind.stockValue),
    ),
    DashboardWidgetKindMeta(
      kind: DashboardWidgetKind.recentOrders,
      label: l10n.recentOrders,
      icon: Icons.receipt_long_outlined,
      color: dashboardWidgetModuleColor(DashboardWidgetKind.recentOrders),
    ),
    DashboardWidgetKindMeta(
      kind: DashboardWidgetKind.salesSummary,
      label: l10n.salesSummary,
      icon: Icons.sell_outlined,
      color: dashboardWidgetModuleColor(DashboardWidgetKind.salesSummary),
    ),
    DashboardWidgetKindMeta(
      kind: DashboardWidgetKind.purchasesSummary,
      label: l10n.purchasesSummary,
      icon: Icons.shopping_cart_outlined,
      color: dashboardWidgetModuleColor(DashboardWidgetKind.purchasesSummary),
    ),
    DashboardWidgetKindMeta(
      kind: DashboardWidgetKind.salesTrend,
      label: l10n.salesTrend,
      icon: Icons.show_chart,
      color: dashboardWidgetModuleColor(DashboardWidgetKind.salesTrend),
    ),
    DashboardWidgetKindMeta(
      kind: DashboardWidgetKind.purchasesTrend,
      label: l10n.purchasesTrend,
      icon: Icons.stacked_line_chart,
      color: dashboardWidgetModuleColor(DashboardWidgetKind.purchasesTrend),
    ),
    DashboardWidgetKindMeta(
      kind: DashboardWidgetKind.stockSummary,
      label: l10n.stockSummary,
      icon: Icons.pie_chart_outline,
      color: dashboardWidgetModuleColor(DashboardWidgetKind.stockSummary),
    ),
    DashboardWidgetKindMeta(
      kind: DashboardWidgetKind.pnlSummary,
      label: l10n.profitAndLoss,
      icon: Icons.stacked_line_chart,
      color: dashboardWidgetModuleColor(DashboardWidgetKind.pnlSummary),
    ),
    DashboardWidgetKindMeta(
      kind: DashboardWidgetKind.pnlCollections,
      label: l10n.pnlCollections,
      icon: Icons.payments_outlined,
      color: dashboardWidgetModuleColor(DashboardWidgetKind.pnlCollections),
    ),
    DashboardWidgetKindMeta(
      kind: DashboardWidgetKind.profitTrend,
      label: l10n.profitTrend,
      icon: Icons.show_chart,
      color: dashboardWidgetModuleColor(DashboardWidgetKind.profitTrend),
    ),
    DashboardWidgetKindMeta(
      kind: DashboardWidgetKind.periodFilter,
      label: l10n.periodFilter,
      icon: Icons.filter_alt_outlined,
      color: dashboardWidgetModuleColor(DashboardWidgetKind.periodFilter),
    ),
    DashboardWidgetKindMeta(
      kind: DashboardWidgetKind.balance,
      label: l10n.availableCash,
      icon: Icons.account_balance_wallet_outlined,
      color: dashboardWidgetModuleColor(DashboardWidgetKind.balance),
    ),
    DashboardWidgetKindMeta(
      kind: DashboardWidgetKind.cashFlow,
      label: l10n.cashFlow,
      icon: Icons.trending_up,
      color: dashboardWidgetModuleColor(DashboardWidgetKind.cashFlow),
    ),
    DashboardWidgetKindMeta(
      kind: DashboardWidgetKind.netCredit,
      label: l10n.netCredit,
      icon: Icons.account_balance_wallet_outlined,
      color: dashboardWidgetModuleColor(DashboardWidgetKind.netCredit),
    ),
    DashboardWidgetKindMeta(
      kind: DashboardWidgetKind.receivablesSummary,
      label: l10n.receivableTag,
      icon: Icons.call_received,
      color: dashboardWidgetModuleColor(DashboardWidgetKind.receivablesSummary),
    ),
    DashboardWidgetKindMeta(
      kind: DashboardWidgetKind.payablesSummary,
      label: l10n.payableTag,
      icon: Icons.call_made,
      color: dashboardWidgetModuleColor(DashboardWidgetKind.payablesSummary),
    ),
    DashboardWidgetKindMeta(
      kind: DashboardWidgetKind.receivableAging,
      label: l10n.receivableAging,
      icon: Icons.timelapse_outlined,
      color: dashboardWidgetModuleColor(DashboardWidgetKind.receivableAging),
    ),
    DashboardWidgetKindMeta(
      kind: DashboardWidgetKind.payableAging,
      label: l10n.payableAging,
      icon: Icons.hourglass_bottom_outlined,
      color: dashboardWidgetModuleColor(DashboardWidgetKind.payableAging),
    ),
    DashboardWidgetKindMeta(
      kind: DashboardWidgetKind.contactsSummary,
      label: l10n.contacts,
      icon: Icons.people_outline,
      color: dashboardWidgetModuleColor(DashboardWidgetKind.contactsSummary),
    ),
    DashboardWidgetKindMeta(
      kind: DashboardWidgetKind.categoriesSummary,
      label: l10n.categories,
      icon: Icons.category_outlined,
      color: dashboardWidgetModuleColor(DashboardWidgetKind.categoriesSummary),
    ),
    DashboardWidgetKindMeta(
      kind: DashboardWidgetKind.recentTransactions,
      label: l10n.recentUpdates,
      icon: Icons.history,
      color: dashboardWidgetModuleColor(DashboardWidgetKind.recentTransactions),
    ),
  ];
}

DashboardWidgetKindMeta? dashboardKindMetaFor(
  AppLocalizations l10n,
  DashboardWidgetKind kind,
) {
  for (final meta in dashboardSummaryKindMetas(l10n)) {
    if (meta.kind == kind) return meta;
  }
  return null;
}
