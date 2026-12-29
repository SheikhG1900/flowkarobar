import 'package:flowpaisa/core/database/database.dart';

enum OrderFulfillmentMeasure { quantity, packages }

/// Order-level delivery/receive leftover derived from lines and packages.
class OrderFulfillmentProgress {
  final double done;
  final double obligation;
  final OrderFulfillmentMeasure measure;

  const OrderFulfillmentProgress({
    required this.done,
    required this.obligation,
    required this.measure,
  });

  bool get hasRatio => obligation > 1e-9;
}

bool orderShowsFulfillmentRatio(Order order) {
  switch (order.deliveryStatus) {
    case 'PENDING':
    case 'PARTIALLY_DELIVERED':
    case 'SHIPPED':
      return true;
    default:
      return false;
  }
}

String _normUnit(String? unit) => (unit ?? '').trim().toLowerCase();

bool _hasGroup(OrderItem item) =>
    item.groupUuid != null && item.groupUuid!.trim().isNotEmpty;

double _netObligationQty(OrderItem item) =>
    (item.quantity - item.claimedQuantity).clamp(0, double.infinity).toDouble();

double _netObligationPackageQty(OrderLineGroup group) =>
    (group.packageQty - group.claimedPackageQty)
        .clamp(0, double.infinity)
        .toDouble();

/// Builds a single order-level ratio when the order has one consistent measure.
/// Mixed packages + loose lines, or mixed units, return null.
OrderFulfillmentProgress? orderFulfillmentProgress({
  required Order order,
  required List<OrderItem> items,
  required List<OrderLineGroup> groups,
}) {
  final liveItems = items.where((i) => !i.isDeleted).toList();
  final liveGroups = groups.where((g) => !g.isDeleted).toList();
  final looseItems = liveItems.where((i) => !_hasGroup(i)).toList();
  final hasPackages = liveGroups.isNotEmpty;
  final hasLoose = looseItems.isNotEmpty;

  if (hasPackages && hasLoose) return null;

  if (hasPackages) {
    var done = 0.0;
    var obligation = 0.0;
    for (final group in liveGroups) {
      done += group.deliveredPackageQty;
      obligation += _netObligationPackageQty(group);
    }
    if (obligation <= 1e-9) return null;
    return OrderFulfillmentProgress(
      done: done,
      obligation: obligation,
      measure: OrderFulfillmentMeasure.packages,
    );
  }

  if (!hasLoose) return null;

  final units = looseItems.map((i) => _normUnit(i.unit)).toSet();
  if (units.length > 1) return null;

  final isSale = order.orderType == 'SALE';
  var done = 0.0;
  var obligation = 0.0;
  for (final item in looseItems) {
    obligation += _netObligationQty(item);
    done += isSale ? item.deliveredQuantity : item.receivedQuantity;
  }
  if (obligation <= 1e-9) return null;
  return OrderFulfillmentProgress(
    done: done,
    obligation: obligation,
    measure: OrderFulfillmentMeasure.quantity,
  );
}

Map<String, OrderFulfillmentProgress> buildOrderFulfillmentProgressMap({
  required List<Order> orders,
  required List<OrderItem> items,
  required List<OrderLineGroup> groups,
}) {
  final itemsByOrder = <String, List<OrderItem>>{};
  for (final item in items) {
    if (item.isDeleted) continue;
    itemsByOrder.putIfAbsent(item.orderUuid, () => []).add(item);
  }
  final groupsByOrder = <String, List<OrderLineGroup>>{};
  for (final group in groups) {
    if (group.isDeleted) continue;
    groupsByOrder.putIfAbsent(group.orderUuid, () => []).add(group);
  }

  final map = <String, OrderFulfillmentProgress>{};
  for (final order in orders) {
    if (order.isDeleted || !orderShowsFulfillmentRatio(order)) continue;
    final progress = orderFulfillmentProgress(
      order: order,
      items: itemsByOrder[order.uuid] ?? const [],
      groups: groupsByOrder[order.uuid] ?? const [],
    );
    if (progress != null && progress.hasRatio) {
      map[order.uuid] = progress;
    }
  }
  return map;
}
