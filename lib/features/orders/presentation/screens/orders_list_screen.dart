import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flowpaisa/core/database/database.dart';
import 'package:flowpaisa/core/theme/app_colors.dart';
import 'package:flowpaisa/core/utils/amount_formatter.dart';
import 'package:flowpaisa/core/utils/date_formatter.dart';
import 'package:flowpaisa/features/contacts/presentation/providers/contacts_provider.dart';
import 'package:flowpaisa/features/orders/domain/order_return_disposition.dart';
import 'package:flowpaisa/features/orders/presentation/providers/orders_provider.dart';
import 'package:flowpaisa/features/orders/presentation/screens/add_order_screen.dart';
import 'package:flowpaisa/features/orders/presentation/screens/order_detail_screen.dart';
import 'package:flowpaisa/features/orders/presentation/widgets/order_widgets.dart';
import 'package:flowpaisa/features/settings/presentation/providers/settings_provider.dart';
import 'package:flowpaisa/features/transactions/presentation/widgets/contact_solid_pill.dart';
import 'package:flowpaisa/l10n/app_localizations.dart';
import 'package:flowpaisa/shared/models/date_range_state.dart';
import 'package:flowpaisa/shared/widgets/app_floating_action_button.dart';
import 'package:flowpaisa/shared/widgets/date_range_selector.dart';
import 'package:flowpaisa/shared/widgets/hover_border_card.dart';
import 'package:flowpaisa/shared/widgets/pending_sync_badge.dart';

class OrdersListScreen extends ConsumerStatefulWidget {
  final int initialTab;

  const OrdersListScreen({super.key, this.initialTab = 0});

  @override
  ConsumerState<OrdersListScreen> createState() => _OrdersListScreenState();
}

class _OrdersListScreenState extends ConsumerState<OrdersListScreen> {
  void _openAddOrder(String orderType) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddOrderScreen(orderType: orderType),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final contacts = ref.watch(contactsListProvider).value ?? const <Contact>[];
    final contactNames = {for (final c in contacts) c.uuid: c.name};

