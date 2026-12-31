import 'package:drift/drift.dart';
import 'package:flowkarobar/core/database/database.dart';
import 'package:flowkarobar/features/analytics/domain/analytics_models.dart';
import 'package:flowkarobar/features/categories/data/categories_repository.dart';
import 'package:flowkarobar/features/categories/domain/category_catalog.dart';
import 'package:flowkarobar/features/orders/domain/order_aging.dart';
import 'package:flowkarobar/features/orders/domain/order_balance.dart';
import 'package:flowkarobar/features/transactions/domain/models.dart';
import 'package:flowkarobar/shared/models/date_range_state.dart';
import 'package:rxdart/rxdart.dart';

class AnalyticsRepository {
  final AppDatabase _database;

  AnalyticsRepository(this._database);

  static const _incomeTypes = ['INCOME', 'CASH_IN'];
  static const _expenseTypes = ['EXPENSE', 'CASH_OUT'];
  static const _uncategorizedFilterUuid = 'uncategorized';

  DateTime _dayStart(DateTime d) => DateTime(d.year, d.month, d.day);
  DateTime _dayEnd(DateTime d) => DateTime(d.year, d.month, d.day, 23, 59, 59);

  Future<List<Transaction>> _processedCashTxs({
    required DateTime start,
    required DateTime end,
    List<String>? types,
  }) {
    return (_database.select(_database.transactions)
          ..where((t) {
            var expr = t.isDeleted.equals(false) &
                t.processedDate.isNotNull() &
                t.date.isBiggerOrEqualValue(_dayStart(start)) &
                t.date.isSmallerOrEqualValue(_dayEnd(end));
            if (types != null) {
              expr = expr & t.type.isIn(types);
            }
            return expr;
          }))
        .get();
  }

  Future<double> _sumCash(List<String> types, DateTime start, DateTime end) async {
    final txs = await _processedCashTxs(start: start, end: end, types: types);
    return txs.fold<double>(0, (s, t) => s + t.amount);
  }

  Category _wrapCategory(ProductCategory category, {required String type}) {
    return Category(
      uuid: category.uuid,
      name: category.name,
      icon: category.icon ?? 'category',
      color: category.color ?? '#9E9E9E',
      type: type,
      isDefault: false,
      isDeleted: category.isDeleted,
      createdAt: category.createdAt,
      updatedAt: category.updatedAt,
      isNotSynced: category.isNotSynced,
    );
  }

  Category _uncategorizedCategory({required String type}) {
    final now = DateTime.now();
    return Category(
      uuid: _uncategorizedFilterUuid,
      name: 'Uncategorized',
      icon: 'category',
      color: '#9E9E9E',
      type: type,
      createdAt: now,
      updatedAt: now,
    );
  }

  Future<List<({Category category, double totalAmount})>> _cashByCategory({
    required List<String> types,
    required String categoryType,
    required DateTime start,
    required DateTime end,
  }) async {
    final txs = await _processedCashTxs(start: start, end: end, types: types);
    final totals = <String, double>{};
    for (final t in txs) {
      final key = (t.categoryUuid == null || t.categoryUuid!.isEmpty)
          ? _uncategorizedFilterUuid
          : t.categoryUuid!;
      totals[key] = (totals[key] ?? 0) + t.amount;
    }

    final rows = <({Category category, double totalAmount})>[];
    for (final entry in totals.entries) {
      if (entry.value.abs() < 0.0001) continue;
      if (entry.key == _uncategorizedFilterUuid) {
        rows.add((
          category: _uncategorizedCategory(type: categoryType),
          totalAmount: entry.value,
        ));
        continue;
      }
      final category = await (_database.select(_database.productCategories)
            ..where((c) => c.uuid.equals(entry.key)))
          .getSingleOrNull();
      if (category == null) {
        rows.add((
          category: _uncategorizedCategory(type: categoryType),
          totalAmount: entry.value,
        ));
        continue;
      }
      rows.add((
        category: _wrapCategory(category, type: categoryType),
        totalAmount: entry.value,
      ));
    }
    rows.sort((a, b) => b.totalAmount.compareTo(a.totalAmount));
    return rows;
  }

