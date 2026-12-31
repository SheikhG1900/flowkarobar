import 'package:drift/drift.dart';
import 'package:flowkarobar/core/constants/app_constants.dart';
import 'package:flowkarobar/core/database/database.dart';
import 'package:flowkarobar/features/categories/domain/category_budget_models.dart';
import 'package:flowkarobar/features/categories/domain/category_catalog.dart';
import 'package:flowkarobar/features/categories/domain/category_stock_models.dart';
import 'package:flowkarobar/features/inventory/domain/batch_models.dart';
import 'package:flowkarobar/features/orders/domain/return_batch_labels.dart';
import 'package:flowkarobar/features/transactions/domain/models.dart';
import 'package:flowkarobar/features/transactions/domain/transaction_related_context.dart';
import 'package:flowkarobar/shared/models/date_range_state.dart';
import 'package:rxdart/rxdart.dart';
import 'package:uuid/uuid.dart';

class CategoriesRepository {
  final AppDatabase _database;

  CategoriesRepository(this._database);

  Category _toCategory(ProductCategory c) {
    return Category(
      uuid: c.uuid,
      name: c.name,
      icon: c.icon ?? 'category',
      color: c.color ?? '#9E9E9E',
      type: 'EXPENSE',
      isDefault: AppConstants.isSystemCashCategory(c.uuid),
      isDeleted: c.isDeleted,
      createdAt: c.createdAt,
      updatedAt: c.updatedAt,
      isNotSynced: c.isNotSynced,
    );
  }

  /// Watch all categories (excluding soft-deleted)
  Stream<List<Category>> watchAllCategories() {
    return (_database.select(_database.productCategories)
          ..where((c) => c.isDeleted.equals(false))
          ..orderBy([(c) => OrderingTerm.asc(c.name)]))
        .watch()
        .map((list) => list.map(_toCategory).toList());
  }

  /// Catalog categories only (excludes Sale / Purchase / Damaged / Order Expenses).
  Stream<List<ProductCategory>> watchCatalogCategories() {
    return (_database.select(_database.productCategories)
          ..where((c) => c.isDeleted.equals(false))
          ..orderBy([(c) => OrderingTerm.asc(c.name)]))
        .watch()
        .map((list) => list
            .where((c) => !AppConstants.isSystemCashCategory(c.uuid))
            .toList());
  }

  Future<List<Category>> getAllCategories() async {
    final list = await (_database.select(_database.productCategories)
          ..where((c) => c.isDeleted.equals(false))
          ..orderBy([(c) => OrderingTerm.asc(c.name)]))
        .get();
    return list.map(_toCategory).toList();
  }

  Stream<List<Category>> watchCategoriesByType(String type) {
    return watchAllCategories();
  }

  Stream<List<CategoryWithUsage>> watchCategoriesWithUsage(String type) {
    return watchAllCategories().map((list) {
      return list
          .map((c) => CategoryWithUsage(category: c, usageCount: 0))
          .toList();
    });
  }

  Future<Category?> getCategoryByUuid(String uuid) async {
    final c = await getProductCategoryByUuid(uuid);
    if (c == null) return null;
    return _toCategory(c);
  }

  Future<ProductCategory?> getProductCategoryByUuid(String uuid) {
    return (_database.select(_database.productCategories)
          ..where((c) => c.uuid.equals(uuid) & c.isDeleted.equals(false)))
        .getSingleOrNull();
  }

  Future<String> createCategory(ProductCategoriesCompanion category) async {
    final uuid = category.uuid.present ? category.uuid.value : const Uuid().v4();
    await _database.into(_database.productCategories).insert(
          category.copyWith(
            uuid: Value(uuid),
            isNotSynced: const Value(true),
          ),
        );
    return uuid;
  }

  Future<bool> updateCategory(Category category) async {
    final companion = ProductCategoriesCompanion(
      name: Value(category.name),
      icon: Value(category.icon),
      color: Value(category.color),
      updatedAt: Value(DateTime.now()),
      isNotSynced: const Value(true),
    );
    final count = await (_database.update(_database.productCategories)
          ..where((c) => c.uuid.equals(category.uuid)))
        .write(companion);
    return count > 0;
  }

  Future<bool> categoryHasTransactions(String categoryUuid) async {
    final row = await (_database.select(_database.transactions)
          ..where((t) =>
              t.categoryUuid.equals(categoryUuid) & t.isDeleted.equals(false))
          ..limit(1))
        .getSingleOrNull();
    return row != null;
  }

