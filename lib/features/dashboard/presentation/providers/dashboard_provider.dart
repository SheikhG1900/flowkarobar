import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flowkarobar/features/transactions/presentation/providers/transactions_provider.dart';
import 'package:flowkarobar/core/database/database.dart';
import 'package:flowkarobar/features/inventory/domain/product_stock_filter.dart';
import 'package:flowkarobar/features/inventory/presentation/providers/inventory_provider.dart';
import 'package:flowkarobar/features/dashboard/domain/models.dart';
import 'package:flowkarobar/features/backup/presentation/providers/backup_provider.dart';
import 'package:flowkarobar/features/accounts/domain/models/account_models.dart';
import 'package:flowkarobar/features/businesses/presentation/providers/business_provider.dart';
import 'package:flowkarobar/features/categories/domain/category_budget_models.dart';
import 'package:flowkarobar/features/categories/presentation/providers/categories_provider.dart';
import 'package:flowkarobar/features/orders/domain/order_dashboard_metrics.dart';
import 'package:flowkarobar/features/orders/presentation/providers/orders_provider.dart';
import 'package:flowkarobar/features/analytics/domain/analytics_models.dart';
import 'package:flowkarobar/features/analytics/presentation/providers/analytics_provider.dart';
import 'package:flowkarobar/features/settings/presentation/providers/settings_provider.dart';
import 'package:flowkarobar/shared/models/date_range_state.dart';
import 'package:flowkarobar/shared/providers/database_provider.dart';
import 'package:rxdart/rxdart.dart';
import 'package:collection/collection.dart';

/// Main dashboard header hero view: period sales (default), available cash,
/// and net worth when accounts exist.
enum DashboardMainBalanceView { sales, availableCash, netWorth }

class DashboardMainBalanceViewNotifier
    extends Notifier<DashboardMainBalanceView> {
  @override
  DashboardMainBalanceView build() => DashboardMainBalanceView.sales;

  void toggle({required bool hasAccounts}) {
    switch (state) {
      case DashboardMainBalanceView.sales:
        state = DashboardMainBalanceView.availableCash;
      case DashboardMainBalanceView.availableCash:
        state = hasAccounts
            ? DashboardMainBalanceView.netWorth
            : DashboardMainBalanceView.sales;
      case DashboardMainBalanceView.netWorth:
        state = DashboardMainBalanceView.sales;
    }
  }
}

final dashboardMainBalanceViewProvider = NotifierProvider<
    DashboardMainBalanceViewNotifier,
    DashboardMainBalanceView>(DashboardMainBalanceViewNotifier.new);

/// Same logic as analytics / pinned net-worth widget (assets − liabilities).
double dashboardNetWorthFromAccounts(List<AccountWithBalance> accounts) {
  double totalAssets = 0;
  double totalLiabilities = 0;
  for (final awb in accounts) {
    if (awb.type.isCreditCard) {
      if (awb.balance < 0) totalLiabilities += awb.balance.abs();
    } else {
      if (awb.balance > 0) {
        totalAssets += awb.balance;
      } else {
        totalLiabilities += awb.balance.abs();
      }
    }
  }
  return totalAssets - totalLiabilities;
}

/// Same logic as dashboard header available cash: sum of non–credit-card account balances.
double dashboardAvailableCashFromAccounts(List<AccountWithBalance> accounts) {
  double availableCash = 0;
  for (final awb in accounts) {
    if (!awb.type.isCreditCard) {
      availableCash += awb.balance;
    }
  }
  return availableCash;
}

/// Shared period filter for the dashboard (month/quarter/year/custom, same
/// model as the Orders screen) — the single common filter the hero button
/// and the opt-in "Period Filter" widget both read/write.
///
/// Default (no explicit choice ever made) is the **current month**, and it
/// stays "live" — it keeps tracking the real current month (e.g. switches
/// from December to January automatically) until the user explicitly picks
/// something (a different month/quarter/year/custom range, or "All time").
/// Once they do, that choice is persisted and stays fixed, same as any
/// other filter.
///
/// Persisted via [UserPreferencesRepository], whose backing database is
/// already per active cashbook — so this is automatically a per-business
/// setting with no extra keying needed.
class DashboardPeriodNotifier extends Notifier<DateRangeState?> {
  @override
  DateRangeState? build() {
    // Re-run (and reload) when the active cashbook's database changes.
    ref.watch(databaseProvider);
    _load();
    // Optimistic value for the first frame, before the saved preference (if
    // any) finishes loading.
    return DateRangeState.currentMonth();
  }

