import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flowkarobar/core/database/database.dart';
import 'package:flowkarobar/features/inventory/presentation/providers/inventory_provider.dart';
import 'package:flowkarobar/features/orders/data/orders_repository.dart';
import 'package:flowkarobar/features/orders/data/invoice_pdf_service.dart';
import 'package:flowkarobar/features/orders/domain/order_dashboard_metrics.dart';
import 'package:flowkarobar/features/orders/domain/order_fulfillment_progress.dart';
import 'package:flowkarobar/features/orders/domain/order_shipment.dart';
import 'package:flowkarobar/shared/providers/database_provider.dart';

final ordersRepositoryProvider = Provider<OrdersRepository>((ref) {
  final db = ref.watch(databaseProvider);
  return OrdersRepository(db);
});

final invoicePdfServiceProvider = Provider<InvoicePdfService>((ref) {
  final db = ref.watch(databaseProvider);
  return InvoicePdfService(db);
});

final allOrdersStreamProvider = StreamProvider<List<Order>>((ref) {
  return ref.watch(ordersRepositoryProvider).watchAllOrders();
});

final ordersByTypeStreamProvider =
    StreamProvider.family<List<Order>, String>((ref, orderType) {
  return ref.watch(ordersRepositoryProvider).watchOrdersByType(orderType);
});

final orderFulfillmentProgressProvider =
    StreamProvider<Map<String, OrderFulfillmentProgress>>((ref) {
  return ref.watch(ordersRepositoryProvider).watchFulfillmentProgress();
});

final allReturnsStreamProvider = StreamProvider<List<OrderReturn>>((ref) {
  return ref.watch(ordersRepositoryProvider).watchAllReturns();
});

final allReturnViewsStreamProvider =
    StreamProvider<List<OrderReturnView>>((ref) {
  return ref.watch(ordersRepositoryProvider).watchAllReturnViews();
});

final todayOrdersStreamProvider = StreamProvider<List<Order>>((ref) {
  return ref.watch(ordersRepositoryProvider).watchTodayOrders();
});

/// Seller-dashboard aggregate: trade receivable/payable, refund-due,
/// open-to-deliver/receive. See [OrderDashboardMetrics].
final orderDashboardMetricsProvider =
    StreamProvider<OrderDashboardMetrics>((ref) {
  return ref.watch(ordersRepositoryProvider).watchOrderDashboardMetrics();
});

/// Last 7 days of SALE order totals, for the Sales Summary trend chart.
final dailySalesTotalsProvider = StreamProvider<List<DailyOrderTotal>>((ref) {
  return ref.watch(ordersRepositoryProvider).watchDailyOrderTotals('SALE');
});

/// Last 7 days of PURCHASE order totals, for the Purchases Summary trend chart.
final dailyPurchaseTotalsProvider =
    StreamProvider<List<DailyOrderTotal>>((ref) {
  return ref.watch(ordersRepositoryProvider).watchDailyOrderTotals('PURCHASE');
});

final ordersForContactStreamProvider =
    StreamProvider.family<List<Order>, String>((ref, contactUuid) {
  return ref
      .watch(ordersRepositoryProvider)
      .watchOrdersForContact(contactUuid);
});

final orderItemsStreamProvider =
    StreamProvider.family<List<OrderItem>, String>((ref, orderUuid) {
  return ref.watch(ordersRepositoryProvider).watchItemsForOrder(orderUuid);
});

final orderLineGroupsStreamProvider =
    StreamProvider.family<List<OrderLineGroup>, String>((ref, orderUuid) {
  return ref.watch(ordersRepositoryProvider).watchGroupsForOrder(orderUuid);
});

/// Fulfillable stock per sale line, resolved once per order open (not on qty edits).
final orderItemFulfillableQtyProvider =
    FutureProvider.family<Map<String, double?>, String>((ref, orderUuid) async {
  final ordersRepo = ref.watch(ordersRepositoryProvider);
  final order = await ordersRepo.getOrder(orderUuid);
  if (order == null || order.orderType != 'SALE') {
    return const <String, double?>{};
  }
  final items = await ordersRepo.getItemsForOrder(orderUuid);
  final inventory = ref.watch(inventoryRepositoryProvider);
  final result = <String, double?>{};
  for (final item in items) {
    // Heuristic: treat as service when no product/selling-product stock apply.
    final available = await inventory.fulfillableSaleQuantity(
      productUuid: item.productUuid,
      sellingProductUuid: item.sellingProductUuid,
    );
    result[item.uuid] = available;
  }
  return result;
});