    return DefaultTabController(
      length: 3,
      initialIndex: widget.initialTab.clamp(0, 2),
      child: Builder(
        builder: (context) {
          final controller = DefaultTabController.of(context);
          return Scaffold(
            appBar: AppBar(
              title: Text(l10n.orders),
              bottom: TabBar(
                tabs: [
                  Tab(text: l10n.sales),
                  Tab(text: l10n.purchases),
                  Tab(text: l10n.returns),
                ],
              ),
            ),
            body: TabBarView(
              children: [
                _OrdersTab(
                  orderType: orderTypeSale,
                  contactNames: contactNames,
                  emptyMessage: l10n.noSalesYet,
                  emptyIcon: Icons.point_of_sale_rounded,
                ),
                _OrdersTab(
                  orderType: orderTypePurchase,
                  contactNames: contactNames,
                  emptyMessage: l10n.noPurchasesYet,
                  emptyIcon: Icons.shopping_cart_outlined,
                ),
                _ReturnsTab(contactNames: contactNames),
              ],
            ),
            floatingActionButton: AnimatedBuilder(
              animation: controller,
              builder: (context, _) {
                final index = controller.index;
                if (index > 1) return const SizedBox.shrink();
                final orderType =
                    index == 0 ? orderTypeSale : orderTypePurchase;
                return AppFloatingActionButton(
                  heroTag: 'orders_fab',
                  backgroundColor: orderTypeColor(orderType),
                  foregroundColor: Colors.white,
                  tooltip: index == 0 ? l10n.newSale : l10n.newPurchase,
                  onPressed: () => _openAddOrder(orderType),
                  child: const Icon(Icons.add),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

class _OrdersTab extends ConsumerStatefulWidget {
  final String orderType;
  final Map<String, String> contactNames;
  final String emptyMessage;
  final IconData emptyIcon;

  const _OrdersTab({
    required this.orderType,
    required this.contactNames,
    required this.emptyMessage,
    required this.emptyIcon,
  });

  @override
  ConsumerState<_OrdersTab> createState() => _OrdersTabState();
}

class _OrdersTabState extends ConsumerState<_OrdersTab> {
  /// Null = all time (tap selected chip again to clear).
  DateRangeState? _dateRange = DateRangeState.currentMonth();

  void _updateRange(DateRangeState? range) {
    setState(() => _dateRange = range);
  }

  void _nextPeriod() {
    final current = _dateRange;
    if (current == null) return;
    setState(() {
      switch (current.type) {
        case DateRangeType.month:
          _dateRange = DateRangeState.month(
            DateTime(current.startDate.year, current.startDate.month + 1, 1),
          );
          break;
        case DateRangeType.quarter:
          final q = ((current.startDate.month - 1) ~/ 3) + 1;
          final nextQ = q == 4 ? 1 : q + 1;
          final nextY =
              q == 4 ? current.startDate.year + 1 : current.startDate.year;
          _dateRange = DateRangeState.quarter(nextY, nextQ);
          break;
        case DateRangeType.year:
          _dateRange = DateRangeState.year(current.startDate.year + 1);
          break;
        case DateRangeType.custom:
          break;
      }
    });
  }

  void _previousPeriod() {
    final current = _dateRange;
    if (current == null) return;
    setState(() {
      switch (current.type) {
        case DateRangeType.month:
          _dateRange = DateRangeState.month(
            DateTime(current.startDate.year, current.startDate.month - 1, 1),
          );
          break;
        case DateRangeType.quarter:
          final q = ((current.startDate.month - 1) ~/ 3) + 1;
          final prevQ = q == 1 ? 4 : q - 1;
          final prevY =
              q == 1 ? current.startDate.year - 1 : current.startDate.year;
          _dateRange = DateRangeState.quarter(prevY, prevQ);
          break;
        case DateRangeType.year:
          _dateRange = DateRangeState.year(current.startDate.year - 1);
          break;
        case DateRangeType.custom:
          break;
      }
    });
  }

  List<Order> _filterByPeriod(List<Order> orders) {
    final range = _dateRange;
    if (range == null) return orders;
    return orders.where((o) {
      final d = o.orderDate;
      return !d.isBefore(range.startDate) && !d.isAfter(range.endDate);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final accent = orderTypeColor(widget.orderType);
    final ordersAsync =
        ref.watch(ordersByTypeStreamProvider(widget.orderType));

    return Column(
      children: [
        DateRangeSelector(
          selectedDateRange: _dateRange,
          onDateRangeChanged: _updateRange,
          onNextPeriod: _nextPeriod,
          onPreviousPeriod: _previousPeriod,
          accentColor: accent,
        ),
        Expanded(
          child: ordersAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) =>
                Center(child: Text(l10n.errorOccurred(e.toString()))),
            data: (orders) {
              final filtered = _filterByPeriod(orders);
              if (filtered.isEmpty) {
                return OrderEmptyState(
                  icon: widget.emptyIcon,
                  message: widget.emptyMessage,
                  color: accent,
                );
              }
              return ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
                itemCount: filtered.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final order = filtered[index];
                  return _OrderCard(
                    order: order,
                    contactName: widget.contactNames[order.contactUuid],
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

class _OrderCard extends ConsumerWidget {
  final Order order;
  final String? contactName;

  const _OrderCard({required this.order, required this.contactName});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final dateFormat = ref.watch(userProfileProvider).dateFormat;
    final isSale = order.orderType == orderTypeSale;
    final typeColor = orderTypeColor(order.orderType);
    final payColor = paymentStatusColor(order.orderType, order.paymentStatus);
    final displayName = contactName ?? l10n.walkInCustomer;
    final dateText = AppDateFormatter.formatDate(
      order.orderDate,
      pattern: dateFormat,
    );
    final amountFontSize =
        AmountFormatter.getFontSize(order.totalAmount).clamp(15.0, 22.0);
    final amountPrefix = isSale ? '\u200E+' : '\u200E-';
    final leadingIcon =
        isSale ? Icons.point_of_sale_rounded : Icons.shopping_cart_outlined;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        HoverBorderCard(
          accent: typeColor,
          borderRadius: 20,
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => OrderDetailScreen(orderUuid: order.uuid),
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  gradient: AppColors.getPrimaryGradient(typeColor),
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                      color: typeColor.withValues(alpha: 0.28),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Icon(leadingIcon, color: Colors.white, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      order.orderNumber,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        ContactSolidPill(
                          contactName: displayName,
                          isCompact: true,
                        ),
                        OrderStatusChip(
                          label:
                              paymentStatusLabel(l10n, order.paymentStatus),
                          color: payColor,
                          icon: Icons.payments_outlined,
                        ),
                        OrderStatusChip(
                          label: deliveryStatusLabel(
                            l10n,
                            order.deliveryStatus,
                            isPurchase: !isSale,
                          ),
                          color: deliveryStatusColor(order.deliveryStatus),
                          icon: Icons.local_shipping_outlined,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '$amountPrefix ${formatOrderAmount(ref, order.totalAmount)}',
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: typeColor,
                      fontWeight: FontWeight.w800,
                      fontSize: amountFontSize,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.event_outlined, size: 14, color: muted),
                      const SizedBox(width: 4),
                      Text(
                        dateText,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: muted,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
        if (order.isNotSynced == true)
          PositionedDirectional(
            top: -4,
            end: -4,
            child: Tooltip(
              message: l10n.pendingSync,
              child: const PendingSyncCornerBadge(iconSize: 12),
            ),
          ),
      ],
    );
  }
}

class _ReturnsTab extends ConsumerWidget {
  final Map<String, String> contactNames;

  const _ReturnsTab({required this.contactNames});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final dateFormat = ref.watch(userProfileProvider).dateFormat;
    final returnsAsync = ref.watch(allReturnsStreamProvider);

    return returnsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text(l10n.errorOccurred(e.toString()))),
      data: (returns) {
        if (returns.isEmpty) {
          return OrderEmptyState(
            icon: Icons.assignment_return_outlined,
            message: l10n.noReturnsYet,
            color: theme.colorScheme.primary,
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: returns.length,
          separatorBuilder: (_, __) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            final item = returns[index];
            final isClaimed =
                OrderReturnDisposition.isClaimed(item.disposition);
            final dispositionColor =
                isClaimed ? AppColors.payableColor : AppColors.info;
            final dispositionLabel = isClaimed
                ? l10n.returnDispositionClaimed
                : l10n.returnDispositionReplacement;
            final dispositionIcon =
                isClaimed ? Icons.paid_outlined : Icons.replay_outlined;
            final showCredit = isClaimed && item.totalRefundAmount > 1e-9;
            return Container(
              decoration: AppColors.transactionListItemDecoration(
                theme,
                dispositionColor,
              ),
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          item.returnSeq > 0
                              ? l10n.deliverySequence(item.returnSeq)
                              : item.returnNumber,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (showCredit)
                        Text(
                          formatOrderAmount(ref, item.totalRefundAmount),
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: dispositionColor,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  OrderStatusChip(
                    label: dispositionLabel,
                    color: dispositionColor,
                    icon: dispositionIcon,
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          contactNames[item.contactUuid] ??
                              l10n.walkInCustomer,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                      Text(
                        AppDateFormatter.formatDate(
                          item.date,
                          pattern: dateFormat,
                        ),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
