import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flowpaisa/features/orders/domain/orders_list_filters.dart';
import 'package:flowpaisa/shared/models/date_range_state.dart';

class OrdersListUiState {
  final OrdersListFilters filters;
  final int tabIndex;

  const OrdersListUiState({
    required this.filters,
    required this.tabIndex,
  });

  OrdersListUiState copyWith({
    OrdersListFilters? filters,
    int? tabIndex,
  }) {
    return OrdersListUiState(
      filters: filters ?? this.filters,
      tabIndex: tabIndex ?? this.tabIndex,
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
