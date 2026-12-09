import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flowpaisa/core/database/database.dart';
import 'package:flowpaisa/core/theme/app_colors.dart';
import 'package:flowpaisa/core/utils/amount_formatter.dart';
import 'package:flowpaisa/core/utils/date_formatter.dart';
import 'package:flowpaisa/features/contacts/presentation/providers/contacts_provider.dart';
import 'package:flowpaisa/features/orders/domain/order_refund_status.dart';
import 'package:flowpaisa/features/orders/domain/order_return_disposition.dart';
import 'package:flowpaisa/features/orders/domain/order_shipment.dart';
import 'package:flowpaisa/features/orders/domain/orders_list_filters.dart';
import 'package:flowpaisa/features/orders/presentation/providers/orders_provider.dart';
import 'package:flowpaisa/features/orders/presentation/screens/add_order_screen.dart';
import 'package:flowpaisa/features/orders/presentation/screens/order_detail_screen.dart';
import 'package:flowpaisa/features/orders/presentation/widgets/order_return_detail_sheet.dart';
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
  OrdersListFilters _filters = OrdersListFilters.initial();

  void _openAddOrder(String orderType) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddOrderScreen(orderType: orderType),
      ),
    );
  }

  void _updateRange(DateRangeState? range) {
    setState(() {
      _filters = range == null
          ? _filters.copyWith(clearDateRange: true)
          : _filters.copyWith(dateRange: range);
    });
  }

  void _nextPeriod() {
    final current = _filters.dateRange;
    if (current == null) return;
    setState(() {
      switch (current.type) {
        case DateRangeType.month:
          _filters = _filters.copyWith(
            dateRange: DateRangeState.month(
              DateTime(current.startDate.year, current.startDate.month + 1, 1),
            ),
          );
          break;
        case DateRangeType.quarter:
          final q = ((current.startDate.month - 1) ~/ 3) + 1;
          final nextQ = q == 4 ? 1 : q + 1;
          final nextY =
              q == 4 ? current.startDate.year + 1 : current.startDate.year;
          _filters = _filters.copyWith(
            dateRange: DateRangeState.quarter(nextY, nextQ),
          );
          break;
        case DateRangeType.year:
          _filters = _filters.copyWith(
            dateRange: DateRangeState.year(current.startDate.year + 1),
          );
          break;
        case DateRangeType.custom:
          break;
      }
    });
  }

  void _previousPeriod() {
    final current = _filters.dateRange;
    if (current == null) return;
    setState(() {
      switch (current.type) {
        case DateRangeType.month:
          _filters = _filters.copyWith(
            dateRange: DateRangeState.month(
              DateTime(current.startDate.year, current.startDate.month - 1, 1),
            ),
          );
          break;
        case DateRangeType.quarter:
          final q = ((current.startDate.month - 1) ~/ 3) + 1;
          final prevQ = q == 1 ? 4 : q - 1;
          final prevY =
              q == 1 ? current.startDate.year - 1 : current.startDate.year;
          _filters = _filters.copyWith(
            dateRange: DateRangeState.quarter(prevY, prevQ),
          );
          break;
        case DateRangeType.year:
          _filters = _filters.copyWith(
            dateRange: DateRangeState.year(current.startDate.year - 1),
          );
          break;
        case DateRangeType.custom:
          break;
      }
    });
  }

  Future<void> _openStatusFilters() async {
    final result = await showModalBottomSheet<OrdersListFilters>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _OrdersStatusFilterSheet(initial: _filters),
    );
    if (result == null || !mounted) return;
    setState(() => _filters = result);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final contacts = ref.watch(contactsListProvider).value ?? const <Contact>[];
    final contactNames = {for (final c in contacts) c.uuid: c.name};
    final accent = theme.colorScheme.primary;

    return DefaultTabController(
      length: 3,
      initialIndex: widget.initialTab.clamp(0, 2),
      child: Builder(
        builder: (context) {
          final controller = DefaultTabController.of(context);
          return Scaffold(
            appBar: AppBar(
              title: Text(l10n.orders),
              actions: [
                IconButton(
                  tooltip: l10n.filters,
                  onPressed: _openStatusFilters,
                  icon: Badge(
                    isLabelVisible: _filters.hasActiveStatusFilters,
                    label: Text('${_filters.activeStatusCount}'),
                    child: const Icon(Icons.filter_list_rounded),
                  ),
                ),
              ],
              bottom: TabBar(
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
                  selectedDateRange: _filters.dateRange,
                  onDateRangeChanged: _updateRange,
                  onNextPeriod: _nextPeriod,
                  onPreviousPeriod: _previousPeriod,
                  accentColor: accent,
                ),
                Expanded(
                  child: TabBarView(
                    children: [
                      _OrdersTab(
                        orderType: orderTypeSale,
                        contactNames: contactNames,
                        emptyMessage: l10n.noSalesYet,
                        emptyIcon: Icons.point_of_sale_rounded,
                        filters: _filters,
                      ),
                      _OrdersTab(
                        orderType: orderTypePurchase,
                        contactNames: contactNames,
                        emptyMessage: l10n.noPurchasesYet,
                        emptyIcon: Icons.shopping_cart_outlined,
                        filters: _filters,
                      ),
                      _ReturnsTab(
                        contactNames: contactNames,
                        filters: _filters,
                      ),
                    ],
                  ),
                ),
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

class _OrdersTab extends ConsumerWidget {
  final String orderType;
  final Map<String, String> contactNames;
  final String emptyMessage;
  final IconData emptyIcon;
  final OrdersListFilters filters;

  const _OrdersTab({
    required this.orderType,
    required this.contactNames,
    required this.emptyMessage,
    required this.emptyIcon,
    required this.filters,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final accent = orderTypeColor(orderType);
    final ordersAsync = ref.watch(ordersByTypeStreamProvider(orderType));

    return ordersAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text(l10n.errorOccurred(e.toString()))),
      data: (orders) {
        final filtered = orders.where(filters.matchesOrder).toList();
        if (filtered.isEmpty) {
          return OrderEmptyState(
            icon: emptyIcon,
            message: filters.hasActiveStatusFilters || filters.dateRange != null
                ? l10n.noResultsFound
                : emptyMessage,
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
              contactName: contactNames[order.contactUuid],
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
            message: returns.isEmpty
                ? l10n.noReturnsYet
                : l10n.noResultsFound,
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
    final title = orderNumber.isNotEmpty
        ? '$orderNumber · $returnLabel'
        : returnLabel;
    final showCredit =
        returnView.isClaimed && returnView.creditAmount > 1e-9;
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
                          color:
                              deliveryStatusColor(returnView.deliveryStatus),
                          icon: Icons.local_shipping_outlined,
                        ),
                        if (refundStatusLabel(l10n, returnView.refundStatus)
                            case final refundLabel?)
                          OrderStatusChip(
                            label: refundLabel,
                            color:
                                refundStatusColor(returnView.refundStatus),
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
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(leadingIcon, size: 16, color: typeColor),
                        const SizedBox(width: 4),
                        Text(
                          formatOrderAmount(
                            ref,
                            returnView.orderTotalAmount,
                          ),
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: typeColor,
                            fontWeight: FontWeight.w800,
                            fontSize: amountFontSize,
                          ),
                        ),
                      ],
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

class _OrdersStatusFilterSheet extends StatefulWidget {
  final OrdersListFilters initial;

  const _OrdersStatusFilterSheet({required this.initial});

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
      required List<({String code, String label})> options,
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
                  label: Text(opt.label),
                  selected: selected.contains(opt.code),
                  onSelected: (_) => _toggle(selected, opt.code),
                  selectedColor:
                      theme.colorScheme.primary.withValues(alpha: 0.15),
                  side: BorderSide(
                    color: selected.contains(opt.code)
                        ? theme.colorScheme.primary
                        : theme.colorScheme.outline.withValues(alpha: 0.4),
                  ),
                  labelStyle: theme.textTheme.labelMedium?.copyWith(
                    color: selected.contains(opt.code)
                        ? theme.colorScheme.primary
                        : theme.colorScheme.onSurfaceVariant,
                    fontWeight: selected.contains(opt.code)
                        ? FontWeight.w700
                        : FontWeight.w500,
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
                              label: deliveryStatusLabel(l10n, code),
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
                          ),
                          (
                            code: OrderRefundStatus.settled,
                            label: l10n.refundSettled,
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
                          ),
                          (
                            code: OrderReturnDisposition.replacement,
                            label: l10n.returnDispositionReplacement,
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