  Future<void> _load() async {
    final repo = ref.read(userPreferencesRepositoryProvider);
    final json = await repo.getDashboardPeriodFilter();
    if (json == null || json.isEmpty) {
      // No explicit choice ever saved — keep tracking the live current
      // month instead of freezing whatever "today" happened to be when the
      // app was first opened.
      state = DateRangeState.currentMonth();
      return;
    }
    state = _decode(json);
  }

  void _persist(DateRangeState? range) {
    ref.read(userPreferencesRepositoryProvider).setDashboardPeriodFilter(
          _encode(range),
        );
  }

  // Explicit "All time" is encoded as {"type":"all"} rather than deleting
  // the preference, so it stays distinguishable from "never explicitly set"
  // (which defaults to — and keeps tracking — the current month above).
  static String _encode(DateRangeState? range) {
    if (range == null) return jsonEncode({'type': 'all'});
    return jsonEncode({
      'start': range.startDate.toIso8601String(),
      'end': range.endDate.toIso8601String(),
      'type': range.type.name,
    });
  }

  static DateRangeState? _decode(String? jsonStr) {
    if (jsonStr == null || jsonStr.isEmpty) return null;
    try {
      final map = jsonDecode(jsonStr) as Map<String, dynamic>;
      if (map['type'] == 'all') return null;
      final start = DateTime.parse(map['start'] as String);
      final end = DateTime.parse(map['end'] as String);
      final type = DateRangeType.values.firstWhere(
        (t) => t.name == map['type'],
        orElse: () => DateRangeType.custom,
      );
      return DateRangeState(startDate: start, endDate: end, type: type);
    } catch (_) {
      return null;
    }
  }

  void setRange(DateRangeState? range) {
    state = range;
    _persist(range);
  }

  void nextPeriod() {
    final current = state;
    if (current == null) return;
    switch (current.type) {
      case DateRangeType.month:
        state = DateRangeState.month(
          DateTime(current.startDate.year, current.startDate.month + 1, 1),
        );
        break;
      case DateRangeType.quarter:
        final q = ((current.startDate.month - 1) ~/ 3) + 1;
        final nextQ = q == 4 ? 1 : q + 1;
        final nextY =
            q == 4 ? current.startDate.year + 1 : current.startDate.year;
        state = DateRangeState.quarter(nextY, nextQ);
        break;
      case DateRangeType.year:
        state = DateRangeState.year(current.startDate.year + 1);
        break;
      case DateRangeType.custom:
        break;
    }
    _persist(state);
  }

  void previousPeriod() {
    final current = state;
    if (current == null) return;
    switch (current.type) {
      case DateRangeType.month:
        state = DateRangeState.month(
          DateTime(current.startDate.year, current.startDate.month - 1, 1),
        );
        break;
      case DateRangeType.quarter:
        final q = ((current.startDate.month - 1) ~/ 3) + 1;
        final prevQ = q == 1 ? 4 : q - 1;
        final prevY =
            q == 1 ? current.startDate.year - 1 : current.startDate.year;
        state = DateRangeState.quarter(prevY, prevQ);
        break;
      case DateRangeType.year:
        state = DateRangeState.year(current.startDate.year - 1);
        break;
      case DateRangeType.custom:
        break;
    }
    _persist(state);
  }
}

final dashboardPeriodProvider =
    NotifierProvider<DashboardPeriodNotifier, DateRangeState?>(
        DashboardPeriodNotifier.new);

/// Income/expense for the selected [dashboardPeriodProvider] range — used by
/// the fixed Income/Expense/Net Cash row so it respects the same common
/// filter as the hero button and the Period Filter widget. Null when no
/// period is selected (that row falls back to its own all-time totals).
final dashboardPeriodIncomeExpenseProvider =
    StreamProvider<({double income, double expense})?>((ref) {
  final range = ref.watch(dashboardPeriodProvider);
  if (range == null) return Stream.value(null);
  return ref
      .watch(transactionsRepositoryProvider)
      .watchIncomeExpenseForRange(start: range.startDate, end: range.endDate)
      .map<({double income, double expense})?>((r) => r);
});

/// All-time window used when the dashboard period filter is cleared.
/// Matches the overall category net-amount queries (1970–2100).
DateRangeState dashboardGrossProfitRange(DateRangeState? range) {
  if (range != null) return range;
  return DateRangeState(
    startDate: DateTime(1970, 1, 1),
    endDate: DateTime(2100, 12, 31, 23, 59, 59),
    type: DateRangeType.custom,
  );
}

