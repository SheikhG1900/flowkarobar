import 'package:flowkarobar/core/database/database.dart';
import 'package:flowkarobar/features/transactions/domain/models.dart';

/// Live on-hand stock for a catalog category (always overall / as of now).
class CategoryStockStats {
  final int productCount;
  final double onHandQty;
  final double stockValue;
  final int lowStockCount;
  final int outOfStockCount;

  const CategoryStockStats({
    this.productCount = 0,
    this.onHandQty = 0,
    this.stockValue = 0,
    this.lowStockCount = 0,
    this.outOfStockCount = 0,
  });

  static const empty = CategoryStockStats();
}

/// Period sales performance from deliveries and sale returns.
class CategoryPeriodPerformance {
  final double revenue;
  final double cogs;
  final double qtyIn;
  final double qtyOut;

  const CategoryPeriodPerformance({
    this.revenue = 0,
    this.cogs = 0,
    this.qtyIn = 0,
    this.qtyOut = 0,
  });

  double get grossProfit => revenue - cogs;

  static const empty = CategoryPeriodPerformance();
}

/// One row on the Categories list.
class CategoryCatalogRow {
  /// Null for the uncategorized bucket.
  final ProductCategory? category;
  final CategoryStockStats stock;
  final CategoryPeriodPerformance period;

  const CategoryCatalogRow({
    required this.category,
    required this.stock,
    required this.period,
  });

  bool get isUncategorized => category == null;
  String get uuid => category?.uuid ?? '__uncategorized__';
}

/// Cash totals for a cash-posting or transaction-only category.
class CategoryCashPeriod {
  final double income;
  final double expense;
  final int transactionCount;

  const CategoryCashPeriod({
    this.income = 0,
    this.expense = 0,
    this.transactionCount = 0,
  });

  double get net => income - expense;

  static const empty = CategoryCashPeriod();
}

/// Detail payload: overall stock + period P&L + products, or cash activity.
class CategoryDetailSnapshot {
  final ProductCategory? category;
  final CategoryStockStats stock;
  final CategoryPeriodPerformance period;
  final List<Product> products;
  final Map<String, CategoryPeriodPerformance> productPeriod;
  final bool isCashCategory;
  final CategoryCashPeriod cashOverall;
  final CategoryCashPeriod cashPeriod;
  final List<TransactionWithDetails> transactions;

  const CategoryDetailSnapshot({
    required this.category,
    required this.stock,
    required this.period,
    required this.products,
    this.productPeriod = const {},
    this.isCashCategory = false,
    this.cashOverall = CategoryCashPeriod.empty,
    this.cashPeriod = CategoryCashPeriod.empty,
    this.transactions = const [],
  });

  bool get isUncategorized => category == null;
}
