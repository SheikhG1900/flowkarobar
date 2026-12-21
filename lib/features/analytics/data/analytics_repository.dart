import 'package:drift/drift.dart';
import 'package:flowpaisa/core/database/database.dart';
import 'package:flowpaisa/features/orders/domain/order_balance.dart';
import 'package:flowpaisa/features/transactions/domain/models.dart';
import 'package:rxdart/rxdart.dart';

class AnalyticsRepository {
  final AppDatabase _database;

  AnalyticsRepository(this._database);

  Future<List<CategoryExpense>> getExpensesByCategory(
      DateTime start, DateTime end, {List<String>? tagUuids}) async {
    final startDate = DateTime(start.year, start.month, start.day, 0, 0, 0);
    final endDate = DateTime(end.year, end.month, end.day, 23, 59, 59);

    final netAmount = _database.transactions.amount.sum();

    Expression<bool> whereExpr = _database.transactions.date.isBetweenValues(startDate, endDate) &
        _database.transactions.isDeleted.equals(false);

    final query = _database.selectOnly(_database.transactions)
      ..addColumns([_database.transactions.categoryUuid, netAmount])
      ..where(whereExpr)
      ..groupBy([_database.transactions.categoryUuid]);

    final results = await query.get();
    final List<CategoryExpense> categoryExpenses = [];
    for (final row in results) {
      final categoryUuid = row.read(_database.transactions.categoryUuid);
      final net = row.read(netAmount) ?? 0.0;

      if (categoryUuid != null) {
        final category = await (_database.select(_database.productCategories)
              ..where((c) => c.uuid.equals(categoryUuid)))
            .getSingleOrNull();
        if (category != null) {
          // Wrap ProductCategory into Category model for visual rendering
          categoryExpenses.add(CategoryExpense(
              category: Category(
                uuid: category.uuid,
                name: category.name,
                icon: category.icon ?? 'category',
                color: category.color ?? '#9E9E9E',
                type: 'EXPENSE',
                isDefault: false,
                isDeleted: category.isDeleted,
                createdAt: category.createdAt,
                updatedAt: category.updatedAt,
                isNotSynced: category.isNotSynced,
              ), 
              totalAmount: net.abs()));
        }
      }
    }
    categoryExpenses.sort((a, b) => b.totalAmount.compareTo(a.totalAmount));
    return categoryExpenses;
  }

  Future<List<MonthlyFinancials>> getMonthlyTrends(int months, {List<String>? tagUuids}) async {
    final now = DateTime.now();
    final List<MonthlyFinancials> trends = [];
    for (int i = months - 1; i >= 0; i--) {
      final month = DateTime(now.year, now.month - i, 1);
      final start = DateTime(month.year, month.month, 1);
      final end = DateTime(month.year, month.month + 1, 0, 23, 59, 59);
      final income = await _getTotalByType('CASH_IN', start, end);
      final expense = await _getTotalByType('CASH_OUT', start, end);
      trends.add(
          MonthlyFinancials(month: start, income: income, expense: expense));
    }
    return trends;
  }

  Future<List<MonthlyFinancials>> getMonthlyTrendsForRange(
      DateTime rangeStart, DateTime rangeEnd, {List<String>? tagUuids}) async {
    final List<MonthlyFinancials> trends = [];
    DateTime cursor = DateTime(rangeStart.year, rangeStart.month, 1);
    while (!cursor.isAfter(DateTime(rangeEnd.year, rangeEnd.month, 1))) {
      final start = DateTime(cursor.year, cursor.month, 1);
      final end = DateTime(cursor.year, cursor.month + 1, 0, 23, 59, 59);
      final income = await _getTotalByType('CASH_IN', start, end);
      final expense = await _getTotalByType('CASH_OUT', start, end);
      trends.add(
          MonthlyFinancials(month: start, income: income, expense: expense));
      cursor = DateTime(cursor.year, cursor.month + 1, 1);
    }
    return trends;
  }

  Future<double> _getTotalByType(
      String type, DateTime start, DateTime end) async {
    Expression<bool> whereExpr = _database.transactions.type.equals(type) &
        _database.transactions.date.isBetweenValues(start, end) &
        _database.transactions.isDeleted.equals(false);

    final result = await (_database.selectOnly(_database.transactions)
          ..addColumns([_database.transactions.amount.sum()])
          ..where(whereExpr))
        .getSingle();
    return result.read(_database.transactions.amount.sum()) ?? 0.0;
  }

  Future<List<ContactSummary>> getContactSummaries(
      DateTime start, DateTime end) async {
    return []; 
  }

  Future<List<ContactSummary>> getAllTimeContactSummaries() async {
    return [];
  }

  Future<FinancialSummary> getFinancialSummary(DateTime start, DateTime end, {List<String>? tagUuids}) async {
    final income = await _getTotalByType('CASH_IN', start, end);
    final expense = await _getTotalByType('CASH_OUT', start, end);
    return FinancialSummary(totalIncome: income, totalExpense: expense, netBalance: income - expense);
  }

  Future<FinancialSummary> getAllTimeFinancialSummary() async {
    final now = DateTime.now();
    final start = DateTime(now.year - 10, 1, 1);
    final end = DateTime(now.year + 10, 1, 1);
    return getFinancialSummary(start, end);
  }

  Future<List<PayableReceivableTrend>> getPayableReceivableTrendsForRange(DateTime start, DateTime end) async {
    return [];
  }

  Future<List<ContactSummary>> getTopContactsByBalance(DateTime start, DateTime end, int limit) async {
    return [];
  }

  Future<StatusDistribution> getPaymentStatusDistribution(DateTime start, DateTime end) async {
    return StatusDistribution();
  }