/// Trade revenue / COGS / gross profit for the selected dashboard period.
/// All-time when [dashboardPeriodProvider] is null. These figures come from
/// deliveries and sale returns, not cash Income / Expense.
final dashboardPeriodGrossProfitProvider =
    StreamProvider<DashboardGrossProfitTotals>((ref) {
  ref.watch(activeBusinessProvider);
  final range = dashboardGrossProfitRange(ref.watch(dashboardPeriodProvider));
  return ref
      .watch(categoriesRepositoryProvider)
      .watchPeriodPerformanceByCategory(range)
      .map((byKey) {
    var revenue = 0.0;
    var cogs = 0.0;
    for (final perf in byKey.values) {
      revenue += perf.revenue;
      cogs += perf.cogs;
    }
    return DashboardGrossProfitTotals(revenue: revenue, cogs: cogs);
  }).distinct();
});

/// Notifier that caches the last dashboard P&L totals for showing while loading.
class LastDashboardGrossProfitNotifier
    extends Notifier<DashboardGrossProfitTotals?> {
  @override
  DashboardGrossProfitTotals? build() => null;

  void setLast(DashboardGrossProfitTotals? value) => state = value;
}

final lastDashboardGrossProfitProvider = NotifierProvider<
    LastDashboardGrossProfitNotifier,
    DashboardGrossProfitTotals?>(LastDashboardGrossProfitNotifier.new);

/// Last 12 months when the dashboard period is cleared; otherwise the selected
/// range. Caps monthly P&L trend queries so all-time does not scan 1970–2100.
DateRangeState dashboardProfitTrendRange(DateRangeState? range) {
  if (range != null) return range;
  final now = DateTime.now();
  return DateRangeState(
    startDate: DateTime(now.year, now.month - 11, 1),
    endDate: DateTime(now.year, now.month, now.day, 23, 59, 59),
    type: DateRangeType.custom,
  );
}

/// Monthly delivery-based revenue / COGS / gross profit for the dashboard
/// period. Refreshes when live P&L totals change.
final dashboardPeriodGrossProfitTrendsProvider =
    FutureProvider<List<GrossProfitTrend>>((ref) async {
  ref.watch(activeBusinessProvider);
  ref.watch(dashboardPeriodGrossProfitProvider);
  final range = dashboardProfitTrendRange(ref.watch(dashboardPeriodProvider));
  return ref
      .watch(analyticsRepositoryProvider)
      .getGrossProfitTrendsForRange(range.startDate, range.endDate);
});

class LastDashboardGrossProfitTrendsNotifier
    extends Notifier<List<GrossProfitTrend>?> {
  @override
  List<GrossProfitTrend>? build() => null;

  void setLast(List<GrossProfitTrend>? value) => state = value;
}

final lastDashboardGrossProfitTrendsProvider = NotifierProvider<
    LastDashboardGrossProfitTrendsNotifier,
    List<GrossProfitTrend>?>(LastDashboardGrossProfitTrendsNotifier.new);

/// Period sales billed, collected, and still due. Cash / credit figures —
/// not delivery gross profit.
final dashboardPeriodSalesCollectionsProvider =
    FutureProvider<TradePeriodSummary>((ref) async {
  ref.watch(activeBusinessProvider);
  ref.watch(allOrdersStreamProvider);
  final range = dashboardGrossProfitRange(ref.watch(dashboardPeriodProvider));
  return ref
      .watch(analyticsRepositoryProvider)
      .getTradePeriodSummary(range.startDate, range.endDate);
});

class LastDashboardSalesCollectionsNotifier
    extends Notifier<TradePeriodSummary?> {
  @override
  TradePeriodSummary? build() => null;

  void setLast(TradePeriodSummary? value) => state = value;
}

final lastDashboardSalesCollectionsProvider = NotifierProvider<
    LastDashboardSalesCollectionsNotifier,
    TradePeriodSummary?>(LastDashboardSalesCollectionsNotifier.new);

/// Billed sale-order total for the selected dashboard period (all-time when
/// the period is cleared). Same figure as Sales Summary: non-cancelled SALE
/// orders' `totalAmount`, not P&L delivery revenue.
final dashboardHeroSalesProvider = StreamProvider<double>((ref) {
  ref.watch(activeBusinessProvider);
  final range = dashboardGrossProfitRange(ref.watch(dashboardPeriodProvider));
  return ref
      .watch(ordersRepositoryProvider)
      .watchOrderTotalsForRange('SALE', range.startDate, range.endDate)
      .map((r) => r.total);
});

class LastDashboardHeroSalesNotifier extends Notifier<double?> {
  @override
  double? build() => null;

  void setLast(double? value) => state = value;
}

