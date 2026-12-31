import 'package:flowkarobar/core/database/database.dart';
import 'package:flowkarobar/features/orders/domain/order_refund_status.dart';
import 'package:flowkarobar/features/orders/domain/order_return_disposition.dart';
import 'package:flowkarobar/features/orders/domain/order_shipment.dart';
import 'package:flowkarobar/shared/models/date_range_state.dart';

/// Shared status + period filters for Sales / Purchases / Returns tabs.
class OrdersListFilters {
  /// Null = all time.
  final DateRangeState? dateRange;
  final Set<String> paymentStatuses;
  final Set<String> deliveryStatuses;
  final Set<String> refundStatuses;
  final Set<String> dispositions;

  const OrdersListFilters({
    this.dateRange,
    this.paymentStatuses = const {},
    this.deliveryStatuses = const {},
    this.refundStatuses = const {},
    this.dispositions = const {},
  });

  static OrdersListFilters initial() => OrdersListFilters(
        dateRange: DateRangeState.currentMonth(),
      );

  bool get hasActiveStatusFilters =>
      paymentStatuses.isNotEmpty ||
      deliveryStatuses.isNotEmpty ||
      refundStatuses.isNotEmpty ||
      dispositions.isNotEmpty;

  int get activeStatusCount =>
      paymentStatuses.length +
      deliveryStatuses.length +
      refundStatuses.length +
      dispositions.length;

  OrdersListFilters copyWith({
    DateRangeState? dateRange,
    bool clearDateRange = false,
    Set<String>? paymentStatuses,
    Set<String>? deliveryStatuses,
    Set<String>? refundStatuses,
    Set<String>? dispositions,
  }) {
    return OrdersListFilters(
      dateRange: clearDateRange ? null : (dateRange ?? this.dateRange),
      paymentStatuses: paymentStatuses ?? this.paymentStatuses,
      deliveryStatuses: deliveryStatuses ?? this.deliveryStatuses,
      refundStatuses: refundStatuses ?? this.refundStatuses,
      dispositions: dispositions ?? this.dispositions,
    );
  }

  OrdersListFilters clearStatuses() => OrdersListFilters(
        dateRange: dateRange,
      );

  OrdersListFilters withoutPayment(String code) => copyWith(
        paymentStatuses: {...paymentStatuses}..remove(code),
      );

  OrdersListFilters withoutDelivery(String code) => copyWith(
        deliveryStatuses: {...deliveryStatuses}..remove(code),
      );

  OrdersListFilters withoutRefund(String code) => copyWith(
        refundStatuses: {...refundStatuses}..remove(code),
      );

  OrdersListFilters withoutDisposition(String code) => copyWith(
        dispositions: {...dispositions}..remove(code),
      );

  bool _inPeriod(DateTime date) {
    final range = dateRange;
    if (range == null) return true;
    return !date.isBefore(range.startDate) && !date.isAfter(range.endDate);
  }

  bool _matchesSet(String value, Set<String> selected) {
    if (selected.isEmpty) return true;
    if (selected.contains(value)) return true;
    // Legacy SHIPPED is shown/treated as partial fulfillment.
    if (value == 'SHIPPED' && selected.contains('PARTIALLY_DELIVERED')) {
      return true;
    }
    return false;
  }

  bool matchesOrder(Order order) {
    if (!_inPeriod(order.orderDate)) return false;
    if (!_matchesSet(order.paymentStatus, paymentStatuses)) return false;
    if (!_matchesSet(order.deliveryStatus, deliveryStatuses)) return false;
    if (!_matchesSet(order.refundStatus, refundStatuses)) return false;
    // Disposition applies only to returns.
    return true;
  }

  bool matchesReturn(OrderReturnView item) {
    if (!_inPeriod(item.at)) return false;
    if (!_matchesSet(item.paymentStatus, paymentStatuses)) return false;
    if (!_matchesSet(item.deliveryStatus, deliveryStatuses)) return false;
    if (!_matchesSet(item.refundStatus, refundStatuses)) return false;
    if (dispositions.isNotEmpty) {
      final d = item.isClaimed
          ? OrderReturnDisposition.claimed
          : OrderReturnDisposition.replacement;
      if (!dispositions.contains(d)) return false;
    }
    return true;
  }
}

/// Canonical status codes offered in the shared filter sheet.
abstract final class OrdersListFilterOptions {
  static const payment = ['UNPAID', 'PARTIALLY_PAID', 'PAID'];
  static const delivery = [
    'PENDING',
    'PARTIALLY_DELIVERED',
    'DELIVERED',
    'CANCELLED',
  ];
  static const refund = [
    OrderRefundStatus.due,
    OrderRefundStatus.settled,
  ];
  static const disposition = [
    OrderReturnDisposition.claimed,
    OrderReturnDisposition.replacement,
  ];
}
