import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flowkarobar/core/database/database.dart';
import 'package:flowkarobar/core/theme/app_colors.dart';
import 'package:flowkarobar/core/utils/amount_formatter.dart';
import 'package:flowkarobar/core/utils/date_formatter.dart';
import 'package:flowkarobar/features/contacts/presentation/providers/contacts_provider.dart';
import 'package:flowkarobar/features/orders/domain/order_balance.dart';
import 'package:flowkarobar/features/orders/domain/order_fulfillment_progress.dart';
import 'package:flowkarobar/features/orders/domain/order_refund_status.dart';
import 'package:flowkarobar/features/orders/domain/order_return_disposition.dart';
import 'package:flowkarobar/features/orders/domain/order_shipment.dart';
import 'package:flowkarobar/features/orders/domain/orders_list_filters.dart';
import 'package:flowkarobar/features/orders/presentation/providers/orders_list_ui_provider.dart';
import 'package:flowkarobar/features/orders/presentation/providers/orders_provider.dart';
import 'package:flowkarobar/features/orders/presentation/screens/add_order_screen.dart';
import 'package:flowkarobar/features/orders/presentation/screens/order_detail_screen.dart';
import 'package:flowkarobar/features/orders/presentation/widgets/order_return_detail_sheet.dart';
import 'package:flowkarobar/features/orders/presentation/widgets/order_widgets.dart';
import 'package:flowkarobar/features/premium/domain/premium_gate.dart';
import 'package:flowkarobar/features/settings/presentation/providers/settings_provider.dart';
import 'package:flowkarobar/features/transactions/presentation/widgets/contact_solid_pill.dart';
import 'package:flowkarobar/l10n/app_localizations.dart';
import 'package:flowkarobar/shared/models/date_range_state.dart';
import 'package:flowkarobar/shared/widgets/app_floating_action_button.dart';
import 'package:flowkarobar/shared/widgets/date_range_selector.dart';
import 'package:flowkarobar/shared/widgets/hover_border_card.dart';
import 'package:flowkarobar/shared/widgets/pending_sync_badge.dart';
import 'package:flowkarobar/shared/widgets/shell_bottom_fab_inset.dart';

class OrdersListScreen extends ConsumerStatefulWidget {
  final int initialTab;

  const OrdersListScreen({super.key, this.initialTab = 0});

  @override
  ConsumerState<OrdersListScreen> createState() => _OrdersListScreenState();
}

