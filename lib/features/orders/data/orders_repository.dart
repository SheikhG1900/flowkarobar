import 'package:drift/drift.dart';
import 'package:rxdart/rxdart.dart';
import 'package:flowkarobar/core/constants/app_constants.dart';
import 'package:flowkarobar/core/database/database.dart';
import 'package:flowkarobar/features/catalog/domain/catalog_pricing.dart';
import 'package:flowkarobar/features/inventory/data/inventory_repository.dart';
import 'package:flowkarobar/features/inventory/domain/batch_models.dart';
import 'package:flowkarobar/features/inventory/domain/order_costing.dart';
import 'package:flowkarobar/features/orders/domain/bundle_pricing.dart';
import 'package:flowkarobar/features/orders/domain/order_balance.dart';
import 'package:flowkarobar/features/orders/domain/order_edit_policy.dart';
import 'package:flowkarobar/features/orders/domain/order_dashboard_metrics.dart';
import 'package:flowkarobar/features/orders/domain/order_fulfillment_progress.dart';
import 'package:flowkarobar/features/orders/domain/order_refund_status.dart';
import 'package:flowkarobar/features/orders/domain/order_return_disposition.dart';
import 'package:flowkarobar/features/orders/domain/order_shipment.dart';
import 'package:flowkarobar/features/orders/domain/return_batch_labels.dart';
import 'package:flowkarobar/features/orders/domain/return_damaged_exception.dart';
import 'package:uuid/uuid.dart';

class OrdersRepository {
  final AppDatabase _db;
  late final InventoryRepository _inventory;

  OrdersRepository(this._db) : _inventory = InventoryRepository(_db);

  // ==========================================
  // Basic Order Select & Streams
  // ==========================================

  Stream<List<Order>> watchAllOrders() {
    return (_db.select(_db.orders)
          ..where((o) => o.isDeleted.equals(false))
          ..orderBy([(o) => OrderingTerm.desc(o.orderDate)]))
        .watch();
  }

  Stream<List<Order>> watchOrdersByType(String orderType) {
    return (_db.select(_db.orders)
          ..where(
              (o) => o.isDeleted.equals(false) & o.orderType.equals(orderType))
          ..orderBy([(o) => OrderingTerm.desc(o.orderDate)]))
        .watch();
  }

  /// Order-level `done / obligation` for pending and partial fulfillment,
  /// including mixed-unit and package-plus-loose orders.
  Stream<Map<String, OrderFulfillmentProgress>> watchFulfillmentProgress() {
    final ordersStream = (_db.select(_db.orders)
          ..where((o) => o.isDeleted.equals(false)))
        .watch();
    final itemsStream = (_db.select(_db.orderItems)
          ..where((i) => i.isDeleted.equals(false)))
        .watch();
    final groupsStream = (_db.select(_db.orderLineGroups)
          ..where((g) => g.isDeleted.equals(false)))
        .watch();
    return Rx.combineLatest3(
      ordersStream,
      itemsStream,
      groupsStream,
      (orders, items, groups) => buildOrderFulfillmentProgressMap(
        orders: orders,
        items: items,
        groups: groups,
      ),
    );
  }

  Stream<List<OrderReturn>> watchAllReturns() {
    return (_db.select(_db.orderReturns)
          ..where((r) => r.isDeleted.equals(false))
          ..orderBy([(r) => OrderingTerm.desc(r.date)]))
        .watch();
  }

  Future<String> nextOrderNumber(String orderType) async {
    final prefix = orderType == 'SALE' ? 'SO' : 'PO';
    final count = await (_db.selectOnly(_db.orders)
          ..addColumns([_db.orders.uuid.count()])
          ..where(_db.orders.orderType.equals(orderType)))
        .getSingle()
        .then((row) => row.read(_db.orders.uuid.count()) ?? 0);
    return '$prefix-${(count + 1).toString().padLeft(5, '0')}';
  }

  Future<double> getPaidAmountForOrder(String orderUuid) async {
    final order = await getOrder(orderUuid);
    if (order == null) return 0;
    final paymentType = order.orderType == 'SALE' ? 'CASH_IN' : 'CASH_OUT';
    final sum = await (_db.selectOnly(_db.transactions)
          ..addColumns([_db.transactions.amount.sum()])
          ..where(_db.transactions.orderUuid.equals(orderUuid) &
              _db.transactions.type.equals(paymentType) &
              _db.transactions.isOrderCost.equals(false) &
              _db.transactions.isDeleted.equals(false)))
        .getSingle()
        .then((row) => row.read(_db.transactions.amount.sum()) ?? 0.0);
    return sum;
  }

  /// Commercial credit from **claimed** goods returns (not cash).
  /// Replacement returns do not contribute.
  Future<double> getReturnCreditForOrder(String orderUuid) async {
    final rows = await (_db.select(_db.orderReturns)
          ..where(
              (r) => r.orderUuid.equals(orderUuid) & r.isDeleted.equals(false)))
        .get();
    var sum = 0.0;
    for (final r in rows) {
      if (!OrderReturnDisposition.isClaimed(r.disposition)) continue;
      sum += r.totalRefundAmount;
    }
    return sum;
  }

  /// Cash already paid out as refunds on this order.
  /// Sale: non-cost [CASH_OUT]. Purchase: non-cost [CASH_IN] (supplier refund received).
  Future<double> getCashRefundedForOrder(String orderUuid) async {
    final order = await getOrder(orderUuid);
    if (order == null) return 0;
    final refundType = order.orderType == 'SALE' ? 'CASH_OUT' : 'CASH_IN';
    final sum = await (_db.selectOnly(_db.transactions)
          ..addColumns([_db.transactions.amount.sum()])
          ..where(_db.transactions.orderUuid.equals(orderUuid) &
              _db.transactions.type.equals(refundType) &
              _db.transactions.isOrderCost.equals(false) &
              _db.transactions.isDeleted.equals(false)))
        .getSingle()
        .then((row) => row.read(_db.transactions.amount.sum()) ?? 0.0);
    return sum;
  }

  /// Invoice total after goods-return credits (uses cached [Order.returnCredit]).
  Future<double> getEffectiveOrderTotal(String orderUuid) async {
    final order = await getOrder(orderUuid);
    if (order == null) return 0;
    return orderEffectiveTotal(order);
  }

  /// Amount still owed by the customer (sale) / to the supplier (purchase).
  ///
  /// Uses live payment, refund, and return-credit sums (not cached fields) so
  /// values stay correct after bulk settlement and other external writes.
  /// Remaining due is effective total minus net paid (`paid − cashRefunded`).
  Future<double> getBalanceDueForOrder(String orderUuid) async {
    final order = await getOrder(orderUuid);
    if (order == null) return 0;
    final paid = await getPaidAmountForOrder(orderUuid);
    final refunded = await getCashRefundedForOrder(orderUuid);
    final credit = await getReturnCreditForOrder(orderUuid);
    final effective =
        (order.totalAmount - credit).clamp(0, double.infinity).toDouble();
    return (effective - orderNetPaidAmounts(paid, refunded))
        .clamp(0, double.infinity)
        .toDouble();
  }

  /// Re-emits whenever order-linked payment txs change, with the live paid sum.
  Stream<double> watchPaidAmountForOrder(String orderUuid) {
    return watchPaymentsForOrder(orderUuid)
        .asyncMap((_) => getPaidAmountForOrder(orderUuid));
  }

  /// Re-emits whenever payments (or the order row) change, with live balance due.
  Stream<double> watchBalanceDueForOrder(String orderUuid) {
    return watchPaymentsForOrder(orderUuid)
        .asyncMap((_) => getBalanceDueForOrder(orderUuid));
  }

  /// Net cash still payable to the customer after returns (sale only).
  /// `paid − cashRefunded − effectiveTotal` (live sums).
  Future<double> getPayableToCustomerForOrder(String orderUuid) async {
    final order = await getOrder(orderUuid);
    if (order == null || order.orderType != 'SALE') return 0;
    final paid = await getPaidAmountForOrder(orderUuid);
    final refunded = await getCashRefundedForOrder(orderUuid);
    final credit = await getReturnCreditForOrder(orderUuid);
    final effective =
        (order.totalAmount - credit).clamp(0, double.infinity).toDouble();
    return (paid - refunded - effective).clamp(0, double.infinity).toDouble();
  }

  /// Net cash still receivable from the supplier after returns (purchase only).
  /// Same formula as [getPayableToCustomerForOrder]: overpay / credit to collect.
  Future<double> getReceivableFromSupplierForOrder(String orderUuid) async {
    final order = await getOrder(orderUuid);
    if (order == null || order.orderType != 'PURCHASE') return 0;
    final paid = await getPaidAmountForOrder(orderUuid);
    final refunded = await getCashRefundedForOrder(orderUuid);
    final credit = await getReturnCreditForOrder(orderUuid);
    final effective =
        (order.totalAmount - credit).clamp(0, double.infinity).toDouble();
    return (paid - refunded - effective).clamp(0, double.infinity).toDouble();
  }

  /// Seller-dashboard aggregate: trade receivable/payable, refund-due, and
  /// open-to-deliver/receive counts across the whole order book from cached
  /// order balance fields. See [OrderDashboardMetrics].
  Stream<OrderDashboardMetrics> watchOrderDashboardMetrics() {
    return (_db.select(_db.orders)..where((o) => o.isDeleted.equals(false)))
        .watch()
        .map((orders) {
      var receivable = 0.0;
      var payable = 0.0;
      var refundDue = 0.0;
      var refundDueCount = 0;
      var openToDeliver = 0;
      var openToReceive = 0;
      var overdueReceivable = 0.0;
      var overduePayable = 0.0;
      final now = DateTime.now();

      for (final o in orders) {
        // A cancelled order was never fulfilled or paid for — it has no
        // outstanding balance, refund-due, or open-to-deliver/receive
        // standing, so exclude it entirely from these aggregates.
        if (orderIsCancelled(o)) continue;

        final balanceDue = orderBalanceDue(o);
        final isOverdue =
            balanceDue > 0 && o.dueDate != null && o.dueDate!.isBefore(now);

        if (o.orderType == 'SALE') {
          receivable += balanceDue;
          if (isOverdue) overdueReceivable += balanceDue;
          if (o.deliveryStatus == 'PENDING' ||
              o.deliveryStatus == 'PARTIALLY_DELIVERED') {
            openToDeliver++;
          }
        } else {
          payable += balanceDue;
          if (isOverdue) overduePayable += balanceDue;
          if (o.deliveryStatus == 'PENDING' ||
              o.deliveryStatus == 'PARTIALLY_DELIVERED') {
            openToReceive++;
          }
        }

        if (OrderRefundStatus.isDue(o.refundStatus)) {
          final overpay = orderRefundDue(o);
          refundDue += overpay;
          refundDueCount++;
        }
      }

      return OrderDashboardMetrics(
        receivableFromCustomers: receivable,
        payableToSuppliers: payable,
        refundDueAmount: refundDue,
        refundDueCount: refundDueCount,
        openToDeliverCount: openToDeliver,
        openToReceiveCount: openToReceive,
        overdueReceivable: overdueReceivable,
        overduePayable: overduePayable,
      );
    });
  }

  Stream<List<OrderReturn>> watchReturnsForOrder(String orderUuid) {
    return (_db.select(_db.orderReturns)
          ..where(
              (r) => r.orderUuid.equals(orderUuid) & r.isDeleted.equals(false))
          ..orderBy([(r) => OrderingTerm.desc(r.date)]))
        .watch();
  }

  /// Sale/purchase return history (newest first) with product lines.
  Stream<List<OrderReturnView>> watchReturnViewsForOrder(String orderUuid) {
    return watchReturnsForOrder(orderUuid).asyncMap((returns) async {
      if (returns.isEmpty) return const <OrderReturnView>[];
      final order = await getOrder(orderUuid);
      return _buildReturnViews(returns, {
        if (order != null) order.uuid: order,
      });
    });
  }

  /// All goods returns (sale + purchase), newest first, with lines + order context.
  Stream<List<OrderReturnView>> watchAllReturnViews() {
    return watchAllReturns().asyncMap((returns) async {
      if (returns.isEmpty) return const <OrderReturnView>[];
      final orderUuids = returns.map((r) => r.orderUuid).toSet().toList();
      final orders = orderUuids.isEmpty
          ? const <Order>[]
          : await (_db.select(_db.orders)
                ..where((o) => o.uuid.isIn(orderUuids)))
              .get();
      return _buildReturnViews(
        returns,
        {for (final o in orders) o.uuid: o},
      );
    });
  }

  Future<List<OrderReturnView>> _buildReturnViews(
    List<OrderReturn> returns,
    Map<String, Order> orderById,
  ) async {
    final returnUuids = returns.map((r) => r.uuid).toList();
    final allLines = returnUuids.isEmpty
        ? const <OrderReturnItem>[]
        : await (_db.select(_db.orderReturnItems)
              ..where((l) =>
                  l.returnUuid.isIn(returnUuids) & l.isDeleted.equals(false)))
            .get();
    final linesByReturn = <String, List<OrderReturnItem>>{};
    for (final line in allLines) {
      (linesByReturn[line.returnUuid] ??= []).add(line);
    }

    final productUuids = allLines.map((l) => l.productUuid).toSet().toList();
    final products = productUuids.isEmpty
        ? const <Product>[]
        : await (_db.select(_db.products)
              ..where((p) => p.uuid.isIn(productUuids)))
            .get();
    final nameById = {for (final p in products) p.uuid: p.name};
    final unitById = {for (final p in products) p.uuid: p.unit};

    final result = <OrderReturnView>[];
    for (final ret in returns) {
      final order = orderById[ret.orderUuid];
      final lines = linesByReturn[ret.uuid] ?? const <OrderReturnItem>[];
      final claimed = OrderReturnDisposition.isClaimed(ret.disposition);
      result.add(
        OrderReturnView(
          uuid: ret.uuid,
          returnNumber: ret.returnNumber,
          orderUuid: ret.orderUuid,
          orderNumber: order?.orderNumber.trim() ?? '',
          orderType: ret.orderType,
          returnSeq: ret.returnSeq > 0 ? ret.returnSeq : null,
          at: ret.date,
          creditAmount: claimed ? ret.totalRefundAmount : 0,
          disposition: claimed
              ? OrderReturnDisposition.claimed
              : OrderReturnDisposition.replacement,
          notes: ret.notes,
          isNotSynced: ret.isNotSynced,
          contactUuid: ret.contactUuid ?? order?.contactUuid,
          orderTotalAmount: order?.totalAmount ?? 0,
          paymentStatus: order?.paymentStatus ?? 'UNPAID',
          deliveryStatus: order?.deliveryStatus ?? 'PENDING',
          refundStatus: order?.refundStatus ?? OrderRefundStatus.none,
          lines: [
            for (final line in lines)
              OrderReturnLineView(
                uuid: line.uuid,
                productName: nameById[line.productUuid] ?? line.productUuid,
                quantity: line.quantity,
                unit: unitById[line.productUuid] ?? '',
                batchUuid: line.batchUuid,
                damagedBatchUuid: line.damagedBatchUuid,
                damagedQuantity: line.damagedQuantity,
                packageQty: line.packageQty,
                batchLabel: line.batchLabel,
              ),
          ],
        ),
      );
    }
    return result;
  }

  /// Customer/supplier cash linked to this order (payments + refunds; excludes costs).
  Stream<List<Transaction>> watchPaymentsForOrder(String orderUuid) {
    return (_db.select(_db.orders)..where((o) => o.uuid.equals(orderUuid)))
        .watch()
        .asyncExpand((orders) {
      if (orders.isEmpty) return Stream.value(const <Transaction>[]);
      final isSale = orders.first.orderType == 'SALE';
      // Sale: CASH_IN collections + CASH_OUT customer refunds.
      // Purchase: CASH_OUT payments + CASH_IN supplier refunds.
      return (_db.select(_db.transactions)
            ..where((t) =>
                t.orderUuid.equals(orderUuid) &
                t.isOrderCost.equals(false) &
                t.isDeleted.equals(false) &
                (isSale
                    ? (t.type.equals('CASH_IN') | t.type.equals('CASH_OUT'))
                    : (t.type.equals('CASH_OUT') | t.type.equals('CASH_IN'))))
            ..orderBy([(t) => OrderingTerm.desc(t.date)]))
          .watch();
    });
  }

  /// Operating costs linked to this order (courier, etc.).
  Stream<List<Transaction>> watchOrderCostsForOrder(String orderUuid) {
    return (_db.select(_db.transactions)
          ..where((t) =>
              t.orderUuid.equals(orderUuid) &
              t.isOrderCost.equals(true) &
              t.isDeleted.equals(false))
          ..orderBy([(t) => OrderingTerm.desc(t.date)]))
        .watch();
  }

