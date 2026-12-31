import 'package:flowkarobar/core/database/database.dart';
import 'package:flowkarobar/features/categories/domain/category_stock_models.dart';
import 'package:flowkarobar/features/orders/domain/order_aging.dart';

/// Period sales / purchases billed, collected, and still due.
class TradePeriodSummary {
  final int salesCount;
  final double salesBilled;
  final double salesCollected;
  final double salesDue;
  final int purchasesCount;
  final double purchasesBilled;
  final double purchasesPaid;
  final double purchasesDue;

  const TradePeriodSummary({
    this.salesCount = 0,
    this.salesBilled = 0,
    this.salesCollected = 0,
    this.salesDue = 0,
    this.purchasesCount = 0,
    this.purchasesBilled = 0,
    this.purchasesPaid = 0,
    this.purchasesDue = 0,
  });

  static const empty = TradePeriodSummary();

  bool get isEmpty => salesCount == 0 && purchasesCount == 0;
}

/// One product-category P&L row for the selected period.
class CategoryGrossProfitRow {
  final ProductCategory? category;
  final bool isUncategorized;
  final CategoryPeriodPerformance period;

  const CategoryGrossProfitRow({
    required this.category,
    required this.period,
    this.isUncategorized = false,
  });

  String get uuid =>
      category?.uuid ?? (isUncategorized ? '__uncategorized__' : '');

  String get name => category?.name ?? 'Uncategorized';
}

class GrossProfitSummary {
  final double revenue;
  final double cogs;
  final List<CategoryGrossProfitRow> byCategory;

  const GrossProfitSummary({
    this.revenue = 0,
    this.cogs = 0,
    this.byCategory = const [],
  });

  double get grossProfit => revenue - cogs;

  static const empty = GrossProfitSummary();

  bool get isEmpty =>
      revenue.abs() < 0.001 && cogs.abs() < 0.001 && byCategory.isEmpty;
}

/// Monthly revenue, COGS, and gross profit for the selected range.
class GrossProfitTrend {
  final DateTime month;
  final double revenue;
  final double cogs;

  const GrossProfitTrend({
    required this.month,
    this.revenue = 0,
    this.cogs = 0,
  });

  double get grossProfit => revenue - cogs;
}

/// Current receivable / payable aging plus open orders for drill-down.
class TradeAgingSnapshot {
  final AgingBreakdown receivable;
  final AgingBreakdown payable;
  final List<Order> saleOrders;
  final List<Order> purchaseOrders;

  const TradeAgingSnapshot({
    this.receivable = AgingBreakdown.empty,
    this.payable = AgingBreakdown.empty,
    this.saleOrders = const [],
    this.purchaseOrders = const [],
  });

  static const empty = TradeAgingSnapshot();

  bool get isEmpty => receivable.isEmpty && payable.isEmpty;
}

/// Order payment mix for the selected period (effective invoice totals).
class OrderPaymentMix {
  final double salesUnpaid;
  final double salesPartial;
  final double salesPaid;
  final double purchasesUnpaid;
  final double purchasesPartial;
  final double purchasesPaid;

  const OrderPaymentMix({
    this.salesUnpaid = 0,
    this.salesPartial = 0,
    this.salesPaid = 0,
    this.purchasesUnpaid = 0,
    this.purchasesPartial = 0,
    this.purchasesPaid = 0,
  });

  double get salesTotal => salesUnpaid + salesPartial + salesPaid;
  double get purchasesTotal => purchasesUnpaid + purchasesPartial + purchasesPaid;

  static const empty = OrderPaymentMix();

  bool get isEmpty => salesTotal <= 0 && purchasesTotal <= 0;
}
