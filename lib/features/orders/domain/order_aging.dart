import 'package:flowkarobar/core/database/database.dart';
import 'package:flowkarobar/features/orders/domain/order_balance.dart';

/// Standard AR/AP aging buckets keyed off invoice [Order.dueDate]
/// (falls back to [Order.orderDate] when due date is null).
enum AgingBucket {
  current,
  d1to30,
  d31to60,
  d61to90,
  d90plus,
}

/// Outstanding balance split across [AgingBucket]s.
class AgingBreakdown {
  final double current;
  final double d1to30;
  final double d31to60;
  final double d61to90;
  final double d90plus;

  const AgingBreakdown({
    this.current = 0,
    this.d1to30 = 0,
    this.d31to60 = 0,
    this.d61to90 = 0,
    this.d90plus = 0,
  });

  static const empty = AgingBreakdown();

  double get total =>
      current + d1to30 + d31to60 + d61to90 + d90plus;

  double get overdue => total - current;

  bool get isEmpty => total <= 0.001;

  double amountFor(AgingBucket bucket) {
    switch (bucket) {
      case AgingBucket.current:
        return current;
      case AgingBucket.d1to30:
        return d1to30;
      case AgingBucket.d31to60:
        return d31to60;
      case AgingBucket.d61to90:
        return d61to90;
      case AgingBucket.d90plus:
        return d90plus;
    }
  }

  AgingBreakdown add(AgingBucket bucket, double amount) {
    if (amount <= 0) return this;
    switch (bucket) {
      case AgingBucket.current:
        return AgingBreakdown(
          current: current + amount,
          d1to30: d1to30,
          d31to60: d31to60,
          d61to90: d61to90,
          d90plus: d90plus,
        );
      case AgingBucket.d1to30:
        return AgingBreakdown(
          current: current,
          d1to30: d1to30 + amount,
          d31to60: d31to60,
          d61to90: d61to90,
          d90plus: d90plus,
        );
      case AgingBucket.d31to60:
        return AgingBreakdown(
          current: current,
          d1to30: d1to30,
          d31to60: d31to60 + amount,
          d61to90: d61to90,
          d90plus: d90plus,
        );
      case AgingBucket.d61to90:
        return AgingBreakdown(
          current: current,
          d1to30: d1to30,
          d31to60: d31to60,
          d61to90: d61to90 + amount,
          d90plus: d90plus,
        );
      case AgingBucket.d90plus:
        return AgingBreakdown(
          current: current,
          d1to30: d1to30,
          d31to60: d31to60,
          d61to90: d61to90,
          d90plus: d90plus + amount,
        );
    }
  }
}

/// Days past due: negative / zero ⇒ current. Uses calendar-day difference.
int orderDaysPastDue(Order order, {DateTime? asOf}) {
  final now = asOf ?? DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final raw = order.dueDate ?? order.orderDate;
  final dueDay = DateTime(raw.year, raw.month, raw.day);
  return today.difference(dueDay).inDays;
}

AgingBucket agingBucketForDaysPastDue(int daysPastDue) {
  if (daysPastDue <= 0) return AgingBucket.current;
  if (daysPastDue <= 30) return AgingBucket.d1to30;
  if (daysPastDue <= 60) return AgingBucket.d31to60;
  if (daysPastDue <= 90) return AgingBucket.d61to90;
  return AgingBucket.d90plus;
}

AgingBucket agingBucketForOrder(Order order, {DateTime? asOf}) {
  return agingBucketForDaysPastDue(orderDaysPastDue(order, asOf: asOf));
}

/// Sum open [orderBalanceDue] into aging buckets for [orderType].
AgingBreakdown computeOrderAging(
  Iterable<Order> orders, {
  required String orderType,
  DateTime? asOf,
}) {
  var breakdown = AgingBreakdown.empty;
  for (final o in orders) {
    if (!orderIsOpenTradeBalance(o, orderType: orderType)) continue;
    final due = orderBalanceDue(o);
    breakdown = breakdown.add(agingBucketForOrder(o, asOf: asOf), due);
  }
  return breakdown;
}

/// Open orders whose balance falls in [bucket] for [orderType].
List<Order> ordersInAgingBucket(
  Iterable<Order> orders, {
  required String orderType,
  required AgingBucket bucket,
  DateTime? asOf,
}) {
  final list = <Order>[];
  for (final o in orders) {
    if (!orderIsOpenTradeBalance(o, orderType: orderType)) continue;
    if (agingBucketForOrder(o, asOf: asOf) != bucket) continue;
    list.add(o);
  }
  list.sort((a, b) {
    final aDue = a.dueDate ?? a.orderDate;
    final bDue = b.dueDate ?? b.orderDate;
    return aDue.compareTo(bDue);
  });
  return list;
}