  Future<void> recordOrderCost({
    required String orderUuid,
    required double amount,
    required String accountUuid,
    DateTime? date,
    String? description,
  }) async {
    if (amount <= 0) {
      throw ArgumentError('Cost amount must be greater than zero');
    }
    await _db.transaction(() async {
      final order = await getOrder(orderUuid);
      if (order == null) return;
      final when = date ?? DateTime.now();
      final trimmed = description?.trim();
      final desc = (trimmed != null && trimmed.isNotEmpty)
          ? trimmed
          : 'Cost for ${order.orderNumber}';
      await _db.into(_db.transactions).insert(
            TransactionsCompanion.insert(
              uuid: const Uuid().v4(),
              amount: amount,
              type: 'CASH_OUT',
              contactUuid: Value(order.contactUuid),
              orderUuid: Value(orderUuid),
              description: Value(desc),
              date: when,
              accountUuid: Value(accountUuid),
              processedDate: Value(when),
              isOrderCost: const Value(true),
              categoryUuid:
                  const Value(AppConstants.defaultCategoryOrderExpense),
              isNotSynced: const Value(true),
            ),
          );
    });
  }

  Future<void> deleteOrderCost({
    required String orderUuid,
    required String costUuid,
  }) async {
    await _db.transaction(() async {
      final cost = await (_db.select(_db.transactions)
            ..where((t) =>
                t.uuid.equals(costUuid) &
                t.orderUuid.equals(orderUuid) &
                t.isOrderCost.equals(true) &
                t.isDeleted.equals(false)))
          .getSingleOrNull();
      if (cost == null) return;
      await (_db.update(_db.transactions)
            ..where((t) => t.uuid.equals(costUuid)))
          .write(
        TransactionsCompanion(
          isDeleted: const Value(true),
          isNotSynced: const Value(true),
          updatedAt: Value(DateTime.now()),
        ),
      );
    });
  }