  Future<bool> categoryHasProducts(String categoryUuid) async {
    final row = await (_database.select(_database.products)
          ..where((p) =>
              p.categoryUuid.equals(categoryUuid) & p.isDeleted.equals(false))
          ..limit(1))
        .getSingleOrNull();
    if (row != null) return true;
    final selling = await (_database.select(_database.sellingProducts)
          ..where((p) =>
              p.categoryUuid.equals(categoryUuid) & p.isDeleted.equals(false))
          ..limit(1))
        .getSingleOrNull();
    return selling != null;
  }

  Future<int> deleteCategory(String uuid) {
    return (_database.update(_database.productCategories)
          ..where((c) => c.uuid.equals(uuid)))
        .write(
      ProductCategoriesCompanion(
        isDeleted: const Value(true),
        isNotSynced: const Value(true),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<int> softDeleteCategory(String uuid) => deleteCategory(uuid);

  Stream<void> _watchCatalogSources() {
    return Rx.merge<void>([
      _database.select(_database.productCategories).watch().map((_) {}),
      _database.select(_database.products).watch().map((_) {}),
      _database.select(_database.productBatches).watch().map((_) {}),
      _database.select(_database.goodsDeliveries).watch().map((_) {}),
      _database.select(_database.goodsDeliveryLines).watch().map((_) {}),
      _database.select(_database.goodsReceipts).watch().map((_) {}),
      _database.select(_database.goodsReceiptLines).watch().map((_) {}),
      _database.select(_database.orderReturns).watch().map((_) {}),
      _database.select(_database.orderReturnItems).watch().map((_) {}),
      _database.select(_database.orderItems).watch().map((_) {}),
      _database.select(_database.transactions).watch().map((_) {}),
    ]);
  }

  Stream<List<CategoryCatalogRow>> watchCatalogRows(DateRangeState period) {
    return _watchCatalogSources()
        .debounceTime(const Duration(milliseconds: 80))
        .asyncMap((_) => loadCatalogRows(period));
  }

  Stream<CategoryDetailSnapshot> watchCategoryDetail(
    String categoryUuid,
    DateRangeState period,
  ) {
    return _watchCatalogSources()
        .debounceTime(const Duration(milliseconds: 80))
        .asyncMap((_) => loadCategoryDetail(categoryUuid, period));
  }

  Future<List<CategoryCatalogRow>> loadCatalogRows(DateRangeState period) async {
    final categories = await (_database.select(_database.productCategories)
          ..where((c) => c.isDeleted.equals(false))
          ..orderBy([(c) => OrderingTerm.asc(c.name)]))
        .get();
    final catalog = categories
        .where((c) => !AppConstants.isSystemCashCategory(c.uuid))
        .toList();
    final products = await (_database.select(_database.products)
          ..where((p) => p.isDeleted.equals(false)))
        .get();
    final lots = await (_database.select(_database.productBatches)
          ..where((b) => b.isDeleted.equals(false)))
        .get();
    final stockByKey = _stockByCategory(products, lots);
    final periodByKey = (await _periodPerformance(products, period)).byCategory;

    final rows = <CategoryCatalogRow>[
      for (final c in catalog)
        CategoryCatalogRow(
          category: c,
          stock: stockByKey[c.uuid] ?? CategoryStockStats.empty,
          period: periodByKey[c.uuid] ?? CategoryPeriodPerformance.empty,
        ),
    ];

    final uncategorizedStock =
        stockByKey[CategoryCatalog.uncategorizedUuid] ?? CategoryStockStats.empty;
    if (uncategorizedStock.productCount > 0) {
      rows.add(
        CategoryCatalogRow(
          category: null,
          stock: uncategorizedStock,
          period: periodByKey[CategoryCatalog.uncategorizedUuid] ??
              CategoryPeriodPerformance.empty,
        ),
      );
    }
    return rows;
  }

  Future<CategoryDetailSnapshot> loadCategoryDetail(
    String categoryUuid,
    DateRangeState period,
  ) async {
    final uncategorized = CategoryCatalog.isUncategorized(categoryUuid);
    final category =
        uncategorized ? null : await getProductCategoryByUuid(categoryUuid);
    final products = await (_database.select(_database.products)
          ..where((p) => p.isDeleted.equals(false))
          ..orderBy([(p) => OrderingTerm.asc(p.name)]))
        .get();
    final inCategory = products.where((p) {
      if (uncategorized) {
        return p.categoryUuid == null ||
            AppConstants.isSystemCashCategory(p.categoryUuid);
      }
      return p.categoryUuid == categoryUuid;
    }).toList();
    final lots = await (_database.select(_database.productBatches)
          ..where((b) => b.isDeleted.equals(false)))
        .get();
    final stockByKey = _stockByCategory(inCategory, lots);
    final key = uncategorized ? CategoryCatalog.uncategorizedUuid : categoryUuid;
    final isCashCategory = await _isCashCategory(
      categoryUuid: categoryUuid,
      uncategorized: uncategorized,
      productCount: inCategory.length,
    );
    if (isCashCategory) {
      final cash = await _loadCashActivity(categoryUuid, period);
      return CategoryDetailSnapshot(
        category: category,
        stock: CategoryStockStats.empty,
        period: CategoryPeriodPerformance.empty,
        products: const [],
        isCashCategory: true,
        cashOverall: cash.overall,
        cashPeriod: cash.period,
        transactions: cash.transactions,
      );
    }
    final periodResult = await _periodPerformance(inCategory, period);
    return CategoryDetailSnapshot(
      category: category,
      stock: stockByKey[key] ?? CategoryStockStats.empty,
      period: periodResult.byCategory[key] ?? CategoryPeriodPerformance.empty,
      products: inCategory,
      productPeriod: periodResult.byProduct,
    );
  }

  Future<bool> _isCashCategory({
    required String categoryUuid,
    required bool uncategorized,
    required int productCount,
  }) async {
    if (uncategorized) return false;
    if (AppConstants.isSystemCashCategory(categoryUuid)) return true;
    if (productCount > 0) return false;
    if (await categoryHasProducts(categoryUuid)) return false;
    return categoryHasTransactions(categoryUuid);
  }

  Future<
      ({
        CategoryCashPeriod overall,
        CategoryCashPeriod period,
        List<TransactionWithDetails> transactions,
      })> _loadCashActivity(
    String categoryUuid,
    DateRangeState period,
  ) async {
    final query = _database.joinTransactionWithDetails(
      _database.select(_database.transactions),
    )
      ..where(
        _database.transactions.isDeleted.equals(false) &
            _database.transactions.categoryUuid.equals(categoryUuid),
      )
      ..orderBy([OrderingTerm.desc(_database.transactions.date)]);
    final rows = await query.get();
    final all = rows
        .map(
          (row) => TransactionWithDetails(
            transaction: row.readTable(_database.transactions),
            category:
                row.readTableOrNull(_database.productCategories)?.toCategory(),
            contact: row.readTableOrNull(_database.contacts),
            account: row.readTableOrNull(_database.accounts),
          ),
        )
        .toList();

    CategoryCashPeriod accumulate(Iterable<TransactionWithDetails> items) {
      var income = 0.0;
      var expense = 0.0;
      var count = 0;
      for (final item in items) {
        final tx = item.transaction;
        count++;
        if (transactionIsCashInflow(tx.type)) {
          income += tx.amount;
        } else if (transactionIsCashOutflow(tx.type)) {
          expense += tx.amount;
        }
      }
      return CategoryCashPeriod(
        income: income,
        expense: expense,
        transactionCount: count,
      );
    }

    final periodItems = all.where((item) {
      final date = item.transaction.date;
      return !date.isBefore(period.startDate) && !date.isAfter(period.endDate);
    }).toList();

    return (
      overall: accumulate(all),
      period: accumulate(periodItems),
      transactions: periodItems,
    );
  }

  String _categoryKey(String? categoryUuid) {
    if (categoryUuid == null ||
        categoryUuid.isEmpty ||
        AppConstants.isSystemCashCategory(categoryUuid)) {
      return CategoryCatalog.uncategorizedUuid;
    }
    return categoryUuid;
  }

  Map<String, CategoryStockStats> _stockByCategory(
    List<Product> products,
    List<ProductBatche> lots,
  ) {
    final lotsByProduct = <String, List<ProductBatche>>{};
    for (final lot in lots) {
      lotsByProduct.putIfAbsent(lot.productUuid, () => []).add(lot);
    }

    final builders = <String, _StockAcc>{};
    for (final product in products) {
      final key = _categoryKey(product.categoryUuid);
      final acc = builders.putIfAbsent(key, _StockAcc.new);
      acc.productCount++;
      if (product.isService) continue;

      var onHand = 0.0;
      var value = 0.0;
      for (final lot in lotsByProduct[product.uuid] ?? const <ProductBatche>[]) {
        if (!lot.isOpen) continue;
        if (ReturnBatchLabels.isDamagedLabel(lot.batchLabel)) continue;
        onHand += lot.remainingQuantity;
        value += lot.remainingQuantity * lot.effectiveCost;
      }
      acc.onHandQty += onHand;
      acc.stockValue += value;
      if (onHand <= 1e-9) {
        acc.outOfStockCount++;
      } else if (product.minStockAlert != null &&
          onHand <= product.minStockAlert!) {
        acc.lowStockCount++;
      }
    }

    return {
      for (final e in builders.entries)
        e.key: CategoryStockStats(
          productCount: e.value.productCount,
          onHandQty: e.value.onHandQty,
          stockValue: e.value.stockValue,
          lowStockCount: e.value.lowStockCount,
          outOfStockCount: e.value.outOfStockCount,
        ),
    };
  }

  Future<({
    Map<String, CategoryPeriodPerformance> byCategory,
    Map<String, CategoryPeriodPerformance> byProduct,
  })> _periodPerformance(
    List<Product> products,
    DateRangeState period,
  ) async {
    final productById = {for (final p in products) p.uuid: p};
    final acc = <String, _PeriodAcc>{};
    final productAcc = <String, _PeriodAcc>{};

    _PeriodAcc bucket(String? productUuid) {
      final product = productUuid == null ? null : productById[productUuid];
      final key = _categoryKey(product?.categoryUuid);
      return acc.putIfAbsent(key, _PeriodAcc.new);
    }

    _PeriodAcc productBucket(String productUuid) {
      return productAcc.putIfAbsent(productUuid, _PeriodAcc.new);
    }

    void addSale(String productUuid, double qty, double revenue, double cogs) {
      final row = bucket(productUuid);
      row.qtyOut += qty;
      row.revenue += revenue;
      row.cogs += cogs;
      final productRow = productBucket(productUuid);
      productRow.qtyOut += qty;
      productRow.revenue += revenue;
      productRow.cogs += cogs;
    }

    final deliveries = await (_database.select(_database.goodsDeliveries)
          ..where((d) =>
              d.isDeleted.equals(false) &
              d.deliveredAt.isBiggerOrEqualValue(period.startDate) &
              d.deliveredAt.isSmallerOrEqualValue(period.endDate)))
        .get();
    final deliveryIds = deliveries.map((d) => d.uuid).toList();
    if (deliveryIds.isNotEmpty) {
      final lines = await (_database.select(_database.goodsDeliveryLines)
            ..where((l) =>
                l.deliveryUuid.isIn(deliveryIds) & l.isDeleted.equals(false)))
          .get();
      final itemIds = lines.map((l) => l.orderItemUuid).toSet().toList();
      final items = itemIds.isEmpty
          ? const <OrderItem>[]
          : await (_database.select(_database.orderItems)
                ..where((i) => i.uuid.isIn(itemIds)))
              .get();
      final itemById = {for (final i in items) i.uuid: i};

      for (final line in lines) {
        final item = itemById[line.orderItemUuid];
        final productUuid = line.productUuid ?? item?.productUuid;
        if (productUuid == null || !productById.containsKey(productUuid)) {
          continue;
        }
        final unitPrice = item?.discountedUnitPrice ?? item?.unitPrice ?? 0.0;
        addSale(
          productUuid,
          line.quantity,
          line.quantity * unitPrice,
          line.quantity * line.unitCogs,
        );
      }
    }

    final receipts = await (_database.select(_database.goodsReceipts)
          ..where((r) =>
              r.isDeleted.equals(false) &
              r.receivedAt.isBiggerOrEqualValue(period.startDate) &
              r.receivedAt.isSmallerOrEqualValue(period.endDate)))
        .get();
    final receiptIds = receipts.map((r) => r.uuid).toList();
    if (receiptIds.isNotEmpty) {
      final lines = await (_database.select(_database.goodsReceiptLines)
            ..where((l) =>
                l.receiptUuid.isIn(receiptIds) & l.isDeleted.equals(false)))
          .get();
      for (final line in lines) {
        if (!productById.containsKey(line.productUuid)) continue;
        bucket(line.productUuid).qtyIn += line.quantity;
      }
    }

    final returns = await (_database.select(_database.orderReturns)
          ..where((r) =>
              r.isDeleted.equals(false) &
              r.orderType.equals('SALE') &
              r.date.isBiggerOrEqualValue(period.startDate) &
              r.date.isSmallerOrEqualValue(period.endDate)))
        .get();
    if (returns.isNotEmpty) {
      final returnById = {for (final r in returns) r.uuid: r};
      final returnItems = await (_database.select(_database.orderReturnItems)
            ..where((i) =>
                i.returnUuid.isIn(returnById.keys.toList()) &
                i.isDeleted.equals(false)))
          .get();

      final orderUuids = returns.map((r) => r.orderUuid).toSet().toList();
      final orderItems = orderUuids.isEmpty
          ? const <OrderItem>[]
          : await (_database.select(_database.orderItems)
                ..where((i) =>
                    i.orderUuid.isIn(orderUuids) & i.isDeleted.equals(false)))
              .get();
      final itemsByOrderProduct = <String, List<OrderItem>>{};
      for (final item in orderItems) {
        final p = item.productUuid;
        if (p == null) continue;
        itemsByOrderProduct
            .putIfAbsent('${item.orderUuid}|$p', () => [])
            .add(item);
      }

      final relatedItemIds = orderItems.map((i) => i.uuid).toList();
      final relatedDeliveryLines = relatedItemIds.isEmpty
          ? const <GoodsDeliveryLine>[]
          : await (_database.select(_database.goodsDeliveryLines)
                ..where((l) =>
                    l.orderItemUuid.isIn(relatedItemIds) &
                    l.isDeleted.equals(false)))
              .get();
      final cogsByItem = <String, ({double qty, double cogs})>{};
      for (final line in relatedDeliveryLines) {
        final prev = cogsByItem[line.orderItemUuid];
        cogsByItem[line.orderItemUuid] = (
          qty: (prev?.qty ?? 0) + line.quantity,
          cogs: (prev?.cogs ?? 0) + line.quantity * line.unitCogs,
        );
      }

      for (final item in returnItems) {
        if (!productById.containsKey(item.productUuid)) continue;
        final ret = returnById[item.returnUuid];
        if (ret == null) continue;
        final row = bucket(item.productUuid);
        final productRow = productBucket(item.productUuid);
        row.revenue -= item.quantity * item.refundUnitPrice;
        row.qtyIn += item.quantity;
        row.qtyOut -= item.quantity;
        productRow.revenue -= item.quantity * item.refundUnitPrice;
        productRow.qtyIn += item.quantity;
        productRow.qtyOut -= item.quantity;

        final matched =
            itemsByOrderProduct['${ret.orderUuid}|${item.productUuid}'] ??
                const <OrderItem>[];
        var qty = 0.0;
        var cogs = 0.0;
        for (final oi in matched) {
          final stats = cogsByItem[oi.uuid];
          if (stats == null) continue;
          qty += stats.qty;
          cogs += stats.cogs;
        }
        if (qty > 1e-9) {
          final reversed = item.quantity * (cogs / qty);
          row.cogs -= reversed;
          productRow.cogs -= reversed;
        }
      }
    }

    CategoryPeriodPerformance toPerf(_PeriodAcc value) =>
        CategoryPeriodPerformance(
          revenue: value.revenue,
          cogs: value.cogs,
          qtyIn: value.qtyIn,
          qtyOut: value.qtyOut,
        );

    return (
      byCategory: {
        for (final e in acc.entries) e.key: toPerf(e.value),
      },
      byProduct: {
        for (final e in productAcc.entries) e.key: toPerf(e.value),
      },
    );
  }

  /// Period revenue / COGS keyed by product category (`__uncategorized__` when unset).
  Future<Map<String, CategoryPeriodPerformance>> loadPeriodPerformanceByCategory(
    DateRangeState period,
  ) async {
    final products = await (_database.select(_database.products)
          ..where((p) => p.isDeleted.equals(false)))
        .get();
    return (await _periodPerformance(products, period)).byCategory;
  }

  /// Live period P&L by category. Recomputes when deliveries, returns, or
  /// catalog rows change.
  Stream<Map<String, CategoryPeriodPerformance>>
      watchPeriodPerformanceByCategory(DateRangeState period) {
    return _watchCatalogSources()
        .debounceTime(const Duration(milliseconds: 80))
        .asyncMap((_) => loadPeriodPerformanceByCategory(period));
  }

  Future<CategoryBudgetSnapshot> getCategoryBudgetSnapshot(
    String categoryUuid,
    DateRangeState period, {
    List<String>? tagUuids,
  }) async {
    final c = await getCategoryByUuid(categoryUuid) ??
        Category(
          uuid: categoryUuid,
          name: 'Unknown',
          icon: '',
          color: '',
          type: 'EXPENSE',
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        );
    final nets = await _netAmounts(
      categoryUuids: [categoryUuid],
      start: period.startDate,
      end: period.endDate,
      type: c.type,
    );
    final count = await _transactionCount(
      categoryUuid: categoryUuid,
      start: period.startDate,
      end: period.endDate,
    );
    return CategoryBudgetSnapshot(
      category: c,
      period: period,
      netAmount: nets[categoryUuid] ?? 0.0,
      budgetAmount: 0.0,
      transactionCount: count,
      overallNetAmount: nets[categoryUuid] ?? 0.0,
      overallBudgetAmount: 0.0,
    );
  }

  Stream<CategoryBudgetSnapshot> watchCategoryBudgetSnapshot(
    String categoryUuid,
    DateRangeState period, {
    List<String>? tagUuids,
  }) {
    return _database
        .select(_database.transactions)
        .watch()
        .asyncMap((_) => getCategoryBudgetSnapshot(categoryUuid, period,
            tagUuids: tagUuids));
  }

  Stream<Map<String, double>> watchCategoryNetAmountsForCategories(
    List<String> categoryUuids,
    DateTime start,
    DateTime end,
    String type, {
    List<String>? tagUuids,
  }) {
    return _database.select(_database.transactions).watch().asyncMap(
          (_) => _netAmounts(
            categoryUuids: categoryUuids,
            start: start,
            end: end,
            type: type,
          ),
        );
  }

  Stream<double> watchAmountByType(
    String type,
    DateTime start,
    DateTime end, {
    List<String>? tagUuids,
  }) {
    return _database.select(_database.transactions).watch().asyncMap((_) async {
      final txs = await (_database.select(_database.transactions)
            ..where((t) =>
                t.isDeleted.equals(false) &
                t.type.isIn(cashTypesForFilter(type)) &
                t.date.isBiggerOrEqualValue(start) &
                t.date.isSmallerOrEqualValue(end)))
          .get();
      return txs.fold<double>(0, (s, t) => s + t.amount);
    });
  }

  Stream<double> watchUncategorizedAmountByType(
    String type,
    DateTime start,
    DateTime end, {
    List<String>? tagUuids,
  }) {
    return _database.select(_database.transactions).watch().asyncMap((_) async {
      final txs = await (_database.select(_database.transactions)
            ..where((t) =>
                t.isDeleted.equals(false) &
                t.type.isIn(cashTypesForFilter(type)) &
                t.categoryUuid.isNull() &
                t.date.isBiggerOrEqualValue(start) &
                t.date.isSmallerOrEqualValue(end)))
          .get();
      return txs.fold<double>(0, (s, t) => s + t.amount);
    });
  }

  Future<Map<String, double>> _netAmounts({
    required List<String> categoryUuids,
    required DateTime start,
    required DateTime end,
    required String type,
  }) async {
    if (categoryUuids.isEmpty) return {};
    final txs = await (_database.select(_database.transactions)
          ..where((t) =>
              t.isDeleted.equals(false) &
              t.type.isIn(cashTypesForFilter(type)) &
              t.categoryUuid.isIn(categoryUuids) &
              t.date.isBiggerOrEqualValue(start) &
              t.date.isSmallerOrEqualValue(end)))
        .get();
    final map = <String, double>{};
    for (final t in txs) {
      final id = t.categoryUuid;
      if (id == null) continue;
      map[id] = (map[id] ?? 0) + t.amount;
    }
    return map;
  }

  Future<int> _transactionCount({
    required String categoryUuid,
    required DateTime start,
    required DateTime end,
  }) async {
    final txs = await (_database.select(_database.transactions)
          ..where((t) =>
              t.isDeleted.equals(false) &
              t.categoryUuid.equals(categoryUuid) &
              t.date.isBiggerOrEqualValue(start) &
              t.date.isSmallerOrEqualValue(end)))
        .get();
    return txs.length;
  }

  Future<void> updateCategoryBudgetFields(
    dynamic category, {
    dynamic monthlyBudget,
    dynamic quarterlyBudget,
    dynamic yearlyBudget,
    dynamic overallBudget,
  }) async {
    // Budgets are no longer stored on product categories.
  }
}

class _StockAcc {
  int productCount = 0;
  double onHandQty = 0;
  double stockValue = 0;
  int lowStockCount = 0;
  int outOfStockCount = 0;
}

class _PeriodAcc {
  double revenue = 0;
  double cogs = 0;
  double qtyIn = 0;
  double qtyOut = 0;
}
