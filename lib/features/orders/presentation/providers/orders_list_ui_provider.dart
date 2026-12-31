import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flowkarobar/features/orders/domain/orders_list_filters.dart';
import 'package:flowkarobar/shared/models/date_range_state.dart';

enum OrdersListAmountMode { billed, outstanding, refundDue }

class OrdersListUiState {
  final OrdersListFilters filters;
  final int tabIndex;
  final OrdersListAmountMode amountMode;

  const OrdersListUiState({
    required this.filters,
    required this.tabIndex,
    this.amountMode = OrdersListAmountMode.billed,
  });

  OrdersListUiState copyWith({
    OrdersListFilters? filters,
    int? tabIndex,
    OrdersListAmountMode? amountMode,
  }) {
    return OrdersListUiState(
      filters: filters ?? this.filters,
      tabIndex: tabIndex ?? this.tabIndex,
      amountMode: amountMode ?? this.amountMode,
    );
  }
}

class OrdersListUiNotifier extends Notifier<OrdersListUiState> {
  @override
  OrdersListUiState build() => OrdersListUiState(
        filters: OrdersListFilters.initial(),
        tabIndex: 0,
      );

  void setTabIndex(int index) {
    final next = index.clamp(0, 2);
    if (state.tabIndex == next) return;
    state = state.copyWith(tabIndex: next);
  }

  void setFilters(OrdersListFilters filters) {
    state = state.copyWith(filters: filters);
  }

  void setAmountMode(OrdersListAmountMode mode) {
    if (state.amountMode == mode) return;
    state = state.copyWith(amountMode: mode);
  }

  void setDateRange(DateRangeState? range) {
    state = state.copyWith(
      filters: range == null
          ? state.filters.copyWith(clearDateRange: true)
          : state.filters.copyWith(dateRange: range),
    );
  }

  void ensureInitialTab(int initialTab) {
    final next = initialTab.clamp(0, 2);
    if (state.tabIndex == next) return;
    state = state.copyWith(tabIndex: next);
  }
}

final ordersListUiProvider =
    NotifierProvider<OrdersListUiNotifier, OrdersListUiState>(
  OrdersListUiNotifier.new,
);
