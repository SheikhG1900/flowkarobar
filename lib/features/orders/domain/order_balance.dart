import 'package:flowpaisa/core/database/database.dart';

/// Order-level AR/AP / refund math from cached projections on [Order]:
/// [Order.amountPaid], [Order.amountRefunded], [Order.returnCredit].
///
/// Source of truth remains transactions + claimed returns; those three fields
/// are refreshed in [OrdersRepository] alongside payment/refund status.

double orderEffectiveTotal(Order order) {
  return (order.totalAmount - order.returnCredit)
      .clamp(0, double.infinity)
      .toDouble();
}

/// Amount still owed on the invoice (customer → us for SALE, us → supplier
/// for PURCHASE). Never negative.
double orderBalanceDue(Order order) {
  return (orderEffectiveTotal(order) - order.amountPaid)
      .clamp(0, double.infinity)
      .toDouble();
}

/// Reverse-cash still owed back after returns/overpay
/// (`paid − cashRefunded − effective`).
double orderRefundDue(Order order) {
  return (order.amountPaid - order.amountRefunded - orderEffectiveTotal(order))
      .clamp(0, double.infinity)
      .toDouble();
}

bool orderHasOpenBalance(Order order) => orderBalanceDue(order) > 0.001;

bool orderHasRefundDue(Order order) => orderRefundDue(order) > 0.001;

bool orderIsCancelled(Order order) => order.deliveryStatus == 'CANCELLED';

/// Trade AR/AP candidate: not deleted, not cancelled, still has balance due.
bool orderIsOpenTradeBalance(Order order, {required String orderType}) {
  return !order.isDeleted &&
      !orderIsCancelled(order) &&
      order.orderType == orderType &&
      orderHasOpenBalance(order);
}