final orderChargesStreamProvider =
    StreamProvider.family<List<OrderCharge>, String>((ref, orderUuid) {
  return ref.watch(ordersRepositoryProvider).watchChargesForOrder(orderUuid);
});

final orderDeliveriesStreamProvider =
    StreamProvider.family<List<OrderShipmentView>, String>((ref, orderUuid) {
  return ref.watch(ordersRepositoryProvider).watchDeliveriesForOrder(orderUuid);
});

final orderReceiptsStreamProvider =
    StreamProvider.family<List<OrderShipmentView>, String>((ref, orderUuid) {
  return ref.watch(ordersRepositoryProvider).watchReceiptsForOrder(orderUuid);
});

final singleOrderProvider =
    StreamProvider.family<Order?, String>((ref, orderUuid) {
  return ref.watch(ordersRepositoryProvider).watchOrder(orderUuid);
});

final orderPaidAmountProvider =
    StreamProvider.family<double, String>((ref, orderUuid) {
  return ref.watch(ordersRepositoryProvider).watchPaidAmountForOrder(orderUuid);
});

final orderReturnCreditProvider =
    FutureProvider.family<double, String>((ref, orderUuid) {
  return ref.watch(ordersRepositoryProvider).getReturnCreditForOrder(orderUuid);
});

final orderCashRefundedProvider =
    FutureProvider.family<double, String>((ref, orderUuid) {
  return ref
      .watch(ordersRepositoryProvider)
      .getCashRefundedForOrder(orderUuid);
});

final orderBalanceDueProvider =
    StreamProvider.family<double, String>((ref, orderUuid) {
  return ref
      .watch(ordersRepositoryProvider)
      .watchBalanceDueForOrder(orderUuid);
});

final orderPayableToCustomerProvider =
    FutureProvider.family<double, String>((ref, orderUuid) {
  return ref
      .watch(ordersRepositoryProvider)
      .getPayableToCustomerForOrder(orderUuid);
});

final orderReceivableFromSupplierProvider =
    FutureProvider.family<double, String>((ref, orderUuid) {
  return ref
      .watch(ordersRepositoryProvider)
      .getReceivableFromSupplierForOrder(orderUuid);
});

final orderReturnsStreamProvider =
    StreamProvider.family<List<OrderReturn>, String>((ref, orderUuid) {
  return ref.watch(ordersRepositoryProvider).watchReturnsForOrder(orderUuid);
});

final orderReturnViewsStreamProvider =
    StreamProvider.family<List<OrderReturnView>, String>((ref, orderUuid) {
  return ref
      .watch(ordersRepositoryProvider)
      .watchReturnViewsForOrder(orderUuid);
});

final orderPaymentsStreamProvider =
    StreamProvider.family<List<Transaction>, String>((ref, orderUuid) {
  return ref.watch(ordersRepositoryProvider).watchPaymentsForOrder(orderUuid);
});

final orderCostsStreamProvider =
    StreamProvider.family<List<Transaction>, String>((ref, orderUuid) {
  return ref.watch(ordersRepositoryProvider).watchOrderCostsForOrder(orderUuid);
});

/// Open sales = to collect; open purchases = to pay.
final openSalesOrdersProvider = Provider<AsyncValue<List<Order>>>((ref) {
  return ref.watch(ordersByTypeStreamProvider('SALE')).whenData(
        (list) => list.where((o) => o.paymentStatus != 'PAID').toList(),
      );
});

final openPurchaseOrdersProvider = Provider<AsyncValue<List<Order>>>((ref) {
  return ref.watch(ordersByTypeStreamProvider('PURCHASE')).whenData(
        (list) => list.where((o) => o.paymentStatus != 'PAID').toList(),
      );
});