  Future<List<CategoryIncome>> getIncomeByCategory(DateTime start, DateTime end, {List<String>? tagUuids}) async {
    return [];
  }

  Future<CategoryStatistics> getCategoryStatistics(String categoryUuid, DateTime start, DateTime end, {List<String>? tagUuids}) async {
    return CategoryStatistics();
  }

  /// Financial summary for the transaction list's current filters.
  ///
  /// Cash rows use `CASH_IN` / `CASH_OUT` (legacy `INCOME` / `EXPENSE` still
  /// count). Trade payable/receivable come from open purchase/sale balances.
  Stream<FinancialSummary> watchFinancialSummaryForTransactionFilters(
      TransactionFilters filters) {
    final totalIncome = _isExpenseTypeFilter(filters.type)
        ? Stream.value(0.0)
        : _watchTransactionSumByFilter(filters, _incomeTypes);
    final totalExpense = _isIncomeTypeFilter(filters.type)
        ? Stream.value(0.0)
        : _watchTransactionSumByFilter(filters, _expenseTypes);

    final skipTradeBalances =
        filters.accountUuids != null && filters.accountUuids!.isNotEmpty;
    final tradeBalances = skipTradeBalances
        ? Stream.value((payable: 0.0, receivable: 0.0))
        : _watchTradeBalancesForFilters(filters);

    return Rx.combineLatest3(
      totalIncome,
      totalExpense,
      tradeBalances,
      (income, expense, balances) => FinancialSummary(
        totalIncome: income,
        totalExpense: expense,
        totalPayable: balances.payable,
        totalReceivable: balances.receivable,
        netBalance: income - expense,
      ),
    );
  }

  static const _incomeTypes = ['INCOME', 'CASH_IN'];
  static const _expenseTypes = ['EXPENSE', 'CASH_OUT'];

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
      if (has('SCHEDULED')) {
        statusParts.add(_database.transactions.isScheduled.equals(true));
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

  Stream<({double payable, double receivable})>
      _watchTradeBalancesForFilters(TransactionFilters filters) {
    return _database.select(_database.orders).watch().asyncMap((orders) async {
      final statuses = filters.statusCodes;
      final hasStatusFilter = statuses != null && statuses.isNotEmpty;
      final includePayable =
          !hasStatusFilter || statuses.contains('PAYABLE');
      final includeReceivable =
          !hasStatusFilter || statuses.contains('RECEIVABLE');

      Set<String>? categoryOrderUuids;
      if (filters.categoryUuids != null &&
          filters.categoryUuids!.isNotEmpty) {
        categoryOrderUuids =
            await _orderUuidsMatchingCategories(filters.categoryUuids!);
      }

      var payable = 0.0;
      var receivable = 0.0;
      for (final order in orders) {
        if (!_orderMatchesTradeFilters(order, filters, categoryOrderUuids)) {
          continue;
        }
        final due = orderBalanceDue(order);
        if (includePayable &&
            orderIsOpenTradeBalance(order, orderType: 'PURCHASE')) {
          payable += due;
        }
        if (includeReceivable &&
            orderIsOpenTradeBalance(order, orderType: 'SALE')) {
          receivable += due;
        }
      }
      return (payable: payable, receivable: receivable);
    });
  }

  bool _orderMatchesTradeFilters(
    Order order,
    TransactionFilters filters,
    Set<String>? categoryOrderUuids,
  ) {
    if (order.isDeleted || orderIsCancelled(order)) return false;

    if (filters.startDate != null) {
      final startDate = DateTime(filters.startDate!.year,
          filters.startDate!.month, filters.startDate!.day, 0, 0, 0);
      if (order.orderDate.isBefore(startDate)) return false;
    }
    if (filters.endDate != null) {
      final endDate = DateTime(filters.endDate!.year, filters.endDate!.month,
          filters.endDate!.day, 23, 59, 59);
      if (order.orderDate.isAfter(endDate)) return false;
    }
    if (filters.contactUuids != null && filters.contactUuids!.isNotEmpty) {
      if (order.contactUuid == null ||
          !filters.contactUuids!.contains(order.contactUuid)) {
        return false;
      }
    }
    if (categoryOrderUuids != null &&
        !categoryOrderUuids.contains(order.uuid)) {
      return false;
    }
    if (filters.minAmount != null || filters.maxAmount != null) {
      final due = orderBalanceDue(order);
      if (filters.minAmount != null && due < filters.minAmount!) return false;
      if (filters.maxAmount != null && due > filters.maxAmount!) return false;
    }
    return true;
  }

  Future<Set<String>> _orderUuidsMatchingCategories(
      List<String> categoryUuids) async {
    final containsUncategorized = categoryUuids.contains('uncategorized');
    final validCategoryUuids =
        categoryUuids.where((id) => id != 'uncategorized').toList();

    final query = _database.select(_database.orderItems).join([
      leftOuterJoin(
        _database.products,
        _database.products.uuid.equalsExp(_database.orderItems.productUuid),
      ),
    ])
      ..where(_database.orderItems.isDeleted.equals(false));

    final rows = await query.get();
    final matches = <String>{};
    for (final row in rows) {
      final item = row.readTable(_database.orderItems);
      final product = row.readTableOrNull(_database.products);
      final categoryUuid = product?.categoryUuid;
      final uncategorized = categoryUuid == null || categoryUuid.isEmpty;
      if (uncategorized && containsUncategorized) {
        matches.add(item.orderUuid);
      } else if (categoryUuid != null &&
          validCategoryUuids.contains(categoryUuid)) {
        matches.add(item.orderUuid);
      }
    }
    return matches;
  }
}
