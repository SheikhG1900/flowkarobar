/// Seller-dashboard aggregate metrics computed in bulk across all orders.
///
/// Mirrors the per-order formulas in `OrdersRepository`
/// (`getBalanceDueForOrder`, `getPayableToCustomerForOrder`,
/// `getReceivableFromSupplierForOrder`) but computed once for the whole
/// order book instead of per order, so the dashboard stays cheap even with
/// many orders.
class OrderDashboardMetrics {
  /// Sum of outstanding balance due on open SALE orders (what customers owe us).
  final double receivableFromCustomers;

  /// Sum of outstanding balance due on open PURCHASE orders (what we owe suppliers).
  final double payableToSuppliers;

  /// Sum of reverse-cash credit owed back on orders with `refundStatus == DUE`.
  final double refundDueAmount;

  /// Count of orders with `refundStatus == DUE`.
  final int refundDueCount;

  /// Count of SALE orders still pending/partially delivered.
  final int openToDeliverCount;

  /// Count of PURCHASE orders still pending/partially received.
  final int openToReceiveCount;

  /// Sum of [receivableFromCustomers] on orders whose `dueDate` has passed.
  final double overdueReceivable;

  /// Sum of [payableToSuppliers] on orders whose `dueDate` has passed.
  final double overduePayable;

  const OrderDashboardMetrics({
    this.receivableFromCustomers = 0,
    this.payableToSuppliers = 0,
    this.refundDueAmount = 0,
    this.refundDueCount = 0,
    this.openToDeliverCount = 0,
    this.openToReceiveCount = 0,
    this.overdueReceivable = 0,
    this.overduePayable = 0,
  });
}

/// One day's order total (sales or purchases) for a dashboard trend chart —
/// day bucket, amount, and order count.
class DailyOrderTotal {
  final DateTime date;
  final double total;
  final int count;

  const DailyOrderTotal({
    required this.date,
    required this.total,
    required this.count,
  });
}