  Future<List<CategoryExpense>> getExpensesByCategory(
      DateTime start, DateTime end,
      {List<String>? tagUuids}) async {
    final rows = await _cashByCategory(
      types: _expenseTypes,
      categoryType: 'EXPENSE',
      start: start,
      end: end,
    );
    return [
      for (final row in rows)
        CategoryExpense(category: row.category, totalAmount: row.totalAmount),
    ];
  }

  Future<List<MonthlyFinancials>> getMonthlyTrends(int months,
      {List<String>? tagUuids}) async {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month - (months - 1), 1);
    final end = DateTime(now.year, now.month + 1, 0, 23, 59, 59);
    return getMonthlyTrendsForRange(start, end, tagUuids: tagUuids);
  }

  Future<List<MonthlyFinancials>> getMonthlyTrendsForRange(
      DateTime rangeStart, DateTime rangeEnd,
      {List<String>? tagUuids}) async {
    final List<MonthlyFinancials> trends = [];
    DateTime cursor = DateTime(rangeStart.year, rangeStart.month, 1);
    while (!cursor.isAfter(DateTime(rangeEnd.year, rangeEnd.month, 1))) {
      final start = DateTime(cursor.year, cursor.month, 1);
      final end = DateTime(cursor.year, cursor.month + 1, 0, 23, 59, 59);
      final income = await _sumCash(_incomeTypes, start, end);
      final expense = await _sumCash(_expenseTypes, start, end);
      trends.add(
          MonthlyFinancials(month: start, income: income, expense: expense));
      cursor = DateTime(cursor.year, cursor.month + 1, 1);
    }
    return trends;
  }

  Future<List<Order>> _liveOrders() {
    return (_database.select(_database.orders)
          ..where((o) => o.isDeleted.equals(false)))
        .get();
  }

  Future<({double receivable, double payable})> _currentTradeBalances() async {
    final orders = await _liveOrders();
    var receivable = 0.0;
    var payable = 0.0;
    for (final o in orders) {
      if (orderIsCancelled(o)) continue;
      final due = orderBalanceDue(o);
      if (o.orderType == 'SALE') {
        receivable += due;
      } else if (o.orderType == 'PURCHASE') {
        payable += due;
      }
    }
    return (receivable: receivable, payable: payable);
  }

  Future<FinancialSummary> getFinancialSummary(DateTime start, DateTime end,
      {List<String>? tagUuids}) async {
    final income = await _sumCash(_incomeTypes, start, end);
    final expense = await _sumCash(_expenseTypes, start, end);
    final trade = await _currentTradeBalances();
    return FinancialSummary(
      totalIncome: income,
      totalExpense: expense,
      totalPayable: trade.payable,
      totalReceivable: trade.receivable,
      netBalance: income - expense,
    );
  }

  Future<FinancialSummary> getAllTimeFinancialSummary() async {
    return getFinancialSummary(DateTime(1970, 1, 1), DateTime(2100, 12, 31));
  }

  Future<Map<String, Contact>> _contactsByUuid() async {
    final contacts = await (_database.select(_database.contacts)
          ..where((c) => c.isDeleted.equals(false)))
        .get();
    return {for (final c in contacts) c.uuid: c};
  }

  Future<List<ContactSummary>> getContactSummaries(
      DateTime start, DateTime end) async {
    final orders = await _liveOrders();
    final contacts = await _contactsByUuid();
    final rangeStart = _dayStart(start);
    final rangeEnd = _dayEnd(end);

    final receivable = <String, double>{};
    final payable = <String, double>{};
    final active = <String>{};

    for (final o in orders) {
      if (orderIsCancelled(o)) continue;
      final contactUuid = o.contactUuid;
      if (contactUuid == null || contactUuid.isEmpty) continue;
      if (!contacts.containsKey(contactUuid)) continue;

      final due = orderBalanceDue(o);
      if (o.orderType == 'SALE') {
        receivable[contactUuid] = (receivable[contactUuid] ?? 0) + due;
      } else if (o.orderType == 'PURCHASE') {
        payable[contactUuid] = (payable[contactUuid] ?? 0) + due;
      }

      if (!o.orderDate.isBefore(rangeStart) && !o.orderDate.isAfter(rangeEnd)) {
        active.add(contactUuid);
      }
    }

    final ids = {...receivable.keys, ...payable.keys, ...active};
    final summaries = <ContactSummary>[];
    for (final id in ids) {
      final contact = contacts[id];
      if (contact == null) continue;
      final rec = receivable[id] ?? 0;
      final pay = payable[id] ?? 0;
      if (rec <= 0.001 && pay <= 0.001 && !active.contains(id)) continue;
      summaries.add(ContactSummary(
        contact: contact,
        contactUuid: id,
        totalReceivable: rec,
        totalPayable: pay,
        balance: rec - pay,
        outstandingAmount: (rec - pay).abs(),
      ));
    }
    summaries.sort((a, b) => b.outstandingAmount.compareTo(a.outstandingAmount));
    return summaries;
  }

  Future<List<ContactSummary>> getAllTimeContactSummaries() async {
    return getContactSummaries(DateTime(1970, 1, 1), DateTime(2100, 12, 31));
  }

  Future<List<PayableReceivableTrend>> getPayableReceivableTrendsForRange(
      DateTime start, DateTime end) async {
    final orders = await _liveOrders();
    final trends = <PayableReceivableTrend>[];
    DateTime cursor = DateTime(start.year, start.month, 1);
    while (!cursor.isAfter(DateTime(end.year, end.month, 1))) {
      final monthStart = DateTime(cursor.year, cursor.month, 1);
      final monthEnd = DateTime(cursor.year, cursor.month + 1, 0, 23, 59, 59);
      var billedSales = 0.0;
      var collected = 0.0;
      var dueSales = 0.0;
      var billedPurchases = 0.0;
      var paid = 0.0;
      var duePurchases = 0.0;
      for (final o in orders) {
        if (orderIsCancelled(o)) continue;
        if (o.orderDate.isBefore(monthStart) || o.orderDate.isAfter(monthEnd)) {
          continue;
        }
        final billed = orderEffectiveTotal(o);
        final due = orderBalanceDue(o);
        if (o.orderType == 'SALE') {
          billedSales += billed;
          collected += orderNetPaid(o);
          dueSales += due;
        } else if (o.orderType == 'PURCHASE') {
          billedPurchases += billed;
          paid += orderNetPaid(o);
          duePurchases += due;
        }
      }
      trends.add(PayableReceivableTrend(
        month: monthStart,
        totalReceivable: billedSales,
        receivedReceivable: collected,
        pendingReceivable: dueSales,
        totalPayable: billedPurchases,
        paidPayable: paid,
        pendingPayable: duePurchases,
        receivables: billedSales,
        payables: billedPurchases,
      ));
      cursor = DateTime(cursor.year, cursor.month + 1, 1);
    }
    return trends;
  }

  Future<List<ContactSummary>> getTopContactsByBalance(
      DateTime start, DateTime end, int limit) async {
    final summaries = await getContactSummaries(start, end);
    final ranked = summaries.where((s) => s.outstandingAmount > 0.001).toList()
      ..sort((a, b) => b.outstandingAmount.compareTo(a.outstandingAmount));
    if (ranked.length <= limit) return ranked;
    return ranked.take(limit).toList();
  }

  Future<OrderPaymentMix> getOrderPaymentMix(DateTime start, DateTime end) async {
    final orders = await _liveOrders();
    final rangeStart = _dayStart(start);
    final rangeEnd = _dayEnd(end);
    var salesUnpaid = 0.0;
    var salesPartial = 0.0;
    var salesPaid = 0.0;
    var purchasesUnpaid = 0.0;
    var purchasesPartial = 0.0;
    var purchasesPaid = 0.0;

    for (final o in orders) {
      if (orderIsCancelled(o)) continue;
      if (o.orderDate.isBefore(rangeStart) || o.orderDate.isAfter(rangeEnd)) {
        continue;
      }
      final amount = orderEffectiveTotal(o);
      final status = o.paymentStatus;
      if (o.orderType == 'SALE') {
        if (status == 'PAID') {
          salesPaid += amount;
        } else if (status == 'PARTIALLY_PAID') {
          salesPartial += amount;
        } else {
          salesUnpaid += amount;
        }
      } else if (o.orderType == 'PURCHASE') {
        if (status == 'PAID') {
          purchasesPaid += amount;
        } else if (status == 'PARTIALLY_PAID') {
          purchasesPartial += amount;
        } else {
          purchasesUnpaid += amount;
        }
      }
    }

    return OrderPaymentMix(
      salesUnpaid: salesUnpaid,
      salesPartial: salesPartial,
      salesPaid: salesPaid,
      purchasesUnpaid: purchasesUnpaid,
      purchasesPartial: purchasesPartial,
      purchasesPaid: purchasesPaid,
    );
  }

  Future<StatusDistribution> getPaymentStatusDistribution(
      DateTime start, DateTime end) async {
    final mix = await getOrderPaymentMix(start, end);
    return StatusDistribution(
      pendingPayables: mix.purchasesUnpaid,
      partialPayables: mix.purchasesPartial,
      paidPayables: mix.purchasesPaid,
      pendingReceivables: mix.salesUnpaid,
      partialReceivables: mix.salesPartial,
      receivedReceivables: mix.salesPaid,
    );
  }

  Future<List<CategoryIncome>> getIncomeByCategory(DateTime start, DateTime end,
      {List<String>? tagUuids}) async {
    final rows = await _cashByCategory(
      types: _incomeTypes,
      categoryType: 'INCOME',
      start: start,
      end: end,
    );
    return [
      for (final row in rows)
        CategoryIncome(category: row.category, totalAmount: row.totalAmount),
    ];
  }

  Future<CategoryStatistics> getCategoryStatistics(
      String categoryUuid, DateTime start, DateTime end,
      {List<String>? tagUuids}) async {
    final types = [..._incomeTypes, ..._expenseTypes];
    final txs = await _processedCashTxs(start: start, end: end, types: types);
    final uncategorized = categoryUuid == _uncategorizedFilterUuid ||
        CategoryCatalog.isUncategorized(categoryUuid);
    var total = 0.0;
    var count = 0;
    for (final t in txs) {
      final matches = uncategorized
          ? (t.categoryUuid == null || t.categoryUuid!.isEmpty)
          : t.categoryUuid == categoryUuid;
      if (!matches) continue;
      total += t.amount;
      count++;
    }
    return CategoryStatistics(totalAmount: total, count: count);
  }

  Future<TradePeriodSummary> getTradePeriodSummary(
      DateTime start, DateTime end) async {
    final orders = await _liveOrders();
    final rangeStart = _dayStart(start);
    final rangeEnd = _dayEnd(end);
    var salesCount = 0;
    var salesBilled = 0.0;
    var salesCollected = 0.0;
    var salesDue = 0.0;
    var purchasesCount = 0;
    var purchasesBilled = 0.0;
    var purchasesPaid = 0.0;
    var purchasesDue = 0.0;

    for (final o in orders) {
      if (orderIsCancelled(o)) continue;
      if (o.orderDate.isBefore(rangeStart) || o.orderDate.isAfter(rangeEnd)) {
        continue;
      }
      final billed = orderEffectiveTotal(o);
      final due = orderBalanceDue(o);
      if (o.orderType == 'SALE') {
        salesCount++;
        salesBilled += billed;
        salesCollected += orderNetPaid(o);
        salesDue += due;
      } else if (o.orderType == 'PURCHASE') {
        purchasesCount++;
        purchasesBilled += billed;
        purchasesPaid += orderNetPaid(o);
        purchasesDue += due;
      }
    }

    return TradePeriodSummary(
      salesCount: salesCount,
      salesBilled: salesBilled,
      salesCollected: salesCollected,
      salesDue: salesDue,
      purchasesCount: purchasesCount,
      purchasesBilled: purchasesBilled,
      purchasesPaid: purchasesPaid,
      purchasesDue: purchasesDue,
    );
  }

  Future<GrossProfitSummary> getGrossProfitSummary(
      DateTime start, DateTime end) async {
    final categoriesRepo = CategoriesRepository(_database);
    final period = DateRangeState(
      startDate: _dayStart(start),
      endDate: _dayEnd(end),
      type: DateRangeType.custom,
    );
    final byKey = await categoriesRepo.loadPeriodPerformanceByCategory(period);
    final catalog = await (_database.select(_database.productCategories)
          ..where((c) => c.isDeleted.equals(false)))
        .get();
    final catalogById = {for (final c in catalog) c.uuid: c};

    final rows = <CategoryGrossProfitRow>[];
    var revenue = 0.0;
    var cogs = 0.0;
    for (final entry in byKey.entries) {
      final perf = entry.value;
      if (perf.revenue.abs() < 0.001 && perf.cogs.abs() < 0.001) continue;
      revenue += perf.revenue;
      cogs += perf.cogs;
      final uncategorized = CategoryCatalog.isUncategorized(entry.key);
      rows.add(CategoryGrossProfitRow(
        category: uncategorized ? null : catalogById[entry.key],
        isUncategorized: uncategorized,
        period: perf,
      ));
    }
    rows.sort((a, b) => b.period.grossProfit.compareTo(a.period.grossProfit));
    return GrossProfitSummary(revenue: revenue, cogs: cogs, byCategory: rows);
  }

  Future<List<GrossProfitTrend>> getGrossProfitTrendsForRange(
      DateTime start, DateTime end) async {
    final categoriesRepo = CategoriesRepository(_database);
    final trends = <GrossProfitTrend>[];
    DateTime cursor = DateTime(start.year, start.month, 1);
    while (!cursor.isAfter(DateTime(end.year, end.month, 1))) {
      final monthStart = DateTime(cursor.year, cursor.month, 1);
      final monthEnd = DateTime(cursor.year, cursor.month + 1, 0, 23, 59, 59);
      final period = DateRangeState(
        startDate: monthStart,
        endDate: monthEnd,
        type: DateRangeType.month,
      );
      final byKey = await categoriesRepo.loadPeriodPerformanceByCategory(period);
      var revenue = 0.0;
      var cogs = 0.0;
      for (final perf in byKey.values) {
        revenue += perf.revenue;
        cogs += perf.cogs;
      }
      trends.add(GrossProfitTrend(
        month: monthStart,
        revenue: revenue,
        cogs: cogs,
      ));
      cursor = DateTime(cursor.year, cursor.month + 1, 1);
    }
    return trends;
  }

  Future<TradeAgingSnapshot> getTradeAgingSnapshot() async {
    final orders = await _liveOrders();
    final live = orders.where((o) => !orderIsCancelled(o)).toList();
    return TradeAgingSnapshot(
      receivable: computeOrderAging(live, orderType: 'SALE'),
      payable: computeOrderAging(live, orderType: 'PURCHASE'),
      saleOrders: live.where((o) => o.orderType == 'SALE').toList(),
      purchaseOrders: live.where((o) => o.orderType == 'PURCHASE').toList(),
    );
  }

  /// Financial summary for the transaction list's current filters.
  ///
  /// Cash rows use `CASH_IN` / `CASH_OUT` (legacy `INCOME` / `EXPENSE` still
  /// count).
  Stream<FinancialSummary> watchFinancialSummaryForTransactionFilters(
      TransactionFilters filters) {
    final totalIncome = _isExpenseTypeFilter(filters.type)
        ? Stream.value(0.0)
        : _watchTransactionSumByFilter(filters, _incomeTypes);
    final totalExpense = _isIncomeTypeFilter(filters.type)
        ? Stream.value(0.0)
        : _watchTransactionSumByFilter(filters, _expenseTypes);

    return Rx.combineLatest2(
      totalIncome,
      totalExpense,
      (income, expense) => FinancialSummary(
        totalIncome: income,
        totalExpense: expense,
        netBalance: income - expense,
      ),
    );
  }

  bool _isIncomeTypeFilter(String? type) =>
      type == 'INCOME' || type == 'CASH_IN';

  bool _isExpenseTypeFilter(String? type) =>
      type == 'EXPENSE' || type == 'CASH_OUT';

  Stream<double> _watchTransactionSumByFilter(
      TransactionFilters filters, List<String> types) {
    final query = _database.selectOnly(_database.transactions);
    query.addColumns([_database.transactions.amount.sum()]);

    Expression<bool> whereExpr = _database.transactions.type.isIn(types) &
        _database.transactions.isDeleted.equals(false);

    if (filters.startDate != null) {
      final startDate = DateTime(filters.startDate!.year,
          filters.startDate!.month, filters.startDate!.day, 0, 0, 0);
      whereExpr = whereExpr &
          _database.transactions.date.isBiggerOrEqualValue(startDate);
    }
    if (filters.endDate != null) {
      final endDate = DateTime(filters.endDate!.year, filters.endDate!.month,
          filters.endDate!.day, 23, 59, 59);
      whereExpr =
          whereExpr & _database.transactions.date.isSmallerOrEqualValue(endDate);
    }
    if (filters.categoryUuids != null && filters.categoryUuids!.isNotEmpty) {
      final containsUncategorized =
          filters.categoryUuids!.contains('uncategorized');
      final validCategoryUuids = filters.categoryUuids!
          .where((id) => id != 'uncategorized')
          .toList();
      if (containsUncategorized && validCategoryUuids.isNotEmpty) {
        whereExpr = whereExpr &
            (_database.transactions.categoryUuid.isIn(validCategoryUuids) |
                _database.transactions.categoryUuid.isNull());
      } else if (containsUncategorized) {
        whereExpr =
            whereExpr & _database.transactions.categoryUuid.isNull();
      } else {
        whereExpr = whereExpr &
            _database.transactions.categoryUuid.isIn(validCategoryUuids);
      }
    }
    if (filters.contactUuids != null && filters.contactUuids!.isNotEmpty) {
      whereExpr = whereExpr &
          _database.transactions.contactUuid.isIn(filters.contactUuids!);
    }
    if (filters.accountUuids != null && filters.accountUuids!.isNotEmpty) {
      final containsNoAccount = filters.accountUuids!.contains('no_account');
      final validAccountUuids =
          filters.accountUuids!.where((id) => id != 'no_account').toList();
      if (containsNoAccount && validAccountUuids.isNotEmpty) {
        whereExpr = whereExpr &
            (_database.transactions.accountUuid.isIn(validAccountUuids) |
                _database.transactions.accountUuid.isNull());
      } else if (containsNoAccount) {
        whereExpr = whereExpr & _database.transactions.accountUuid.isNull();
      } else {
        whereExpr = whereExpr &
            _database.transactions.accountUuid.isIn(validAccountUuids);
      }
    }
    if (filters.minAmount != null) {
      whereExpr = whereExpr &
          _database.transactions.amount
              .isBiggerOrEqualValue(filters.minAmount!);
    }
    if (filters.maxAmount != null) {
      whereExpr = whereExpr &
          _database.transactions.amount
              .isSmallerOrEqualValue(filters.maxAmount!);
    }

    final tagExpr =
        _database.buildTagExpression(filters.tagUuids ?? const []);
    if (tagExpr != null) {
      whereExpr = whereExpr & tagExpr;
    }

    var hasNotProcessedFilter = false;
    if (filters.statusCodes != null && filters.statusCodes!.isNotEmpty) {
      final statuses = filters.statusCodes!;
      bool has(String code) => statuses.contains(code);
      hasNotProcessedFilter = has('NOT_PROCESSED');

      final statusParts = <Expression<bool>>[];
      if (has('AUTO')) {
        statusParts.add(_database.transactions.isAutoGenerated.equals(true));
      }
      if (has('PROCESSED')) {
        statusParts.add(_database.transactions.processedDate.isNotNull());
      }
      if (has('NOT_PROCESSED')) {
        statusParts.add(_database.transactions.processedDate.isNull());
      }
      if (has('CHANGES')) {
        statusParts.add(_database.transactions.isNotSynced.equals(true));
      }
      if (statusParts.isNotEmpty) {
        whereExpr =
            whereExpr & statusParts.reduce((a, b) => a | b);
      }
    }

    if (!hasNotProcessedFilter) {
      whereExpr =
          whereExpr & _database.transactions.processedDate.isNotNull();
    }

    query.where(whereExpr);
    return query
        .watchSingle()
        .map((row) => row.read(_database.transactions.amount.sum()) ?? 0.0);
  }
}
