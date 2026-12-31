import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flowkarobar/features/orders/domain/orders_list_filters.dart';
import 'package:flowkarobar/features/orders/presentation/providers/orders_list_ui_provider.dart';
import 'package:flowkarobar/features/orders/presentation/screens/order_detail_screen.dart';
import 'package:flowkarobar/features/orders/presentation/screens/orders_list_screen.dart';

void openOrdersList(
  BuildContext context, {
  required int tab,
  OrdersListFilters filters = const OrdersListFilters(),
  OrdersListAmountMode amountMode = OrdersListAmountMode.billed,
}) {
  final notifier = ProviderScope.containerOf(context, listen: false)
      .read(ordersListUiProvider.notifier);
  notifier.setTabIndex(tab);
  notifier.setFilters(filters);
  notifier.setAmountMode(amountMode);
  Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => OrdersListScreen(initialTab: tab),
    ),
  );
}

void openOutstandingSalesOrders(BuildContext context) {
  openOrdersList(
    context,
    tab: 0,
    amountMode: OrdersListAmountMode.outstanding,
  );
}

void openOutstandingPurchaseOrders(BuildContext context) {
  openOrdersList(
    context,
    tab: 1,
    amountMode: OrdersListAmountMode.outstanding,
  );
}

void openOrderDetail(BuildContext context, String orderUuid) {
  Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => OrderDetailScreen(orderUuid: orderUuid),
    ),
  );
}
