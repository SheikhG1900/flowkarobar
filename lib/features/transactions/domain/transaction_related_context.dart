import 'package:flowkarobar/core/database/database.dart';
import 'package:flowkarobar/features/inventory/domain/batch_models.dart';

/// How this cash row sits on a linked sale or purchase order.
enum TransactionOrderRole {
  collection,
  payment,
  customerRefund,
  supplierRefund,
  orderCost,
}

/// Sale/purchase order linked through [Transaction.orderUuid].
class TransactionRelatedOrder {
  final Order order;
  final TransactionOrderRole role;

  const TransactionRelatedOrder({
    required this.order,
    required this.role,
  });

  bool get isSale => order.orderType == 'SALE';
}

/// Inventory lot linked through [Transaction.lotUuid] (e.g. damaged discard).
class TransactionRelatedLot {
  final ProductBatche lot;
  final Product? product;
  final bool isDamaged;
  final LotPurchaseContext? purchase;
  final ProductionOrder? productionOrder;

  const TransactionRelatedLot({
    required this.lot,
    required this.isDamaged,
    this.product,
    this.purchase,
    this.productionOrder,
  });
}

/// Business records this transaction belongs to.
class TransactionRelatedContext {
  final TransactionRelatedOrder? order;
  final TransactionRelatedLot? lot;

  const TransactionRelatedContext({
    this.order,
    this.lot,
  });

  bool get isEmpty => order == null && lot == null;

  /// Purchase order that received this lot, when it is not already [order].
  LotPurchaseContext? get lotPurchase {
    final purchase = lot?.purchase;
    if (purchase == null) return null;
    if (order?.order.uuid == purchase.orderUuid) return null;
    return purchase;
  }
}

TransactionOrderRole transactionOrderRole(Transaction tx, Order order) {
  if (tx.isOrderCost) return TransactionOrderRole.orderCost;
  final isSale = order.orderType == 'SALE';
  final isIn = tx.type == 'CASH_IN' || tx.type == 'INCOME';
  if (isSale) {
    return isIn
        ? TransactionOrderRole.collection
        : TransactionOrderRole.customerRefund;
  }
  return isIn
      ? TransactionOrderRole.supplierRefund
      : TransactionOrderRole.payment;
}

bool transactionIsCashOutflow(String type) =>
    type == 'EXPENSE' || type == 'CASH_OUT';

bool transactionIsCashInflow(String type) =>
    type == 'INCOME' || type == 'CASH_IN';

/// Stored types that belong to the same cash direction as [type].
/// Income filters include `INCOME` and `CASH_IN`; expense filters include
/// `EXPENSE` and `CASH_OUT`.
List<String> cashTypesForFilter(String type) {
  if (transactionIsCashInflow(type)) return const ['INCOME', 'CASH_IN'];
  if (transactionIsCashOutflow(type)) return const ['EXPENSE', 'CASH_OUT'];
  return [type];
}