class _OrdersListScreenState extends ConsumerState<OrdersListScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    final requestedTab = widget.initialTab != 0
        ? widget.initialTab
        : ref.read(ordersListUiProvider).tabIndex;
    final index = requestedTab.clamp(0, 2);
    _tabController = TabController(length: 3, vsync: this, initialIndex: index);
    _tabController.addListener(_onTabChanged);
    if (widget.initialTab != 0) {
      // Defer the provider update: modifying a provider during initState
      // (i.e. while the widget tree is still building) is not allowed by
      // Riverpod. The TabController above already reflects the requested
      // tab immediately; this just keeps `ordersListUiProvider` in sync for
      // other widgets watching tabIndex.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ref
            .read(ordersListUiProvider.notifier)
            .ensureInitialTab(widget.initialTab);
      });
    }
  }

  void _onTabChanged() {
    if (_tabController.indexIsChanging) return;
    ref.read(ordersListUiProvider.notifier).setTabIndex(_tabController.index);
  }

  @override
  void dispose() {
    _tabController.removeListener(_onTabChanged);
    _tabController.dispose();
    super.dispose();
  }

  void _openAddOrder(String orderType) {
    if (orderType == orderTypeSale &&
        !PremiumGate.ensurePremium(context, ref)) {
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddOrderScreen(orderType: orderType),
      ),
    );
  }

  void _updateRange(DateRangeState? range) {
    ref.read(ordersListUiProvider.notifier).setDateRange(range);
  }

  void _nextPeriod() {
    final current = ref.read(ordersListUiProvider).filters.dateRange;
    if (current == null) return;
    final notifier = ref.read(ordersListUiProvider.notifier);
    switch (current.type) {
      case DateRangeType.month:
        notifier.setDateRange(
          DateRangeState.month(
            DateTime(current.startDate.year, current.startDate.month + 1, 1),
          ),
        );
        break;
      case DateRangeType.quarter:
        final q = ((current.startDate.month - 1) ~/ 3) + 1;
        final nextQ = q == 4 ? 1 : q + 1;
        final nextY =
            q == 4 ? current.startDate.year + 1 : current.startDate.year;
        notifier.setDateRange(DateRangeState.quarter(nextY, nextQ));
        break;
      case DateRangeType.year:
        notifier.setDateRange(DateRangeState.year(current.startDate.year + 1));
        break;
      case DateRangeType.custom:
        break;
    }
  }

  void _previousPeriod() {
    final current = ref.read(ordersListUiProvider).filters.dateRange;
    if (current == null) return;
    final notifier = ref.read(ordersListUiProvider.notifier);
    switch (current.type) {
      case DateRangeType.month:
        notifier.setDateRange(
          DateRangeState.month(
            DateTime(current.startDate.year, current.startDate.month - 1, 1),
          ),
        );
        break;
      case DateRangeType.quarter:
        final q = ((current.startDate.month - 1) ~/ 3) + 1;
        final prevQ = q == 1 ? 4 : q - 1;
        final prevY =
            q == 1 ? current.startDate.year - 1 : current.startDate.year;
        notifier.setDateRange(DateRangeState.quarter(prevY, prevQ));
        break;
      case DateRangeType.year:
        notifier.setDateRange(DateRangeState.year(current.startDate.year - 1));
        break;
      case DateRangeType.custom:
        break;
    }
  }

  Future<void> _openStatusFilters() async {
    final ui = ref.read(ordersListUiProvider);
    final result = await showModalBottomSheet<OrdersListFilters>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _OrdersStatusFilterSheet(
        initial: ui.filters,
        paymentOrderType: ui.tabIndex == 1 ? orderTypePurchase : orderTypeSale,
      ),
    );
    if (result == null || !mounted) return;
    ref.read(ordersListUiProvider.notifier).setFilters(result);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final contacts = ref.watch(contactsListProvider).value ?? const <Contact>[];
    final contactNames = {for (final c in contacts) c.uuid: c.name};
    final accent = theme.colorScheme.primary;
    final ui = ref.watch(ordersListUiProvider);
    final filters = ui.filters;

    // Restore tab if this screen was remounted after a layout swap.
    if (_tabController.index != ui.tabIndex &&
        !_tabController.indexIsChanging) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (_tabController.index != ui.tabIndex) {
          _tabController.index = ui.tabIndex.clamp(0, 2);
        }
      });
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.orders),
        actions: [
          IconButton(
            tooltip: l10n.filters,
            onPressed: _openStatusFilters,
            icon: Badge(
              isLabelVisible: filters.hasActiveStatusFilters,
              label: Text('${filters.activeStatusCount}'),
              child: const Icon(Icons.filter_list_rounded),
            ),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: [
            Tab(text: l10n.sales),
            Tab(text: l10n.purchases),
            Tab(text: l10n.returns),
          ],
        ),
      ),
      body: Column(
        children: [
          DateRangeSelector(
            selectedDateRange: filters.dateRange,
            onDateRangeChanged: _updateRange,
            onNextPeriod: _nextPeriod,
            onPreviousPeriod: _previousPeriod,
            accentColor: accent,
          ),
          if (filters.hasActiveStatusFilters)
            _OrdersActiveFilterChips(
              filters: filters,
              onChanged: (next) =>
                  ref.read(ordersListUiProvider.notifier).setFilters(next),
              onOpenFilters: _openStatusFilters,
            ),
          AnimatedBuilder(
            animation: _tabController,
            builder: (context, _) {
              if (_tabController.index > 1) return const SizedBox.shrink();
              return _OrdersAmountModeBar(
                isSale: _tabController.index == 0,
                mode: ui.amountMode,
                onChanged: (mode) => ref
                    .read(ordersListUiProvider.notifier)
                    .setAmountMode(mode),
              );
            },
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _OrdersTab(
                  orderType: orderTypeSale,
                  contactNames: contactNames,
                  emptyMessage: l10n.noSalesYet,
                  emptyIcon: Icons.point_of_sale_rounded,
                  filters: filters,
                  amountMode: ui.amountMode,
                ),
                _OrdersTab(
                  orderType: orderTypePurchase,
                  contactNames: contactNames,
                  emptyMessage: l10n.noPurchasesYet,
                  emptyIcon: Icons.shopping_cart_outlined,
                  filters: filters,
                  amountMode: ui.amountMode,
                ),
                _ReturnsTab(
                  contactNames: contactNames,
                  filters: filters,
                ),
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: AnimatedBuilder(
        animation: _tabController,
        builder: (context, _) {
          final index = _tabController.index;
          if (index > 1) return const SizedBox.shrink();
          final orderType = index == 0 ? orderTypeSale : orderTypePurchase;
          return ShellFabPadding(
            child: AppFloatingActionButton(
              heroTag: 'orders_fab',
              backgroundColor: orderTypeColor(orderType),
              foregroundColor: Colors.white,
              tooltip: index == 0 ? l10n.newSale : l10n.newPurchase,
              onPressed: () => _openAddOrder(orderType),
              child: const Icon(Icons.add),
            ),
          );
        },
      ),
    );
  }
}

