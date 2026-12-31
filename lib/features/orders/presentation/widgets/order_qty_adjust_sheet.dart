import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flowkarobar/core/database/database.dart';
import 'package:flowkarobar/core/theme/app_colors.dart';
import 'package:flowkarobar/core/utils/amount_formatter.dart';
import 'package:flowkarobar/core/utils/toast_utils.dart';
import 'package:flowkarobar/features/catalog/domain/catalog_sale_pick.dart';
import 'package:flowkarobar/features/catalog/presentation/providers/catalog_provider.dart';
import 'package:flowkarobar/features/orders/domain/order_edit_policy.dart';
import 'package:flowkarobar/features/orders/presentation/providers/orders_provider.dart';
import 'package:flowkarobar/features/orders/presentation/widgets/order_entity_pickers.dart';
import 'package:flowkarobar/features/orders/presentation/widgets/order_widgets.dart';
import 'package:flowkarobar/l10n/app_localizations.dart';
import 'package:flowkarobar/shared/widgets/gradient_button.dart';
import 'package:flowkarobar/shared/widgets/stepper_qty_input.dart';

class _AdjustRow {
  final String? itemUuid;
  final String? groupUuid;
  final String name;
  final String unit;
  final double floor;
  final double originalQty;
  final TextEditingController qty;

  _AdjustRow({
    this.itemUuid,
    this.groupUuid,
    required this.name,
    required this.unit,
    required this.floor,
    required this.originalQty,
  }) : qty = TextEditingController(
          text: AmountFormatter.formatQuantity(originalQty),
        );

  double get quantity => double.tryParse(qty.text.trim()) ?? 0;

  void dispose() => qty.dispose();
}

class _NewAdjustLine {
  final OrderCommercialLineInput input;
  final TextEditingController qty;

  _NewAdjustLine(this.input)
      : qty = TextEditingController(
          text: AmountFormatter.formatQuantity(input.quantity),
        );

  double get quantity => double.tryParse(qty.text.trim()) ?? 0;

  void dispose() => qty.dispose();
}

Future<bool> showOrderQtyAdjustSheet({
  required BuildContext context,
  required Order order,
  required List<OrderItem> items,
  required List<OrderLineGroup> groups,
}) async {
  final saved = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
      child: OrderQtyAdjustSheet(
        order: order,
        items: items,
        groups: groups,
      ),
    ),
  );
  return saved == true;
}

class OrderQtyAdjustSheet extends ConsumerStatefulWidget {
  final Order order;
  final List<OrderItem> items;
  final List<OrderLineGroup> groups;

  const OrderQtyAdjustSheet({
    super.key,
    required this.order,
    required this.items,
    required this.groups,
  });

  @override
  ConsumerState<OrderQtyAdjustSheet> createState() =>
      _OrderQtyAdjustSheetState();
}

class _OrderQtyAdjustSheetState extends ConsumerState<OrderQtyAdjustSheet> {
  late final List<_AdjustRow> _rows;
  final List<_NewAdjustLine> _newLines = [];
  bool _saving = false;

  bool get _isSale => widget.order.orderType == orderTypeSale;

  @override
  void initState() {
    super.initState();
    final grouped = <String>{};
    _rows = [];
    for (final group in widget.groups) {
      grouped.add(group.uuid);
      _rows.add(
        _AdjustRow(
          groupUuid: group.uuid,
          name: group.nameSnapshot,
          unit: group.unit,
          floor: orderGroupQtyFloor(group),
          originalQty: group.packageQty,
        ),
      );
    }
    for (final item in widget.items) {
      if (item.groupUuid != null && grouped.contains(item.groupUuid)) {
        continue;
      }
      _rows.add(
        _AdjustRow(
          itemUuid: item.uuid,
          name: item.productNameSnapshot,
          unit: item.unit,
          floor: orderItemQtyFloor(widget.order, item),
          originalQty: item.quantity,
        ),
      );
    }
  }

