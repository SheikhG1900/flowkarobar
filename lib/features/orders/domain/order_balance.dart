import 'package:flowkarobar/core/database/database.dart';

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

/// Cash still applied to the invoice after reverse-cash refunds.
/// Clamped at 0 so over-refunds cannot inflate [orderBalanceDue] above the
/// invoice.
double orderNetPaidAmounts(double paid, double refunded) {
  return (paid - refunded).clamp(0, double.infinity).toDouble();
}

double orderNetPaid(Order order) {
  return orderNetPaidAmounts(order.amountPaid, order.amountRefunded);
}

/// Amount still owed on the invoice (customer → us for SALE, us → supplier
/// for PURCHASE). Net paid is [Order.amountPaid] − [Order.amountRefunded].
/// Never negative.
double orderBalanceDue(Order order) {
  return (orderEffectiveTotal(order) - orderNetPaid(order))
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