class _OrdersAmountModeBar extends StatelessWidget {
  final bool isSale;
  final OrdersListAmountMode mode;
  final ValueChanged<OrdersListAmountMode> onChanged;

  const _OrdersAmountModeBar({
    required this.isSale,
    required this.mode,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final outstandingLabel = isSale ? l10n.receivableTag : l10n.payableTag;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: SizedBox(
        width: double.infinity,
        child: SegmentedButton<OrdersListAmountMode>(
          showSelectedIcon: false,
          expandedInsets: EdgeInsets.zero,
          style: const ButtonStyle(
            visualDensity: VisualDensity.compact,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          segments: [
            ButtonSegment(
              value: OrdersListAmountMode.billed,
              label: Text(
                l10n.billed,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            ButtonSegment(
              value: OrdersListAmountMode.outstanding,
              label: Text(
                outstandingLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            ButtonSegment(
              value: OrdersListAmountMode.refundDue,
              label: Text(
                l10n.refundDue,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
          selected: {mode},
          onSelectionChanged: (next) {
            if (next.isEmpty) return;
            onChanged(next.first);
          },
        ),
      ),
    );
  }
}

class _OrdersTab extends ConsumerWidget {
  final String orderType;
  final Map<String, String> contactNames;
  final String emptyMessage;
  final IconData emptyIcon;
  final OrdersListFilters filters;
  final OrdersListAmountMode amountMode;

  const _OrdersTab({
    required this.orderType,
    required this.contactNames,
    required this.emptyMessage,
    required this.emptyIcon,
    required this.filters,
    required this.amountMode,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final accent = orderTypeColor(orderType);
    final ordersAsync = ref.watch(ordersByTypeStreamProvider(orderType));
    final progressMap =
        ref.watch(orderFulfillmentProgressProvider).value ?? const {};

    return ordersAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text(l10n.errorOccurred(e.toString()))),
      data: (orders) {
        final inPeriod = orders.where(filters.matchesOrder).toList();
        final filtered = inPeriod.where((order) {
          switch (amountMode) {
            case OrdersListAmountMode.billed:
              return true;
            case OrdersListAmountMode.outstanding:
              return !orderIsCancelled(order) && orderHasOpenBalance(order);
            case OrdersListAmountMode.refundDue:
              return !orderIsCancelled(order) && orderHasRefundDue(order);
          }
        }).toList();
        if (filtered.isEmpty) {
          return OrderEmptyState(
            icon: emptyIcon,
            message: inPeriod.isNotEmpty ||
                    filters.hasActiveStatusFilters ||
                    filters.dateRange != null
                ? l10n.noResultsFound
                : emptyMessage,
            color: accent,
          );
        }
        return ListView.separated(
          padding: EdgeInsets.fromLTRB(
            16,
            8,
            16,
            16 + ShellFabPadding.clearanceOf(context),
          ),
          itemCount: filtered.length,
          separatorBuilder: (_, __) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            final order = filtered[index];
            return _OrderCard(
              order: order,
              contactName: contactNames[order.contactUuid],
              amountMode: amountMode,
              progress: progressMap[order.uuid],
            );
          },
        );
      },
    );
  }
}

class _OrderCard extends ConsumerWidget {
  final Order order;
  final String? contactName;
  final OrdersListAmountMode amountMode;
  final OrderFulfillmentProgress? progress;

  const _OrderCard({
    required this.order,
    required this.contactName,
    required this.amountMode,
    required this.progress,
  });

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
    final leadingIcon =
        isSale ? Icons.point_of_sale_rounded : Icons.shopping_cart_outlined;
    final amountValue = switch (amountMode) {
      OrdersListAmountMode.billed => order.totalAmount,
      OrdersListAmountMode.outstanding => orderBalanceDue(order),
      OrdersListAmountMode.refundDue => orderRefundDue(order),
    };
    final amountColor = switch (amountMode) {
      OrdersListAmountMode.billed => typeColor,
      OrdersListAmountMode.outstanding =>
        isSale ? AppColors.receivableColor : AppColors.payableColor,
      OrdersListAmountMode.refundDue => refundStatusColor(OrderRefundStatus.due),
    };
    final amountIcon = switch (amountMode) {
      OrdersListAmountMode.billed => leadingIcon,
      OrdersListAmountMode.outstanding =>
        isSale ? Icons.call_received : Icons.call_made,
      OrdersListAmountMode.refundDue => Icons.currency_exchange_outlined,
    };
    final amountFontSize =
        AmountFormatter.getFontSize(amountValue).clamp(15.0, 22.0);
    final ratio = progress;
    final showRatio = ratio != null && orderShowsFulfillmentRatio(order);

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
                          label: paymentStatusLabel(l10n, order.paymentStatus),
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
                        if (refundStatusLabel(l10n, order.refundStatus)
                            case final refundLabel?)
                          OrderStatusChip(
                            label: refundLabel,
                            color: refundStatusColor(order.refundStatus),
                            icon: refundStatusIcon(order.refundStatus),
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
                  Directionality(
                    textDirection: TextDirection.ltr,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(amountIcon, size: 16, color: amountColor),
                        const SizedBox(width: 4),
                        Text(
                          formatOrderAmount(ref, amountValue),
                          textDirection: TextDirection.ltr,
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: amountColor,
                            fontWeight: FontWeight.w800,
                            fontSize: amountFontSize,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (showRatio) ...[
                    const SizedBox(height: 4),
                    Text(
                      '${AmountFormatter.formatQuantity(ratio.done)} / ${AmountFormatter.formatQuantity(ratio.obligation)}',
                      textDirection: TextDirection.ltr,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: deliveryStatusColor(order.deliveryStatus),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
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
  final OrdersListFilters filters;

  const _ReturnsTab({
    required this.contactNames,
    required this.filters,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final returnsAsync = ref.watch(allReturnViewsStreamProvider);

    return returnsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text(l10n.errorOccurred(e.toString()))),
      data: (returns) {
        final filtered = returns.where(filters.matchesReturn).toList();
        if (filtered.isEmpty) {
          return OrderEmptyState(
            icon: Icons.assignment_return_outlined,
            message: returns.isEmpty ? l10n.noReturnsYet : l10n.noResultsFound,
            color: theme.colorScheme.primary,
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          itemCount: filtered.length,
          separatorBuilder: (_, __) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            return _ReturnCard(
              returnView: filtered[index],
              contactName: contactNames[filtered[index].contactUuid],
            );
          },
        );
      },
    );
  }
}

class _ReturnCard extends ConsumerWidget {
  final OrderReturnView returnView;
  final String? contactName;

  const _ReturnCard({
    required this.returnView,
    required this.contactName,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final dateFormat = ref.watch(userProfileProvider).dateFormat;
    final isSale = returnView.isSale;
    final typeColor = orderTypeColor(returnView.orderType);
    final payColor =
        paymentStatusColor(returnView.orderType, returnView.paymentStatus);
    final dispositionColor =
        returnView.isClaimed ? AppColors.payableColor : AppColors.info;
    final dispositionLabel = returnView.isClaimed
        ? l10n.returnDispositionClaimed
        : l10n.returnDispositionReplacement;
    final displayName = contactName ?? l10n.walkInCustomer;
    final dateText = AppDateFormatter.formatDate(
      returnView.at,
      pattern: dateFormat,
    );
    final returnLabel =
        returnView.returnSeq != null && returnView.returnSeq! > 0
            ? l10n.deliverySequence(returnView.returnSeq!)
            : returnView.returnNumber;
    final orderNumber = returnView.orderNumber.trim();
    final title =
        orderNumber.isNotEmpty ? '$orderNumber · $returnLabel' : returnLabel;
    final showCredit = returnView.isClaimed && returnView.creditAmount > 1e-9;
    final amountFontSize = AmountFormatter.getFontSize(
      showCredit ? returnView.creditAmount : returnView.orderTotalAmount,
    ).clamp(15.0, 22.0);
    final leadingIcon =
        isSale ? Icons.point_of_sale_rounded : Icons.shopping_cart_outlined;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        HoverBorderCard(
          accent: typeColor,
          borderRadius: 20,
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
          onTap: () => showOrderReturnDetailSheet(
            context: context,
            ref: ref,
            returnView: returnView,
            dateFormat: dateFormat,
            onMutated: () {
              ref.invalidate(allReturnViewsStreamProvider);
              ref.invalidate(allReturnsStreamProvider);
            },
            onOpenOrder: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      OrderDetailScreen(orderUuid: returnView.orderUuid),
                ),
              );
            },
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
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                              height: 1.2,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          dispositionLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: dispositionColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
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
                          label: paymentStatusLabel(
                            l10n,
                            returnView.paymentStatus,
                          ),
                          color: payColor,
                          icon: Icons.payments_outlined,
                        ),
                        OrderStatusChip(
                          label: deliveryStatusLabel(
                            l10n,
                            returnView.deliveryStatus,
                            isPurchase: !isSale,
                          ),
                          color: deliveryStatusColor(returnView.deliveryStatus),
                          icon: Icons.local_shipping_outlined,
                        ),
                        if (refundStatusLabel(l10n, returnView.refundStatus)
                            case final refundLabel?)
                          OrderStatusChip(
                            label: refundLabel,
                            color: refundStatusColor(returnView.refundStatus),
                            icon: refundStatusIcon(returnView.refundStatus),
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
                  if (showCredit)
                    Text(
                      formatOrderAmount(ref, returnView.creditAmount),
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: dispositionColor,
                        fontWeight: FontWeight.w800,
                        fontSize: amountFontSize,
                      ),
                    )
                  else if (!returnView.isClaimed &&
                      returnView.orderTotalAmount > 1e-9)
                    Directionality(
                      textDirection: TextDirection.ltr,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(leadingIcon, size: 16, color: typeColor),
                          const SizedBox(width: 4),
                          Text(
                            formatOrderAmount(
                              ref,
                              returnView.orderTotalAmount,
                            ),
                            textDirection: TextDirection.ltr,
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: typeColor,
                              fontWeight: FontWeight.w800,
                              fontSize: amountFontSize,
                            ),
                          ),
                        ],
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
        if (returnView.isNotSynced)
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

class _OrdersActiveFilterChips extends StatelessWidget {
  final OrdersListFilters filters;
  final ValueChanged<OrdersListFilters> onChanged;
  final VoidCallback onOpenFilters;

  const _OrdersActiveFilterChips({
    required this.filters,
    required this.onChanged,
    required this.onOpenFilters,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final chips = <Widget>[];

    void addChip({
      required String label,
      required IconData icon,
      required Color color,
      required VoidCallback onClear,
    }) {
      chips.add(
        Padding(
          padding: const EdgeInsetsDirectional.only(end: 8),
          child: Material(
            color: color.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              onTap: onOpenFilters,
              borderRadius: BorderRadius.circular(16),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: color.withValues(alpha: 0.18),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icon, size: 12, color: color),
                    const SizedBox(width: 4),
                    Text(
                      label,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: color,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(width: 4),
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: onClear,
                      child: Icon(
                        Icons.close_rounded,
                        size: 14,
                        color: color.withValues(alpha: 0.7),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    for (final code in filters.paymentStatuses) {
      addChip(
        label: paymentStatusLabel(l10n, code),
        icon: Icons.payments_outlined,
        color: paymentStatusColor(orderTypeSale, code),
        onClear: () => onChanged(filters.withoutPayment(code)),
      );
    }
    for (final code in filters.deliveryStatuses) {
      addChip(
        label: deliveryStatusLabel(l10n, code),
        icon: Icons.local_shipping_outlined,
        color: deliveryStatusColor(code),
        onClear: () => onChanged(filters.withoutDelivery(code)),
      );
    }
    for (final code in filters.refundStatuses) {
      addChip(
        label: refundStatusLabel(l10n, code) ?? code,
        icon: refundStatusIcon(code) ?? Icons.currency_exchange_outlined,
        color: refundStatusColor(code),
        onClear: () => onChanged(filters.withoutRefund(code)),
      );
    }
    for (final code in filters.dispositions) {
      final claimed = code == OrderReturnDisposition.claimed;
      addChip(
        label: claimed
            ? l10n.returnDispositionClaimed
            : l10n.returnDispositionReplacement,
        icon: claimed ? Icons.paid_outlined : Icons.replay_outlined,
        color: claimed ? AppColors.payableColor : AppColors.info,
        onClear: () => onChanged(filters.withoutDisposition(code)),
      );
    }

    if (chips.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: LayoutBuilder(
        builder: (context, constraints) {
          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: ConstrainedBox(
              // Use the filter bar's real width (not full window) so a single
              // chip is centered in view without scrolling.
              constraints: BoxConstraints(minWidth: constraints.maxWidth),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: chips,
              ),
            ),
          );
        },
      ),
    );
  }
}

class _OrdersStatusFilterSheet extends StatefulWidget {
  final OrdersListFilters initial;
  final String paymentOrderType;

  const _OrdersStatusFilterSheet({
    required this.initial,
    required this.paymentOrderType,
  });

  @override
  State<_OrdersStatusFilterSheet> createState() =>
      _OrdersStatusFilterSheetState();
}

class _OrdersStatusFilterSheetState extends State<_OrdersStatusFilterSheet> {
  late Set<String> _payment;
  late Set<String> _delivery;
  late Set<String> _refund;
  late Set<String> _disposition;

  @override
  void initState() {
    super.initState();
    _payment = {...widget.initial.paymentStatuses};
    _delivery = {...widget.initial.deliveryStatuses};
    _refund = {...widget.initial.refundStatuses};
    _disposition = {...widget.initial.dispositions};
  }

  void _toggle(Set<String> target, String value) {
    setState(() {
      if (target.contains(value)) {
        target.remove(value);
      } else {
        target.add(value);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    Widget section({
      required String title,
      required List<({String code, String label, Color color, IconData icon})>
          options,
      required Set<String> selected,
    }) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final opt in options)
                FilterChip(
                  showCheckmark: false,
                  avatar: Icon(opt.icon, size: 16, color: opt.color),
                  label: Text(opt.label),
                  selected: selected.contains(opt.code),
                  onSelected: (_) => _toggle(selected, opt.code),
                  backgroundColor: opt.color.withValues(alpha: 0.08),
                  selectedColor: opt.color.withValues(alpha: 0.18),
                  side: BorderSide(
                    color: selected.contains(opt.code)
                        ? opt.color
                        : opt.color.withValues(alpha: 0.28),
                    width: selected.contains(opt.code) ? 2 : 1,
                  ),
                  labelStyle: theme.textTheme.labelMedium?.copyWith(
                    color: opt.color,
                    fontWeight: selected.contains(opt.code)
                        ? FontWeight.w700
                        : FontWeight.w600,
                  ),
                ),
            ],
          ),
        ],
      );
    }

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.82,
      ),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.onSurfaceVariant
                        .withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.filters,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      setState(() {
                        _payment.clear();
                        _delivery.clear();
                        _refund.clear();
                        _disposition.clear();
                      });
                    },
                    child: Text(l10n.clearAll),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      section(
                        title: l10n.paymentStatus,
                        selected: _payment,
                        options: [
                          for (final code in OrdersListFilterOptions.payment)
                            (
                              code: code,
                              label: paymentStatusLabel(l10n, code),
                              color: paymentStatusColor(
                                widget.paymentOrderType,
                                code,
                              ),
                              icon: Icons.payments_outlined,
                            ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      section(
                        title: l10n.deliveryStatus,
                        selected: _delivery,
                        options: [
                          for (final code in OrdersListFilterOptions.delivery)
                            (
                              code: code,
                              label: deliveryStatusLabel(
                                l10n,
                                code,
                                isPurchase: widget.paymentOrderType ==
                                    orderTypePurchase,
                              ),
                              color: deliveryStatusColor(code),
                              icon: Icons.local_shipping_outlined,
                            ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      section(
                        title: l10n.refundStatus,
                        selected: _refund,
                        options: [
                          (
                            code: OrderRefundStatus.due,
                            label: l10n.refundDue,
                            color: refundStatusColor(OrderRefundStatus.due),
                            icon: refundStatusIcon(OrderRefundStatus.due) ??
                                Icons.currency_exchange_outlined,
                          ),
                          (
                            code: OrderRefundStatus.settled,
                            label: l10n.refundSettled,
                            color: refundStatusColor(OrderRefundStatus.settled),
                            icon: refundStatusIcon(OrderRefundStatus.settled) ??
                                Icons.verified_outlined,
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      section(
                        title: l10n.returnDispositionLabel,
                        selected: _disposition,
                        options: [
                          (
                            code: OrderReturnDisposition.claimed,
                            label: l10n.returnDispositionClaimed,
                            color: AppColors.payableColor,
                            icon: Icons.paid_outlined,
                          ),
                          (
                            code: OrderReturnDisposition.replacement,
                            label: l10n.returnDispositionReplacement,
                            color: AppColors.info,
                            icon: Icons.replay_outlined,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () {
                  Navigator.pop(
                    context,
                    widget.initial.copyWith(
                      paymentStatuses: Set<String>.from(_payment),
                      deliveryStatuses: Set<String>.from(_delivery),
                      refundStatuses: Set<String>.from(_refund),
                      dispositions: Set<String>.from(_disposition),
                    ),
                  );
                },
                child: Text(l10n.applyFilters),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