  @override
  void dispose() {
    for (final row in _rows) {
      row.dispose();
    }
    for (final line in _newLines) {
      line.dispose();
    }
    super.dispose();
  }

  void _nudge(_AdjustRow row, double delta) {
    final next = (row.quantity + delta).clamp(row.floor, 999999).toDouble();
    setState(() {
      row.qty.text = AmountFormatter.formatQuantity(next);
    });
  }

  void _clamp(_AdjustRow row) {
    var next = row.quantity;
    if (next + 1e-9 < row.floor) next = row.floor;
    if (next < 0) next = 0;
    setState(() {
      row.qty.text = AmountFormatter.formatQuantity(next);
    });
  }

  Future<void> _addLine() async {
    final l10n = AppLocalizations.of(context)!;
    try {
      if (_isSale) {
        final catalogs = await ref
            .read(catalogRepositoryProvider)
            .listActiveCatalogsForContact(widget.order.contactUuid);
        if (!mounted) return;
        if (catalogs.isEmpty) {
          ToastUtils.showErrorToast(context, ref, l10n.saleNoActiveCatalog);
          return;
        }
        final catalog = catalogs.first;
        final result = await showOrderCatalogItemPicker(
          context: context,
          ref: ref,
          catalogUuid: catalog.uuid,
          catalogName: catalog.name,
        );
        final pick = result?.value;
        if (pick == null || !mounted) return;
        setState(() => _newLines.add(_NewAdjustLine(_fromCatalog(pick))));
        return;
      }

      final result = await showOrderProductPicker(context: context, ref: ref);
      final product = result?.value;
      if (product == null || !mounted) return;
      setState(() {
        _newLines.add(
          _NewAdjustLine(
            OrderCommercialLineInput(
              productUuid: product.uuid,
              productNameSnapshot: product.name,
              quantity: 1,
              unitPrice: product.purchasePrice,
              discountedUnitPrice: product.purchasePrice,
              purchasePriceSnapshot: product.purchasePrice,
              unit: product.unit,
            ),
          ),
        );
      });
    } catch (e) {
      if (!mounted) return;
      ToastUtils.showErrorToast(context, ref, l10n.errorOccurred(e.toString()));
    }
  }

  OrderCommercialLineInput _fromCatalog(CatalogSalePick pick) {
    final discounted = pick.discountedUnitForQty(1);
    return OrderCommercialLineInput(
      productUuid: pick.product?.uuid,
      catalogItemUuid: pick.item.uuid,
      sellingProductUuid: pick.sellingProductUuid,
      productNameSnapshot: pick.displayName,
      catalogNameSnapshot: pick.catalogName,
      quantity: 1,
      unitPrice: pick.sellPrice,
      discountedUnitPrice: discounted,
      discountAmount: pick.lineDiscountForQty(1),
      purchasePriceSnapshot: pick.unitCost,
      unit: pick.unit,
    );
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context)!;
    for (final row in _rows) {
      _clamp(row);
      if (row.quantity + 1e-9 < row.floor) {
        ToastUtils.showErrorToast(context, ref, l10n.orderQtyBelowFulfilled);
        return;
      }
    }
    final remainingExisting = _rows.where((r) => r.quantity > 1e-9).length;
    if (remainingExisting + _newLines.where((l) => l.quantity > 1e-9).length ==
        0) {
      ToastUtils.showErrorToast(context, ref, l10n.addAtLeastOneItem);
      return;
    }