  /// Recompute cached balance fields + payment/refund status from transactions
  /// and claimed returns (source of truth).
  Future<void> _refreshOrderPaymentStatus(String orderUuid) async {
    final order = await getOrder(orderUuid);
    if (order == null) return;

    final paid = await getPaidAmountForOrder(orderUuid);
    final refunded = await getCashRefundedForOrder(orderUuid);
    final credit = await getReturnCreditForOrder(orderUuid);
    final effective =
        (order.totalAmount - credit).clamp(0, double.infinity).toDouble();
    final netPaid = orderNetPaidAmounts(paid, refunded);
    final balanceDue =
        (effective - netPaid).clamp(0, double.infinity).toDouble();
    final refundDue =
        (paid - refunded - effective).clamp(0, double.infinity).toDouble();
    final status = balanceDue <= 0.001
        ? 'PAID'
        : netPaid <= 0.001
            ? 'UNPAID'
            : 'PARTIALLY_PAID';
    final refundStatus = refundDue > 0.001
        ? OrderRefundStatus.due
        : (refunded > 0.001
            ? OrderRefundStatus.settled
            : OrderRefundStatus.none);

    await (_db.update(_db.orders)..where((o) => o.uuid.equals(orderUuid)))
        .write(
      OrdersCompanion(
        amountPaid: Value(paid),
        amountRefunded: Value(refunded),
        returnCredit: Value(credit),
        paymentStatus: Value(status),
        refundStatus: Value(refundStatus),
        isNotSynced: const Value(true),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  /// Recompute cached balance fields + payment/refund status for every
  /// non-deleted order. Used after schema introduce / repair.
  Future<void> backfillRefundStatuses() async {
    final rows = await (_db.select(_db.orders)
          ..where((o) => o.isDeleted.equals(false)))
        .get();
    for (final order in rows) {
      await _refreshOrderPaymentStatus(order.uuid);
    }
  }

  /// Remaining amount that can still be allocated to this order (after return credits).
  /// When [excludingPaymentUuid] is set (correction), that payment's amount
  /// is treated as available again.
  ///
  /// Uses live transaction/return sums (not cached fields) so caps stay correct
  /// inside a write transaction before [_refreshOrderPaymentStatus] runs.
  Future<double> maxPayableAmountForOrder(
    String orderUuid, {
    String? excludingPaymentUuid,
  }) async {
    final order = await getOrder(orderUuid);
    if (order == null) return 0;
    final paid = await getPaidAmountForOrder(orderUuid);
    final refunded = await getCashRefundedForOrder(orderUuid);
    final credit = await getReturnCreditForOrder(orderUuid);
    final effective =
        (order.totalAmount - credit).clamp(0, double.infinity).toDouble();
    var excluded = 0.0;
    if (excludingPaymentUuid != null) {
      final tx = await (_db.select(_db.transactions)
            ..where((t) =>
                t.uuid.equals(excludingPaymentUuid) &
                t.orderUuid.equals(orderUuid) &
                t.isOrderCost.equals(false) &
                t.isDeleted.equals(false)))
          .getSingleOrNull();
      excluded = tx?.amount ?? 0;
    }
    return (effective - orderNetPaidAmounts(paid - excluded, refunded))
        .clamp(0, double.infinity)
        .toDouble();
  }

  /// Live (uncached) reverse-cash still owed — for write-path caps.
  Future<double> _liveRefundDueForOrder(Order order) async {
    final paid = await getPaidAmountForOrder(order.uuid);
    final refunded = await getCashRefundedForOrder(order.uuid);
    final credit = await getReturnCreditForOrder(order.uuid);
    final effective =
        (order.totalAmount - credit).clamp(0, double.infinity).toDouble();
    return (paid - refunded - effective).clamp(0, double.infinity).toDouble();
  }

  /// If [amount] is within 0.01 of [remaining] (currency rounding dust), use
  /// exact [remaining]; otherwise require amount ≤ remaining.
  double _clampPaymentToRemaining(double amount, double remaining) {
    if (amount <= remaining + 1e-9) return amount;
    if (amount - remaining <= 0.01 + 1e-9) return remaining;
    throw StateError(
      'Payment exceeds remaining balance ($remaining)',
    );
  }

  /// Pay cash refund to customer (sale). Amount capped at [getPayableToCustomerForOrder].
  Future<void> recordOrderRefund({
    required String orderUuid,
    required double amount,
    required String accountUuid,
    DateTime? date,
    String? description,
  }) async {
    if (amount <= 0) {
      throw ArgumentError('Refund amount must be greater than zero');
    }
    await _db.transaction(() async {
      final order = await getOrder(orderUuid);
      if (order == null) return;
      if (order.orderType != 'SALE') {
        throw StateError('Cash refund-to-customer is only for sale orders');
      }

      final maxAllowed = await _liveRefundDueForOrder(order);
      final payAmount = () {
        if (amount <= maxAllowed + 1e-9) return amount;
        if (amount - maxAllowed <= 0.01 + 1e-9) return maxAllowed;
        throw StateError(
          'Refund exceeds payable to customer ($maxAllowed)',
        );
      }();

      final when = date ?? DateTime.now();
      final trimmed = description?.trim();
      final desc = (trimmed != null && trimmed.isNotEmpty)
          ? trimmed
          : 'Refund for ${order.orderNumber}';

      await _db.into(_db.transactions).insert(
            TransactionsCompanion.insert(
              uuid: const Uuid().v4(),
              amount: payAmount,
              type: 'CASH_OUT',
              contactUuid: Value(order.contactUuid),
              orderUuid: Value(orderUuid),
              description: Value(desc),
              date: when,
              accountUuid: Value(accountUuid),
              processedDate: Value(when),
              categoryUuid: const Value(AppConstants.defaultCategorySale),
              isNotSynced: const Value(true),
            ),
          );

      await _refreshOrderPaymentStatus(orderUuid);
    });
  }

  /// Cash refund received from supplier (purchase overpay / return credit).
  Future<void> recordSupplierRefund({
    required String orderUuid,
    required double amount,
    required String accountUuid,
    DateTime? date,
    String? description,
  }) async {
    if (amount <= 0) {
      throw ArgumentError('Refund amount must be greater than zero');
    }
    await _db.transaction(() async {
      final order = await getOrder(orderUuid);
      if (order == null) return;
      if (order.orderType != 'PURCHASE') {
        throw StateError('Supplier refund is only for purchase orders');
      }

      final maxAllowed = await _liveRefundDueForOrder(order);
      final payAmount = () {
        if (amount <= maxAllowed + 1e-9) return amount;
        if (amount - maxAllowed <= 0.01 + 1e-9) return maxAllowed;
        throw StateError(
          'Refund exceeds receivable from supplier ($maxAllowed)',
        );
      }();

      final when = date ?? DateTime.now();
      final trimmed = description?.trim();
      final desc = (trimmed != null && trimmed.isNotEmpty)
          ? trimmed
          : 'Supplier refund for ${order.orderNumber}';

      await _db.into(_db.transactions).insert(
            TransactionsCompanion.insert(
              uuid: const Uuid().v4(),
              amount: payAmount,
              type: 'CASH_IN',
              contactUuid: Value(order.contactUuid),
              orderUuid: Value(orderUuid),
              description: Value(desc),
              date: when,
              accountUuid: Value(accountUuid),
              processedDate: Value(when),
              categoryUuid: const Value(AppConstants.defaultCategoryPurchase),
              isNotSynced: const Value(true),
            ),
          );

      await _refreshOrderPaymentStatus(orderUuid);
    });
  }

  Future<void> recordOrderPayment({
    required String orderUuid,
    required double amount,
    required String accountUuid,
    DateTime? date,
    String? description,
  }) async {
    if (amount <= 0) {
      throw ArgumentError('Payment amount must be greater than zero');
    }
    await _db.transaction(() async {
      final order = await getOrder(orderUuid);
      if (order == null) return;

      final maxAllowed = await maxPayableAmountForOrder(orderUuid);
      final payAmount = _clampPaymentToRemaining(amount, maxAllowed);

      final isSale = order.orderType == 'SALE';
      final when = date ?? DateTime.now();
      final trimmed = description?.trim();
      final desc = (trimmed != null && trimmed.isNotEmpty)
          ? trimmed
          : (isSale
              ? 'Collection for ${order.orderNumber}'
              : 'Payment for ${order.orderNumber}');
      await _db.into(_db.transactions).insert(
            TransactionsCompanion.insert(
              uuid: const Uuid().v4(),
              amount: payAmount,
              type: isSale ? 'CASH_IN' : 'CASH_OUT',
              contactUuid: Value(order.contactUuid),
              orderUuid: Value(orderUuid),
              description: Value(desc),
              date: when,
              accountUuid: Value(accountUuid),
              processedDate: Value(when),
              categoryUuid: Value(isSale
                  ? AppConstants.defaultCategorySale
                  : AppConstants.defaultCategoryPurchase),
              isNotSynced: const Value(true),
            ),
          );

      await _refreshOrderPaymentStatus(orderUuid);
    });
  }

  /// Correct an existing order-linked payment, then recompute order status.
  Future<void> updateOrderPayment({
    required String orderUuid,
    required String paymentUuid,
    required double amount,
    required String accountUuid,
    DateTime? date,
    String? description,
  }) async {
    if (amount <= 0) {
      throw ArgumentError('Payment amount must be greater than zero');
    }
    await _db.transaction(() async {
      final order = await getOrder(orderUuid);
      if (order == null) {
        throw StateError('Order not found');
      }

      final payment = await (_db.select(_db.transactions)
            ..where((t) =>
                t.uuid.equals(paymentUuid) &
                t.orderUuid.equals(orderUuid) &
                t.isOrderCost.equals(false) &
                t.isDeleted.equals(false)))
          .getSingleOrNull();
      if (payment == null) {
        throw StateError('Payment not found for this order');
      }

      final isSale = order.orderType == 'SALE';
      final isCustomerRefund = isSale && payment.type == 'CASH_OUT';
      final double maxAllowed;
      if (isCustomerRefund) {
        final payable = await _liveRefundDueForOrder(order);
        maxAllowed = payable + payment.amount;
      } else {
        maxAllowed = await maxPayableAmountForOrder(
          orderUuid,
          excludingPaymentUuid: paymentUuid,
        );
      }
      final payAmount = _clampPaymentToRemaining(amount, maxAllowed);

      final when = date ?? payment.date;
      final trimmed = description?.trim();
      await (_db.update(_db.transactions)
            ..where((t) => t.uuid.equals(paymentUuid)))
          .write(
        TransactionsCompanion(
          amount: Value(payAmount),
          accountUuid: Value(accountUuid),
          date: Value(when),
          processedDate: Value(when),
          description: Value(
            (trimmed != null && trimmed.isNotEmpty) ? trimmed : null,
          ),
          isNotSynced: const Value(true),
          updatedAt: Value(DateTime.now()),
        ),
      );

      await _refreshOrderPaymentStatus(orderUuid);
    });
  }

  /// Soft-delete an order-linked payment, then recompute order status.
  Future<void> deleteOrderPayment({
    required String orderUuid,
    required String paymentUuid,
  }) async {
    await _db.transaction(() async {
      final payment = await (_db.select(_db.transactions)
            ..where((t) =>
                t.uuid.equals(paymentUuid) &
                t.orderUuid.equals(orderUuid) &
                t.isOrderCost.equals(false) &
                t.isDeleted.equals(false)))
          .getSingleOrNull();
      if (payment == null) {
        throw StateError('Payment not found for this order');
      }

      await (_db.update(_db.transactions)
            ..where((t) => t.uuid.equals(paymentUuid)))
          .write(
        TransactionsCompanion(
          isDeleted: const Value(true),
          isNotSynced: const Value(true),
          updatedAt: Value(DateTime.now()),
        ),
      );

      await _refreshOrderPaymentStatus(orderUuid);
    });
  }

  /// Marks sale delivered (FEFO consume) or receives remaining purchase qty.
  /// Prefer [deliverSaleShipment] / qty-based receive for partial flows.
  ///
  /// Does **not** skip when status is already DELIVERED: create-as-delivered
  /// inserts that status first, then relies on this to write delivery lines /
  /// consume stock for any still-open qty.
  Future<void> markDelivered(
    String orderUuid, {
    double freightAmount = 0,
    double dutyAmount = 0,
  }) async {
    final order = await getOrder(orderUuid);
    if (order == null) return;
    if (order.deliveryStatus == 'CANCELLED') return;

    if (order.orderType == 'PURCHASE') {
      await _receiveRemainingPurchase(
        orderUuid: orderUuid,
        freightAmount: freightAmount,
        dutyAmount: dutyAmount,
      );
      return;
    }

    final groups = await getGroupsForOrder(orderUuid);
    final packages = <({String groupUuid, double packageQty})>[];
    for (final g in groups) {
      final openPkgs = openPackageQty(g);
      if (openPkgs > 1e-9) {
        packages.add((groupUuid: g.uuid, packageQty: openPkgs));
      }
    }

    // Standalone (non-group) lines only.
    final items = await (_db.select(_db.orderItems)
          ..where((oi) =>
              oi.orderUuid.equals(orderUuid) & oi.isDeleted.equals(false)))
        .get();
    final lines = <({String orderItemUuid, double quantity})>[];
    for (final item in items) {
      if (item.groupUuid != null && item.groupUuid!.trim().isNotEmpty) {
        continue;
      }
      final open = openItemQty(item);
      if (open > 1e-9) {
        lines.add((orderItemUuid: item.uuid, quantity: open));
      }
    }
    if (packages.isEmpty && lines.isEmpty) return;
    await deliverSaleDispatch(
      orderUuid: orderUuid,
      packages: packages,
      lines: lines,
    );
  }

  /// One delivery event: package components and/or standalone lines together.
  Future<void> deliverSaleDispatch({
    required String orderUuid,
    List<({String groupUuid, double packageQty})> packages = const [],
    List<({String orderItemUuid, double quantity})> lines = const [],
    DateTime? deliveredAt,
    String? notes,
  }) async {
    await _db.transaction(() async {
      final shipmentLines =
          <({String orderItemUuid, double quantity, double? packageQty})>[];
      final groupDeltas = <String, double>{};

      for (final pkg in packages) {
        final built = await _buildPackageDeliveryLines(
          orderUuid: orderUuid,
          groupUuid: pkg.groupUuid,
          packageQty: pkg.packageQty,
        );
        shipmentLines.addAll(built.lines);
        groupDeltas[pkg.groupUuid] =
            (groupDeltas[pkg.groupUuid] ?? 0) + built.wholePackages;
      }

      for (final line in lines) {
        if (line.quantity <= 1e-9) continue;
        shipmentLines.add((
          orderItemUuid: line.orderItemUuid,
          quantity: line.quantity,
          packageQty: null,
        ));
      }

      if (shipmentLines.isEmpty) {
        throw ArgumentError('delivery lines required');
      }

      await _insertSaleDelivery(
        orderUuid: orderUuid,
        lines: shipmentLines,
        deliveredAt: deliveredAt,
        notes: notes,
      );

      for (final entry in groupDeltas.entries) {
        final group = await (_db.select(_db.orderLineGroups)
              ..where((g) =>
                  g.uuid.equals(entry.key) &
                  g.orderUuid.equals(orderUuid) &
                  g.isDeleted.equals(false)))
            .getSingleOrNull();
        if (group == null) continue;
        await (_db.update(_db.orderLineGroups)
              ..where((g) => g.uuid.equals(entry.key)))
            .write(
          OrderLineGroupsCompanion(
            deliveredPackageQty: Value(group.deliveredPackageQty + entry.value),
            isNotSynced: const Value(true),
            updatedAt: Value(DateTime.now()),
          ),
        );
      }

      await _refreshSaleDeliveryStatus(orderUuid);
    });
  }

  /// Partial or full sale delivery of standalone lines.
  /// Prefer [deliverSaleDispatch] when packages and standalones ship together.
  Future<void> deliverSaleShipment({
    required String orderUuid,
    required List<({String orderItemUuid, double quantity})> lines,
    DateTime? deliveredAt,
    String? notes,
  }) async {
    if (lines.isEmpty) {
      throw ArgumentError('delivery lines required');
    }
    await deliverSaleDispatch(
      orderUuid: orderUuid,
      lines: lines,
      deliveredAt: deliveredAt,
      notes: notes,
    );
  }

  /// Delivers whole packages for a bundle group (all components in BOM proportion).
  Future<void> deliverSalePackages({
    required String orderUuid,
    required String groupUuid,
    required double packageQty,
    DateTime? deliveredAt,
    String? notes,
  }) async {
    await deliverSaleDispatch(
      orderUuid: orderUuid,
      packages: [(groupUuid: groupUuid, packageQty: packageQty)],
      deliveredAt: deliveredAt,
      notes: notes,
    );
  }

  Future<
      ({
        double wholePackages,
        List<
            ({
              String orderItemUuid,
              double quantity,
              double? packageQty
            })> lines,
      })> _buildPackageDeliveryLines({
    required String orderUuid,
    required String groupUuid,
    required double packageQty,
  }) async {
    if (packageQty <= 1e-9) {
      throw ArgumentError('packageQty must be > 0');
    }
    final whole = packageQty.roundToDouble();
    if ((packageQty - whole).abs() > 1e-6) {
      throw ArgumentError('Bundle dispatch must be whole packages');
    }

    final group = await (_db.select(_db.orderLineGroups)
          ..where((g) =>
              g.uuid.equals(groupUuid) &
              g.orderUuid.equals(orderUuid) &
              g.isDeleted.equals(false)))
        .getSingleOrNull();
    if (group == null) {
      throw StateError('Order line group not found: $groupUuid');
    }
    final openPkgs = openPackageQty(group);
    if (whole > openPkgs + 1e-9) {
      throw StateError(
        'Deliver $whole packages exceeds open $openPkgs for ${group.nameSnapshot}',
      );
    }

    final items = await (_db.select(_db.orderItems)
          ..where((oi) =>
              oi.orderUuid.equals(orderUuid) &
              oi.groupUuid.equals(groupUuid) &
              oi.isDeleted.equals(false)))
        .get();
    if (items.isEmpty) {
      throw StateError('No lines for group $groupUuid');
    }

    final lines =
        <({String orderItemUuid, double quantity, double? packageQty})>[];
    for (final item in items) {
      final perPkg = item.bundleComponentQty;
      if (perPkg == null || perPkg <= 1e-9) {
        throw StateError(
          'Missing bundleComponentQty on ${item.productNameSnapshot}',
        );
      }
      final addQty = perPkg * whole;
      final next = item.deliveredQuantity + addQty;
      final packagesAlongLine = next / perPkg;
      if ((packagesAlongLine - packagesAlongLine.roundToDouble()).abs() >
          1e-6) {
        throw StateError(
          'Delivered qty for ${item.productNameSnapshot} must stay a multiple of $perPkg',
        );
      }
      lines.add((
        orderItemUuid: item.uuid,
        quantity: addQty,
        packageQty: whole,
      ));
    }
    return (wholePackages: whole, lines: lines);
  }

  /// Next per-order delivery number (1-based). Includes soft-deleted so seq is never reused.
  Future<int> _nextDeliverySeq(String orderUuid) async {
    final row = await _db.customSelect(
      'SELECT MAX(delivery_seq) AS max_seq FROM goods_deliveries '
      'WHERE order_uuid = ?',
      variables: [Variable<String>(orderUuid)],
    ).getSingle();
    final maxSeq = row.readNullable<int>('max_seq') ?? 0;
    return maxSeq + 1;
  }

  /// Next per-order return number (1-based). Includes soft-deleted so seq is never reused.
  Future<int> _nextReturnSeq(String orderUuid) async {
    final row = await _db.customSelect(
      'SELECT MAX(return_seq) AS max_seq FROM order_returns '
      'WHERE order_uuid = ?',
      variables: [Variable<String>(orderUuid)],
    ).getSingle();
    final maxSeq = row.readNullable<int>('max_seq') ?? 0;
    return maxSeq + 1;
  }

  Future<void> _insertSaleDelivery({
    required String orderUuid,
    required List<({String orderItemUuid, double quantity, double? packageQty})>
        lines,
    DateTime? deliveredAt,
    String? notes,
  }) async {
    final order = await getOrder(orderUuid);
    if (order == null) throw StateError('Order not found: $orderUuid');
    if (order.orderType != 'SALE') {
      throw StateError('Goods delivery only for sale orders');
    }
    if (order.deliveryStatus == 'CANCELLED') {
      throw StateError('Cannot deliver a cancelled order');
    }

    final orderItems = await (_db.select(_db.orderItems)
          ..where((oi) =>
              oi.orderUuid.equals(orderUuid) & oi.isDeleted.equals(false)))
        .get();
    final byId = {for (final i in orderItems) i.uuid: i};

    final deliveryUuid = const Uuid().v4();
    final when = deliveredAt ?? DateTime.now();
    final deliverySeq = await _nextDeliverySeq(orderUuid);
    await _db.into(_db.goodsDeliveries).insert(
          GoodsDeliveriesCompanion.insert(
            uuid: deliveryUuid,
            orderUuid: orderUuid,
            deliveredAt: when,
            notes: Value(notes),
            deliverySeq: Value(deliverySeq),
          ),
        );

    for (final line in lines) {
      if (line.quantity <= 1e-9) continue;
      final item = byId[line.orderItemUuid];
      if (item == null) {
        throw StateError('Order item not found: ${line.orderItemUuid}');
      }
      final open = openItemQty(item);
      if (line.quantity > open + 1e-9) {
        throw StateError(
          'Deliver ${line.quantity} exceeds open $open for ${item.productNameSnapshot}',
        );
      }

      final unitCogs = await _applySaleStockForQuantity(item, line.quantity);

      await _db.into(_db.goodsDeliveryLines).insert(
            GoodsDeliveryLinesCompanion.insert(
              uuid: const Uuid().v4(),
              deliveryUuid: deliveryUuid,
              orderItemUuid: item.uuid,
              productUuid: Value(item.productUuid),
              quantity: line.quantity,
              unitCogs: Value(unitCogs),
              packageQty: Value(line.packageQty),
            ),
          );

      final nextDelivered = item.deliveredQuantity + line.quantity;
      await (_db.update(_db.orderItems)
            ..where((oi) => oi.uuid.equals(item.uuid)))
          .write(
        OrderItemsCompanion(
          deliveredQuantity: Value(nextDelivered),
          isNotSynced: const Value(true),
          updatedAt: Value(DateTime.now()),
        ),
      );
      byId[item.uuid] = item.copyWith(deliveredQuantity: nextDelivered);
    }
  }

  /// Net delivered packages (returns of any disposition already reduced this).
  static double netDeliveredPackageQty(OrderLineGroup g) =>
      g.deliveredPackageQty;

  /// Net package obligation: ordered packages − claimed.
  static double netObligationPackageQty(OrderLineGroup g) =>
      (g.packageQty - g.claimedPackageQty).clamp(0, double.infinity).toDouble();

  /// Packages still open to deliver: obligation − net delivered.
  static double openPackageQty(OrderLineGroup g) =>
      (netObligationPackageQty(g) - netDeliveredPackageQty(g))
          .clamp(0, double.infinity)
          .toDouble();

  /// Net delivered qty (returns of any disposition already reduced this).
  static double netDeliveredQty(OrderItem item) => item.deliveredQuantity;

  /// Net received qty (purchase returns of any disposition already reduced this).
  static double netReceivedQty(OrderItem item) => item.receivedQuantity;

  /// Net line obligation: ordered − claimed (sale deliver or purchase receive).
  static double netObligationQty(OrderItem item) =>
      (item.quantity - item.claimedQuantity)
          .clamp(0, double.infinity)
          .toDouble();

  /// Line qty still open to deliver: obligation − net delivered.
  static double openItemQty(OrderItem item) =>
      (netObligationQty(item) - netDeliveredQty(item))
          .clamp(0, double.infinity)
          .toDouble();

  /// Line qty still open to receive: obligation − net received.
  ///
  /// ```text
  /// openToReceive = max(0, ordered − claimed − received)
  /// ```
  /// Returns already reduce [OrderItem.receivedQuantity] — do not add them again.
  static double openToReceiveQty(OrderItem item) =>
      (netObligationQty(item) - netReceivedQty(item))
          .clamp(0, double.infinity)
          .toDouble();

  Future<void> _refreshSaleDeliveryStatus(String orderUuid) async {
    final items = await (_db.select(_db.orderItems)
          ..where((oi) =>
              oi.orderUuid.equals(orderUuid) & oi.isDeleted.equals(false)))
        .get();
    if (items.isEmpty) return;

    var allDone = true;
    var anyDelivered = false;
    for (final i in items) {
      if (i.deliveredQuantity > 1e-9) anyDelivered = true;
      final settled = i.deliveredQuantity + i.claimedQuantity;
      if (settled + 1e-9 < i.quantity) allDone = false;
    }

    final status = allDone
        ? 'DELIVERED'
        : anyDelivered
            ? 'PARTIALLY_DELIVERED'
            : 'PENDING';

    await (_db.update(_db.orders)..where((o) => o.uuid.equals(orderUuid)))
        .write(
      OrdersCompanion(
        deliveryStatus: Value(status),
        deliveredDate: Value(allDone ? DateTime.now() : null),
        isNotSynced: const Value(true),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  /// Daily totals for the last [days] days (oldest first) for a trend chart.
  /// Buckets in Dart from a single bounded query — cheap even on large order
  /// books since it only scans orders within the window.
  Stream<List<DailyOrderTotal>> watchDailyOrderTotals(
    String orderType, {
    int days = 7,
  }) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final startDate = today.subtract(Duration(days: days - 1));

    return (_db.select(_db.orders)
          ..where((o) =>
              o.isDeleted.equals(false) &
              o.orderType.equals(orderType) &
              o.deliveryStatus.equals('CANCELLED').not() &
              o.orderDate.isBiggerOrEqualValue(startDate)))
        .watch()
        .map((orders) {
      final totals = <DateTime, double>{};
      final counts = <DateTime, int>{};
      final bucketDates = <DateTime>[];
      for (var i = 0; i < days; i++) {
        final d = DateTime(startDate.year, startDate.month, startDate.day + i);
        bucketDates.add(d);
        totals[d] = 0;
        counts[d] = 0;
      }
      for (final o in orders) {
        final d =
            DateTime(o.orderDate.year, o.orderDate.month, o.orderDate.day);
        if (!totals.containsKey(d)) continue;
        totals[d] = totals[d]! + o.totalAmount;
        counts[d] = counts[d]! + 1;
      }
      return bucketDates
          .map((d) => DailyOrderTotal(
                date: d,
                total: totals[d] ?? 0,
                count: counts[d] ?? 0,
              ))
          .toList();
    });
  }

  /// Daily order totals for [orderType] across an explicit `[start, end]`
  /// range (inclusive) — one bucket per calendar day. Used by the
  /// dashboard's Sales/Purchases Summary trend chart so it reflects the
  /// shared period filter (month/quarter/year/custom) instead of being
  /// hardcoded to the trailing 7 days.
  Stream<List<DailyOrderTotal>> watchDailyOrderTotalsForRange(
    String orderType,
    DateTime start,
    DateTime end,
  ) {
    final startDay = DateTime(start.year, start.month, start.day);
    final endDay = DateTime(end.year, end.month, end.day);
    final dayCount = endDay.difference(startDay).inDays + 1;

    return (_db.select(_db.orders)
          ..where((o) =>
              o.isDeleted.equals(false) &
              o.orderType.equals(orderType) &
              o.deliveryStatus.equals('CANCELLED').not() &
              o.orderDate.isBiggerOrEqualValue(start) &
              o.orderDate.isSmallerOrEqualValue(end)))
        .watch()
        .map((orders) {
      final totals = <DateTime, double>{};
      final counts = <DateTime, int>{};
      final bucketDates = <DateTime>[];
      for (var i = 0; i < dayCount; i++) {
        final d = DateTime(startDay.year, startDay.month, startDay.day + i);
        bucketDates.add(d);
        totals[d] = 0;
        counts[d] = 0;
      }
      for (final o in orders) {
        final d =
            DateTime(o.orderDate.year, o.orderDate.month, o.orderDate.day);
        if (totals.containsKey(d)) {
          totals[d] = (totals[d] ?? 0) + o.totalAmount;
          counts[d] = (counts[d] ?? 0) + 1;
        }
      }
      return bucketDates
          .map((d) => DailyOrderTotal(
                date: d,
                total: totals[d] ?? 0,
                count: counts[d] ?? 0,
              ))
          .toList();
    });
  }

  /// Total amount / order count for [orderType] placed within
  /// `[start, end]` (inclusive) — used by the dashboard's Sales/Purchases
  /// Summary widgets when a period filter is active.
  Stream<({double total, int count})> watchOrderTotalsForRange(
    String orderType,
    DateTime start,
    DateTime end,
  ) {
    return (_db.select(_db.orders)
          ..where((o) =>
              o.isDeleted.equals(false) &
              o.orderType.equals(orderType) &
              o.deliveryStatus.equals('CANCELLED').not() &
              o.orderDate.isBiggerOrEqualValue(start) &
              o.orderDate.isSmallerOrEqualValue(end)))
        .watch()
        .map((orders) => (
              total: orders.fold<double>(0, (sum, o) => sum + o.totalAmount),
              count: orders.length,
            ));
  }

  /// Used by the dashboard's Today Sales/Purchases totals, so cancelled
  /// orders (never fulfilled or paid) are excluded.
  Stream<List<Order>> watchTodayOrders() {
    final now = DateTime.now();
    final startOfDay = DateTime(now.year, now.month, now.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));
    return (_db.select(_db.orders)
          ..where((o) =>
              o.isDeleted.equals(false) &
              o.deliveryStatus.equals('CANCELLED').not() &
              o.orderDate.isBiggerOrEqualValue(startOfDay) &
              o.orderDate.isSmallerThanValue(endOfDay)))
        .watch();
  }

  Stream<List<Order>> watchOrdersForContact(String contactUuid) {
    return (_db.select(_db.orders)
          ..where((o) =>
              o.contactUuid.equals(contactUuid) & o.isDeleted.equals(false))
          ..orderBy([(o) => OrderingTerm.desc(o.orderDate)]))
        .watch();
  }

  Future<List<Order>> getOrdersForContact(String contactUuid) {
    return (_db.select(_db.orders)
          ..where((o) =>
              o.contactUuid.equals(contactUuid) & o.isDeleted.equals(false))
          ..orderBy([(o) => OrderingTerm.desc(o.orderDate)]))
        .get();
  }

  Future<Order?> getOrder(String uuid) {
    return (_db.select(_db.orders)
          ..where((o) => o.uuid.equals(uuid) & o.isDeleted.equals(false)))
        .getSingleOrNull();
  }

  Stream<Order?> watchOrder(String uuid) {
    return (_db.select(_db.orders)
          ..where((o) => o.uuid.equals(uuid) & o.isDeleted.equals(false)))
        .watch()
        .map((rows) => rows.isEmpty ? null : rows.first);
  }

  /// True when nothing has happened on this order yet, checked against the
  /// real numbers rather than the cached status strings (so a stale/out of
  /// sync status can't wrongly allow — or block — cancellation):
  /// zero paid (balance due still equals the full order value) AND zero
  /// delivered/received quantity on every line or bundle group.
  Future<bool> canCancelOrder(String orderUuid) async {
    final order = await getOrder(orderUuid);
    if (order == null) return false;
    if (order.deliveryStatus == 'CANCELLED') return false;

    final paid = await getPaidAmountForOrder(orderUuid);
    if (paid > 1e-9) return false;

    final items = await getItemsForOrder(orderUuid);
    final hasItemProgress = items
        .any((i) => i.deliveredQuantity > 1e-9 || i.receivedQuantity > 1e-9);
    if (hasItemProgress) return false;

    if (order.orderType == 'SALE') {
      final groups = await getGroupsForOrder(orderUuid);
      if (groups.any((g) => g.deliveredPackageQty > 1e-9)) return false;
    }

    return true;
  }

  /// Cancel an order with zero payment and zero delivery/receipt progress
  /// (see [canCancelOrder]). Only flips `deliveryStatus` to `CANCELLED` —
  /// never hard-deletes the row (sync-safe; matches other soft-delete flows).
  Future<void> cancelOrder(String orderUuid) async {
    final allowed = await canCancelOrder(orderUuid);
    if (!allowed) {
      throw StateError(
          'Order cannot be cancelled: payment or delivery progress exists');
    }
    await (_db.update(_db.orders)..where((o) => o.uuid.equals(orderUuid)))
        .write(
      OrdersCompanion(
        deliveryStatus: const Value('CANCELLED'),
        isNotSynced: const Value(true),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Stream<List<OrderItem>> watchItemsForOrder(String orderUuid) {
    return (_db.select(_db.orderItems)
          ..where((oi) =>
              oi.orderUuid.equals(orderUuid) & oi.isDeleted.equals(false)))
        .watch();
  }

  Future<List<OrderItem>> getItemsForOrder(String orderUuid) {
    return (_db.select(_db.orderItems)
          ..where((oi) =>
              oi.orderUuid.equals(orderUuid) & oi.isDeleted.equals(false)))
        .get();
  }

  Stream<List<OrderLineGroup>> watchGroupsForOrder(String orderUuid) {
    return (_db.select(_db.orderLineGroups)
          ..where(
              (g) => g.orderUuid.equals(orderUuid) & g.isDeleted.equals(false))
          ..orderBy([(g) => OrderingTerm.asc(g.createdAt)]))
        .watch();
  }

  Future<List<OrderLineGroup>> getGroupsForOrder(String orderUuid) {
    return (_db.select(_db.orderLineGroups)
          ..where(
              (g) => g.orderUuid.equals(orderUuid) & g.isDeleted.equals(false))
          ..orderBy([(g) => OrderingTerm.asc(g.createdAt)]))
        .get();
  }

  Stream<List<OrderCharge>> watchChargesForOrder(String orderUuid) {
    return (_db.select(_db.orderCharges)
          ..where(
              (c) => c.orderUuid.equals(orderUuid) & c.isDeleted.equals(false))
          ..orderBy([(c) => OrderingTerm.asc(c.createdAt)]))
        .watch();
  }

  Future<List<OrderCharge>> getChargesForOrder(String orderUuid) {
    return (_db.select(_db.orderCharges)
          ..where(
              (c) => c.orderUuid.equals(orderUuid) & c.isDeleted.equals(false))
          ..orderBy([(c) => OrderingTerm.asc(c.createdAt)]))
        .get();
  }

  /// Sale delivery history (newest first), with line names from order items.
  Stream<List<OrderShipmentView>> watchDeliveriesForOrder(String orderUuid) {
    return (_db.select(_db.goodsDeliveries)
          ..where(
              (d) => d.orderUuid.equals(orderUuid) & d.isDeleted.equals(false))
          ..orderBy([(d) => OrderingTerm.desc(d.deliveredAt)]))
        .watch()
        .asyncMap((deliveries) async {
      if (deliveries.isEmpty) return const <OrderShipmentView>[];
      final items = await getItemsForOrder(orderUuid);
      final nameByItem = {
        for (final i in items) i.uuid: i.productNameSnapshot,
      };
      final unitByItem = {for (final i in items) i.uuid: i.unit};
      final result = <OrderShipmentView>[];
      for (final delivery in deliveries) {
        final lines = await (_db.select(_db.goodsDeliveryLines)
              ..where((l) =>
                  l.deliveryUuid.equals(delivery.uuid) &
                  l.isDeleted.equals(false)))
            .get();
        result.add(
          OrderShipmentView(
            uuid: delivery.uuid,
            at: delivery.deliveredAt,
            notes: delivery.notes,
            deliverySeq: delivery.deliverySeq > 0 ? delivery.deliverySeq : null,
            isNotSynced: delivery.isNotSynced,
            lines: [
              for (final line in lines)
                OrderShipmentLineView(
                  productName:
                      nameByItem[line.orderItemUuid] ?? line.productUuid ?? '—',
                  quantity: line.quantity,
                  unit: unitByItem[line.orderItemUuid] ?? '',
                  packageQty: line.packageQty,
                ),
            ],
          ),
        );
      }
      return result;
    });
  }

  /// Purchase receipt history (newest first), with line names from order items.
  Stream<List<OrderShipmentView>> watchReceiptsForOrder(String orderUuid) {
    return (_db.select(_db.goodsReceipts)
          ..where(
              (r) => r.orderUuid.equals(orderUuid) & r.isDeleted.equals(false))
          ..orderBy([(r) => OrderingTerm.desc(r.receivedAt)]))
        .watch()
        .asyncMap((receipts) async {
      if (receipts.isEmpty) return const <OrderShipmentView>[];
      final items = await getItemsForOrder(orderUuid);
      final nameByItem = {
        for (final i in items) i.uuid: i.productNameSnapshot,
      };
      final unitByItem = {for (final i in items) i.uuid: i.unit};
      final result = <OrderShipmentView>[];
      for (final receipt in receipts) {
        final lines = await (_db.select(_db.goodsReceiptLines)
              ..where((l) =>
                  l.receiptUuid.equals(receipt.uuid) &
                  l.isDeleted.equals(false)))
            .get();
        result.add(
          OrderShipmentView(
            uuid: receipt.uuid,
            at: receipt.receivedAt,
            notes: receipt.notes,
            freightAmount: receipt.freightAmount,
            dutyAmount: receipt.dutyAmount,
            isNotSynced: receipt.isNotSynced,
            deliverySeq: receipt.receiptSeq > 0 ? receipt.receiptSeq : null,
            lines: [
              for (final line in lines)
                OrderShipmentLineView(
                  productName:
                      nameByItem[line.orderItemUuid] ?? line.productUuid,
                  quantity: line.quantity,
                  unit: unitByItem[line.orderItemUuid] ?? '',
                  batchLabel: line.batchLabel.trim().isEmpty
                      ? null
                      : line.batchLabel.trim(),
                ),
            ],
          ),
        );
      }
      return result;
    });
  }

  // ==========================================
  // Sale & Purchase Order Operations
  // ==========================================

  Future<void> createOrder({
    required OrdersCompanion order,
    required List<OrderItemsCompanion> items,
    List<OrderChargesCompanion> charges = const [],
    required double paymentAmount,
    required String? accountUuid,
    double freightAmount = 0,
    double dutyAmount = 0,
  }) async {
    await _db.transaction(() async {
      final uuid = order.uuid.present ? order.uuid.value : const Uuid().v4();
      final isSale = order.orderType.value == 'SALE';
      final appliesStock = order.deliveryStatus.value == 'DELIVERED' ||
          order.deliveryStatus.value == 'SHIPPED';

      // Stamp planned unit costs (discounts only; freight applied at receive).
      final costInputs = items
          .map(
            (i) => OrderLineCostInput(
              id: i.uuid.present ? i.uuid.value : const Uuid().v4(),
              quantity: i.quantity.value,
              unitPrice: i.unitPrice.value,
              lineDiscount:
                  i.discountAmount.present ? i.discountAmount.value : 0,
            ),
          )
          .toList();
      // Ensure uuids exist on companions before insert
      final itemsWithIds = <OrderItemsCompanion>[];
      for (var i = 0; i < items.length; i++) {
        final item = items[i];
        final itemUuid = item.uuid.present ? item.uuid.value : costInputs[i].id;
        itemsWithIds.add(item.copyWith(uuid: Value(itemUuid)));
      }
      final plannedLines = [
        for (final i in itemsWithIds)
          OrderLineCostInput(
            id: i.uuid.value,
            quantity: i.quantity.value,
            unitPrice: i.unitPrice.value,
            lineDiscount: i.discountAmount.present ? i.discountAmount.value : 0,
          ),
      ];
      final planned = computePlannedUnitCosts(
        lines: plannedLines,
        orderDiscount: orderHeaderDiscountResidual(
          orderDiscountAmount:
              order.discountAmount.present ? order.discountAmount.value : 0,
          lines: plannedLines,
        ),
      );

      await _db.into(_db.orders).insert(
            order.copyWith(
              uuid: Value(uuid),
              isNotSynced: const Value(true),
            ),
          );

      for (final charge in charges) {
        final desc =
            charge.description.present ? charge.description.value.trim() : '';
        final amount = charge.amount.present ? charge.amount.value : 0.0;
        if (desc.isEmpty || amount <= 0) continue;
        final now = DateTime.now();
        final chargeUuid =
            charge.uuid.present ? charge.uuid.value : const Uuid().v4();
        await _db.into(_db.orderCharges).insert(
              charge.copyWith(
                uuid: Value(chargeUuid),
                orderUuid: Value(uuid),
                description: Value(desc),
                amount: Value(amount),
                isNotSynced: const Value(true),
                createdAt:
                    charge.createdAt.present ? charge.createdAt : Value(now),
                updatedAt:
                    charge.updatedAt.present ? charge.updatedAt : Value(now),
              ),
            );
      }

      // Sales: explode selling-product / bundle picks into group + physical lines.
      final toInsert = isSale
          ? await _expandSaleItemsForInsert(
              orderUuid: uuid,
              items: itemsWithIds,
            )
          : itemsWithIds;

      final inserted = <OrderItem>[];
      for (final item in toInsert) {
        // Purchase: planned landed unit cost from PO pricing.
        // Sale: keep caller COGS (service unit cost / product WAC); FEFO
        // overwrites goods on deliver. Never stamp sell price as COGS.
        final plannedCost = planned[item.uuid.value] ?? item.unitPrice.value;
        final saleCogs = item.purchasePriceSnapshot.present
            ? item.purchasePriceSnapshot.value
            : 0.0;
        final now = DateTime.now();
        final companion = item.copyWith(
          orderUuid: Value(uuid),
          purchasePriceSnapshot: Value(isSale ? saleCogs : plannedCost),
          receivedQuantity: const Value(0.0),
          deliveredQuantity: item.deliveredQuantity.present
              ? item.deliveredQuantity
              : const Value(0.0),
          isNotSynced: const Value(true),
          // Explicit timestamps: some migrated DBs lack SQL DEFAULT on these cols.
          createdAt: item.createdAt.present ? item.createdAt : Value(now),
          updatedAt: item.updatedAt.present ? item.updatedAt : Value(now),
        );
        await _db.into(_db.orderItems).insert(companion);
        inserted.add(
          await (_db.select(_db.orderItems)
                ..where((oi) => oi.uuid.equals(item.uuid.value)))
              .getSingle(),
        );
      }

      if (appliesStock) {
        if (isSale) {
          // Whole packages for groups + remaining standalone lines.
          await markDelivered(uuid);
        } else {
          await _receiveRemainingPurchase(
            orderUuid: uuid,
            freightAmount: freightAmount,
            dutyAmount: dutyAmount,
          );
        }
      }

      if (paymentAmount > 0 && accountUuid != null) {
        final txType = isSale ? 'CASH_IN' : 'CASH_OUT';
        final txDesc = isSale
            ? 'Collected payment for Sale ${order.orderNumber.value}'
            : 'Upfront payment for Purchase ${order.orderNumber.value}';

        await _db.into(_db.transactions).insert(
              TransactionsCompanion.insert(
                uuid: const Uuid().v4(),
                amount: paymentAmount,
                type: txType,
                contactUuid: Value(order.contactUuid.value),
                orderUuid: Value(uuid),
                description: Value(txDesc),
                date: order.orderDate.value,
                accountUuid: Value(accountUuid),
                processedDate: Value(order.orderDate.value),
                categoryUuid: Value(isSale
                    ? AppConstants.defaultCategorySale
                    : AppConstants.defaultCategoryPurchase),
                isNotSynced: const Value(true),
              ),
            );
      }

      // Keep amountPaid / paymentStatus / refundStatus in sync with txs.
      await _refreshOrderPaymentStatus(uuid);

      // Sale ⇒ customer; purchase ⇒ supplier (additive flags, never clear).
      final contactUuid =
          order.contactUuid.present ? order.contactUuid.value : null;
      if (contactUuid != null && contactUuid.isNotEmpty) {
        await _ensureContactTradeRole(contactUuid, isSale: isSale);
      }
    });
  }

  /// Marks contact as customer (sale) or supplier (purchase) if not already.
  Future<void> _ensureContactTradeRole(
    String contactUuid, {
    required bool isSale,
  }) async {
    final contact = await (_db.select(_db.contacts)
          ..where(
              (c) => c.uuid.equals(contactUuid) & c.isDeleted.equals(false)))
        .getSingleOrNull();
    if (contact == null) return;
    if (isSale && contact.isCustomer) return;
    if (!isSale && contact.isSupplier) return;

    await (_db.update(_db.contacts)..where((c) => c.uuid.equals(contactUuid)))
        .write(
      ContactsCompanion(
        isCustomer: isSale ? const Value(true) : const Value.absent(),
        isSupplier: isSale ? const Value.absent() : const Value(true),
        isNotSynced: const Value(true),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> _receiveRemainingPurchase({
    required String orderUuid,
    double freightAmount = 0,
    double dutyAmount = 0,
  }) async {
    final items = await (_db.select(_db.orderItems)
          ..where((oi) =>
              oi.orderUuid.equals(orderUuid) & oi.isDeleted.equals(false)))
        .get();

    final lines = <ReceiveLineInput>[];
    for (final item in items) {
      final productUuid = item.productUuid;
      if (productUuid == null || productUuid.isEmpty) continue;
      final product = await _inventory.getProduct(productUuid);
      if (product == null || product.isService) continue;
      final open = openToReceiveQty(item);
      if (open <= 1e-9) continue;
      lines.add(
        ReceiveLineInput(
          orderItemUuid: item.uuid,
          quantity: open,
        ),
      );
    }
    if (lines.isEmpty) return;

    await receivePurchaseShipment(
      orderUuid: orderUuid,
      lines: lines,
      freightAmount: freightAmount,
      dutyAmount: dutyAmount,
    );
  }

  /// Partial or full purchase receive for selected line quantities.
  Future<void> receivePurchaseShipment({
    required String orderUuid,
    required List<ReceiveLineInput> lines,
    double freightAmount = 0,
    double dutyAmount = 0,
  }) {
    return _inventory.receivePurchaseShipment(
      orderUuid: orderUuid,
      lines: lines,
      freightAmount: freightAmount,
      dutyAmount: dutyAmount,
    );
  }

  /// Consume stock for [quantity] on this sale line and refresh weighted COGS.
  /// Returns shipment unit COGS for the delivery line.
  Future<double> _applySaleStockForQuantity(
    OrderItem item,
    double quantity,
  ) async {
    if (quantity <= 1e-9) return 0;

    // Legacy pre-v21 header lines (no product, selling-product ref only).
    final spUuid = item.sellingProductUuid?.trim();
    final hasProduct =
        item.productUuid != null && item.productUuid!.trim().isNotEmpty;
    if (!hasProduct && spUuid != null && spUuid.isNotEmpty) {
      return _applySellingProductSaleStock(item, spUuid, quantity);
    }

    final productUuid = item.productUuid;
    if (productUuid == null || productUuid.isEmpty) return 0;

    final product = await _inventory.getProduct(productUuid);
    if (product == null) return 0;
    if (product.isService) {
      return item.purchasePriceSnapshot;
    }

    // FEFO within order-line batchLabel when set; otherwise overall FEFO.
    // Do not pin consume to order_items.batchUuid.
    final batchScope = item.batchLabel?.trim();
    var shipmentUnitCogs = item.purchasePriceSnapshot;
    final allocations = await _inventory.consumeFefo(
      productUuid: productUuid,
      quantity: quantity,
      batchLabel:
          (batchScope != null && batchScope.isNotEmpty) ? batchScope : null,
    );
    if (allocations.isNotEmpty) {
      final costSum = allocations.fold<double>(
        0,
        (s, a) => s + a.quantity * a.effectiveCost,
      );
      shipmentUnitCogs = costSum / quantity;
    }

    final prevQty = item.deliveredQuantity;
    final prevCogs = item.purchasePriceSnapshot;
    final nextQty = prevQty + quantity;
    final weighted = nextQty > 1e-9
        ? ((prevQty * prevCogs) + (quantity * shipmentUnitCogs)) / nextQty
        : shipmentUnitCogs;

    await (_db.update(_db.orderItems)..where((oi) => oi.uuid.equals(item.uuid)))
        .write(
      OrderItemsCompanion(
        batchUuid: const Value(null),
        purchasePriceSnapshot: Value(weighted),
        isNotSynced: const Value(true),
        updatedAt: Value(DateTime.now()),
      ),
    );
    return shipmentUnitCogs;
  }

  /// Legacy: explode selling-product components and FEFO/BATCH-consume each.
  Future<double> _applySellingProductSaleStock(
    OrderItem item,
    String sellingProductUuid,
    double quantity,
  ) async {
    final components = await (_db.select(_db.sellingProductComponents)
          ..where((c) =>
              c.sellingProductUuid.equals(sellingProductUuid) &
              c.isDeleted.equals(false)))
        .get();
    if (components.isEmpty) return item.purchasePriceSnapshot;

    var costSum = 0.0;
    for (final component in components) {
      final needQty = component.quantity * quantity;
      if (needQty <= 1e-9) continue;

      final product = await _inventory.getProduct(component.productUuid);
      if (product == null) continue;
      if (product.isService) {
        costSum += product.purchasePrice * needQty;
        continue;
      }

      final batchScope = component.consumeMode == SellingConsumeMode.batch
          ? component.batchLabel
          : null;
      final allocations = await _inventory.consumeFefo(
        productUuid: component.productUuid,
        quantity: needQty,
        batchLabel: batchScope,
      );
      for (final a in allocations) {
        costSum += a.quantity * a.effectiveCost;
      }
    }

    final shipmentUnitCogs = quantity > 1e-9 ? costSum / quantity : costSum;
    final prevQty = item.deliveredQuantity;
    final prevCogs = item.purchasePriceSnapshot;
    final nextQty = prevQty + quantity;
    final weighted = nextQty > 1e-9
        ? ((prevQty * prevCogs) + (quantity * shipmentUnitCogs)) / nextQty
        : shipmentUnitCogs;

    await (_db.update(_db.orderItems)..where((oi) => oi.uuid.equals(item.uuid)))
        .write(
      OrderItemsCompanion(
        batchUuid: const Value(null),
        purchasePriceSnapshot: Value(weighted),
        isNotSynced: const Value(true),
        updatedAt: Value(DateTime.now()),
      ),
    );
    return shipmentUnitCogs;
  }

  /// Turns selling-product sale lines into [OrderLineGroups] + physical items.
  Future<List<OrderItemsCompanion>> _expandSaleItemsForInsert({
    required String orderUuid,
    required List<OrderItemsCompanion> items,
  }) async {
    final out = <OrderItemsCompanion>[];
    for (final item in items) {
      final spUuid = item.sellingProductUuid.present
          ? item.sellingProductUuid.value?.trim()
          : null;
      final productUuid =
          item.productUuid.present ? item.productUuid.value?.trim() : null;

      // Direct product (or already-expanded) line.
      if (spUuid == null || spUuid.isEmpty) {
        out.add(item);
        continue;
      }
      // Catalog pin: selling product that is a single product link may also
      // set productUuid — still explode from BOM so stock is always physical.
      final components = await (_db.select(_db.sellingProductComponents)
            ..where((c) =>
                c.sellingProductUuid.equals(spUuid) &
                c.isDeleted.equals(false)))
          .get();
      if (components.isEmpty) {
        // No BOM: keep as soft-ref line if it already has a product.
        if (productUuid != null && productUuid.isNotEmpty) {
          out.add(item.copyWith(sellingProductUuid: const Value(null)));
        } else {
          throw StateError(
            'Selling product $spUuid has no components to explode',
          );
        }
        continue;
      }

      final packageQty = item.quantity.value;
      final bundleList = item.unitPrice.value;
      final bundleDisc = item.discountedUnitPrice.present
          ? item.discountedUnitPrice.value
          : null;
      final bundleDiscountAmt =
          item.discountAmount.present ? item.discountAmount.value : 0.0;

      final sellingProduct = await (_db.select(_db.sellingProducts)
            ..where((s) => s.uuid.equals(spUuid) & s.isDeleted.equals(false)))
          .getSingleOrNull();
      final spUnit = sellingProduct?.unit?.trim();
      final packageUnit =
          (spUnit != null && spUnit.isNotEmpty) ? spUnit : 'Pkg';

      final inputs = <BundleComponentInput>[];
      for (final c in components) {
        final product = await _inventory.getProduct(c.productUuid);
        if (product == null) {
          throw StateError('Component product missing: ${c.productUuid}');
        }
        inputs.add(
          BundleComponentInput(
            productUuid: product.uuid,
            productName: product.name,
            unit: product.unit,
            isService: product.isService,
            bundleComponentQty: c.quantity,
            // Simple weight for allocation — not authoritative COGS.
            individualUnitCost: product.purchasePrice,
            consumeMode: c.consumeMode,
            batchLabel: c.batchLabel,
          ),
        );
      }

      final allocated = allocateBundlePrices(
        components: inputs,
        packageQty: packageQty,
        bundleUnitPrice: bundleList,
        bundleDiscountedUnitPrice: bundleDisc,
        bundleDiscountAmount: bundleDiscountAmt,
      );
      final unitCostSnap = bundleUnitCostOf(inputs);
      final groupUuid = const Uuid().v4();
      final now = DateTime.now();
      final name = item.productNameSnapshot.value;
      final catalogName = item.catalogNameSnapshot.present
          ? item.catalogNameSnapshot.value
          : null;
      final catalogItemUuid =
          item.catalogItemUuid.present ? item.catalogItemUuid.value : null;

      await _db.into(_db.orderLineGroups).insert(
            OrderLineGroupsCompanion.insert(
              uuid: groupUuid,
              orderUuid: orderUuid,
              nameSnapshot: name,
              catalogNameSnapshot: Value(catalogName),
              catalogItemUuid: Value(catalogItemUuid),
              sellingProductUuid: Value(spUuid),
              packageQty: packageQty,
              unit: Value(packageUnit),
              unitPrice: bundleList,
              discountedUnitPrice: Value(bundleDisc),
              discountAmount: Value(bundleDiscountAmt),
              unitCostSnapshot: Value(unitCostSnap),
              createdAt: Value(now),
              updatedAt: Value(now),
            ),
          );

      for (final a in allocated) {
        if (a.quantity <= 1e-12) continue;
        final scopedLabel = a.consumeMode == SellingConsumeMode.batch
            ? a.batchLabel?.trim()
            : null;
        out.add(
          OrderItemsCompanion.insert(
            uuid: const Uuid().v4(),
            orderUuid: orderUuid,
            productUuid: Value(a.productUuid),
            catalogItemUuid: Value(catalogItemUuid),
            sellingProductUuid: const Value(null),
            groupUuid: Value(groupUuid),
            bundleComponentQty: Value(a.bundleComponentQty),
            productNameSnapshot: a.productName,
            quantity: a.quantity,
            unitPrice: a.unitPrice,
            discountedUnitPrice: Value(a.discountedUnitPrice),
            discountAmount: Value(a.discountAmount),
            catalogNameSnapshot: Value(catalogName),
            batchLabel: Value(
              (scopedLabel != null && scopedLabel.isNotEmpty)
                  ? scopedLabel
                  : null,
            ),
            purchasePriceSnapshot: Value(a.individualUnitCost),
            unit: Value(a.unit),
            createdAt: Value(now),
            updatedAt: Value(now),
          ),
        );
      }
    }
    return out;
  }

  Future<bool> canFullyEditOrder(String orderUuid) async {
    final order = await getOrder(orderUuid);
    if (order == null) return false;
    final items = await getItemsForOrder(orderUuid);
    final groups = order.orderType == 'SALE'
        ? await getGroupsForOrder(orderUuid)
        : const <OrderLineGroup>[];
    return orderCanFullyEdit(
      order: order,
      items: items,
      groups: groups,
    );
  }

  Future<bool> canAdjustOrderQuantities(String orderUuid) async {
    final order = await getOrder(orderUuid);
    if (order == null) return false;
    final items = await getItemsForOrder(orderUuid);
    final groups = order.orderType == 'SALE'
        ? await getGroupsForOrder(orderUuid)
        : const <OrderLineGroup>[];
    return orderCanAdjustQuantities(
      order: order,
      items: items,
      groups: groups,
    );
  }

  /// Full commercial rewrite while nothing has been delivered, received, or
  /// claimed. Payments stay on the ledger; a lower total becomes refund due.
  Future<void> updateUnfulfilledOrder({
    required String orderUuid,
    required String? contactUuid,
    required DateTime orderDate,
    required String? notes,
    required double subtotal,
    required double discountAmount,
    required double taxRate,
    required double taxAmount,
    required double totalAmount,
    required List<OrderCommercialLineInput> lines,
    List<OrderChargeEditInput> charges = const [],
  }) async {
    await _db.transaction(() async {
      final order = await getOrder(orderUuid);
      if (order == null) {
        throw StateError('Order not found');
      }
      final items = await getItemsForOrder(orderUuid);
      final groups = order.orderType == 'SALE'
          ? await getGroupsForOrder(orderUuid)
          : const <OrderLineGroup>[];
      if (!orderCanFullyEdit(
        order: order,
        items: items,
        groups: groups,
      )) {
        throw StateError('Order cannot be fully edited after fulfillment');
      }
      if (lines.isEmpty) {
        throw StateError('Add at least one item');
      }

      final now = DateTime.now();
      await (_db.update(_db.orders)..where((o) => o.uuid.equals(orderUuid)))
          .write(
        OrdersCompanion(
          contactUuid: Value(contactUuid),
          orderDate: Value(orderDate),
          notes: Value(notes),
          subtotal: Value(subtotal),
          discountAmount: Value(discountAmount),
          taxRate: Value(taxRate),
          taxAmount: Value(taxAmount),
          totalAmount: Value(totalAmount),
          isNotSynced: const Value(true),
          updatedAt: Value(now),
        ),
      );

      if (order.orderType == 'SALE') {
        await _replaceUnfulfilledSaleLines(
          orderUuid: orderUuid,
          existingItems: items,
          existingGroups: groups,
          lines: lines,
          now: now,
        );
      } else {
        await _replaceUnfulfilledPurchaseLines(
          orderUuid: orderUuid,
          existingItems: items,
          lines: lines,
          now: now,
        );
        await _stampPurchasePlannedCosts(orderUuid);
      }

      // Sale extras stay on the order detail screen; purchase charges are
      // edited on the create/edit form.
      if (order.orderType != 'SALE') {
        await _syncOrderCharges(
          orderUuid: orderUuid,
          charges: charges,
          now: now,
        );
      }

      if (contactUuid != null && contactUuid.isNotEmpty) {
        await _ensureContactTradeRole(
          contactUuid,
          isSale: order.orderType == 'SALE',
        );
      }

      await _refreshFulfillmentStatus(orderUuid);
      await _refreshOrderPaymentStatus(orderUuid);
    });
  }

  /// Change ordered quantities after fulfillment. Prices stay frozen.
  /// New commercial lines may be appended.
  Future<void> adjustOrderQuantities({
    required String orderUuid,
    required List<OrderQtyAdjustInput> quantities,
    List<OrderCommercialLineInput> newLines = const [],
  }) async {
    await _db.transaction(() async {
      final order = await getOrder(orderUuid);
      if (order == null) {
        throw StateError('Order not found');
      }
      final items = await getItemsForOrder(orderUuid);
      final groups = order.orderType == 'SALE'
          ? await getGroupsForOrder(orderUuid)
          : const <OrderLineGroup>[];
      if (!orderCanAdjustQuantities(
        order: order,
        items: items,
        groups: groups,
      )) {
        throw StateError('Quantity adjust is only available after fulfillment');
      }

      final now = DateTime.now();
      final itemsById = {for (final i in items) i.uuid: i};
      final groupsById = {for (final g in groups) g.uuid: g};

      for (final change in quantities) {
        if (change.groupUuid != null && change.groupUuid!.isNotEmpty) {
          final group = groupsById[change.groupUuid!];
          if (group == null) {
            throw StateError('Order line group not found');
          }
          final floor = orderGroupQtyFloor(group);
          if (change.quantity + 1e-9 < floor) {
            throw StateError('Quantity cannot go below fulfilled quantity');
          }
          if (change.quantity <= 1e-9) {
            throw StateError('Fulfilled bundle cannot be removed');
          }
          await _updateGroupPackageQty(
            group: group,
            members: items.where((i) => i.groupUuid == group.uuid).toList(),
            packageQty: change.quantity,
            now: now,
          );
          continue;
        }

        final itemUuid = change.itemUuid;
        if (itemUuid == null || itemUuid.isEmpty) continue;
        final item = itemsById[itemUuid];
        if (item == null) {
          throw StateError('Order item not found');
        }
        if (item.groupUuid != null && item.groupUuid!.trim().isNotEmpty) {
          continue;
        }
        final floor = orderItemQtyFloor(order, item);
        if (change.quantity + 1e-9 < floor) {
          throw StateError('Quantity cannot go below fulfilled quantity');
        }
        if (change.quantity <= 1e-9) {
          if (floor > 1e-9) {
            throw StateError('Fulfilled line cannot be removed');
          }
          await _softDeleteOrderItem(item.uuid, now);
          continue;
        }
        await _updateStandaloneQty(
            item: item, quantity: change.quantity, now: now);
      }

      if (newLines.isNotEmpty) {
        await _appendCommercialLines(
          order: order,
          lines: newLines,
          now: now,
        );
      }

      final remainingItems = await getItemsForOrder(orderUuid);
      final remainingGroups = order.orderType == 'SALE'
          ? await getGroupsForOrder(orderUuid)
          : const <OrderLineGroup>[];
      if (remainingItems.isEmpty && remainingGroups.isEmpty) {
        throw StateError('Add at least one item');
      }

      if (order.orderType == 'PURCHASE') {
        await _stampPurchasePlannedCosts(orderUuid);
      }
      await _recomputeOrderTotalsFromLines(orderUuid);
      await _refreshFulfillmentStatus(orderUuid);
      await _refreshOrderPaymentStatus(orderUuid);
    });
  }

  Future<void> _replaceUnfulfilledSaleLines({
    required String orderUuid,
    required List<OrderItem> existingItems,
    required List<OrderLineGroup> existingGroups,
    required List<OrderCommercialLineInput> lines,
    required DateTime now,
  }) async {
    final keptItemIds = <String>{};
    final keptGroupIds = <String>{};

    for (final line in lines) {
      final spUuid = line.sellingProductUuid?.trim();
      final isBundle = spUuid != null && spUuid.isNotEmpty;
      if (isBundle) {
        final existingGroupId = line.existingGroupUuid?.trim();
        if (existingGroupId != null &&
            existingGroupId.isNotEmpty &&
            existingGroups.any((g) => g.uuid == existingGroupId)) {
          keptGroupIds.add(existingGroupId);
          final group =
              existingGroups.firstWhere((g) => g.uuid == existingGroupId);
          final members = existingItems
              .where((i) => i.groupUuid == existingGroupId)
              .toList();
          await _updateExistingSaleGroup(
            group: group,
            members: members,
            line: line,
            now: now,
          );
        } else {
          final companions = await _expandSaleItemsForInsert(
            orderUuid: orderUuid,
            items: [_commercialToCompanion(orderUuid, line)],
          );
          for (final item in companions) {
            await _insertOrderItem(item, now);
          }
        }
        continue;
      }

      final existingId = line.existingItemUuid?.trim();
      if (existingId != null &&
          existingId.isNotEmpty &&
          existingItems.any((i) =>
              i.uuid == existingId &&
              (i.groupUuid == null || i.groupUuid!.trim().isEmpty))) {
        keptItemIds.add(existingId);
        await _updateStandaloneCommercial(
          itemUuid: existingId,
          line: line,
          now: now,
        );
      } else {
        await _insertOrderItem(_commercialToCompanion(orderUuid, line), now);
      }
    }

    for (final item in existingItems) {
      final grouped =
          item.groupUuid != null && item.groupUuid!.trim().isNotEmpty;
      if (grouped) {
        if (!keptGroupIds.contains(item.groupUuid)) {
          await _softDeleteOrderItem(item.uuid, now);
        }
      } else if (!keptItemIds.contains(item.uuid)) {
        await _softDeleteOrderItem(item.uuid, now);
      }
    }
    for (final group in existingGroups) {
      if (!keptGroupIds.contains(group.uuid)) {
        await _softDeleteOrderGroup(group.uuid, now);
      }
    }
  }

  Future<void> _replaceUnfulfilledPurchaseLines({
    required String orderUuid,
    required List<OrderItem> existingItems,
    required List<OrderCommercialLineInput> lines,
    required DateTime now,
  }) async {
    final kept = <String>{};
    for (final line in lines) {
      final existingId = line.existingItemUuid?.trim();
      if (existingId != null &&
          existingId.isNotEmpty &&
          existingItems.any((i) => i.uuid == existingId)) {
        kept.add(existingId);
        await _updateStandaloneCommercial(
          itemUuid: existingId,
          line: line,
          now: now,
        );
      } else {
        await _insertOrderItem(_commercialToCompanion(orderUuid, line), now);
      }
    }
    for (final item in existingItems) {
      if (!kept.contains(item.uuid)) {
        await _softDeleteOrderItem(item.uuid, now);
      }
    }
  }

  Future<void> _updateExistingSaleGroup({
    required OrderLineGroup group,
    required List<OrderItem> members,
    required OrderCommercialLineInput line,
    required DateTime now,
  }) async {
    await (_db.update(_db.orderLineGroups)
          ..where((g) => g.uuid.equals(group.uuid)))
        .write(
      OrderLineGroupsCompanion(
        nameSnapshot: Value(line.productNameSnapshot),
        catalogNameSnapshot: Value(line.catalogNameSnapshot),
        catalogItemUuid: Value(line.catalogItemUuid),
        sellingProductUuid: Value(line.sellingProductUuid),
        packageQty: Value(line.quantity),
        unit: Value(line.unit),
        unitPrice: Value(line.unitPrice),
        discountedUnitPrice: Value(line.discountedUnitPrice),
        discountAmount: Value(line.discountAmount),
        isNotSynced: const Value(true),
        updatedAt: Value(now),
      ),
    );
    await _reallocateGroupMembers(
      members: members,
      packageQty: line.quantity,
      unitPrice: line.unitPrice,
      discountedUnitPrice: line.discountedUnitPrice,
      discountAmount: line.discountAmount,
      now: now,
    );
  }

  Future<void> _updateGroupPackageQty({
    required OrderLineGroup group,
    required List<OrderItem> members,
    required double packageQty,
    required DateTime now,
  }) async {
    final discUnit = group.discountedUnitPrice ?? group.unitPrice;
    final discountAmount =
        ((group.unitPrice - discUnit) * packageQty).clamp(0, double.infinity);
    await (_db.update(_db.orderLineGroups)
          ..where((g) => g.uuid.equals(group.uuid)))
        .write(
      OrderLineGroupsCompanion(
        packageQty: Value(packageQty),
        discountAmount: Value(discountAmount.toDouble()),
        isNotSynced: const Value(true),
        updatedAt: Value(now),
      ),
    );
    await _reallocateGroupMembers(
      members: members,
      packageQty: packageQty,
      unitPrice: group.unitPrice,
      discountedUnitPrice: group.discountedUnitPrice,
      discountAmount: discountAmount.toDouble(),
      now: now,
    );
  }

  Future<void> _reallocateGroupMembers({
    required List<OrderItem> members,
    required double packageQty,
    required double unitPrice,
    required double? discountedUnitPrice,
    required double discountAmount,
    required DateTime now,
  }) async {
    if (members.isEmpty) return;
    final inputs = [
      for (final m in members)
        BundleComponentInput(
          productUuid: m.productUuid ?? '',
          productName: m.productNameSnapshot,
          unit: m.unit,
          isService: false,
          bundleComponentQty: m.bundleComponentQty ?? 0,
          individualUnitCost: m.purchasePriceSnapshot,
          batchLabel: m.batchLabel,
        ),
    ];
    final allocated = allocateBundlePrices(
      components: inputs,
      packageQty: packageQty,
      bundleUnitPrice: unitPrice,
      bundleDiscountedUnitPrice: discountedUnitPrice,
      bundleDiscountAmount: discountAmount,
    );
    for (final a in allocated) {
      final match = members
          .where((m) =>
              m.productUuid == a.productUuid &&
              ((m.bundleComponentQty ?? 0) - a.bundleComponentQty).abs() < 1e-9)
          .firstOrNull;
      if (match == null) continue;
      await (_db.update(_db.orderItems)
            ..where((oi) => oi.uuid.equals(match.uuid)))
          .write(
        OrderItemsCompanion(
          quantity: Value(a.quantity),
          unitPrice: Value(a.unitPrice),
          discountedUnitPrice: Value(a.discountedUnitPrice),
          discountAmount: Value(a.discountAmount),
          isNotSynced: const Value(true),
          updatedAt: Value(now),
        ),
      );
    }
  }

  Future<void> _updateStandaloneCommercial({
    required String itemUuid,
    required OrderCommercialLineInput line,
    required DateTime now,
  }) async {
    await (_db.update(_db.orderItems)..where((oi) => oi.uuid.equals(itemUuid)))
        .write(
      OrderItemsCompanion(
        productUuid: Value(line.productUuid),
        catalogItemUuid: Value(line.catalogItemUuid),
        sellingProductUuid: Value(line.sellingProductUuid),
        productNameSnapshot: Value(line.productNameSnapshot),
        catalogNameSnapshot: Value(line.catalogNameSnapshot),
        quantity: Value(line.quantity),
        unitPrice: Value(line.unitPrice),
        discountedUnitPrice: Value(line.discountedUnitPrice),
        discountAmount: Value(line.discountAmount),
        purchasePriceSnapshot: Value(line.purchasePriceSnapshot),
        unit: Value(line.unit),
        isNotSynced: const Value(true),
        updatedAt: Value(now),
      ),
    );
  }

  Future<void> _updateStandaloneQty({
    required OrderItem item,
    required double quantity,
    required DateTime now,
  }) async {
    final unit = saleLineUnitPrice(item);
    final discountAmount =
        ((item.unitPrice - unit) * quantity).clamp(0, double.infinity);
    await (_db.update(_db.orderItems)..where((oi) => oi.uuid.equals(item.uuid)))
        .write(
      OrderItemsCompanion(
        quantity: Value(quantity),
        discountAmount: Value(discountAmount.toDouble()),
        isNotSynced: const Value(true),
        updatedAt: Value(now),
      ),
    );
  }

  Future<void> _appendCommercialLines({
    required Order order,
    required List<OrderCommercialLineInput> lines,
    required DateTime now,
  }) async {
    if (order.orderType == 'SALE') {
      final companions = [
        for (final line in lines) _commercialToCompanion(order.uuid, line),
      ];
      final expanded = await _expandSaleItemsForInsert(
        orderUuid: order.uuid,
        items: companions,
      );
      for (final item in expanded) {
        await _insertOrderItem(item, now);
      }
      return;
    }
    for (final line in lines) {
      await _insertOrderItem(_commercialToCompanion(order.uuid, line), now);
    }
  }

  OrderItemsCompanion _commercialToCompanion(
    String orderUuid,
    OrderCommercialLineInput line,
  ) {
    return OrderItemsCompanion.insert(
      uuid: const Uuid().v4(),
      orderUuid: orderUuid,
      productUuid: Value(line.productUuid),
      catalogItemUuid: Value(line.catalogItemUuid),
      sellingProductUuid: Value(line.sellingProductUuid),
      productNameSnapshot: line.productNameSnapshot,
      quantity: line.quantity,
      unitPrice: line.unitPrice,
      discountedUnitPrice: Value(line.discountedUnitPrice),
      discountAmount: Value(line.discountAmount),
      catalogNameSnapshot: Value(line.catalogNameSnapshot),
      purchasePriceSnapshot: Value(line.purchasePriceSnapshot),
      unit: Value(line.unit),
    );
  }

  Future<void> _insertOrderItem(OrderItemsCompanion item, DateTime now) async {
    await _db.into(_db.orderItems).insert(
          item.copyWith(
            isNotSynced: const Value(true),
            createdAt: item.createdAt.present ? item.createdAt : Value(now),
            updatedAt: Value(now),
          ),
        );
  }

  Future<void> _softDeleteOrderItem(String uuid, DateTime now) async {
    await (_db.update(_db.orderItems)..where((oi) => oi.uuid.equals(uuid)))
        .write(
      OrderItemsCompanion(
        isDeleted: const Value(true),
        isNotSynced: const Value(true),
        updatedAt: Value(now),
      ),
    );
  }

  Future<void> _softDeleteOrderGroup(String uuid, DateTime now) async {
    await (_db.update(_db.orderLineGroups)..where((g) => g.uuid.equals(uuid)))
        .write(
      OrderLineGroupsCompanion(
        isDeleted: const Value(true),
        isNotSynced: const Value(true),
        updatedAt: Value(now),
      ),
    );
  }

  Future<void> _syncOrderCharges({
    required String orderUuid,
    required List<OrderChargeEditInput> charges,
    required DateTime now,
  }) async {
    final existing = await getChargesForOrder(orderUuid);
    final kept = <String>{};
    for (final charge in charges) {
      final desc = charge.description.trim();
      if (desc.isEmpty || charge.amount <= 0) continue;
      final id = charge.uuid?.trim();
      if (id != null && id.isNotEmpty && existing.any((c) => c.uuid == id)) {
        kept.add(id);
        await (_db.update(_db.orderCharges)..where((c) => c.uuid.equals(id)))
            .write(
          OrderChargesCompanion(
            description: Value(desc),
            amount: Value(charge.amount),
            isNotSynced: const Value(true),
            updatedAt: Value(now),
          ),
        );
      } else {
        final uuid = const Uuid().v4();
        kept.add(uuid);
        await _db.into(_db.orderCharges).insert(
              OrderChargesCompanion.insert(
                uuid: uuid,
                orderUuid: orderUuid,
                description: desc,
                amount: Value(charge.amount),
                isNotSynced: const Value(true),
                createdAt: Value(now),
                updatedAt: Value(now),
              ),
            );
      }
    }
    for (final charge in existing) {
      if (!kept.contains(charge.uuid)) {
        await (_db.update(_db.orderCharges)
              ..where((c) => c.uuid.equals(charge.uuid)))
            .write(
          OrderChargesCompanion(
            isDeleted: const Value(true),
            isNotSynced: const Value(true),
            updatedAt: Value(now),
          ),
        );
      }
    }
  }

  Future<void> _stampPurchasePlannedCosts(String orderUuid) async {
    final order = await getOrder(orderUuid);
    if (order == null) return;
    final items = await getItemsForOrder(orderUuid);
    final plannedLines = [
      for (final i in items)
        OrderLineCostInput(
          id: i.uuid,
          quantity: i.quantity,
          unitPrice: i.unitPrice,
          lineDiscount: i.discountAmount,
        ),
    ];
    final planned = computePlannedUnitCosts(
      lines: plannedLines,
      orderDiscount: orderHeaderDiscountResidual(
        orderDiscountAmount: order.discountAmount,
        lines: plannedLines,
      ),
    );
    final now = DateTime.now();
    for (final item in items) {
      final cost = planned[item.uuid] ?? item.unitPrice;
      await (_db.update(_db.orderItems)
            ..where((oi) => oi.uuid.equals(item.uuid)))
          .write(
        OrderItemsCompanion(
          purchasePriceSnapshot: Value(cost),
          isNotSynced: const Value(true),
          updatedAt: Value(now),
        ),
      );
    }
  }

  Future<void> _recomputeOrderTotalsFromLines(String orderUuid) async {
    final order = await getOrder(orderUuid);
    if (order == null) return;
    final items = await getItemsForOrder(orderUuid);
    final groups = order.orderType == 'SALE'
        ? await getGroupsForOrder(orderUuid)
        : const <OrderLineGroup>[];
    final charges = await getChargesForOrder(orderUuid);

    var itemsNet = 0.0;
    var discountTotal = 0.0;
    final groupedIds = <String>{};
    for (final g in groups) {
      groupedIds.add(g.uuid);
      final unit = g.discountedUnitPrice ?? g.unitPrice;
      itemsNet += unit * g.packageQty;
      discountTotal += g.discountAmount;
    }
    for (final item in items) {
      if (item.groupUuid != null && groupedIds.contains(item.groupUuid)) {
        continue;
      }
      itemsNet += saleLineUnitPrice(item) * item.quantity;
      discountTotal += item.discountAmount;
    }
    final chargesTotal =
        charges.fold<double>(0, (s, c) => s + (c.amount > 0 ? c.amount : 0));
    final taxAmount =
        (itemsNet * order.taxRate / 100).clamp(0, double.infinity).toDouble();
    final subtotal = itemsNet + discountTotal;
    final total =
        (itemsNet + taxAmount + chargesTotal).clamp(0, double.infinity);

    await (_db.update(_db.orders)..where((o) => o.uuid.equals(orderUuid)))
        .write(
      OrdersCompanion(
        subtotal: Value(subtotal.toDouble()),
        discountAmount: Value(discountTotal),
        taxAmount: Value(taxAmount),
        totalAmount: Value(total.toDouble()),
        isNotSynced: const Value(true),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> _refreshFulfillmentStatus(String orderUuid) async {
    final order = await getOrder(orderUuid);
    if (order == null || order.deliveryStatus == 'CANCELLED') return;
    if (order.orderType == 'SALE') {
      await _refreshSaleDeliveryStatus(orderUuid);
    } else {
      await _inventory.refreshPurchaseDeliveryStatus(orderUuid);
    }
  }

  // ==========================================
  // Returns & Refunds
  // ==========================================

  /// Commercial unit price for a sale line (after discount).
  static double saleLineUnitPrice(OrderItem item) {
    if (item.discountedUnitPrice != null) return item.discountedUnitPrice!;
    if (item.quantity > 1e-9 && item.discountAmount > 0) {
      return (item.unitPrice - item.discountAmount / item.quantity)
          .clamp(0, double.infinity)
          .toDouble();
    }
    return item.unitPrice;
  }

  /// Returns whole packages for a sale bundle group (stock restore).
  Future<void> returnSalePackages({
    required String orderUuid,
    required String groupUuid,
    required double packageQty,
    String disposition = OrderReturnDisposition.replacement,
    @Deprecated('Cash is settled via recordOrderRefund; ignored here')
    String? accountUuid,
    DateTime? date,
    String? notes,
    double? refundAmountOverride,
  }) async {
    await returnSaleDispatch(
      orderUuid: orderUuid,
      packages: [(groupUuid: groupUuid, packageQty: packageQty)],
      disposition: disposition,
      date: date,
      notes: notes,
      refundAmountOverride: refundAmountOverride,
    );
  }

  /// One return event: package components and/or standalone delivered lines.
  ///
  /// [disposition]:
  /// - [OrderReturnDisposition.replacement] — no order credit; qty can be re-delivered.
  /// - [OrderReturnDisposition.claimed] — settles credit on the order; qty not
  ///   re-deliverable. Does **not** pay cash — use [recordOrderRefund].
  ///
  /// Claimed is final. Replacement may later upgrade via [claimSaleReturn].
  Future<void> returnSaleDispatch({
    required String orderUuid,
    List<({String groupUuid, double packageQty})> packages = const [],
    List<({String orderItemUuid, double quantity})> lines = const [],
    String disposition = OrderReturnDisposition.replacement,
    DateTime? date,
    String? notes,
    double? refundAmountOverride,
  }) async {
    final isClaimed = OrderReturnDisposition.isClaimed(disposition);
    final resolvedDisposition = isClaimed
        ? OrderReturnDisposition.claimed
        : OrderReturnDisposition.replacement;

    await _db.transaction(() async {
      final order = await getOrder(orderUuid);
      if (order == null || order.orderType != 'SALE') {
        throw StateError('Sale order not found: $orderUuid');
      }

      final when = date ?? DateTime.now();
      final returnUuid = const Uuid().v4();
      final returnSeq = await _nextReturnSeq(orderUuid);
      final returnNumber = '#$returnSeq';

      final returnItems = <OrderReturnItemsCompanion>[];
      final saleRestockLabelsByItemUuid = <String, String>{};
      final itemUpdates = <String, ({double delivered, double claimed})>{};
      final groupDeltas = <String, double>{};
      var creditValue = 0.0;

      for (final pkg in packages) {
        if (pkg.packageQty <= 1e-9) continue;
        final whole = pkg.packageQty.roundToDouble();
        if ((pkg.packageQty - whole).abs() > 1e-6) {
          throw ArgumentError('Bundle return must be whole packages');
        }

        final group = await (_db.select(_db.orderLineGroups)
              ..where((g) =>
                  g.uuid.equals(pkg.groupUuid) &
                  g.orderUuid.equals(orderUuid) &
                  g.isDeleted.equals(false)))
            .getSingleOrNull();
        if (group == null) {
          throw StateError('Order line group not found: ${pkg.groupUuid}');
        }
        final already = groupDeltas[pkg.groupUuid] ?? 0;
        if (whole + already > group.deliveredPackageQty + 1e-9) {
          throw StateError(
            'Return ${whole + already} packages exceeds delivered ${group.deliveredPackageQty}',
          );
        }

        final items = await (_db.select(_db.orderItems)
              ..where((oi) =>
                  oi.orderUuid.equals(orderUuid) &
                  oi.groupUuid.equals(pkg.groupUuid) &
                  oi.isDeleted.equals(false)))
            .get();
        if (items.isEmpty) {
          throw StateError('No lines for group ${pkg.groupUuid}');
        }

        if (isClaimed) {
          final discUnit = group.discountedUnitPrice ?? group.unitPrice;
          creditValue += discUnit * whole;
        }
        groupDeltas[pkg.groupUuid] = already + whole;

        for (final item in items) {
          final perPkg = item.bundleComponentQty;
          if (perPkg == null || perPkg <= 1e-9) {
            throw StateError(
              'Missing bundleComponentQty on ${item.productNameSnapshot}',
            );
          }
          final qty = perPkg * whole;
          final prev = itemUpdates[item.uuid];
          final deliveredNow = prev?.delivered ?? item.deliveredQuantity;
          final claimedNow = prev?.claimed ?? item.claimedQuantity;
          if (qty > deliveredNow + 1e-9) {
            throw StateError(
              'Return qty $qty exceeds delivered $deliveredNow for ${item.productNameSnapshot}',
            );
          }
          final productUuid = item.productUuid;
          if (productUuid == null || productUuid.isEmpty) continue;

          final returnItemUuid = const Uuid().v4();
          saleRestockLabelsByItemUuid[returnItemUuid] =
              _saleRestockBatchLabel(item);
          returnItems.add(
            OrderReturnItemsCompanion.insert(
              uuid: returnItemUuid,
              returnUuid: returnUuid,
              productUuid: productUuid,
              quantity: qty,
              refundUnitPrice: item.purchasePriceSnapshot,
              batchUuid: const Value(null),
              packageQty: Value(whole),
            ),
          );
          itemUpdates[item.uuid] = (
            delivered: deliveredNow - qty,
            claimed: isClaimed ? claimedNow + qty : claimedNow,
          );
        }
      }

      if (lines.isNotEmpty) {
        final allItems = await getItemsForOrder(orderUuid);
        final byId = {for (final i in allItems) i.uuid: i};
        for (final line in lines) {
          if (line.quantity <= 1e-9) continue;
          final item = byId[line.orderItemUuid];
          if (item == null) {
            throw StateError('Order item not found: ${line.orderItemUuid}');
          }
          if (item.groupUuid != null && item.groupUuid!.trim().isNotEmpty) {
            throw StateError(
              'Use package return for bundled line ${item.productNameSnapshot}',
            );
          }
          final prev = itemUpdates[item.uuid];
          final deliveredNow = prev?.delivered ?? item.deliveredQuantity;
          final claimedNow = prev?.claimed ?? item.claimedQuantity;
          if (line.quantity > deliveredNow + 1e-9) {
            throw StateError(
              'Return ${line.quantity} exceeds delivered $deliveredNow for ${item.productNameSnapshot}',
            );
          }
          final productUuid = item.productUuid;
          if (productUuid == null || productUuid.isEmpty) continue;

          if (isClaimed) {
            creditValue += saleLineUnitPrice(item) * line.quantity;
          }

          final returnItemUuid = const Uuid().v4();
          saleRestockLabelsByItemUuid[returnItemUuid] =
              _saleRestockBatchLabel(item);
          returnItems.add(
            OrderReturnItemsCompanion.insert(
              uuid: returnItemUuid,
              returnUuid: returnUuid,
              productUuid: productUuid,
              quantity: line.quantity,
              refundUnitPrice: item.purchasePriceSnapshot,
              batchUuid: const Value(null),
              packageQty: const Value(null),
            ),
          );
          itemUpdates[item.uuid] = (
            delivered: deliveredNow - line.quantity,
            claimed: isClaimed ? claimedNow + line.quantity : claimedNow,
          );
        }
      }

      if (returnItems.isEmpty) {
        throw ArgumentError('return lines required');
      }

      if (isClaimed && refundAmountOverride != null) {
        creditValue = refundAmountOverride;
      }

      for (final entry in itemUpdates.entries) {
        await (_db.update(_db.orderItems)
              ..where((oi) => oi.uuid.equals(entry.key)))
            .write(
          OrderItemsCompanion(
            deliveredQuantity: Value(entry.value.delivered),
            claimedQuantity: Value(entry.value.claimed),
            isNotSynced: const Value(true),
            updatedAt: Value(DateTime.now()),
          ),
        );
      }

      await createReturn(
        returnOrder: OrderReturnsCompanion.insert(
          uuid: returnUuid,
          returnNumber: returnNumber,
          orderType: 'SALE',
          date: when,
          contactUuid: Value(order.contactUuid),
          orderUuid: orderUuid,
          notes: Value(notes),
          totalRefundAmount: Value(creditValue),
          disposition: Value(resolvedDisposition),
          returnSeq: Value(returnSeq),
        ),
        returnItems: returnItems,
        refundAmount: creditValue,
        accountUuid: null,
        saleRestockLabelsByItemUuid: saleRestockLabelsByItemUuid,
      );

      for (final entry in groupDeltas.entries) {
        final group = await (_db.select(_db.orderLineGroups)
              ..where((g) =>
                  g.uuid.equals(entry.key) &
                  g.orderUuid.equals(orderUuid) &
                  g.isDeleted.equals(false)))
            .getSingleOrNull();
        if (group == null) continue;
        await (_db.update(_db.orderLineGroups)
              ..where((g) => g.uuid.equals(entry.key)))
            .write(
          OrderLineGroupsCompanion(
            deliveredPackageQty: Value(group.deliveredPackageQty - entry.value),
            claimedPackageQty: Value(
              isClaimed
                  ? group.claimedPackageQty + entry.value
                  : group.claimedPackageQty,
            ),
            isNotSynced: const Value(true),
            updatedAt: Value(DateTime.now()),
          ),
        );
      }

      await _refreshSaleDeliveryStatus(orderUuid);
      await _refreshOrderPaymentStatus(orderUuid);
    });
  }

  /// Credit that would apply if [claimSaleReturn] succeeds.
  Future<double> previewClaimSaleReturnCredit(String returnUuid) async {
    final plan = await _planClaimSaleReturn(returnUuid);
    return plan.credit;
  }

  /// Whether [claimSaleReturn] / [claimPurchaseReturn] would succeed.
  Future<({bool canClaim, double credit})> previewClaimReturnEligibility(
    String returnUuid,
  ) async {
    try {
      final ret = await (_db.select(_db.orderReturns)
            ..where(
                (r) => r.uuid.equals(returnUuid) & r.isDeleted.equals(false)))
          .getSingleOrNull();
      if (ret == null) return (canClaim: false, credit: 0.0);
      if (ret.orderType == 'PURCHASE') {
        final plan = await _planClaimPurchaseReturn(returnUuid);
        return (canClaim: true, credit: plan.credit);
      }
      final credit = await previewClaimSaleReturnCredit(returnUuid);
      return (canClaim: true, credit: credit);
    } on ClaimReturnBlockedException {
      return (canClaim: false, credit: 0.0);
    } catch (_) {
      return (canClaim: false, credit: 0.0);
    }
  }

  /// Deprecated alias — use [previewClaimReturnEligibility].
  Future<({bool canClaim, double credit})> previewClaimSaleReturnEligibility(
    String returnUuid,
  ) =>
      previewClaimReturnEligibility(returnUuid);

  /// Upgrade a replacement return to claimed when pending open qty covers every line.
  ///
  /// Gate: `(obligation − netDelivered) ≥ return qty` i.e. [openItemQty] /
  /// [openPackageQty] ≥ claiming quantity (see `.cursor/rules/order-delivery-qty.mdc`).
  /// Does not move stock again. Throws [ClaimReturnBlockedException] when short.
  Future<void> claimSaleReturn(String returnUuid) async {
    await _db.transaction(() async {
      final plan = await _planClaimSaleReturn(returnUuid);

      for (final entry in plan.itemClaim.entries) {
        final item = plan.itemsById[entry.key];
        if (item == null) continue;
        await (_db.update(_db.orderItems)
              ..where((oi) => oi.uuid.equals(entry.key)))
            .write(
          OrderItemsCompanion(
            claimedQuantity: Value(item.claimedQuantity + entry.value),
            isNotSynced: const Value(true),
            updatedAt: Value(DateTime.now()),
          ),
        );
      }

      for (final entry in plan.groupClaim.entries) {
        final group = plan.groupsById[entry.key];
        if (group == null) continue;
        await (_db.update(_db.orderLineGroups)
              ..where((g) => g.uuid.equals(entry.key)))
            .write(
          OrderLineGroupsCompanion(
            claimedPackageQty: Value(group.claimedPackageQty + entry.value),
            isNotSynced: const Value(true),
            updatedAt: Value(DateTime.now()),
          ),
        );
      }

      await (_db.update(_db.orderReturns)
            ..where((r) => r.uuid.equals(returnUuid)))
          .write(
        OrderReturnsCompanion(
          disposition: const Value(OrderReturnDisposition.claimed),
          totalRefundAmount: Value(plan.credit),
          isNotSynced: const Value(true),
          updatedAt: Value(DateTime.now()),
        ),
      );

      await _refreshSaleDeliveryStatus(plan.orderUuid);
      await _refreshOrderPaymentStatus(plan.orderUuid);
    });
  }

  Future<
      ({
        String orderUuid,
        double credit,
        Map<String, double> itemClaim,
        Map<String, double> groupClaim,
        Map<String, OrderItem> itemsById,
        Map<String, OrderLineGroup> groupsById,
      })> _planClaimSaleReturn(String returnUuid) async {
    final ret = await (_db.select(_db.orderReturns)
          ..where((r) => r.uuid.equals(returnUuid) & r.isDeleted.equals(false)))
        .getSingleOrNull();
    if (ret == null) {
      throw StateError('Return not found: $returnUuid');
    }
    if (ret.orderType != 'SALE') {
      throw StateError('Only sale returns can be claimed');
    }
    if (!OrderReturnDisposition.isReplacement(ret.disposition)) {
      throw StateError('Return is already claimed');
    }

    final returnLines = await (_db.select(_db.orderReturnItems)
          ..where((l) =>
              l.returnUuid.equals(returnUuid) & l.isDeleted.equals(false)))
        .get();
    if (returnLines.isEmpty) {
      throw StateError('Return has no lines');
    }

    final orderItems = await getItemsForOrder(ret.orderUuid);
    final itemsById = {for (final i in orderItems) i.uuid: i};
    final groups = await (_db.select(_db.orderLineGroups)
          ..where((g) =>
              g.orderUuid.equals(ret.orderUuid) & g.isDeleted.equals(false)))
        .get();
    final groupsById = {for (final g in groups) g.uuid: g};

    final itemClaim = <String, double>{};
    final groupClaim = <String, double>{};
    var credit = 0.0;

    // Working open after planned allocations within this claim.
    final openItemLeft = {
      for (final i in orderItems) i.uuid: openItemQty(i),
    };
    final openPkgLeft = {
      for (final g in groups) g.uuid: openPackageQty(g),
    };

    final packageLines = returnLines
        .where((l) => l.packageQty != null && l.packageQty! > 1e-9)
        .toList();
    final standaloneLines = returnLines
        .where((l) => l.packageQty == null || l.packageQty! <= 1e-9)
        .toList();

    for (final line in packageLines) {
      final n = line.packageQty!;
      OrderItem? matched;
      for (final item in orderItems) {
        if (item.productUuid != line.productUuid) continue;
        final groupUuid = item.groupUuid?.trim();
        if (groupUuid == null || groupUuid.isEmpty) continue;
        final perPkg = item.bundleComponentQty;
        if (perPkg == null || perPkg <= 1e-9) continue;
        final expected = perPkg * n;
        if ((expected - line.quantity).abs() > 1e-6) continue;
        matched = item;
        break;
      }
      if (matched == null) {
        throw ClaimReturnBlockedException();
      }
      final groupUuid = matched.groupUuid!.trim();
      final prevGroup = groupClaim[groupUuid];
      if (prevGroup != null && (prevGroup - n).abs() > 1e-6) {
        throw ClaimReturnBlockedException();
      }
      groupClaim[groupUuid] = n;
      itemClaim[matched.uuid] = (itemClaim[matched.uuid] ?? 0) + line.quantity;
    }

    for (final entry in groupClaim.entries) {
      final left = openPkgLeft[entry.key] ?? 0;
      if (entry.value > left + 1e-9) {
        throw ClaimReturnBlockedException();
      }
      openPkgLeft[entry.key] = left - entry.value;
      final group = groupsById[entry.key];
      if (group != null) {
        final discUnit = group.discountedUnitPrice ?? group.unitPrice;
        credit += discUnit * entry.value;
      }
    }

    for (final entry in itemClaim.entries) {
      final left = openItemLeft[entry.key] ?? 0;
      if (entry.value > left + 1e-9) {
        throw ClaimReturnBlockedException();
      }
      openItemLeft[entry.key] = left - entry.value;
    }

    for (final line in standaloneLines) {
      if (line.quantity <= 1e-9) continue;
      final candidates = orderItems.where((i) {
        if (i.productUuid != line.productUuid) return false;
        final g = i.groupUuid?.trim();
        return g == null || g.isEmpty;
      }).toList()
        ..sort((a, b) =>
            (openItemLeft[b.uuid] ?? 0).compareTo(openItemLeft[a.uuid] ?? 0));

      var remaining = line.quantity;
      for (final item in candidates) {
        if (remaining <= 1e-9) break;
        final left = openItemLeft[item.uuid] ?? 0;
        if (left <= 1e-9) continue;
        final take = remaining < left ? remaining : left;
        itemClaim[item.uuid] = (itemClaim[item.uuid] ?? 0) + take;
        openItemLeft[item.uuid] = left - take;
        credit += saleLineUnitPrice(item) * take;
        remaining -= take;
      }
      if (remaining > 1e-9) {
        throw ClaimReturnBlockedException();
      }
    }

    return (
      orderUuid: ret.orderUuid,
      credit: credit,
      itemClaim: itemClaim,
      groupClaim: groupClaim,
      itemsById: itemsById,
      groupsById: groupsById,
    );
  }

  /// Batch label for a sale-return restock lot: order-line scope, else RETURNS.
  String _saleRestockBatchLabel(OrderItem item) {
    final scoped = item.batchLabel?.trim() ?? '';
    if (scoped.isNotEmpty) return scoped;
    return ReturnBatchLabels.returns;
  }

  /// Upgrade a purchase replacement return to claimed when open-to-receive
  /// still covers every line (`openToReceive ≥ claiming qty`). No stock move;
  /// [OrderItem.receivedQuantity] was already reduced on the original return.
  Future<void> claimPurchaseReturn(String returnUuid) async {
    await _db.transaction(() async {
      final plan = await _planClaimPurchaseReturn(returnUuid);

      for (final entry in plan.itemClaim.entries) {
        final item = plan.itemsById[entry.key];
        if (item == null) continue;
        await (_db.update(_db.orderItems)
              ..where((oi) => oi.uuid.equals(entry.key)))
            .write(
          OrderItemsCompanion(
            claimedQuantity: Value(item.claimedQuantity + entry.value),
            isNotSynced: const Value(true),
            updatedAt: Value(DateTime.now()),
          ),
        );
      }

      await (_db.update(_db.orderReturns)
            ..where((r) => r.uuid.equals(returnUuid)))
          .write(
        OrderReturnsCompanion(
          disposition: const Value(OrderReturnDisposition.claimed),
          totalRefundAmount: Value(plan.credit),
          isNotSynced: const Value(true),
          updatedAt: Value(DateTime.now()),
        ),
      );

      await _inventory.refreshPurchaseDeliveryStatus(plan.orderUuid);
      await _refreshOrderPaymentStatus(plan.orderUuid);
    });
  }

  Future<
      ({
        String orderUuid,
        double credit,
        Map<String, double> itemClaim,
        Map<String, OrderItem> itemsById,
      })> _planClaimPurchaseReturn(String returnUuid) async {
    final ret = await (_db.select(_db.orderReturns)
          ..where((r) => r.uuid.equals(returnUuid) & r.isDeleted.equals(false)))
        .getSingleOrNull();
    if (ret == null) {
      throw StateError('Return not found: $returnUuid');
    }
    if (ret.orderType != 'PURCHASE') {
      throw StateError('Only purchase returns can be claimed here');
    }
    if (!OrderReturnDisposition.isReplacement(ret.disposition)) {
      throw StateError('Return is already claimed');
    }

    final returnLines = await (_db.select(_db.orderReturnItems)
          ..where((l) =>
              l.returnUuid.equals(returnUuid) & l.isDeleted.equals(false)))
        .get();
    if (returnLines.isEmpty) {
      throw StateError('Return has no lines');
    }

    final orderItems = await getItemsForOrder(ret.orderUuid);
    final itemsById = {for (final i in orderItems) i.uuid: i};
    final itemClaim = <String, double>{};
    var credit = 0.0;

    final openLeft = {
      for (final i in orderItems) i.uuid: openToReceiveQty(i),
    };

    for (final line in returnLines) {
      if (line.quantity <= 1e-9) continue;
      final candidates = orderItems
          .where((i) => i.productUuid == line.productUuid)
          .toList()
        ..sort(
            (a, b) => (openLeft[b.uuid] ?? 0).compareTo(openLeft[a.uuid] ?? 0));

      var remaining = line.quantity;
      for (final item in candidates) {
        if (remaining <= 1e-9) break;
        final left = openLeft[item.uuid] ?? 0;
        if (left <= 1e-9) continue;
        final take = remaining < left ? remaining : left;
        itemClaim[item.uuid] = (itemClaim[item.uuid] ?? 0) + take;
        openLeft[item.uuid] = left - take;
        credit += line.refundUnitPrice * take;
        remaining -= take;
      }
      if (remaining > 1e-9) {
        throw ClaimReturnBlockedException();
      }
    }

    return (
      orderUuid: ret.orderUuid,
      credit: credit,
      itemClaim: itemClaim,
      itemsById: itemsById,
    );
  }

  /// Return received purchase qty to the supplier (stock out via FEFO).
  ///
  /// - Always decreases [OrderItem.receivedQuantity].
  /// - [OrderReturnDisposition.claimed] also increases [OrderItem.claimedQuantity]
  ///   (settles obligation — those qty are not expected to be received again) and
  ///   applies order credit. Replacement leaves claimed unchanged (open to receive
  ///   grows so the supplier can send again).
  /// - Claimed commercial gate at create: `claimed + qty ≤ ordered`.
  ///   (received↓ + claimed↑ leaves openToReceive unchanged, so a raw
  ///   `openToReceive ≥ qty` check would block normal fully-received claims.)
  ///   Physical stock is validated separately via FEFO.
  /// - Optional [batchLabel] scopes FEFO to that pool (e.g. DAMAGED); null = any
  ///   open non-exclusive stock.
  Future<void> returnPurchaseReceipt({
    required String orderUuid,
    required List<({String orderItemUuid, double quantity, String? batchLabel})>
        lines,
    required String disposition,
    String? notes,
    double? creditOverride,
  }) async {
    if (lines.isEmpty) {
      throw ArgumentError('return lines required');
    }
    final resolvedDisposition =
        OrderReturnDisposition.isReplacement(disposition)
            ? OrderReturnDisposition.replacement
            : OrderReturnDisposition.claimed;
    final isClaimed = OrderReturnDisposition.isClaimed(resolvedDisposition);

    await _db.transaction(() async {
      final order = await getOrder(orderUuid);
      if (order == null) throw StateError('Order not found: $orderUuid');
      if (order.orderType != 'PURCHASE') {
        throw StateError('Purchase return only for purchase orders');
      }

      final items = await getItemsForOrder(orderUuid);
      final byId = {for (final i in items) i.uuid: i};
      final returnUuid = const Uuid().v4();
      final returnSeq = await _nextReturnSeq(orderUuid);
      final returnNumber = 'PR-$returnSeq';
      final when = DateTime.now();

      final returnItems = <OrderReturnItemsCompanion>[];
      final itemUpdates = <String, ({double received, double claimed})>{};
      var creditValue = 0.0;

      for (final line in lines) {
        if (line.quantity <= 1e-9) continue;
        final item = byId[line.orderItemUuid];
        if (item == null) {
          throw StateError('Order item not found: ${line.orderItemUuid}');
        }
        final productUuid = item.productUuid?.trim() ?? '';
        if (productUuid.isEmpty) continue;

        final prev = itemUpdates[item.uuid];
        final receivedNow = prev?.received ?? item.receivedQuantity;
        final claimedNow = prev?.claimed ?? item.claimedQuantity;
        if (line.quantity > receivedNow + 1e-9) {
          throw StateError(
            'Return ${line.quantity} exceeds received $receivedNow '
            'for ${item.productNameSnapshot}',
          );
        }

        if (isClaimed) {
          // Cannot settle more than remaining obligation.
          if (claimedNow + line.quantity > item.quantity + 1e-9) {
            throw ClaimReturnBlockedException();
          }
        }

        final scope = line.batchLabel?.trim();
        final scopedLabel = (scope == null || scope.isEmpty) ? null : scope;
        final available = await _inventory.availableQuantity(
          productUuid: productUuid,
          batchLabel: scopedLabel,
        );
        if (line.quantity > available + 1e-9) {
          final pool =
              scopedLabel == null ? 'open stock' : 'batch "$scopedLabel"';
          throw StateError(
            'Return ${line.quantity} exceeds $available available in $pool '
            'for ${item.productNameSnapshot}',
          );
        }

        final unitPrice = item.discountedUnitPrice ?? item.unitPrice;
        if (isClaimed) {
          creditValue += line.quantity * unitPrice;
        }

        returnItems.add(
          OrderReturnItemsCompanion.insert(
            uuid: const Uuid().v4(),
            returnUuid: returnUuid,
            productUuid: productUuid,
            quantity: line.quantity,
            refundUnitPrice: unitPrice,
            batchUuid: const Value(null),
            packageQty: const Value(null),
            batchLabel: Value(scopedLabel),
          ),
        );

        itemUpdates[item.uuid] = (
          received: receivedNow - line.quantity,
          claimed: isClaimed ? claimedNow + line.quantity : claimedNow,
        );
      }

      if (returnItems.isEmpty) {
        throw ArgumentError('return lines required');
      }
      if (isClaimed && creditOverride != null) {
        creditValue = creditOverride;
      }

      for (final entry in itemUpdates.entries) {
        await (_db.update(_db.orderItems)
              ..where((oi) => oi.uuid.equals(entry.key)))
            .write(
          OrderItemsCompanion(
            receivedQuantity: Value(
              entry.value.received.clamp(0, double.infinity).toDouble(),
            ),
            claimedQuantity: Value(
              entry.value.claimed.clamp(0, double.infinity).toDouble(),
            ),
            isNotSynced: const Value(true),
            updatedAt: Value(DateTime.now()),
          ),
        );
      }

      await createReturn(
        returnOrder: OrderReturnsCompanion.insert(
          uuid: returnUuid,
          returnNumber: returnNumber,
          orderType: 'PURCHASE',
          date: when,
          contactUuid: Value(order.contactUuid),
          orderUuid: orderUuid,
          notes: Value(notes),
          totalRefundAmount: Value(creditValue),
          disposition: Value(resolvedDisposition),
          returnSeq: Value(returnSeq),
        ),
        returnItems: returnItems,
        refundAmount: creditValue,
        accountUuid: null,
      );

      await _inventory.refreshPurchaseDeliveryStatus(orderUuid);
      await _refreshOrderPaymentStatus(orderUuid);
    });
  }

  Future<void> createReturn({
    required OrderReturnsCompanion returnOrder,
    required List<OrderReturnItemsCompanion> returnItems,
    required double refundAmount,
    required String? accountUuid,
    Map<String, String> saleRestockLabelsByItemUuid = const {},
  }) async {
    await _db.transaction(() async {
      final uuid =
          returnOrder.uuid.present ? returnOrder.uuid.value : const Uuid().v4();
      final isSaleReturn = returnOrder.orderType.value == 'SALE';
      final returnNumber = returnOrder.returnNumber.value;
      final linkedOrder = await getOrder(returnOrder.orderUuid.value);
      final orderNumber = linkedOrder?.orderNumber.trim() ?? '';
      final kind = isSaleReturn ? 'Sale return' : 'Purchase return';
      final returnLabel = orderNumber.isEmpty
          ? '$kind $returnNumber'
          : '$kind $orderNumber $returnNumber';

      await _db.into(_db.orderReturns).insert(
            returnOrder.copyWith(
              uuid: Value(uuid),
              totalRefundAmount: returnOrder.totalRefundAmount.present
                  ? returnOrder.totalRefundAmount
                  : Value(refundAmount),
              isNotSynced: const Value(true),
            ),
          );

      for (final item in returnItems) {
        final itemUuid =
            item.uuid.present ? item.uuid.value : const Uuid().v4();

        final productUuid = item.productUuid.value;
        final product = await _inventory.getProduct(productUuid);
        final qty = item.quantity.value;
        String? restockLotUuid =
            item.batchUuid.present ? item.batchUuid.value : null;

        if (product != null && !product.isService) {
          if (isSaleReturn) {
            // Always create a dedicated restock lot; link on return line.
            if (restockLotUuid == null || restockLotUuid.isEmpty) {
              final label = saleRestockLabelsByItemUuid[itemUuid] ??
                  ReturnBatchLabels.returns;
              restockLotUuid = await _inventory.receiveIntoBatch(
                productUuid: productUuid,
                quantity: qty,
                effectiveCost: item.refundUnitPrice.value,
                isManual: true,
                manualType: ManualBatchType.adjustment,
                batchLabel: label,
                description: returnLabel,
              );
            }
          } else {
            // Purchase return: FEFO in optional batch-label scope (no lot pin).
            final scope =
                item.batchLabel.present ? item.batchLabel.value?.trim() : null;
            await _inventory.consumeFefo(
              productUuid: productUuid,
              quantity: qty,
              batchLabel: (scope == null || scope.isEmpty) ? null : scope,
            );
          }
        }

        await _db.into(_db.orderReturnItems).insert(
              item.copyWith(
                uuid: Value(itemUuid),
                returnUuid: Value(uuid),
                batchUuid: Value(restockLotUuid),
                isNotSynced: const Value(true),
              ),
            );
      }

      if (refundAmount > 0 && accountUuid != null) {
        final txType = isSaleReturn ? 'CASH_OUT' : 'CASH_IN';
        final refundReturnLabel =
            orderNumber.isEmpty ? returnNumber : '$orderNumber $returnNumber';
        final txDesc = isSaleReturn
            ? 'Cash Refund paid to Customer for Return $refundReturnLabel'
            : 'Cash Refund received from Supplier for Return $refundReturnLabel';

        await _db.into(_db.transactions).insert(
              TransactionsCompanion.insert(
                uuid: const Uuid().v4(),
                amount: refundAmount,
                type: txType,
                contactUuid: Value(returnOrder.contactUuid.value),
                orderUuid: Value(returnOrder.orderUuid.value),
                description: Value(txDesc),
                date: returnOrder.date.value,
                accountUuid: Value(accountUuid),
                processedDate: Value(returnOrder.date.value),
                categoryUuid: Value(isSaleReturn
                    ? AppConstants.defaultCategorySale
                    : AppConstants.defaultCategoryPurchase),
                isNotSynced: const Value(true),
              ),
            );
      }
    });
  }

  Future<void> recordLedgerSettlement({
    required String contactUuid,
    required double amount,
    required String accountUuid,
    required bool isCollection,
    required String? linkedOrderUuid,
  }) async {
    final txType = isCollection ? 'CASH_IN' : 'CASH_OUT';
    final txDesc = isCollection
        ? 'Stand-alone cash payment received from Customer'
        : 'Stand-alone credit bill paid to Supplier';

    await _db.into(_db.transactions).insert(
          TransactionsCompanion.insert(
            uuid: const Uuid().v4(),
            amount: amount,
            type: txType,
            contactUuid: Value(contactUuid),
            orderUuid: Value(linkedOrderUuid),
            description: Value(txDesc),
            date: DateTime.now(),
            accountUuid: Value(accountUuid),
            processedDate: Value(DateTime.now()),
            categoryUuid: Value(isCollection
                ? AppConstants.defaultCategorySale
                : AppConstants.defaultCategoryPurchase),
            isNotSynced: const Value(true),
          ),
        );
  }

  /// Mark [quantity] of a sale-return line as damaged (exclusive DAMAGED pool).
  ///
  /// - Full remaining sellable + no split yet → relabel [batchUuid] to DAMAGED.
  /// - Partial / further → split or add into existing [damagedBatchUuid] lot.
  /// Never reassigns lot UUIDs after they are set.
  Future<void> markReturnLineDamaged({
    required String returnItemUuid,
    required double quantity,
  }) async {
    if (quantity <= 1e-9) {
      throw ArgumentError('damaged quantity must be > 0');
    }

    await _db.transaction(() async {
      final line = await (_db.select(_db.orderReturnItems)
            ..where((l) =>
                l.uuid.equals(returnItemUuid) & l.isDeleted.equals(false)))
          .getSingleOrNull();
      if (line == null) {
        throw StateError('Return line not found: $returnItemUuid');
      }

      final sellableLeft =
          (line.quantity - line.damagedQuantity).clamp(0.0, double.infinity);
      if (quantity > sellableLeft + 1e-9) {
        throw StateError(
          'Damaged qty $quantity exceeds sellable $sellableLeft on return line',
        );
      }

      final sellableLotUuid = line.batchUuid?.trim() ?? '';
      if (sellableLotUuid.isEmpty) {
        throw const ReturnDamagedLockedException(
          'Return line has no restock lot to mark damaged',
        );
      }

      final sellableLot = await _inventory.getBatchAny(sellableLotUuid);
      if (sellableLot == null) {
        throw const ReturnDamagedLockedException(
          'Restock lot missing; damaged adjustments are locked for this line',
        );
      }
      if (sellableLot.isDeleted) {
        await _inventory.reviveLot(sellableLotUuid);
      }
      final liveSellable = await _inventory.getBatch(sellableLotUuid);
      if (liveSellable == null) {
        throw const ReturnDamagedLockedException(
          'Restock lot missing; damaged adjustments are locked for this line',
        );
      }
      if (quantity > liveSellable.remainingQuantity + 1e-9) {
        throw StateError(
          'Damaged qty $quantity exceeds lot remaining ${liveSellable.remainingQuantity}',
        );
      }

      await _inventory.ensureExclusiveBatchLabel(ReturnBatchLabels.damaged);

      final damagedRef = line.damagedBatchUuid?.trim();
      final alreadySplit = damagedRef != null && damagedRef.isNotEmpty;
      final markingAllRemaining = quantity + 1e-9 >= sellableLeft;

      String? nextDamagedBatchUuid = line.damagedBatchUuid;
      final nextDamagedQty = line.damagedQuantity + quantity;

      if (!alreadySplit && markingAllRemaining) {
        // Unsplit full damage: relabel the same restock lot.
        await _inventory.relabelLotForDamagedPool(
          lotUuid: sellableLotUuid,
          batchLabel: ReturnBatchLabels.damaged,
        );
        nextDamagedBatchUuid = null;
      } else if (alreadySplit) {
        final dest = await _inventory.getBatchAny(damagedRef);
        if (dest == null) {
          throw const ReturnDamagedLockedException(
            'Damaged lot missing; damaged adjustments are locked for this line',
          );
        }
        await _inventory.moveOnHandToLot(
          sourceLotUuid: sellableLotUuid,
          quantity: quantity,
          destLotUuid: damagedRef,
          destBatchLabel: ReturnBatchLabels.damaged,
          reviveDestIfDeleted: true,
        );
      } else {
        // First partial damage: split a new damaged lot.
        final newDamagedUuid = await _inventory.moveOnHandToLot(
          sourceLotUuid: sellableLotUuid,
          quantity: quantity,
          destBatchLabel: ReturnBatchLabels.damaged,
          destDescription: sellableLot.description,
        );
        nextDamagedBatchUuid = newDamagedUuid;
      }

      await (_db.update(_db.orderReturnItems)
            ..where((l) => l.uuid.equals(returnItemUuid)))
          .write(
        OrderReturnItemsCompanion(
          damagedBatchUuid: Value(nextDamagedBatchUuid),
          damagedQuantity: Value(nextDamagedQty),
          isNotSynced: const Value(true),
          updatedAt: Value(DateTime.now()),
        ),
      );
    });
  }

  /// Move [quantity] from damaged pool back to sellable restock for a return line.
  Future<void> reduceReturnLineDamaged({
    required String returnItemUuid,
    required double quantity,
  }) async {
    if (quantity <= 1e-9) {
      throw ArgumentError('quantity must be > 0');
    }

    await _db.transaction(() async {
      final line = await (_db.select(_db.orderReturnItems)
            ..where((l) =>
                l.uuid.equals(returnItemUuid) & l.isDeleted.equals(false)))
          .getSingleOrNull();
      if (line == null) {
        throw StateError('Return line not found: $returnItemUuid');
      }
      if (quantity > line.damagedQuantity + 1e-9) {
        throw StateError(
          'Reduce $quantity exceeds damaged ${line.damagedQuantity}',
        );
      }

      final sellableLotUuid = line.batchUuid?.trim() ?? '';
      if (sellableLotUuid.isEmpty) {
        throw const ReturnDamagedLockedException(
          'Return line has no restock lot; undamage is locked',
        );
      }

      final damagedRef = line.damagedBatchUuid?.trim();
      final isSplit = damagedRef != null && damagedRef.isNotEmpty;
      final nextDamagedQty = line.damagedQuantity - quantity;
      String? nextDamagedBatchUuid = line.damagedBatchUuid;

      if (!isSplit) {
        // Unsplit: batchUuid lot is DAMAGED.
        final lot = await _inventory.getBatchAny(sellableLotUuid);
        if (lot == null) {
          throw const ReturnDamagedLockedException(
            'Damaged restock lot missing; undamage is locked for this line',
          );
        }
        if (lot.isDeleted) await _inventory.reviveLot(sellableLotUuid);

        final reducingAll = nextDamagedQty <= 1e-9;
        if (reducingAll) {
          await _inventory.relabelLotForDamagedPool(
            lotUuid: sellableLotUuid,
            batchLabel: ReturnBatchLabels.returns,
          );
          nextDamagedBatchUuid = null;
        } else {
          // Partial undamage from unsplit → create sellable lot, keep damaged on batchUuid.
          final sellableUuid = await _inventory.moveOnHandToLot(
            sourceLotUuid: sellableLotUuid,
            quantity: quantity,
            destBatchLabel: ReturnBatchLabels.returns,
            destDescription: lot.description,
          );
          // batchUuid becomes sellable; damaged stays on old lot.
          await (_db.update(_db.orderReturnItems)
                ..where((l) => l.uuid.equals(returnItemUuid)))
              .write(
            OrderReturnItemsCompanion(
              batchUuid: Value(sellableUuid),
              damagedBatchUuid: Value(sellableLotUuid),
              damagedQuantity: Value(nextDamagedQty),
              isNotSynced: const Value(true),
              updatedAt: Value(DateTime.now()),
            ),
          );
          return;
        }
      } else {
        final damagedLot = await _inventory.getBatchAny(damagedRef);
        if (damagedLot == null) {
          throw const ReturnDamagedLockedException(
            'Damaged lot missing; undamage is locked for this line',
          );
        }
        final sellableLot = await _inventory.getBatchAny(sellableLotUuid);
        if (sellableLot == null) {
          throw const ReturnDamagedLockedException(
            'Sellable restock lot missing; undamage is locked for this line',
          );
        }
        await _inventory.moveOnHandToLot(
          sourceLotUuid: damagedRef,
          quantity: quantity,
          destLotUuid: sellableLotUuid,
          destBatchLabel: sellableLot.batchLabel.trim().isEmpty
              ? ReturnBatchLabels.returns
              : sellableLot.batchLabel,
          reviveDestIfDeleted: true,
        );
        // Keep damagedBatchUuid even if damaged remaining is 0.
        nextDamagedBatchUuid = damagedRef;
      }

      await (_db.update(_db.orderReturnItems)
            ..where((l) => l.uuid.equals(returnItemUuid)))
          .write(
        OrderReturnItemsCompanion(
          damagedBatchUuid: Value(nextDamagedBatchUuid),
          damagedQuantity: Value(nextDamagedQty < 0 ? 0 : nextDamagedQty),
          isNotSynced: const Value(true),
          updatedAt: Value(DateTime.now()),
        ),
      );
    });
  }
}