final lastDashboardHeroSalesProvider =
    NotifierProvider<LastDashboardHeroSalesNotifier, double?>(
        LastDashboardHeroSalesNotifier.new);

/// Notifier that caches the last dashboard stats for showing while loading.
class LastDashboardStatsNotifier extends Notifier<DashboardStats?> {
  @override
  DashboardStats? build() => null;

  void setLast(DashboardStats? value) => state = value;
}

/// Last known dashboard stats; used to show previous values while loading
/// (e.g. after invalidation) instead of placeholders.
final lastDashboardStatsProvider =
    NotifierProvider<LastDashboardStatsNotifier, DashboardStats?>(
        LastDashboardStatsNotifier.new);

/// Provider for dashboard statistics
final dashboardStatsProvider = StreamProvider<DashboardStats>((ref) {
  // Watch activeBusinessProvider so that when the business changes, this provider
  // is fully re-evaluated and emits fresh statistics immediately.
  ref.watch(activeBusinessProvider);

  final txRepo = ref.watch(transactionsRepositoryProvider);
  final ordersRepo = ref.watch(ordersRepositoryProvider);

  // We watch the sync status polling to ensure it stays active while the dashboard is visible.
  ref.watch(syncStatusPollingProvider);

  final txStatsStream = txRepo.watchTransactionStats();
  final recentTxStream = txRepo
      .watchRecentTransactions(limit: 5)
      .distinct((prev, next) => const ListEquality().equals(prev, next));
  // Trade receivable/payable come from the order book (balance due after
  // payments + return credits), NOT the deprecated Receivables/Payables
  // repositories — see the deprecation notes on those classes.
  final orderMetricsStream = ordersRepo.watchOrderDashboardMetrics();

  return Rx.combineLatest3(
    txStatsStream,
    recentTxStream,
    orderMetricsStream,
    (txStats, recentTx, orderMetrics) {
      return DashboardStats(
        totalBalance: txStats.cashIncome - txStats.cashExpense,
        incomeOverall: txStats.incomeOverall,
        incomeMonth: txStats.incomeMonth,
        expenseOverall: txStats.expenseOverall,
        expenseMonth: txStats.expenseMonth,
        payableOverall: orderMetrics.payableToSuppliers,
        payableMonth: orderMetrics.payableToSuppliers,
        receivableOverall: orderMetrics.receivableFromCustomers,
        receivableMonth: orderMetrics.receivableFromCustomers,
        overduePayable: orderMetrics.overduePayable,
        overdueReceivable: orderMetrics.overdueReceivable,
        recentTransactions: recentTx,
      );
    },
  )
      .debounceTime(const Duration(milliseconds: 100))
      .distinct((prev, next) => prev == next);
});

/// Provider for recent transactions (last 10)
final recentTransactionsProvider = StreamProvider<List<Transaction>>((ref) {
  final txRepo = ref.watch(transactionsRepositoryProvider);

  return txRepo.watchRecentTransactions(limit: 10);
});

/// Provider for total balance
final totalBalanceProvider = Provider<double>((ref) {
  return ref.watch(dashboardStatsProvider).when(
        data: (stats) => stats.totalBalance,
        loading: () => 0.0,
        error: (_, __) => 0.0,
      );
});

/// Provider for total income
final totalIncomeProvider = Provider<double>((ref) {
  return ref.watch(dashboardStatsProvider).when(
        data: (stats) => stats.incomeOverall,
        loading: () => 0.0,
        error: (_, __) => 0.0,
      );
});

/// Provider for total expense
final totalExpenseProvider = Provider<double>((ref) {
  return ref.watch(dashboardStatsProvider).when(
        data: (stats) => stats.expenseOverall,
        loading: () => 0.0,
        error: (_, __) => 0.0,
      );
});

// ==========================================================
// SELLER DASHBOARD PROVIDERS (purchase → stock → sell)
// ==========================================================
//
// Trade receivable/payable, refund-due and fulfillment counts now live in
// `orderDashboardMetricsProvider` (lib/features/orders/presentation/providers/
// orders_provider.dart), backed by `OrdersRepository.watchOrderDashboardMetrics()`.
// That single bulk query replaces the old per-feature naive SUM(orders.totalAmount)
// providers that used to live here (they ignored return credit / refundStatus and
// disagreed with the order-detail math).

/// Days-ahead threshold used by the dashboard "expiring lots" widget.
const int dashboardExpiringLotsDaysThreshold = productExpiringLotsDaysThreshold;