    setState(() => _saving = true);
    try {
      await ref.read(ordersRepositoryProvider).adjustOrderQuantities(
        orderUuid: widget.order.uuid,
        quantities: [
          for (final row in _rows)
            OrderQtyAdjustInput(
              itemUuid: row.itemUuid,
              groupUuid: row.groupUuid,
              quantity: row.quantity,
            ),
        ],
        newLines: [
          for (final line in _newLines)
            if (line.quantity > 1e-9)
              OrderCommercialLineInput(
                productUuid: line.input.productUuid,
                catalogItemUuid: line.input.catalogItemUuid,
                sellingProductUuid: line.input.sellingProductUuid,
                productNameSnapshot: line.input.productNameSnapshot,
                catalogNameSnapshot: line.input.catalogNameSnapshot,
                quantity: line.quantity,
                unitPrice: line.input.unitPrice,
                discountedUnitPrice: line.input.discountedUnitPrice,
                discountAmount: line.input.unitPrice > 0 &&
                        line.input.discountedUnitPrice != null
                    ? ((line.input.unitPrice -
                                line.input.discountedUnitPrice!) *
                            line.quantity)
                        .clamp(0, double.infinity)
                        .toDouble()
                    : 0,
                purchasePriceSnapshot: line.input.purchasePriceSnapshot,
                unit: line.input.unit,
              ),
        ],
      );
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ToastUtils.showErrorToast(context, ref, l10n.errorOccurred(e.toString()));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final accent = orderTypeColor(widget.order.orderType);

    return SafeArea(
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.86,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.adjustOrderQuantities,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: _saving ? null : _addLine,
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: Text(l10n.addItem),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Text(
                l10n.adjustOrderQuantitiesHint,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                children: [
                  for (final row in _rows) ...[
                    _QtyAdjustTile(
                      name: row.name,
                      unit: row.unit,
                      floorLabel: row.floor > 1e-9
                          ? l10n.fulfilledQty(
                              AmountFormatter.formatQuantity(row.floor),
                            )
                          : null,
                      controller: row.qty,
                      canDecrease: row.quantity > row.floor + 1e-9,
                      onMinus: () => _nudge(row, -1),
                      onPlus: () => _nudge(row, 1),
                      onChanged: (_) => setState(() {}),
                      onClamp: () => _clamp(row),
                    ),
                    const SizedBox(height: 8),
                  ],
                  for (final line in _newLines) ...[
                    _QtyAdjustTile(
                      name: line.input.productNameSnapshot,
                      unit: line.input.unit,
                      controller: line.qty,
                      canDecrease: line.quantity > 1,
                      onMinus: () {
                        final next =
                            (line.quantity - 1).clamp(0, 999999).toDouble();
                        setState(() {
                          line.qty.text = next <= 0
                              ? ''
                              : AmountFormatter.formatQuantity(next);
                        });
                      },
                      onPlus: () {
                        setState(() {
                          line.qty.text = AmountFormatter.formatQuantity(
                            line.quantity + 1,
                          );
                        });
                      },
                      onChanged: (_) => setState(() {}),
                      onClamp: () {
                        if (line.quantity < 0) {
                          setState(() => line.qty.text = '');
                        }
                      },
                    ),
                    const SizedBox(height: 8),
                  ],
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: GradientButton(
                label: l10n.save,
                icon: Icons.check_rounded,
                isLoading: _saving,
                width: double.infinity,
                gradient: AppColors.getPrimaryGradient(accent),
                onPressed: _saving ? null : _save,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QtyAdjustTile extends StatelessWidget {
  final String name;
  final String unit;
  final String? floorLabel;
  final TextEditingController controller;
  final bool canDecrease;
  final VoidCallback onMinus;
  final VoidCallback onPlus;
  final ValueChanged<String> onChanged;
  final VoidCallback onClamp;

  const _QtyAdjustTile({
    required this.name,
    required this.unit,
    this.floorLabel,
    required this.controller,
    required this.canDecrease,
    required this.onMinus,
    required this.onPlus,
    required this.onChanged,
    required this.onClamp,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  unit,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                if (floorLabel != null)
                  Text(
                    floorLabel!,
                    textDirection: TextDirection.ltr,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ),
          IconButton(
            onPressed: canDecrease ? onMinus : null,
            icon: const Icon(Icons.remove_circle_outline),
          ),
          StepperQtyInput(
            controller: controller,
            onChanged: onChanged,
            onClamp: onClamp,
          ),
          IconButton(
            onPressed: onPlus,
            icon: const Icon(Icons.add_circle_outline),
          ),
        ],
      ),
    );
  }
}
