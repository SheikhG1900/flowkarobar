import 'package:flowkarobar/core/database/database.dart';

/// Commercial line sent from the full-edit form (pre-bundle-explode).
class OrderCommercialLineInput {
  final String? existingItemUuid;
  final String? existingGroupUuid;
  final String? productUuid;
  final String? catalogItemUuid;
  final String? sellingProductUuid;
  final String productNameSnapshot;
  final String? catalogNameSnapshot;
  final double quantity;
  final double unitPrice;
  final double? discountedUnitPrice;
  final double discountAmount;
  final double purchasePriceSnapshot;
  final String unit;

  const OrderCommercialLineInput({
    this.existingItemUuid,
    this.existingGroupUuid,
    this.productUuid,
    this.catalogItemUuid,
    this.sellingProductUuid,
    required this.productNameSnapshot,
    this.catalogNameSnapshot,
    required this.quantity,
    required this.unitPrice,
    this.discountedUnitPrice,
    this.discountAmount = 0,
    this.purchasePriceSnapshot = 0,
    this.unit = 'Pcs',
  });
}

class OrderChargeEditInput {
  final String? uuid;
  final String description;
  final double amount;

  const OrderChargeEditInput({
    this.uuid,
    required this.description,
    required this.amount,
  });
}

class OrderQtyAdjustInput {
  final String? itemUuid;
  final String? groupUuid;
  final double quantity;

  const OrderQtyAdjustInput({
    this.itemUuid,
    this.groupUuid,
    required this.quantity,
  });
}

bool orderIsCancelledStatus(Order order) => order.deliveryStatus == 'CANCELLED';

bool orderItemHasFulfillment(OrderItem item) =>
    item.deliveredQuantity > 1e-9 ||
    item.receivedQuantity > 1e-9 ||
    item.claimedQuantity > 1e-9;

bool orderGroupHasFulfillment(OrderLineGroup group) =>
    group.deliveredPackageQty > 1e-9 || group.claimedPackageQty > 1e-9;

bool orderHasFulfillmentProgress({
  required List<OrderItem> items,
  List<OrderLineGroup> groups = const [],
}) {
  return items.any(orderItemHasFulfillment) ||
      groups.any(orderGroupHasFulfillment);
}

/// Full commercial edit: nothing delivered, received, or claimed yet.
bool orderCanFullyEdit({
  required Order order,
  required List<OrderItem> items,
  List<OrderLineGroup> groups = const [],
}) {
  if (order.isDeleted || orderIsCancelledStatus(order)) return false;
  if (order.deliveryStatus != 'PENDING') return false;
  return !orderHasFulfillmentProgress(items: items, groups: groups);
}

/// Qty adjust after any fulfillment or claim. Increase is free; decrease
/// cannot go below fulfilled + claimed.
bool orderCanAdjustQuantities({
  required Order order,
  required List<OrderItem> items,
  List<OrderLineGroup> groups = const [],
}) {
  if (order.isDeleted || orderIsCancelledStatus(order)) return false;
  if (orderHasFulfillmentProgress(items: items, groups: groups)) return true;
  return order.deliveryStatus == 'PARTIALLY_DELIVERED' ||
      order.deliveryStatus == 'DELIVERED' ||
      order.deliveryStatus == 'SHIPPED';
}

double orderItemQtyFloor(Order order, OrderItem item) {
  final done = order.orderType == 'SALE'
      ? item.deliveredQuantity
      : item.receivedQuantity;
  return (done + item.claimedQuantity).clamp(0, double.infinity).toDouble();
}

double orderGroupQtyFloor(OrderLineGroup group) {
  return (group.deliveredPackageQty + group.claimedPackageQty)
      .clamp(0, double.infinity)
      .toDouble();
}
