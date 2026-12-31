import 'package:flowkarobar/core/database/database.dart';
import 'package:flowkarobar/features/orders/data/orders_repository.dart';
import 'package:flowkarobar/features/orders/domain/order_aging.dart';
import 'package:flowkarobar/features/orders/domain/order_balance.dart';

/// Bulk pay / receive for a contact against open order balances.
///
/// Cash is allocated to the primary side (sales when collecting, purchases when
/// paying). When [offsetOpposite] is true and both sides have dues, the smaller
/// side is cross-cleared first via paired order payments on the same account
/// (net cash impact ≈ 0), then [cashAmount] is applied to remaining primary dues.
class ContactBulkSettlementService {
  final OrdersRepository ordersRepository;

  ContactBulkSettlementService({
    required this.ordersRepository,
  });

  /// Clear all open balances: offset both sides fully, then cash-settle the net.
  Future<void> settleAll(
    String contactUuid, {
    required String accountUuid,
  }) async {
    final open = await _loadOpenOrders(contactUuid);
    final receivable = _sumDue(open.sales);
    final payable = _sumDue(open.purchases);
    final net = receivable - payable;
    final cash = net.abs();
    final isNetReceivable = net >= 0;

    await _settle(
      sales: open.sales,
      purchases: open.purchases,
      cashAmount: cash,
      isNetReceivable: isNetReceivable,
      offsetOpposite: receivable > 0.001 && payable > 0.001,
      accountUuid: accountUuid,
    );
  }

  /// Settle [cashAmount] against the primary side.
  ///
  /// When [offsetOpposite] is true, open opposite-side dues are cleared first
  /// (paired against primary), then [cashAmount] is applied to what remains.
  Future<void> settleAmount(
    String contactUuid,
    double cashAmount, {
    required bool isNetReceivable,
    required bool offsetOpposite,
    required String accountUuid,
  }) async {
    if (cashAmount < 0) return;

    final open = await _loadOpenOrders(contactUuid);
    await _settle(
      sales: open.sales,
      purchases: open.purchases,
      cashAmount: cashAmount,
      isNetReceivable: isNetReceivable,
      offsetOpposite: offsetOpposite,
      accountUuid: accountUuid,
    );
  }

  Future<void> _settle({
    required List<Order> sales,
    required List<Order> purchases,
    required double cashAmount,
    required bool isNetReceivable,
    required bool offsetOpposite,
    required String accountUuid,
  }) async {
    final primary = isNetReceivable ? sales : purchases;
    final opposite = isNetReceivable ? purchases : sales;

    if (offsetOpposite && primary.isNotEmpty && opposite.isNotEmpty) {
      final primaryDue = _sumDue(primary);
      final oppositeDue = _sumDue(opposite);
      final offsetAmt =
          primaryDue < oppositeDue ? primaryDue : oppositeDue;
      if (offsetAmt > 0.001) {
        // Paired CASH_IN (sale) + CASH_OUT (purchase) on same account ⇒ net ~0.
        await _allocate(
          orders: sales,
          amount: offsetAmt,
          accountUuid: accountUuid,
          descriptionPrefix: 'Bulk offset',
        );
        await _allocate(
          orders: purchases,
          amount: offsetAmt,
          accountUuid: accountUuid,
          descriptionPrefix: 'Bulk offset',
        );
      }
    }

    if (cashAmount > 0.001) {
      await _allocate(
        orders: primary,
        amount: cashAmount,
        accountUuid: accountUuid,
        descriptionPrefix: isNetReceivable ? 'Bulk collection' : 'Bulk payment',
      );
    }
  }

  Future<void> _allocate({
    required List<Order> orders,
    required double amount,
    required String accountUuid,
    required String descriptionPrefix,
  }) async {
    var remaining = amount;
    for (final order in _sortedForSettlement(orders)) {
      if (remaining <= 0.001) break;
      final due =
          await ordersRepository.maxPayableAmountForOrder(order.uuid);
      if (due <= 0.001) continue;
      final pay = remaining < due ? remaining : due;
      if (pay <= 0.001) continue;
      await ordersRepository.recordOrderPayment(
        orderUuid: order.uuid,
        amount: pay,
        accountUuid: accountUuid,
        description: '$descriptionPrefix · ${order.orderNumber}',
      );
      remaining -= pay;
    }
  }

  Future<({List<Order> sales, List<Order> purchases})> _loadOpenOrders(
    String contactUuid,
  ) async {
    final all = await ordersRepository.getOrdersForContact(contactUuid);
    final sales = <Order>[];
    final purchases = <Order>[];
    for (final o in all) {
      if (orderIsCancelled(o)) continue;
      if (!orderHasOpenBalance(o)) continue;
      if (o.orderType == 'SALE') {
        sales.add(o);
      } else if (o.orderType == 'PURCHASE') {
        purchases.add(o);
      }
    }
    return (sales: sales, purchases: purchases);
  }

  double _sumDue(List<Order> orders) {
    var sum = 0.0;
    for (final o in orders) {
      sum += orderBalanceDue(o);
    }
    return sum;
  }

  /// Overdue first (most days past due), then oldest due date.
  List<Order> _sortedForSettlement(List<Order> orders) {
    final sorted = [...orders];
    sorted.sort((a, b) {
      final aDays = orderDaysPastDue(a);
      final bDays = orderDaysPastDue(b);
      if (aDays != bDays) return bDays.compareTo(aDays);
      final aDue = a.dueDate ?? a.orderDate;
      final bDue = b.dueDate ?? b.orderDate;
      return aDue.compareTo(bDue);
    });
    return sorted;
  }
}