/// Sales/Purchases totals for the selected [dashboardPeriodProvider] range —
/// used by the Sales/Purchases Summary widgets' headline total, order count
/// and average order value when a period filter is active. Null when no
/// period is selected, so those widgets fall back to their default "this
/// week" figures.
///
/// Deliberately NOT applied to outstanding receivable/payable, refund-due or
/// open-to-deliver/receive counts: those are current-balance/backlog
/// snapshots, not period flows, so filtering them by a past date range would
/// be a different (and more confusing) metric than "money/orders still
/// outstanding right now".
final dashboardPeriodOrderTotalsProvider =
    StreamProvider.family<({double total, int count})?, String>(
        (ref, orderType) {
  final range = ref.watch(dashboardPeriodProvider);
  if (range == null) return Stream.value(null);
  return ref
      .watch(ordersRepositoryProvider)
      .watchOrderTotalsForRange(orderType, range.startDate, range.endDate)
      .map<({double total, int count})?>((r) => r);
});

/// Daily order totals for [orderType] across the selected
/// [dashboardPeriodProvider] range — backs the Sales/Purchases Summary
/// trend chart, which splits into one mini chart per calendar month when
/// the range spans more than one (quarter/year/custom). Null when no
/// period is selected (that chart falls back to its own trailing-7-days
/// window).
final dashboardPeriodDailyOrderTotalsProvider =
    StreamProvider.family<List<DailyOrderTotal>?, String>((ref, orderType) {
  final range = ref.watch(dashboardPeriodProvider);
  if (range == null) return Stream.value(null);
  return ref
      .watch(ordersRepositoryProvider)
      .watchDailyOrderTotalsForRange(orderType, range.startDate, range.endDate)
      .map<List<DailyOrderTotal>?>((list) => list);
});

/// Cumulative daily sales/purchases totals for [orderType], shaped like
/// [DailyNetAmount] so the dashboard's Sales/Purchases Trend widgets can
/// reuse the same trend-chart widget as the Income/Expense Summary cards.
/// Cancelled orders are already excluded at the repository level (they
/// were never fulfilled or paid, so they are not real sales/purchases).
/// Uses the selected [dashboardPeriodProvider] range when set, otherwise
/// falls back to the trailing 7 days — same window as
/// [dailySalesTotalsProvider] / [dailyPurchaseTotalsProvider].
final dashboardOrderTrendProvider =
    StreamProvider.family<List<DailyNetAmount>, String>((ref, orderType) {
  final range = ref.watch(dashboardPeriodProvider);
  final ordersRepo = ref.watch(ordersRepositoryProvider);
  final dailyStream = range != null
      ? ordersRepo.watchDailyOrderTotalsForRange(
          orderType, range.startDate, range.endDate)
      : ordersRepo.watchDailyOrderTotals(orderType);

  return dailyStream.map((days) {
    double running = 0;
    return days.map((d) {
      running += d.total;
      return DailyNetAmount(
        date: d.date,
        netAmount: running,
        dailyNet: d.total,
        transactionCount: d.count,
        hasData: d.count > 0,
      );
    }).toList();
  });
});

/// Total stock value at cost: Σ stockQuantity × purchasePrice across non-deleted,
/// non-service products.
final dashboardStockValueProvider = Provider<AsyncValue<double>>((ref) {
  final productsAsync = ref.watch(productsStreamProvider);
  return productsAsync.whenData(
    (products) => products.where((p) => !p.isService).fold<double>(
          0,
          (sum, p) => sum + (p.stockQuantity * p.purchasePrice),
        ),
  );
});

/// Stock health split for the Stock Summary widget's donut chart.
class DashboardStockBreakdown {
  final int healthy;
  final int low;
  final int outOfStock;
  int get total => healthy + low + outOfStock;

  const DashboardStockBreakdown({
    this.healthy = 0,
    this.low = 0,
    this.outOfStock = 0,
  });
}

/// Buckets non-service products into healthy / low / out-of-stock using the
/// same `minStockAlert` threshold as [lowStockProductsStreamProvider].
final dashboardStockBreakdownProvider =
    Provider<AsyncValue<DashboardStockBreakdown>>((ref) {
  final productsAsync = ref.watch(productsStreamProvider);
  return productsAsync.whenData((products) {
    var healthy = 0, low = 0, outOfStock = 0;
    for (final p in products) {
      if (p.isService) continue;
      if (p.stockQuantity <= 0) {
        outOfStock++;
      } else if (p.minStockAlert != null &&
          p.stockQuantity < p.minStockAlert!) {
        low++;
      } else {
        healthy++;
      }
    }
    return DashboardStockBreakdown(
        healthy: healthy, low: low, outOfStock: outOfStock);
  });
});
