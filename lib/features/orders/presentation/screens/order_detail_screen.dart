import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flowpaisa/core/database/database.dart';
import 'package:flowpaisa/core/theme/app_colors.dart';
import 'package:flowpaisa/core/utils/amount_formatter.dart';
import 'package:flowpaisa/core/utils/date_formatter.dart';
import 'package:flowpaisa/core/utils/toast_utils.dart';
import 'package:flowpaisa/features/accounts/presentation/providers/accounts_provider.dart';
import 'package:flowpaisa/features/accounts/presentation/widgets/account_picker.dart';
import 'package:flowpaisa/features/accounts/presentation/widgets/transfer_account_box.dart';
import 'package:flowpaisa/features/catalog/presentation/providers/catalog_provider.dart';
import 'package:flowpaisa/features/catalog/presentation/screens/add_selling_product_screen.dart';
import 'package:flowpaisa/features/contacts/presentation/providers/contacts_provider.dart';
import 'package:flowpaisa/features/contacts/presentation/screens/contact_details_screen.dart';
import 'package:flowpaisa/features/inventory/data/inventory_repository.dart';
import 'package:flowpaisa/features/inventory/presentation/providers/inventory_provider.dart';
import 'package:flowpaisa/features/inventory/presentation/screens/product_details_screen.dart';
import 'package:flowpaisa/features/orders/data/orders_repository.dart';
import 'package:flowpaisa/features/orders/domain/order_return_disposition.dart';
import 'package:flowpaisa/features/orders/domain/order_shipment.dart';
import 'package:flowpaisa/features/orders/domain/return_batch_labels.dart';
import 'package:flowpaisa/features/orders/domain/return_damaged_exception.dart';
import 'package:flowpaisa/features/orders/presentation/providers/orders_provider.dart';
import 'package:flowpaisa/features/orders/presentation/widgets/order_entity_pickers.dart';
import 'package:flowpaisa/features/orders/presentation/widgets/order_widgets.dart';
import 'package:flowpaisa/features/premium/domain/premium_gate.dart';
import 'package:flowpaisa/features/settings/presentation/providers/settings_provider.dart';
import 'package:flowpaisa/features/transactions/presentation/widgets/corner_badge_container.dart';
import 'package:flowpaisa/l10n/app_localizations.dart';
import 'package:flowpaisa/shared/providers/currency_provider.dart';
import 'package:flowpaisa/shared/widgets/batch_label_widgets.dart';
import 'package:flowpaisa/shared/widgets/entity_picker_sheet.dart';
import 'package:flowpaisa/shared/widgets/app_floating_action_button.dart';
import 'package:flowpaisa/shared/widgets/form_section_card.dart';
import 'package:flowpaisa/shared/widgets/ltr_number_field.dart';
import 'package:flowpaisa/shared/widgets/hover_border_card.dart';
import 'package:flowpaisa/shared/widgets/pending_sync_badge.dart';

class OrderDetailScreen extends ConsumerStatefulWidget {
  final String orderUuid;

  const OrderDetailScreen({super.key, required this.orderUuid});

  @override
  ConsumerState<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends ConsumerState<OrderDetailScreen> {
  bool _busy = false;

  void _refresh() {
    ref.invalidate(singleOrderProvider(widget.orderUuid));
    ref.invalidate(orderPaidAmountProvider(widget.orderUuid));
    ref.invalidate(orderPaymentsStreamProvider(widget.orderUuid));
    ref.invalidate(orderCostsStreamProvider(widget.orderUuid));
    ref.invalidate(orderItemsStreamProvider(widget.orderUuid));
    ref.invalidate(orderLineGroupsStreamProvider(widget.orderUuid));
    ref.invalidate(orderChargesStreamProvider(widget.orderUuid));
    ref.invalidate(orderDeliveriesStreamProvider(widget.orderUuid));
    ref.invalidate(orderReceiptsStreamProvider(widget.orderUuid));
    ref.invalidate(orderItemFulfillableQtyProvider(widget.orderUuid));
    ref.invalidate(allReturnsStreamProvider);
    ref.invalidate(orderReturnsStreamProvider(widget.orderUuid));
    ref.invalidate(orderReturnViewsStreamProvider(widget.orderUuid));
    ref.invalidate(orderReturnCreditProvider(widget.orderUuid));
    ref.invalidate(orderCashRefundedProvider(widget.orderUuid));
    ref.invalidate(orderBalanceDueProvider(widget.orderUuid));
    ref.invalidate(orderPayableToCustomerProvider(widget.orderUuid));
    ref.invalidate(orderReceivableFromSupplierProvider(widget.orderUuid));
  }

  Future<void> _openActionsDrawer(Order order) async {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final isSale = order.orderType == orderTypeSale;
    final typeColor = orderTypeColor(order.orderType);

    final paid =
        ref.read(orderPaidAmountProvider(order.uuid)).value ?? 0.0;
    final returnCredit =
        ref.read(orderReturnCreditProvider(order.uuid)).value ?? 0.0;
    final balance = ref.read(orderBalanceDueProvider(order.uuid)).value ??
        (order.totalAmount - returnCredit - paid)
            .clamp(0, double.infinity)
            .toDouble();
    final payableToCustomer =
        ref.read(orderPayableToCustomerProvider(order.uuid)).value ?? 0.0;
    final groups = isSale
        ? (ref.read(orderLineGroupsStreamProvider(order.uuid)).value ??
            const <OrderLineGroup>[])
        : const <OrderLineGroup>[];

    final receivableFromSupplier = isSale
        ? 0.0
        : (ref.read(orderReceivableFromSupplierProvider(order.uuid)).value ??
            0.0);
    final canPay = balance > 1e-9;
    final canRefundCustomer = isSale && payableToCustomer > 1e-9;
    final canRefundSupplier = !isSale && receivableFromSupplier > 1e-9;
    final canDeliver = order.deliveryStatus != 'DELIVERED' &&
        order.deliveryStatus != 'CANCELLED';
    final orderItems =
        ref.read(orderItemsStreamProvider(order.uuid)).value ??
            const <OrderItem>[];
    final canReturnPackages = isSale &&
        (groups.any((g) => g.deliveredPackageQty > 1e-9) ||
            orderItems.any((i) =>
                (i.groupUuid == null || i.groupUuid!.trim().isEmpty) &&
                i.deliveredQuantity > 1e-9));
    final canReturnPurchase = !isSale &&
        orderItems.any((i) =>
            i.productUuid != null &&
            i.productUuid!.trim().isNotEmpty &&
            i.receivedQuantity > 1e-9);

    final contacts = ref.read(contactsListProvider).value ?? const <Contact>[];
    final contact =
        contacts.where((c) => c.uuid == order.contactUuid).firstOrNull;

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetContext) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(sheetContext).bottom,
          ),
          child: Container(
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: theme.colorScheme.onSurfaceVariant
                              .withValues(alpha: 0.4),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: typeColor.withValues(alpha: 0.12),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(Icons.bolt_outlined,
                              color: typeColor, size: 20),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          l10n.sectionActions,
                          style: theme.textTheme.titleLarge
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    if (canPay) ...[
                      _OrderActionTile(
                        icon: Icons.payments_outlined,
                        color: isSale
                            ? AppColors.receivableColor
                            : AppColors.payableColor,
                        label: l10n.recordPayment,
                        onTap: () {
                          Navigator.pop(sheetContext);
                          _recordPayment(order, balance);
                        },
                      ),
                      const SizedBox(height: 8),
                    ],
                    if (canRefundCustomer) ...[
                      _OrderActionTile(
                        icon: Icons.outbox_outlined,
                        color: AppColors.payableColor,
                        label: l10n.recordCustomerRefund,
                        onTap: () {
                          Navigator.pop(sheetContext);
                          _recordCustomerRefund(order, payableToCustomer);
                        },
                      ),
                      const SizedBox(height: 8),
                    ],
                    if (canRefundSupplier) ...[
                      _OrderActionTile(
                        icon: Icons.move_to_inbox_outlined,
                        color: AppColors.receivableColor,
                        label: l10n.recordSupplierRefund,
                        onTap: () {
                          Navigator.pop(sheetContext);
                          _recordSupplierRefund(order, receivableFromSupplier);
                        },
                      ),
                      const SizedBox(height: 8),
                    ],
                    if (canDeliver) ...[
                      _OrderActionTile(
                        icon: Icons.local_shipping_outlined,
                        color: typeColor,
                        label: isSale
                            ? l10n.deliverShipment
                            : l10n.receiveShipment,
                        onTap: () {
                          Navigator.pop(sheetContext);
                          _markDelivered(order);
                        },
                      ),
                      const SizedBox(height: 8),
                    ],
                    if (canReturnPackages) ...[
                      _OrderActionTile(
                        icon: Icons.assignment_return_outlined,
                        color: AppColors.expenseColor,
                        label: l10n.returnPackages,
                        onTap: () {
                          Navigator.pop(sheetContext);
                          _returnPackages(order);
                        },
                      ),
                      const SizedBox(height: 8),
                    ],
                    if (canReturnPurchase) ...[
                      _OrderActionTile(
                        icon: Icons.assignment_return_outlined,
                        color: AppColors.expenseColor,
                        label: l10n.returnPurchaseGoods,
                        onTap: () {
                          Navigator.pop(sheetContext);
                          _returnPurchase(order);
                        },
                      ),
                      const SizedBox(height: 8),
                    ],
                    _OrderActionTile(
                      icon: Icons.share_outlined,
                      color: theme.colorScheme.primary,
                      label: l10n.shareInvoice,
                      onTap: () {
                        Navigator.pop(sheetContext);
                        _shareInvoice(order, contact);
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _recordPayment(Order order, double balance) async {
    final l10n = AppLocalizations.of(context)!;
    final result = await showDialog<_PaymentResult>(
      context: context,
      builder: (context) => _PaymentDialog(
        title: l10n.recordPayment,
        initialAmount: balance,
        maxAmount: balance,
      ),
    );
    if (result == null || !mounted) return;

    setState(() => _busy = true);
    try {
      final repo = ref.read(ordersRepositoryProvider);
      final decimals = ref.read(currencyDecimalPlacesProvider);
      final maxAllowed = await repo.maxPayableAmountForOrder(order.uuid);
      final amount = AmountFormatter.snapToRemainingIfRoundedEqual(
        result.amount,
        maxAllowed,
        decimalPlaces: decimals,
      );
      await repo.recordOrderPayment(
        orderUuid: order.uuid,
        amount: amount,
        accountUuid: result.accountUuid,
        date: result.date,
        description: result.description,
      );
      _refresh();
      if (!mounted) return;
      ToastUtils.showSuccessToast(context, ref, l10n.paymentRecorded);
    } catch (e) {
      if (!mounted) return;
      ToastUtils.showErrorToast(context, ref, l10n.errorOccurred(e.toString()));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openPaymentActions({
    required Order order,
    required Transaction payment,
    required Account? account,
  }) async {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final dateFormat = ref.read(userProfileProvider).dateFormat;
    final isSale = order.orderType == orderTypeSale;
    final isRefund = isSale
        ? payment.type == 'CASH_OUT'
        : payment.type == 'CASH_IN';
    final accent = isRefund
        ? AppColors.payableColor
        : (isSale ? AppColors.incomeColor : AppColors.expenseColor);
    final desc = payment.description?.trim();
    final dateText = AppDateFormatter.formatDate(
      payment.date,
      pattern: dateFormat,
    );

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(sheetContext).bottom,
          ),
          child: Container(
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(height: 10),
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.onSurfaceVariant
                          .withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
                      decoration: BoxDecoration(
                        gradient: AppColors.getPrimaryGradient(accent),
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: accent.withValues(alpha: 0.28),
                            blurRadius: 14,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isRefund
                                ? l10n.recordCustomerRefund
                                : (isSale
                                    ? l10n.collectPayment
                                    : l10n.payToSupplier),
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: Colors.white70,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.4,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '${isRefund ? '\u200E-' : (isSale ? '\u200E+' : '\u200E-')} ${formatOrderAmount(ref, payment.amount)}',
                            style: theme.textTheme.headlineMedium?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              height: 1.1,
                            ),
                          ),
                          const SizedBox(height: 14),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              _SheetMetaChip(
                                icon: Icons.event_outlined,
                                label: dateText,
                              ),
                              if (account != null)
                                _SheetMetaChip(
                                  icon: TransferAccountBox.iconForAccount(
                                    account,
                                  ),
                                  label: account.name,
                                ),
                            ],
                          ),
                          if (desc != null && desc.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            Text(
                              desc,
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: Colors.white.withValues(alpha: 0.92),
                                height: 1.35,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
                    child: Column(
                      children: [
                        _SheetActionTile(
                          icon: Icons.edit_outlined,
                          color: accent,
                          title: l10n.correctPayment,
                          subtitle: l10n.description,
                          onTap: () {
                            Navigator.pop(sheetContext);
                            _correctPayment(order: order, payment: payment);
                          },
                        ),
                        _SheetActionTile(
                          icon: Icons.delete_outline,
                          color: AppColors.error,
                          title: l10n.deletePayment,
                          onTap: () {
                            Navigator.pop(sheetContext);
                            _deletePayment(order: order, payment: payment);
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _correctPayment({
    required Order order,
    required Transaction payment,
  }) async {
    final l10n = AppLocalizations.of(context)!;
    final repo = ref.read(ordersRepositoryProvider);
    final isSale = order.orderType == orderTypeSale;
    final isCustomerRefund = isSale && payment.type == 'CASH_OUT';
    final maxAmount = isCustomerRefund
        ? (await repo.getPayableToCustomerForOrder(order.uuid)) +
            payment.amount
        : await repo.maxPayableAmountForOrder(
            order.uuid,
            excludingPaymentUuid: payment.uuid,
          );
    if (!mounted) return;

    final result = await showDialog<_PaymentResult>(
      context: context,
      builder: (context) => _PaymentDialog(
        title: isCustomerRefund
            ? l10n.recordCustomerRefund
            : l10n.correctPayment,
        initialAmount: payment.amount,
        maxAmount: maxAmount,
        initialAccountUuid: payment.accountUuid,
        initialDate: payment.date,
        initialDescription: payment.description,
      ),
    );
    if (result == null || !mounted) return;

    setState(() => _busy = true);
    try {
      final decimals = ref.read(currencyDecimalPlacesProvider);
      final freshMax = isCustomerRefund
          ? (await repo.getPayableToCustomerForOrder(order.uuid)) +
              payment.amount
          : await repo.maxPayableAmountForOrder(
              order.uuid,
              excludingPaymentUuid: payment.uuid,
            );
      final amount = AmountFormatter.snapToRemainingIfRoundedEqual(
        result.amount,
        freshMax,
        decimalPlaces: decimals,
      );
      await repo.updateOrderPayment(
        orderUuid: order.uuid,
        paymentUuid: payment.uuid,
        amount: amount,
        accountUuid: result.accountUuid,
        date: result.date,
        description: result.description,
      );
      _refresh();
      if (!mounted) return;
      ToastUtils.showSuccessToast(context, ref, l10n.paymentCorrected);
    } catch (e) {
      if (!mounted) return;
      ToastUtils.showErrorToast(context, ref, l10n.errorOccurred(e.toString()));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _deletePayment({
    required Order order,
    required Transaction payment,
  }) async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.deletePayment),
        content: Text(l10n.confirmDeletePayment),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.error,
            ),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _busy = true);
    try {
      await ref.read(ordersRepositoryProvider).deleteOrderPayment(
            orderUuid: order.uuid,
            paymentUuid: payment.uuid,
          );
      _refresh();
      if (!mounted) return;
      ToastUtils.showSuccessToast(context, ref, l10n.paymentDeleted);
    } catch (e) {
      if (!mounted) return;
      ToastUtils.showErrorToast(context, ref, l10n.errorOccurred(e.toString()));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _markDelivered(Order order) async {
    final l10n = AppLocalizations.of(context)!;
    final items =
        await ref.read(orderItemsStreamProvider(order.uuid).future);
    final groups = order.orderType == orderTypeSale
        ? await ref.read(orderLineGroupsStreamProvider(order.uuid).future)
        : const <OrderLineGroup>[];
    if (!mounted) return;

    final fulfillable = order.orderType == orderTypeSale
        ? await ref.read(orderItemFulfillableQtyProvider(order.uuid).future)
        : const <String, double?>{};
    if (!mounted) return;

    final shipment = await showModalBottomSheet<_ShipmentQtyResult>(
      context: context,
      isScrollControlled: true,
      builder: (context) => _ShipmentQtySheet(
        order: order,
        items: items,
        groups: groups,
        availableByItem: fulfillable,
      ),
    );
    if (shipment == null || !shipment.hasWork || !mounted) return;

    setState(() => _busy = true);
    try {
      final repo = ref.read(ordersRepositoryProvider);
      if (order.orderType == orderTypePurchase) {
        await repo.receivePurchaseShipment(
          orderUuid: order.uuid,
          lines: [
            for (final line in shipment.lines)
              ReceiveLineInput(
                orderItemUuid: line.orderItemUuid,
                quantity: line.quantity,
                batchLabel: line.batchLabel,
                expiryDate: line.expiryDate,
              ),
          ],
          freightAmount: shipment.freight,
          dutyAmount: shipment.duty,
        );
      } else {
        await repo.deliverSaleDispatch(
          orderUuid: order.uuid,
          packages: shipment.packages,
          lines: [
            for (final line in shipment.lines)
              (
                orderItemUuid: line.orderItemUuid,
                quantity: line.quantity,
              ),
          ],
        );
      }
      _refresh();
      if (!mounted) return;
      ToastUtils.showSuccessToast(context, ref, l10n.orderMarkedDelivered);
    } catch (e) {
      if (!mounted) return;
      ToastUtils.showErrorToast(context, ref, l10n.errorOccurred(e.toString()));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _returnPackages(Order order) async {
    final l10n = AppLocalizations.of(context)!;
    if (order.orderType != orderTypeSale) return;

    final groups =
        await ref.read(orderLineGroupsStreamProvider(order.uuid).future);
    final items =
        await ref.read(orderItemsStreamProvider(order.uuid).future);
    if (!mounted) return;

    final result = await showModalBottomSheet<_ReturnPackagesResult>(
      context: context,
      isScrollControlled: true,
      builder: (context) => _ReturnPackagesSheet(
        order: order,
        groups: groups,
        items: items,
      ),
    );
    if (result == null || !result.hasWork || !mounted) return;

    setState(() => _busy = true);
    try {
      await ref.read(ordersRepositoryProvider).returnSaleDispatch(
            orderUuid: order.uuid,
            packages: result.packages,
            lines: result.lines,
            disposition: result.disposition,
            notes: result.notes,
          );
      _refresh();
      if (!mounted) return;
      ToastUtils.showSuccessToast(context, ref, l10n.returnPackagesSuccess);
    } catch (e) {
      if (!mounted) return;
      ToastUtils.showErrorToast(context, ref, l10n.errorOccurred(e.toString()));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _recordCustomerRefund(Order order, double payable) async {
    final l10n = AppLocalizations.of(context)!;
    if (payable <= 1e-9) return;

    final result = await showDialog<_PaymentResult>(
      context: context,
      builder: (context) => _PaymentDialog(
        title: l10n.recordCustomerRefund,
        initialAmount: payable,
        maxAmount: payable,
      ),
    );
    if (result == null || !mounted) return;

    setState(() => _busy = true);
    try {
      final repo = ref.read(ordersRepositoryProvider);
      final decimals = ref.read(currencyDecimalPlacesProvider);
      final maxPayable = await repo.getPayableToCustomerForOrder(order.uuid);
      final amount = AmountFormatter.snapToRemainingIfRoundedEqual(
        result.amount,
        maxPayable,
        decimalPlaces: decimals,
      );
      await repo.recordOrderRefund(
        orderUuid: order.uuid,
        amount: amount,
        accountUuid: result.accountUuid,
        date: result.date,
        description: result.description,
      );
      _refresh();
      if (!mounted) return;
      ToastUtils.showSuccessToast(context, ref, l10n.customerRefundRecorded);
    } catch (e) {
      if (!mounted) return;
      ToastUtils.showErrorToast(context, ref, l10n.errorOccurred(e.toString()));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _recordSupplierRefund(Order order, double receivable) async {
    final l10n = AppLocalizations.of(context)!;
    if (receivable <= 1e-9) return;

    final result = await showDialog<_PaymentResult>(
      context: context,
      builder: (context) => _PaymentDialog(
        title: l10n.recordSupplierRefund,
        initialAmount: receivable,
        maxAmount: receivable,
      ),
    );
    if (result == null || !mounted) return;

    setState(() => _busy = true);
    try {
      final repo = ref.read(ordersRepositoryProvider);
      final decimals = ref.read(currencyDecimalPlacesProvider);
      final maxReceivable =
          await repo.getReceivableFromSupplierForOrder(order.uuid);
      final amount = AmountFormatter.snapToRemainingIfRoundedEqual(
        result.amount,
        maxReceivable,
        decimalPlaces: decimals,
      );
      await repo.recordSupplierRefund(
        orderUuid: order.uuid,
        amount: amount,
        accountUuid: result.accountUuid,
        date: result.date,
        description: result.description,
      );
      _refresh();
      if (!mounted) return;
      ToastUtils.showSuccessToast(context, ref, l10n.supplierRefundRecorded);
    } catch (e) {
      if (!mounted) return;
      ToastUtils.showErrorToast(context, ref, l10n.errorOccurred(e.toString()));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _returnPurchase(Order order) async {
    final l10n = AppLocalizations.of(context)!;
    if (order.orderType != orderTypePurchase) return;

    final items =
        await ref.read(orderItemsStreamProvider(order.uuid).future);
    if (!mounted) return;

    final result = await showModalBottomSheet<_PurchaseReturnResult>(
      context: context,
      isScrollControlled: true,
      builder: (context) => _PurchaseReturnSheet(
        order: order,
        items: items,
      ),
    );
    if (result == null || !result.hasWork || !mounted) return;

    setState(() => _busy = true);
    try {
      await ref.read(ordersRepositoryProvider).returnPurchaseReceipt(
            orderUuid: order.uuid,
            lines: result.lines,
            disposition: result.disposition,
            notes: result.notes,
          );
      _refresh();
      if (!mounted) return;
      ToastUtils.showSuccessToast(context, ref, l10n.returnPurchaseSuccess);
    } on ClaimReturnBlockedException {
      if (!mounted) return;
      ToastUtils.showErrorToast(context, ref, l10n.returnClaimBlockedPending);
    } catch (e) {
      if (!mounted) return;
      ToastUtils.showErrorToast(context, ref, l10n.errorOccurred(e.toString()));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _recordRelatedCost(Order order) async {
    final l10n = AppLocalizations.of(context)!;
    final result = await showDialog<_CostResult>(
      context: context,
      builder: (context) => const _CostDialog(),
    );
    if (result == null || !mounted) return;

    setState(() => _busy = true);
    try {
      await ref.read(ordersRepositoryProvider).recordOrderCost(
            orderUuid: order.uuid,
            amount: result.amount,
            accountUuid: result.accountUuid,
            description: result.description,
            date: result.date,
          );
      _refresh();
      if (!mounted) return;
      ToastUtils.showSuccessToast(context, ref, l10n.costRecorded);
    } catch (e) {
      if (!mounted) return;
      ToastUtils.showErrorToast(context, ref, l10n.errorOccurred(e.toString()));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _deleteRelatedCost(Order order, Transaction cost) async {
    final l10n = AppLocalizations.of(context)!;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.deleteRelatedCost),
        content: Text(l10n.deleteRelatedCostConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return;

    setState(() => _busy = true);
    try {
      await ref.read(ordersRepositoryProvider).deleteOrderCost(
            orderUuid: order.uuid,
            costUuid: cost.uuid,
          );
      _refresh();
    } catch (e) {
      if (!mounted) return;
      ToastUtils.showErrorToast(context, ref, l10n.errorOccurred(e.toString()));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _shareInvoice(Order order, Contact? contact) async {
    final l10n = AppLocalizations.of(context)!;
    if (order.orderType == orderTypeSale && !PremiumGate.isPremium(ref)) {
      PremiumGate.showPremiumDialog(context);
      return;
    }

    setState(() => _busy = true);
    try {
      final items =
          await ref.read(orderItemsStreamProvider(order.uuid).future);
      final groups = order.orderType == orderTypeSale
          ? await ref.read(orderLineGroupsStreamProvider(order.uuid).future)
          : const <OrderLineGroup>[];
      await ref.read(invoicePdfServiceProvider).shareInvoicePdf(
            order: order,
            items: items,
            groups: groups,
            contact: contact,
            l10n: l10n,
          );
    } catch (e) {
      if (!mounted) return;
      ToastUtils.showErrorToast(context, ref, l10n.errorSharing(e.toString()));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final orderAsync = ref.watch(singleOrderProvider(widget.orderUuid));

    final typeColor = orderAsync.maybeWhen(
      data: (o) => o == null
          ? Theme.of(context).colorScheme.primary
          : orderTypeColor(o.orderType),
      orElse: () => Theme.of(context).colorScheme.primary,
    );

    final order = orderAsync.asData?.value;

    return FormPageScaffold(
      accentColor: typeColor,
      appBar: AppBar(
        title: Text(l10n.orderDetails),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      floatingActionButton: order == null
          ? null
          : AppFloatingActionButton(
              heroTag: 'order-detail-actions-${order.uuid}',
              tooltip: l10n.sectionActions,
              backgroundColor: typeColor,
              foregroundColor: Colors.white,
              onPressed: _busy ? null : () => _openActionsDrawer(order),
              child: const Icon(Icons.bolt_outlined),
            ),
      body: orderAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text(l10n.errorOccurred(e.toString()))),
        data: (order) {
          if (order == null) {
            return Center(child: Text(l10n.orderNotFound));
          }
          return _buildContent(context, order);
        },
      ),
    );
  }

  Widget _buildContent(BuildContext context, Order order) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final dateFormat = ref.watch(userProfileProvider).dateFormat;
    final typeColor = orderTypeColor(order.orderType);
    final isSale = order.orderType == orderTypeSale;

    final contacts = ref.watch(contactsListProvider).value ?? const <Contact>[];
    final contact =
        contacts.where((c) => c.uuid == order.contactUuid).firstOrNull;
    final itemsAsync = ref.watch(orderItemsStreamProvider(order.uuid));
    final groupsAsync = isSale
        ? ref.watch(orderLineGroupsStreamProvider(order.uuid))
        : null;
    final chargesAsync = ref.watch(orderChargesStreamProvider(order.uuid));
    final paymentsAsync = ref.watch(orderPaymentsStreamProvider(order.uuid));
    final costsAsync = ref.watch(orderCostsStreamProvider(order.uuid));
    final fulfillableAsync = isSale
        ? ref.watch(orderItemFulfillableQtyProvider(order.uuid))
        : null;
    final fulfillableByItem =
        fulfillableAsync?.asData?.value ?? const <String, double?>{};
    final shipmentsAsync = isSale
        ? ref.watch(orderDeliveriesStreamProvider(order.uuid))
        : ref.watch(orderReceiptsStreamProvider(order.uuid));
    final accounts =
        ref.watch(accountsStreamProvider).value ?? const <Account>[];
    final accountsByUuid = {for (final a in accounts) a.uuid: a};
    final paid = ref.watch(orderPaidAmountProvider(order.uuid)).value ?? 0.0;
    final returnCredit =
        ref.watch(orderReturnCreditProvider(order.uuid)).value ?? 0.0;
    final cashRefunded =
        ref.watch(orderCashRefundedProvider(order.uuid)).value ?? 0.0;
    final balance =
        ref.watch(orderBalanceDueProvider(order.uuid)).value ??
            (order.totalAmount - returnCredit - paid)
                .clamp(0, double.infinity)
                .toDouble();
    final payableToCustomer =
        ref.watch(orderPayableToCustomerProvider(order.uuid)).value ?? 0.0;
    final receivableFromSupplier = isSale
        ? 0.0
        : (ref.watch(orderReceivableFromSupplierProvider(order.uuid)).value ??
            0.0);

    final canRefundCustomer = isSale && payableToCustomer > 1e-9;
    final canRefundSupplier = !isSale && receivableFromSupplier > 1e-9;
    final returnsAsync = ref.watch(orderReturnViewsStreamProvider(order.uuid));
    final shipments = shipmentsAsync.asData?.value ?? const [];
    final returns = returnsAsync.asData?.value ?? const [];
    final payments = paymentsAsync.asData?.value ?? const [];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
      children: [
        _OrderHero(
          typeLabel: isSale ? l10n.sale : l10n.purchase,
          orderNumber: order.orderNumber,
          accent: typeColor,
          amountText: formatOrderAmount(ref, order.totalAmount),
          paymentLabel: paymentStatusLabel(l10n, order.paymentStatus),
          deliveryLabel: deliveryStatusLabel(
            l10n,
            order.deliveryStatus,
            isPurchase: !isSale,
          ),
          isSale: isSale,
          showPendingSync: order.isNotSynced == true,
        ),
        FormSectionCard(
          title: l10n.information,
          icon: Icons.info_outline,
          accentColor: typeColor,
          children: [
            _DetailRow(
              icon: Icons.person_outline,
              label: l10n.contact,
              value: contact?.name ?? l10n.walkInCustomer,
              onTap: contact == null
                  ? null
                  : () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ContactDetailsScreen(
                            contactUuid: contact.uuid,
                          ),
                        ),
                      );
                    },
            ),
            _DetailRow(
              icon: Icons.calendar_today_outlined,
              label: l10n.date,
              value: AppDateFormatter.formatDate(
                order.orderDate,
                pattern: dateFormat,
              ),
            ),
            if (order.dueDate != null)
              _DetailRow(
                icon: Icons.event_outlined,
                label: l10n.dueDate,
                value: AppDateFormatter.formatDate(
                  order.dueDate!,
                  pattern: dateFormat,
                ),
              ),
            if (order.notes != null && order.notes!.trim().isNotEmpty)
              _DetailRow(
                icon: Icons.notes_outlined,
                label: l10n.notesLabel,
                value: order.notes!.trim(),
              ),
          ],
        ),
        FormSectionCard(
          title: l10n.items,
          icon: Icons.shopping_bag_outlined,
          accentColor: typeColor,
          children: [
            itemsAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(16),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (e, _) => Text(l10n.errorOccurred(e.toString())),
              data: (items) {
                if (items.isEmpty) {
                  return Text(
                    l10n.noProductsYet,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  );
                }
                final groups =
                    groupsAsync?.asData?.value ?? const <OrderLineGroup>[];
                final groupedIds = <String>{};
                final children = <Widget>[];

                for (final group in groups) {
                  final members = items
                      .where((i) => i.groupUuid == group.uuid)
                      .toList();
                  for (final m in members) {
                    groupedIds.add(m.uuid);
                  }
                  if (children.isNotEmpty) {
                    children.add(const SizedBox(height: 8));
                  }
                  children.add(
                    _BundleGroupTile(
                      group: group,
                      components: members,
                      ref: ref,
                      accent: typeColor,
                      fulfillableByItem: fulfillableByItem,
                    ),
                  );
                }

                final standalone = items
                    .where((i) => !groupedIds.contains(i.uuid))
                    .toList();
                for (var i = 0; i < standalone.length; i++) {
                  if (children.isNotEmpty || i > 0) {
                    children.add(const SizedBox(height: 8));
                  }
                  children.add(
                    _ItemTile(
                      item: standalone[i],
                      ref: ref,
                      accent: typeColor,
                      isSale: isSale,
                      availableQuantity:
                          fulfillableByItem[standalone[i].uuid],
                    ),
                  );
                }

                return Column(children: children);
              },
            ),
          ],
        ),
        if (shipments.isNotEmpty)
          FormSectionCard(
            title: isSale ? l10n.deliveriesSection : l10n.receiptsSection,
            icon: isSale
                ? Icons.local_shipping_outlined
                : Icons.move_to_inbox_outlined,
            accentColor: typeColor,
            children: [
              Column(
                children: [
                  for (var i = 0; i < shipments.length; i++) ...[
                    if (i > 0) const SizedBox(height: 8),
                    _ShipmentTile(
                      shipment: shipments[i],
                      accent: typeColor,
                      isSale: isSale,
                      dateFormat: dateFormat,
                      ref: ref,
                    ),
                  ],
                ],
              ),
            ],
          ),
        if (returns.isNotEmpty)
          FormSectionCard(
            title: l10n.returnsSection,
            icon: Icons.assignment_return_outlined,
            accentColor: AppColors.expenseColor,
            children: [
              Column(
                children: [
                  for (var i = 0; i < returns.length; i++) ...[
                    if (i > 0) const SizedBox(height: 8),
                    _ReturnTile(
                      returnView: returns[i],
                      dateFormat: dateFormat,
                      ref: ref,
                      onMutated: _refresh,
                    ),
                  ],
                ],
              ),
            ],
          ),
        FormSectionCard(
          title: l10n.sectionSummary,
          icon: Icons.receipt_long_outlined,
          accentColor: typeColor,
          children: [
            _AmountRow(label: l10n.subtotal, value: order.subtotal, ref: ref),
            if (order.discountAmount > 0)
              _AmountRow(
                label: l10n.discount,
                value: -order.discountAmount,
                ref: ref,
              ),
            _AmountRow(
              label: l10n.taxableAmount,
              value: (order.subtotal - order.discountAmount)
                  .clamp(0, double.infinity)
                  .toDouble(),
              ref: ref,
              muted: true,
            ),
            if (order.taxAmount > 0 || order.taxRate > 0)
              _AmountRow(
                label: l10n.salesTax,
                value: order.taxAmount,
                ref: ref,
                valueSuffix: order.taxRate > 0
                    ? '${AmountFormatter.formatQuantity(order.taxRate)}%'
                    : null,
              ),
            ...?(chargesAsync.asData?.value
                .where((c) => c.amount > 0)
                .map(
                  (c) => _AmountRow(
                    label: c.description,
                    value: c.amount,
                    ref: ref,
                  ),
                )),
            const Divider(height: 8),
            _AmountRow(
              label: l10n.totalAmount,
              value: order.totalAmount,
              ref: ref,
              color: typeColor,
              bold: true,
            ),
            if (returnCredit > 1e-9)
              _AmountRow(
                label: l10n.returnCredit,
                value: -returnCredit,
                ref: ref,
                color: AppColors.expenseColor,
              ),
            if (returnCredit > 1e-9)
              _AmountRow(
                label: l10n.netOrderTotal,
                value: (order.totalAmount - returnCredit)
                    .clamp(0, double.infinity)
                    .toDouble(),
                ref: ref,
                muted: true,
              ),
            _AmountRow(
              label: l10n.paid,
              value: paid,
              ref: ref,
              color: AppColors.success,
            ),
            if (cashRefunded > 1e-9)
              _AmountRow(
                label: l10n.cashRefunded,
                value: -cashRefunded,
                ref: ref,
                color: AppColors.expenseColor,
              ),
            if (balance > 1e-9)
              _AmountRow(
                label: l10n.balanceDue,
                value: balance,
                ref: ref,
                color: isSale
                    ? AppColors.receivableColor
                    : AppColors.payableColor,
                bold: true,
              ),
            if (canRefundCustomer)
              _AmountRow(
                label: l10n.payableToCustomer,
                value: payableToCustomer,
                ref: ref,
                color: AppColors.payableColor,
                bold: true,
              ),
            if (canRefundSupplier)
              _AmountRow(
                label: l10n.receivableFromSupplier,
                value: receivableFromSupplier,
                ref: ref,
                color: AppColors.receivableColor,
                bold: true,
              ),
          ],
        ),
        if (payments.isNotEmpty)
          FormSectionCard(
            title: l10n.orderPayments,
            icon: Icons.payments_outlined,
            accentColor: typeColor,
            children: [
              Column(
                children: [
                  for (var i = 0; i < payments.length; i++) ...[
                    if (i > 0) const SizedBox(height: 8),
                    _PaymentTile(
                      payment: payments[i],
                      account: payments[i].accountUuid == null
                          ? null
                          : accountsByUuid[payments[i].accountUuid!],
                      accent: typeColor,
                      isSale: isSale,
                      dateFormat: dateFormat,
                      ref: ref,
                      onTap: _busy
                          ? null
                          : () => _openPaymentActions(
                                order: order,
                                payment: payments[i],
                                account: payments[i].accountUuid == null
                                    ? null
                                    : accountsByUuid[payments[i].accountUuid!],
                              ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        FormSectionCard(
          title: l10n.relatedCosts,
          icon: Icons.outbound_outlined,
          accentColor: AppColors.expenseColor,
          trailing: TextButton.icon(
            onPressed: _busy ? null : () => _recordRelatedCost(order),
            icon: const Icon(Icons.add, size: 18),
            label: Text(l10n.addRelatedCost),
          ),
          children: [
            Text(
              l10n.relatedCostHint,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 8),
            costsAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(16),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (e, _) => Text(l10n.errorOccurred(e.toString())),
              data: (costs) {
                if (costs.isEmpty) {
                  return Text(
                    l10n.noRelatedCosts,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  );
                }
                return Column(
                  children: [
                    for (var i = 0; i < costs.length; i++) ...[
                      if (i > 0) const SizedBox(height: 8),
                      _PaymentTile(
                        payment: costs[i],
                        account: costs[i].accountUuid == null
                            ? null
                            : accountsByUuid[costs[i].accountUuid!],
                        accent: AppColors.expenseColor,
                        isSale: false,
                        dateFormat: dateFormat,
                        ref: ref,
                        onTap: _busy
                            ? null
                            : () => _deleteRelatedCost(order, costs[i]),
                      ),
                    ],
                  ],
                );
              },
            ),
          ],
        ),
      ],
    );
  }
}

class _OrderActionTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final VoidCallback onTap;

  const _OrderActionTile({
    required this.icon,
    required this.color,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          border: Border.all(color: theme.dividerColor),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                label,
                style: theme.textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
            Icon(
              Icons.chevron_right,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }
}

class _OrderHero extends StatelessWidget {
  final String typeLabel;
  final String orderNumber;
  final Color accent;
  final String amountText;
  final String paymentLabel;
  final String deliveryLabel;
  final bool isSale;
  final bool showPendingSync;

  const _OrderHero({
    required this.typeLabel,
    required this.orderNumber,
    required this.accent,
    required this.amountText,
    required this.paymentLabel,
    required this.deliveryLabel,
    required this.isSale,
    this.showPendingSync = false,
  });

  @override
  Widget build(BuildContext context) {
    final bgIcon =
        isSale ? Icons.point_of_sale_rounded : Icons.shopping_cart_outlined;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: double.infinity,
          margin: const EdgeInsets.only(bottom: 14),
          decoration: BoxDecoration(
            gradient: AppColors.getPrimaryGradient(accent),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: accent.withValues(alpha: 0.3),
                blurRadius: 16,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: Stack(
              children: [
                PositionedDirectional(
                  end: -18,
                  bottom: -22,
                  child: Icon(
                    bgIcon,
                    size: 128,
                    color: Colors.white.withValues(alpha: 0.14),
                  ),
                ),
                SizedBox(
                  width: double.infinity,
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Text(
                          typeLabel,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          orderNumber,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          amountText,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Wrap(
                          alignment: WrapAlignment.center,
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            _HeroPill(
                              icon: Icons.payments_outlined,
                              label: paymentLabel,
                            ),
                            _HeroPill(
                              icon: Icons.local_shipping_outlined,
                              label: deliveryLabel,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (showPendingSync)
          const PositionedDirectional(
            top: -6,
            end: -6,
            child: PendingSyncDetailBadge(),
          ),
      ],
    );
  }
}

class _HeroPill extends StatelessWidget {
  final IconData icon;
  final String label;

  const _HeroPill({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: Colors.white),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;
  final VoidCallback? onTap;

  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
    this.valueColor,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final row = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 20, color: theme.colorScheme.primary),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 4),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      value,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: valueColor,
                      ),
                    ),
                  ),
                  if (onTap != null)
                    Icon(
                      Icons.chevron_right,
                      size: 18,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
    );

    if (onTap == null) return row;

    return HoverBorderCard(
      accent: theme.colorScheme.primary,
      borderRadius: 12,
      fillColor: theme.colorScheme.surfaceContainerHighest
          .withValues(alpha: 0.35),
      idleBorderOpacity: theme.brightness == Brightness.dark ? 0.14 : 0.08,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      onTap: onTap,
      child: row,
    );
  }
}

class _BundleGroupTile extends StatelessWidget {
  final OrderLineGroup group;
  final List<OrderItem> components;
  final WidgetRef ref;
  final Color accent;
  final Map<String, double?> fulfillableByItem;

  const _BundleGroupTile({
    required this.group,
    required this.components,
    required this.ref,
    required this.accent,
    this.fulfillableByItem = const {},
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final listUnit = group.unitPrice;
    final discUnit = group.discountedUnitPrice ?? group.unitPrice;
    final pkgLabel = l10n.packagesProgress(
      AmountFormatter.formatQuantity(
        OrdersRepository.netDeliveredPackageQty(group),
      ),
      AmountFormatter.formatQuantity(
        OrdersRepository.netObligationPackageQty(group),
      ),
    );
    final catalogLabel = group.catalogNameSnapshot?.trim();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: accent.withValues(alpha: 0.35)),
        color: accent.withValues(alpha: 0.06),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.inventory_2_outlined, color: accent, size: 22),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      group.nameSnapshot,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (catalogLabel != null && catalogLabel.isNotEmpty)
                      Text(
                        catalogLabel,
                        style: theme.textTheme.bodySmall?.copyWith(color: muted),
                      ),
                    const SizedBox(height: 4),
                    Text(
                      pkgLabel,
                      textDirection: TextDirection.ltr,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: muted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: formatOrderAmount(ref, discUnit),
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: accent,
                          ),
                        ),
                        TextSpan(
                          text: ' /${group.unit.trim().isEmpty ? l10n.bundlePackage : group.unit.trim()}',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: muted,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    textDirection: TextDirection.ltr,
                    textAlign: TextAlign.end,
                  ),
                  if ((listUnit - discUnit).abs() > 1e-9)
                    Text(
                      formatOrderAmount(ref, listUnit),
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: muted,
                        decoration: TextDecoration.lineThrough,
                      ),
                      textDirection: TextDirection.ltr,
                      textAlign: TextAlign.end,
                    ),
                ],
              ),
            ],
          ),
          if (components.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              l10n.bundleComponents,
              style: theme.textTheme.labelMedium?.copyWith(
                color: muted,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            for (var i = 0; i < components.length; i++) ...[
              if (i > 0) const SizedBox(height: 6),
              _ItemTile(
                item: components[i],
                ref: ref,
                accent: accent,
                isSale: true,
                availableQuantity: fulfillableByItem[components[i].uuid],
                compactInBundle: true,
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _ItemTile extends StatelessWidget {
  final OrderItem item;
  final WidgetRef ref;
  final Color accent;
  final bool isSale;
  /// Captured once when detail loads; compared to open qty (not recalculated).
  final double? availableQuantity;

  /// When true, hide sell price emphasis (shown on bundle header).
  final bool compactInBundle;

  const _ItemTile({
    required this.item,
    required this.ref,
    required this.accent,
    required this.isSale,
    this.availableQuantity,
    this.compactInBundle = false,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final openQty =
        isSale ? OrdersRepository.openItemQty(item) : 0.0;
    final stockShort = isSale &&
        availableQuantity != null &&
        openQty > availableQuantity! + 1e-9;
    final warn = stockShort;
    final catalogLabel = item.catalogNameSnapshot?.trim();
    final listUnit = item.unitPrice;
    final discountedUnit = orderItemDiscountedUnitPrice(
      listUnitPrice: listUnit,
      quantity: item.quantity,
      lineDiscountAmount: item.discountAmount,
      discountedUnitPrice: item.discountedUnitPrice,
    );
    final borderColor = warn
        ? AppColors.warning.withValues(alpha: 0.45)
        : accent.withValues(alpha: 0.2);
    final fillColor = warn
        ? AppColors.warning.withValues(alpha: 0.1)
        : theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.35);

    final products =
        ref.watch(productsStreamProvider).value ?? const <Product>[];
    final categories = ref.watch(productCategoriesStreamProvider).value ??
        const <ProductCategory>[];
    final sellingProducts =
        ref.watch(sellingProductsStreamProvider).value ??
            const <SellingProduct>[];
    final byCategory = {for (final c in categories) c.uuid: c};
    final productUuid = item.productUuid?.trim();
    final product = (productUuid == null || productUuid.isEmpty)
        ? null
        : products.where((p) => p.uuid == productUuid).firstOrNull;
    final spUuid = item.sellingProductUuid?.trim();
    final sellingProduct = (spUuid == null || spUuid.isEmpty)
        ? null
        : sellingProducts.where((s) => s.uuid == spUuid).firstOrNull;
    final categoryUuid = product?.categoryUuid ?? sellingProduct?.categoryUuid;
    final category =
        categoryUuid == null ? null : byCategory[categoryUuid];

    final Widget leading;
    if (warn) {
      leading = categoryLeadingAvatar(
        color: AppColors.warning,
        icon: Icons.warning_amber_rounded,
      );
    } else if (product != null) {
      leading = productLeadingAvatar(product: product, category: category);
    } else {
      leading = categoryLeadingAvatar(
        color: parseCategoryColor(category?.color, accent),
        icon: category == null
            ? (isSale ? Icons.sell_outlined : Icons.inventory_2_outlined)
            : categoryIconData(category),
      );
    }

    VoidCallback? openLinkedEntity;
    if (product != null) {
      openLinkedEntity = () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) =>
                ProductDetailsScreen(productUuid: product.uuid),
          ),
        );
      };
    } else if (sellingProduct != null) {
      openLinkedEntity = () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => AddSellingProductScreen(
              existingUuid: sellingProduct.uuid,
            ),
          ),
        );
      };
    }

    final identity = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        leading,
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      item.productNameSnapshot,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (openLinkedEntity != null)
                    Icon(Icons.chevron_right, size: 18, color: muted),
                ],
              ),
              if (isSale &&
                  catalogLabel != null &&
                  catalogLabel.isNotEmpty) ...[
                const SizedBox(height: 1),
                Text(
                  catalogLabel,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: accent,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              const SizedBox(height: 2),
              Text(
                isSale
                    ? l10n.deliveredQtyProgress(
                        AmountFormatter.formatQuantity(
                          OrdersRepository.netDeliveredQty(item),
                        ),
                        AmountFormatter.formatQuantity(
                          OrdersRepository.netObligationQty(item),
                        ),
                      )
                    : l10n.receivedQtyProgress(
                        AmountFormatter.formatQuantity(
                          OrdersRepository.netReceivedQty(item),
                        ),
                        AmountFormatter.formatQuantity(
                          OrdersRepository.netObligationQty(item),
                        ),
                      ),
                textDirection: TextDirection.ltr,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: muted,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (stockShort && availableQuantity != null) ...[
                const SizedBox(height: 2),
                Text(
                  l10n.orderLineStockShort(
                    AmountFormatter.formatQuantity(availableQuantity!),
                  ),
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: AppColors.warning,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );

    final content = Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(child: identity),
        const SizedBox(width: 10),
        OrderLinePriceStack(
          listUnitPrice: listUnit,
          discountedUnitPrice: discountedUnit,
          quantity: item.quantity,
          accent: accent,
          ref: ref,
        ),
      ],
    );

    if (openLinkedEntity == null) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
        decoration: BoxDecoration(
          color: fillColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: borderColor),
        ),
        child: content,
      );
    }

    return HoverBorderCard(
      accent: warn ? AppColors.warning : accent,
      borderRadius: 12,
      fillColor: fillColor,
      idleBorderOpacity: theme.brightness == Brightness.dark ? 0.14 : 0.08,
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
      onTap: openLinkedEntity,
      child: content,
    );
  }
}

class _ShipmentTile extends StatelessWidget {
  final OrderShipmentView shipment;
  final Color accent;
  final bool isSale;
  final String dateFormat;
  final WidgetRef ref;

  const _ShipmentTile({
    required this.shipment,
    required this.accent,
    required this.isSale,
    required this.dateFormat,
    required this.ref,
  });

  void _openDetails(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final dateText = AppDateFormatter.formatDate(
      shipment.at,
      pattern: dateFormat,
    );
    final seqLabel = isSale &&
            shipment.deliverySeq != null &&
            shipment.deliverySeq! > 0
        ? l10n.deliverySequence(shipment.deliverySeq!)
        : null;
    final notes = shipment.notes?.trim();
    final mix = isSale &&
        shipment.hasPackageLines &&
        shipment.hasStandaloneLines;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return Container(
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: SafeArea(
            top: false,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(height: 10),
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.onSurfaceVariant
                          .withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                    child: _EventDetailHeaderCard(
                      accent: accent,
                      title: seqLabel != null
                          ? '$dateText · $seqLabel'
                          : dateText,
                      metaChips: [
                        if (mix) ...[
                          _SheetMetaChip(
                            icon: Icons.inventory_2_outlined,
                            label: l10n.deliveryLinePackage,
                          ),
                          _SheetMetaChip(
                            icon: Icons.shopping_bag_outlined,
                            label: l10n.deliveryLineIndividual,
                          ),
                        ] else if (isSale && shipment.hasPackageLines)
                          _SheetMetaChip(
                            icon: Icons.inventory_2_outlined,
                            label: l10n.deliveryLinePackage,
                          )
                        else if (isSale && shipment.hasStandaloneLines)
                          _SheetMetaChip(
                            icon: Icons.shopping_bag_outlined,
                            label: l10n.deliveryLineIndividual,
                          ),
                        if (!isSale && shipment.freightAmount > 1e-9)
                          _SheetMetaChip(
                            icon: Icons.local_shipping_outlined,
                            label:
                                '${l10n.inboundFreight}: ${formatOrderAmount(ref, shipment.freightAmount)}',
                          ),
                        if (!isSale && shipment.dutyAmount > 1e-9)
                          _SheetMetaChip(
                            icon: Icons.account_balance_outlined,
                            label:
                                '${l10n.importDuty}: ${formatOrderAmount(ref, shipment.dutyAmount)}',
                          ),
                      ],
                      notes: (notes != null && notes.isNotEmpty) ? notes : null,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          l10n.items,
                          style: theme.textTheme.labelLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        if (shipment.lines.isEmpty)
                          Text(
                            l10n.noProductsYet,
                            style: theme.textTheme.bodyMedium
                                ?.copyWith(color: muted),
                          )
                        else
                          for (var i = 0;
                              i < shipment.lines.length;
                              i++) ...[
                            if (i > 0) const SizedBox(height: 8),
                            _ShipmentLineRow(
                              line: shipment.lines[i],
                              accent: accent,
                              showKind: isSale,
                            ),
                          ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final muted = theme.colorScheme.onSurfaceVariant;
    final dateText = AppDateFormatter.formatDate(
      shipment.at,
      pattern: dateFormat,
    );
    final qtyText = AmountFormatter.formatQuantity(shipment.totalQuantity);
    final mix = isSale &&
            shipment.hasPackageLines &&
            shipment.hasStandaloneLines;
    final leadingIcon = !isSale
        ? Icons.move_to_inbox_outlined
        : mix
            ? Icons.local_shipping_outlined
            : shipment.hasPackageLines
                ? Icons.inventory_2_outlined
                : Icons.shopping_bag_outlined;

    return HoverBorderCard(
      accent: accent,
      borderRadius: 12,
      fillColor: theme.colorScheme.surfaceContainerHighest
          .withValues(alpha: 0.35),
      idleBorderOpacity: theme.brightness == Brightness.dark ? 0.14 : 0.08,
      padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
      onTap: () => _openDetails(context),
      child: Row(
        children: [
          _ShipmentLeadingIcon(
            icon: leadingIcon,
            color: accent,
            badge: shipment.isNotSynced
                ? const PendingSyncCornerBadge(iconSize: 10)
                : null,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  dateText,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  [
                    if (isSale &&
                        shipment.deliverySeq != null &&
                        shipment.deliverySeq! > 0)
                      l10n.deliverySequence(shipment.deliverySeq!),
                    mix
                        ? l10n.shipmentPackageAndIndividual(
                            shipment.packageLineCount.toString(),
                            shipment.standaloneLineCount.toString(),
                          )
                        : l10n.shipmentLineCount(
                            shipment.lines.length.toString(),
                            qtyText,
                          ),
                  ].join(' · '),
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: muted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_right, size: 20, color: muted),
        ],
      ),
    );
  }
}

class _ShipmentLeadingIcon extends StatelessWidget {
  final IconData icon;
  final Color color;
  final Widget? badge;

  const _ShipmentLeadingIcon({
    required this.icon,
    required this.color,
    this.badge,
  });

  @override
  Widget build(BuildContext context) {
    final iconBox = Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Icon(icon, size: 18, color: color),
    );
    if (badge == null) return iconBox;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        iconBox,
        Positioned(
          right: -4,
          top: -4,
          child: badge!,
        ),
      ],
    );
  }
}

class _ShipmentLineRow extends StatelessWidget {
  final OrderShipmentLineView line;
  final Color accent;
  final bool showKind;

  const _ShipmentLineRow({
    required this.line,
    required this.accent,
    required this.showKind,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final muted = theme.colorScheme.onSurfaceVariant;
    final fromPackage = showKind && line.isFromPackage;
    final kindColor = fromPackage ? accent : muted;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: kindColor.withValues(alpha: fromPackage ? 0.35 : 0.2),
        ),
      ),
      child: Row(
        children: [
          if (showKind) ...[
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: kindColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                fromPackage
                    ? Icons.inventory_2_outlined
                    : Icons.shopping_bag_outlined,
                size: 16,
                color: kindColor,
              ),
            ),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  line.productName,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (showKind) ...[
                  const SizedBox(height: 2),
                  Text(
                    fromPackage
                        ? [
                            l10n.deliveryLinePackage,
                            if (line.packageQty != null)
                              AmountFormatter.formatQuantity(line.packageQty!),
                          ].join(' · ')
                        : l10n.deliveryLineIndividual,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: kindColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            [
              AmountFormatter.formatQuantity(line.quantity),
              if (line.unit.trim().isNotEmpty) line.unit,
            ].join(' '),
            style: theme.textTheme.labelLarge?.copyWith(
              color: accent,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _ReturnTile extends StatelessWidget {
  final OrderReturnView returnView;
  final String dateFormat;
  final WidgetRef ref;
  final VoidCallback? onMutated;

  const _ReturnTile({
    required this.returnView,
    required this.dateFormat,
    required this.ref,
    this.onMutated,
  });

  void _toastAfterSheetClosed(
    BuildContext context,
    BuildContext sheetContext,
    void Function() showToast,
  ) {
    // SnackBars bind to the page Scaffold and sit under the modal sheet.
    if (sheetContext.mounted) {
      Navigator.pop(sheetContext);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!context.mounted) return;
      showToast();
    });
  }

  bool get _canAdjustDamaged => returnView.lines.any(
        (l) => l.batchUuid != null && l.batchUuid!.trim().isNotEmpty,
      );

  Future<void> _openDamagedSheet(BuildContext context) async {
    final changed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (context) => _ReturnDamagedSheet(returnView: returnView),
    );
    if (changed == true) onMutated?.call();
  }

  Future<void> _claimReplacement(
    BuildContext context,
    BuildContext sheetContext, {
    required double credit,
  }) async {
    final l10n = AppLocalizations.of(context)!;
    final repo = ref.read(ordersRepositoryProvider);
    if (!context.mounted) return;

    final accent = returnView.isSale
        ? AppColors.payableColor
        : AppColors.receivableColor;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => _ClaimConfirmDialog(
        credit: credit,
        amountText: formatOrderAmount(ref, credit),
        accent: accent,
      ),
    );
    if (confirmed != true || !context.mounted) return;

    try {
      if (returnView.isSale) {
        await repo.claimSaleReturn(returnView.uuid);
      } else {
        await repo.claimPurchaseReturn(returnView.uuid);
      }
      if (!context.mounted) return;
      onMutated?.call();
      _toastAfterSheetClosed(
        context,
        sheetContext,
        () => ToastUtils.showSuccessToast(
          context,
          ref,
          l10n.returnClaimedSuccess,
        ),
      );
    } on ClaimReturnBlockedException {
      if (!context.mounted) return;
      _toastAfterSheetClosed(
        context,
        sheetContext,
        () => ToastUtils.showErrorToast(
          context,
          ref,
          l10n.returnClaimBlockedPending,
        ),
      );
    } catch (e) {
      if (!context.mounted) return;
      _toastAfterSheetClosed(
        context,
        sheetContext,
        () => ToastUtils.showErrorToast(
          context,
          ref,
          l10n.errorOccurred(e.toString()),
        ),
      );
    }
  }

  void _openDetails(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final dateText = AppDateFormatter.formatDate(
      returnView.at,
      pattern: dateFormat,
    );
    final dispositionColor = returnView.isClaimed
        ? AppColors.payableColor
        : AppColors.info;
    final dispositionLabel = returnView.isClaimed
        ? l10n.returnDispositionClaimed
        : l10n.returnDispositionReplacement;
    final seqLabel = returnView.returnSeq != null && returnView.returnSeq! > 0
        ? l10n.deliverySequence(returnView.returnSeq!)
        : returnView.returnNumber;
    final notes = returnView.notes?.trim();
    final showCredit =
        returnView.isClaimed && returnView.creditAmount > 1e-9;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return Container(
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: SafeArea(
            top: false,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(height: 10),
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.onSurfaceVariant
                          .withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                    child: _EventDetailHeaderCard(
                      accent: dispositionColor,
                      title: '$dateText · $seqLabel',
                      heroAmount: showCredit
                          ? formatOrderAmount(ref, returnView.creditAmount)
                          : null,
                      heroAmountLabel: showCredit ? l10n.returnCredit : null,
                      metaChips: [
                        _SheetMetaChip(
                          icon: returnView.isClaimed
                              ? Icons.paid_outlined
                              : Icons.replay_outlined,
                          label: dispositionLabel,
                        ),
                        if (returnView.hasPackageLines)
                          _SheetMetaChip(
                            icon: Icons.inventory_2_outlined,
                            label: l10n.deliveryLinePackage,
                          ),
                        if (returnView.hasStandaloneLines)
                          _SheetMetaChip(
                            icon: Icons.shopping_bag_outlined,
                            label: l10n.deliveryLineIndividual,
                          ),
                      ],
                      notes: (notes != null && notes.isNotEmpty) ? notes : null,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          l10n.items,
                          style: theme.textTheme.labelLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        if (returnView.lines.isEmpty)
                          Text(
                            l10n.noProductsYet,
                            style: theme.textTheme.bodyMedium
                                ?.copyWith(color: muted),
                          )
                        else
                          for (var i = 0;
                              i < returnView.lines.length;
                              i++) ...[
                            if (i > 0) const SizedBox(height: 8),
                            _ShipmentLineRow(
                              line: returnView.lines[i].toShipmentLine(),
                              accent: dispositionColor,
                              showKind: true,
                            ),
                            if ((returnView.lines[i].batchLabel ?? '')
                                .trim()
                                .isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Padding(
                                padding:
                                    const EdgeInsetsDirectional.only(start: 12),
                                child: ExclusiveAwareBatchLabel(
                                  text: returnView.lines[i].batchLabel!.trim(),
                                  exclusive: isExclusiveBatchLabel(
                                    returnView.lines[i].batchLabel,
                                    ref
                                        .watch(operatingDefaultsProvider)
                                        .exclusiveBatchLabelKeys,
                                  ),
                                ),
                              ),
                            ],
                            if (returnView.lines[i].hasDamaged) ...[
                              const SizedBox(height: 4),
                              Padding(
                                padding:
                                    const EdgeInsetsDirectional.only(start: 12),
                                child: Text(
                                  '${l10n.damagedQuantityLabel}: '
                                  '${AmountFormatter.formatQuantity(returnView.lines[i].damagedQuantity)}'
                                  ' · ${l10n.sellableReturnQuantity}: '
                                  '${AmountFormatter.formatQuantity(returnView.lines[i].sellableQuantity)}',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: AppColors.warning,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        // Upgrade replacement → claimed when open qty still covers it
                        // (sale: open to deliver; purchase: open to receive).
                        if (!returnView.isClaimed) ...[
                          const SizedBox(height: 12),
                          FutureBuilder<({bool canClaim, double credit})>(
                            future: ref
                                .read(ordersRepositoryProvider)
                                .previewClaimReturnEligibility(
                                  returnView.uuid,
                                ),
                            builder: (context, snap) {
                              final canClaim =
                                  snap.data?.canClaim ?? false;
                              final credit = snap.data?.credit ?? 0.0;
                              final loading = snap.connectionState !=
                                  ConnectionState.done;
                              return _SheetActionTile(
                                icon: Icons.paid_outlined,
                                color: returnView.isSale
                                    ? AppColors.payableColor
                                    : AppColors.receivableColor,
                                title: canClaim
                                    ? l10n.markReturnAsClaimed
                                    : l10n.markReturnAsClaimedUnavailable,
                                subtitle: loading
                                    ? null
                                    : (canClaim
                                        ? l10n.markReturnAsClaimedHint
                                        : l10n.returnClaimBlockedPending),
                                enabled: !loading && canClaim,
                                onTap: () => _claimReplacement(
                                  context,
                                  sheetContext,
                                  credit: credit,
                                ),
                              );
                            },
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final muted = theme.colorScheme.onSurfaceVariant;
    final dateText = AppDateFormatter.formatDate(
      returnView.at,
      pattern: dateFormat,
    );
    final qtyText = AmountFormatter.formatQuantity(returnView.totalQuantity);
    final mix =
        returnView.hasPackageLines && returnView.hasStandaloneLines;
    final dispositionColor = returnView.isClaimed
        ? AppColors.payableColor
        : AppColors.info;
    final dispositionLabel = returnView.isClaimed
        ? l10n.returnDispositionClaimed
        : l10n.returnDispositionReplacement;
    final leadingIcon = returnView.isClaimed
        ? Icons.paid_outlined
        : Icons.replay_outlined;

    final hasDamaged =
        returnView.lines.any((l) => l.hasDamaged);
    final damagedTotal = returnView.lines.fold<double>(
      0,
      (s, l) => s + l.damagedQuantity,
    );

    return HoverBorderCard(
      accent: dispositionColor,
      borderRadius: 12,
      fillColor: theme.colorScheme.surfaceContainerHighest
          .withValues(alpha: 0.35),
      idleBorderOpacity: theme.brightness == Brightness.dark ? 0.14 : 0.08,
      padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
      onTap: () => _openDetails(context),
      child: Row(
        children: [
          _ShipmentLeadingIcon(
            icon: leadingIcon,
            color: dispositionColor,
            badge: returnView.isNotSynced
                ? const PendingSyncCornerBadge(iconSize: 10)
                : null,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        dateText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      dispositionLabel,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: dispositionColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  [
                    if (returnView.returnSeq != null &&
                        returnView.returnSeq! > 0)
                      l10n.deliverySequence(returnView.returnSeq!),
                    mix
                        ? l10n.shipmentPackageAndIndividual(
                            returnView.packageLineCount.toString(),
                            returnView.standaloneLineCount.toString(),
                          )
                        : l10n.shipmentLineCount(
                            returnView.lines.length.toString(),
                            qtyText,
                          ),
                    if (hasDamaged)
                      '${l10n.damagedQuantityLabel} '
                      '${AmountFormatter.formatQuantity(damagedTotal)}',
                  ].join(' · '),
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: hasDamaged ? AppColors.warning : muted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          if (returnView.isClaimed && returnView.creditAmount > 1e-9)
            Text(
              formatOrderAmount(ref, returnView.creditAmount),
              style: theme.textTheme.labelLarge?.copyWith(
                color: dispositionColor,
                fontWeight: FontWeight.w700,
              ),
            ),
          if (_canAdjustDamaged)
            IconButton(
              tooltip: l10n.markDamagedStock,
              onPressed: () => _openDamagedSheet(context),
              icon: const Icon(
                Icons.report_gmailerrorred_outlined,
                color: AppColors.warning,
              ),
              visualDensity: VisualDensity.compact,
            ),
          Icon(Icons.chevron_right, size: 20, color: muted),
        ],
      ),
    );
  }
}

class _ReturnDamagedSheet extends ConsumerStatefulWidget {
  final OrderReturnView returnView;

  const _ReturnDamagedSheet({required this.returnView});

  @override
  ConsumerState<_ReturnDamagedSheet> createState() =>
      _ReturnDamagedSheetState();
}

class _ReturnDamagedSheetState extends ConsumerState<_ReturnDamagedSheet> {
  final Map<String, TextEditingController> _qtyByLine = {};
  final Map<String, double> _seedQtyByLine = {};
  bool _markMode = true;
  bool _saving = false;

  List<OrderReturnLineView> get _lines => widget.returnView.lines
      .where((l) => l.batchUuid != null && l.batchUuid!.trim().isNotEmpty)
      .toList();

  bool get _canMark => _lines.any((l) => l.sellableQuantity > 1e-9);
  bool get _canReduce => _lines.any((l) => l.damagedQuantity > 1e-9);

  @override
  void initState() {
    super.initState();
    _markMode = _canMark || !_canReduce;
    for (final line in _lines) {
      _qtyByLine[line.uuid] = TextEditingController();
      _seedQtyByLine[line.uuid] = 0;
    }
  }

  @override
  void dispose() {
    for (final c in _qtyByLine.values) {
      c.dispose();
    }
    super.dispose();
  }

  double _maxForLine(OrderReturnLineView line) =>
      _markMode ? line.sellableQuantity : line.damagedQuantity;

  double _parse(TextEditingController c) =>
      double.tryParse(c.text.trim()) ?? 0;

  bool _isQtyDirty(String lineUuid) {
    final qty = _parse(_qtyByLine[lineUuid]!);
    final seed = _seedQtyByLine[lineUuid] ?? 0;
    return (qty - seed).abs() > 1e-9;
  }

  void _setMode(bool mark) {
    if (_markMode == mark) return;
    setState(() {
      _markMode = mark;
      for (final line in _lines) {
        _qtyByLine[line.uuid]!.text = '';
        _seedQtyByLine[line.uuid] = 0;
      }
    });
  }

  void _setQty(String lineUuid, double next, double max) {
    final clamped = next.clamp(0, max).toDouble();
    _qtyByLine[lineUuid]!.text =
        clamped <= 0 ? '' : AmountFormatter.formatQuantity(clamped);
    setState(() {});
  }

  void _nudgeQty(String lineUuid, double delta, double max) {
    final current = _parse(_qtyByLine[lineUuid]!);
    _setQty(lineUuid, current + delta, max);
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context)!;
    final repo = ref.read(ordersRepositoryProvider);
    final ops = <Future<void> Function()>[];

    for (final line in _lines) {
      final qty = _parse(_qtyByLine[line.uuid]!);
      if (qty <= 1e-9) continue;
      final max = _maxForLine(line);
      if (qty > max + 1e-9) {
        ToastUtils.showErrorToast(
          context,
          ref,
          l10n.errorOccurred(
            '${line.productName}: ${_markMode ? l10n.enterDamagedQuantity : l10n.enterReduceDamagedQuantity}',
          ),
        );
        return;
      }
      final id = line.uuid;
      if (_markMode) {
        ops.add(() => repo.markReturnLineDamaged(
              returnItemUuid: id,
              quantity: qty,
            ));
      } else {
        ops.add(() => repo.reduceReturnLineDamaged(
              returnItemUuid: id,
              quantity: qty,
            ));
      }
    }

    if (ops.isEmpty) {
      Navigator.pop(context, false);
      return;
    }

    setState(() => _saving = true);
    try {
      for (final op in ops) {
        await op();
      }
      if (!mounted) return;
      ToastUtils.showSuccessToast(context, ref, l10n.damagedStockUpdated);
      Navigator.pop(context, true);
    } on ReturnDamagedLockedException {
      if (!mounted) return;
      ToastUtils.showErrorToast(context, ref, l10n.damagedStockLocked);
    } catch (e) {
      if (!mounted) return;
      ToastUtils.showErrorToast(context, ref, l10n.errorOccurred(e.toString()));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _buildLineCard({
    required OrderReturnLineView line,
    required Color accent,
    required Color muted,
    required AppLocalizations l10n,
    required ThemeData theme,
  }) {
    final max = _maxForLine(line);
    final controller = _qtyByLine[line.uuid]!;
    final qty = _parse(controller);
    final available = max > 1e-9;
    final dirty = _isQtyDirty(line.uuid);
    final previewDamaged = _markMode
        ? (line.damagedQuantity + qty)
            .clamp(0, line.quantity)
            .toDouble()
        : (line.damagedQuantity - qty)
            .clamp(0, line.quantity)
            .toDouble();
    final progress = l10n.damagedQtyProgress(
      AmountFormatter.formatQuantity(previewDamaged),
      AmountFormatter.formatQuantity(line.quantity),
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
        decoration: BoxDecoration(
          color: accent.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: muted.withValues(alpha: 0.35)),
        ),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                width: 3,
                decoration: BoxDecoration(
                  color: muted.withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text.rich(
                            TextSpan(
                              children: [
                                TextSpan(
                                  text: line.productName,
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w600,
                                    color: theme.colorScheme.onSurface,
                                  ),
                                ),
                                TextSpan(
                                  text: line.isFromPackage
                                      ? '  ${[
                                          l10n.deliveryLinePackage,
                                          if (line.packageQty != null)
                                            AmountFormatter.formatQuantity(
                                              line.packageQty!,
                                            ),
                                        ].join(' · ')}'
                                      : '  ${l10n.deliveryLineIndividual}',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: muted,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 11,
                                    height: 1.2,
                                  ),
                                ),
                              ],
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            progress,
                            textDirection: TextDirection.ltr,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: dirty ? accent : muted,
                              fontWeight:
                                  dirty ? FontWeight.w800 : FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surface
                            .withValues(alpha: 0.85),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: theme.dividerColor.withValues(alpha: 0.4),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            onPressed: !available || qty <= 0
                                ? null
                                : () => _nudgeQty(line.uuid, -1, max),
                            visualDensity: VisualDensity.compact,
                            constraints: const BoxConstraints(
                              minWidth: 36,
                              minHeight: 40,
                            ),
                            icon: const Icon(Icons.remove, size: 18),
                          ),
                          SizedBox(
                            width: 56,
                            child: LtrNumberField(
                              controller: controller,
                              enabled: available,
                              textAlign: TextAlign.center,
                              decoration: const InputDecoration(
                                isDense: true,
                                border: InputBorder.none,
                                enabledBorder: InputBorder.none,
                                focusedBorder: InputBorder.none,
                                filled: false,
                                contentPadding:
                                    EdgeInsets.symmetric(vertical: 8),
                                hintText: '0',
                              ),
                              onChanged: (_) {
                                final parsed = double.tryParse(
                                  controller.text.trim(),
                                );
                                if (parsed != null &&
                                    parsed > max + 1e-9) {
                                  _setQty(line.uuid, max, max);
                                } else {
                                  setState(() {});
                                }
                              },
                            ),
                          ),
                          IconButton(
                            onPressed: !available || qty + 1e-9 >= max
                                ? null
                                : () => _nudgeQty(line.uuid, 1, max),
                            visualDensity: VisualDensity.compact,
                            constraints: const BoxConstraints(
                              minWidth: 36,
                              minHeight: 40,
                            ),
                            icon: const Icon(Icons.add, size: 18),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    final accent = AppColors.warning;
    final lines = _lines;
    final seqLabel =
        widget.returnView.returnSeq != null && widget.returnView.returnSeq! > 0
            ? l10n.deliverySequence(widget.returnView.returnSeq!)
            : widget.returnView.returnNumber;
    final showModeToggle = _canMark && _canReduce;

    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                l10n.returnDamagedStockTitle,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                seqLabel,
                style: theme.textTheme.titleSmall?.copyWith(
                  color: muted,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                l10n.returnDamagedStockHint,
                style: theme.textTheme.bodySmall?.copyWith(color: muted),
              ),
              if (showModeToggle) ...[
                const SizedBox(height: 12),
                SegmentedButton<bool>(
                  segments: [
                    ButtonSegment<bool>(
                      value: true,
                      label: Text(l10n.markDamagedStock),
                      icon: const Icon(Icons.report_gmailerrorred_outlined),
                    ),
                    ButtonSegment<bool>(
                      value: false,
                      label: Text(l10n.reduceDamagedStock),
                      icon: const Icon(Icons.undo_rounded),
                    ),
                  ],
                  selected: {_markMode},
                  onSelectionChanged: (s) => _setMode(s.first),
                ),
              ],
              const SizedBox(height: 12),
              if (lines.isEmpty)
                Text(
                  l10n.noDamagedStockLines,
                  style: theme.textTheme.bodyMedium,
                )
              else
                for (final line in lines)
                  _buildLineCard(
                    line: line,
                    accent: accent,
                    muted: muted,
                    l10n: l10n,
                    theme: theme,
                  ),
              const SizedBox(height: 8),
              FilledButton.icon(
                onPressed: _saving || lines.isEmpty ? null : _save,
                icon: _saving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.check_rounded),
                label: Text(l10n.save),
                style: FilledButton.styleFrom(
                  backgroundColor: accent,
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(48),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PaymentTile extends StatelessWidget {
  final Transaction payment;
  final Account? account;
  final Color accent;
  final bool isSale;
  final String dateFormat;
  final WidgetRef ref;
  final VoidCallback? onTap;

  const _PaymentTile({
    required this.payment,
    required this.account,
    required this.accent,
    required this.isSale,
    required this.dateFormat,
    required this.ref,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final muted = theme.colorScheme.onSurfaceVariant;
    final isRefund = isSale
        ? payment.type == 'CASH_OUT'
        : payment.type == 'CASH_IN';
    final amountColor = isRefund
        ? AppColors.payableColor
        : (isSale ? AppColors.incomeColor : AppColors.expenseColor);
    final desc = payment.description?.trim();
    final title = (desc != null && desc.isNotEmpty)
        ? desc
        : (isRefund
            ? l10n.recordCustomerRefund
            : (isSale ? l10n.collectPayment : l10n.payToSupplier));
    final dateText = AppDateFormatter.formatDate(
      payment.date,
      pattern: dateFormat,
    );
    final amountText =
        '${isRefund ? '\u200E-' : (isSale ? '\u200E+' : '\u200E-')} ${formatOrderAmount(ref, payment.amount)}';
    final amountFontSize =
        AmountFormatter.getFontSize(payment.amount).clamp(14.0, 22.0);

    final card = HoverBorderCard(
      accent: amountColor,
      borderRadius: 16,
      fillColor: theme.cardColor,
      idleBorderOpacity: theme.brightness == Brightness.dark ? 0.14 : 0.08,
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 14),
      onTap: onTap,
      child: Row(
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: amountColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: amountColor.withValues(alpha: 0.3),
                  ),
                ),
                child: Icon(
                  isRefund
                      ? Icons.outbox_outlined
                      : (isSale
                          ? Icons.call_received_rounded
                          : Icons.call_made_rounded),
                  color: amountColor,
                  size: 22,
                ),
              ),
              if (payment.isNotSynced == true)
                const Positioned(
                  right: -3,
                  bottom: -3,
                  child: PendingSyncCornerBadge(iconSize: 11),
                ),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  dateText,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: muted,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            amountText,
            style: theme.textTheme.titleMedium?.copyWith(
              color: amountColor,
              fontWeight: FontWeight.bold,
              fontSize: amountFontSize,
            ),
          ),
        ],
      ),
    );

    if (account == null) return card;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        card,
        PositionedDirectional(
          end: -6,
          bottom: -5,
          child: Tooltip(
            message: account!.name,
            child: CornerBadgeContainer(
              accentColor: TransferAccountBox.accentColorFor(account!, theme),
              padding: const EdgeInsets.all(4),
              child: Icon(
                TransferAccountBox.iconForAccount(account),
                size: 11,
                color: TransferAccountBox.accentColorFor(account!, theme),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _AmountRow extends StatelessWidget {
  final String label;
  final double value;
  final WidgetRef ref;
  final Color? color;
  final bool bold;
  final bool muted;
  final String? valueSuffix;

  const _AmountRow({
    required this.label,
    required this.value,
    required this.ref,
    this.color,
    this.bold = false,
    this.muted = false,
    this.valueSuffix,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = (muted
            ? theme.textTheme.bodyMedium
            : theme.textTheme.bodyLarge)
        ?.copyWith(
      color: color ??
          (muted ? theme.colorScheme.onSurfaceVariant : null),
      fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
    );
    final suffix = valueSuffix?.trim();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: style),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (suffix != null && suffix.isNotEmpty) ...[
                Text(
                  suffix,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(width: 6),
              ],
              Text(formatOrderAmount(ref, value), style: style),
            ],
          ),
        ],
      ),
    );
  }
}

class _EventDetailHeaderCard extends StatelessWidget {
  final Color accent;
  final String title;
  final List<Widget> metaChips;
  final String? notes;
  final String? heroAmount;
  final String? heroAmountLabel;

  const _EventDetailHeaderCard({
    required this.accent,
    required this.title,
    this.metaChips = const [],
    this.notes,
    this.heroAmount,
    this.heroAmountLabel,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // Darken accent so white title/chips stay readable on bright hues (amber/cyan).
    final deep = Color.lerp(accent, Colors.black, 0.34)!;
    final deeper = Color.lerp(accent, Colors.black, 0.48)!;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [deep, deeper],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: deep.withValues(alpha: 0.32),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: theme.textTheme.headlineSmall?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              height: 1.1,
            ),
          ),
          if (heroAmount != null) ...[
            const SizedBox(height: 10),
            if (heroAmountLabel != null)
              Text(
                heroAmountLabel!,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: Colors.white.withValues(alpha: 0.78),
                  fontWeight: FontWeight.w600,
                ),
              ),
            Text(
              heroAmount!,
              style: theme.textTheme.titleLarge?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
          if (metaChips.isNotEmpty) ...[
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: metaChips,
            ),
          ],
          if (notes != null && notes!.trim().isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              notes!.trim(),
              maxLines: 4,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: Colors.white.withValues(alpha: 0.92),
                height: 1.35,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SheetMetaChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _SheetMetaChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.28)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: Colors.white),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SheetActionTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;
  final bool enabled;

  const _SheetActionTile({
    required this.icon,
    required this.color,
    required this.title,
    this.subtitle,
    required this.onTap,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final effective = enabled ? color : muted;
    final fillAlpha = enabled ? 0.08 : 0.05;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Material(
        color: effective.withValues(alpha: fillAlpha),
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: enabled ? onTap : null,
          borderRadius: BorderRadius.circular(14),
          child: Opacity(
            opacity: enabled ? 1 : 0.72,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: effective.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(12),
                      border: enabled
                          ? null
                          : Border.all(color: muted.withValues(alpha: 0.35)),
                    ),
                    child: Icon(
                      enabled ? icon : Icons.block,
                      color: effective,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: !enabled
                                ? muted
                                : (color == AppColors.error
                                    ? AppColors.error
                                    : null),
                          ),
                        ),
                        if (subtitle != null) ...[
                          const SizedBox(height: 2),
                          Text(
                            subtitle!,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: enabled
                                  ? muted
                                  : AppColors.warning.withValues(alpha: 0.95),
                              fontWeight:
                                  enabled ? FontWeight.w400 : FontWeight.w600,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  Icon(
                    enabled ? Icons.chevron_right : Icons.lock_outline,
                    color: muted,
                    size: 20,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ClaimConfirmDialog extends StatelessWidget {
  final double credit;
  final String amountText;
  final Color accent;

  const _ClaimConfirmDialog({
    required this.credit,
    required this.amountText,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    return AlertDialog(
      title: Text(
        l10n.confirmClaimedReturnTitle,
        textAlign: TextAlign.center,
        style: theme.textTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w800,
        ),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            l10n.returnCredit,
            textAlign: TextAlign.center,
            style: theme.textTheme.labelLarge?.copyWith(
              color: muted,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.3,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            amountText,
            textAlign: TextAlign.center,
            textDirection: TextDirection.ltr,
            style: theme.textTheme.headlineMedium?.copyWith(
              color: accent,
              fontWeight: FontWeight.w800,
              height: 1.1,
              fontSize:
                  AmountFormatter.getFontSize(credit).clamp(28.0, 40.0),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            l10n.confirmClaimedReturnDetails,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: muted,
              height: 1.4,
            ),
          ),
        ],
      ),
      actionsAlignment: MainAxisAlignment.spaceBetween,
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          style: FilledButton.styleFrom(backgroundColor: accent),
          child: Text(l10n.confirmClaimedReturnAction),
        ),
      ],
    );
  }
}

class _PaymentResult {
  final double amount;
  final String accountUuid;
  final DateTime date;
  final String? description;

  const _PaymentResult(
    this.amount,
    this.accountUuid,
    this.date,
    this.description,
  );
}

class _PaymentDialog extends ConsumerStatefulWidget {
  final String title;
  final double initialAmount;
  final double maxAmount;
  final String? initialAccountUuid;
  final DateTime? initialDate;
  final String? initialDescription;

  const _PaymentDialog({
    required this.title,
    required this.initialAmount,
    required this.maxAmount,
    this.initialAccountUuid,
    this.initialDate,
    this.initialDescription,
  });

  @override
  ConsumerState<_PaymentDialog> createState() => _PaymentDialogState();
}

class _PaymentDialogState extends ConsumerState<_PaymentDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amountController;
  late final TextEditingController _descriptionController;
  String? _accountUuid;
  late DateTime _date;
  late final int _decimalPlaces;
  /// Exact remaining balance (unrounded) — used when snapping a full payment.
  late final double _exactMaxAmount;
  /// Currency-rounded remaining for display / validation.
  late final double _displayMaxAmount;

  @override
  void initState() {
    super.initState();
    _decimalPlaces = ref.read(currencyDecimalPlacesProvider);
    _exactMaxAmount = widget.maxAmount.isFinite
        ? widget.maxAmount.clamp(0, double.infinity).toDouble()
        : 0;
    _displayMaxAmount = AmountFormatter.roundToDecimals(
      _exactMaxAmount,
      _decimalPlaces,
    );
    final snappedInitial = AmountFormatter.snapToRemainingIfRoundedEqual(
      widget.initialAmount,
      _exactMaxAmount,
      decimalPlaces: _decimalPlaces,
    );
    final displayInitial = AmountFormatter.roundToDecimals(
      snappedInitial,
      _decimalPlaces,
    );
    _amountController = TextEditingController(
      text: displayInitial.toStringAsFixed(_decimalPlaces),
    );
    _descriptionController = TextEditingController(
      text: widget.initialDescription?.trim() ?? '',
    );
    _accountUuid = widget.initialAccountUuid;
    _date = widget.initialDate ?? DateTime.now();
  }

  @override
  void dispose() {
    _amountController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked == null || !mounted) return;
    setState(() => _date = picked);
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    if (_accountUuid == null) return;
    final parsed = double.tryParse(_amountController.text.trim());
    if (parsed == null) return;
    // Full settlement: if rounded input equals rounded remaining, store the
    // exact remaining so the payment never exceeds the raw balance.
    final amount = AmountFormatter.snapToRemainingIfRoundedEqual(
      parsed,
      _exactMaxAmount,
      decimalPlaces: _decimalPlaces,
    );
    if (amount <= 0) return;
    final desc = _descriptionController.text.trim();
    Navigator.pop(
      context,
      _PaymentResult(
        amount,
        _accountUuid!,
        _date,
        desc.isEmpty ? null : desc,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final accounts = ref.watch(accountsStreamProvider).value ?? const <Account>[];
    final dateFormat = ref.watch(userProfileProvider).dateFormat;
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final affix = AmountFormatter.currencyAffix(
      ref.watch(currencySymbolProvider),
      isRtl: isRtl,
    );
    final maxLabel = formatOrderAmount(ref, _displayMaxAmount);

    return AlertDialog(
      title: Text(widget.title),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              LtrNumberField(
                controller: _amountController,
                autofocus: true,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: ltrDecimalInputFormatters,
                decoration: InputDecoration(
                  labelText: l10n.amount,
                  prefixText: affix.prefixText,
                  suffixText: affix.suffixText,
                  helperText: l10n.paymentExceedsBalance(maxLabel),
                ),
                validator: (value) {
                  final number = double.tryParse(value?.trim() ?? '');
                  if (number == null || number <= 0) {
                    return l10n.amountGreaterThanZero;
                  }
                  final rounded = AmountFormatter.roundToDecimals(
                    number,
                    _decimalPlaces,
                  );
                  if (rounded > _displayMaxAmount + 1e-9) {
                    return l10n.paymentExceedsBalance(maxLabel);
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              AccountPickerField(
                selectedAccount: accounts
                    .where((a) => a.uuid == _accountUuid)
                    .firstOrNull,
                label: l10n.selectAccount,
                onChanged: (account) =>
                    setState(() => _accountUuid = account?.uuid),
              ),
              const SizedBox(height: 12),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.event_outlined),
                title: Text(l10n.date),
                subtitle: Text(
                  AppDateFormatter.formatDate(_date, pattern: dateFormat),
                ),
                trailing: const Icon(Icons.edit_outlined, size: 18),
                onTap: _pickDate,
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _descriptionController,
                maxLines: 3,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  labelText: l10n.description,
                  alignLabelWithHint: true,
                  hintText: l10n.notesLabel,
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.cancel),
        ),
        FilledButton(onPressed: _submit, child: Text(l10n.save)),
      ],
    );
  }
}

class _ShipmentQtyResult {
  final List<
      ({
        String orderItemUuid,
        double quantity,
        String? batchLabel,
        DateTime? expiryDate,
      })> lines;
  final List<({String groupUuid, double packageQty})> packages;
  final double freight;
  final double duty;

  const _ShipmentQtyResult({
    required this.lines,
    this.packages = const [],
    this.freight = 0,
    this.duty = 0,
  });

  bool get hasWork => lines.isNotEmpty || packages.isNotEmpty;
}

class _ShipmentQtySheet extends ConsumerStatefulWidget {
  final Order order;
  final List<OrderItem> items;
  final List<OrderLineGroup> groups;
  /// Resolved once when the sheet opens; compared to deliver qty edits.
  final Map<String, double?> availableByItem;

  const _ShipmentQtySheet({
    required this.order,
    required this.items,
    this.groups = const [],
    this.availableByItem = const {},
  });

  @override
  ConsumerState<_ShipmentQtySheet> createState() => _ShipmentQtySheetState();
}

class _ShipmentQtySheetState extends ConsumerState<_ShipmentQtySheet> {
  late final Map<String, TextEditingController> _qtyByItem;
  late final Map<String, TextEditingController> _pkgByGroup;
  late final Map<String, TextEditingController> _batchByItem;
  late final Map<String, DateTime?> _expiryByItem;
  final _freight = TextEditingController();
  final _duty = TextEditingController();

  bool get _isSale => widget.order.orderType == orderTypeSale;

  @override
  void initState() {
    super.initState();
    _qtyByItem = {};
    _pkgByGroup = {};
    _batchByItem = {};
    _expiryByItem = {};
    final groupedItemIds = <String>{};
    if (_isSale) {
      for (final g in widget.groups) {
        final open = OrdersRepository.openPackageQty(g);
        if (open <= 1e-9) continue;
        _pkgByGroup[g.uuid] = TextEditingController(
          text: AmountFormatter.formatQuantity(open),
        );
        for (final item in widget.items) {
          if (item.groupUuid == g.uuid) groupedItemIds.add(item.uuid);
        }
      }
    }
    for (final item in widget.items) {
      if (_isSale && groupedItemIds.contains(item.uuid)) continue;
      final open = _isSale
          ? OrdersRepository.openItemQty(item)
          : OrdersRepository.openToReceiveQty(item);
      if (open <= 1e-9) continue;
      // Purchases skip non-product lines in receive; sales include all open.
      if (!_isSale &&
          (item.productUuid == null || item.productUuid!.trim().isEmpty)) {
        continue;
      }
      _qtyByItem[item.uuid] = TextEditingController(
        text: AmountFormatter.formatQuantity(open),
      );
      if (!_isSale) {
        _batchByItem[item.uuid] = TextEditingController();
        _expiryByItem[item.uuid] = null;
      }
    }
  }

  @override
  void dispose() {
    for (final c in _qtyByItem.values) {
      c.dispose();
    }
    for (final c in _pkgByGroup.values) {
      c.dispose();
    }
    for (final c in _batchByItem.values) {
      c.dispose();
    }
    _freight.dispose();
    _duty.dispose();
    super.dispose();
  }

  double _openQty(OrderItem item) {
    if (_isSale) return OrdersRepository.openItemQty(item);
    return OrdersRepository.openToReceiveQty(item);
  }

  void _setQty(String itemUuid, double qty, double open) {
    final clamped = qty.clamp(0, open).toDouble();
    _qtyByItem[itemUuid]?.text = clamped <= 0
        ? ''
        : AmountFormatter.formatQuantity(clamped);
    setState(() {});
  }

  void _nudgeQty(String itemUuid, double delta, double open) {
    final current =
        double.tryParse(_qtyByItem[itemUuid]?.text.trim() ?? '') ?? 0;
    _setQty(itemUuid, current + delta, open);
  }

  Future<void> _pickExpiry(String itemUuid) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _expiryByItem[itemUuid] ?? now,
      firstDate: DateTime(2000),
      lastDate: DateTime(now.year + 30),
    );
    if (picked == null) return;
    setState(() => _expiryByItem[itemUuid] = picked);
  }

  Future<void> _pickReceiveBatchLabel(OrderItem item) async {
    final l10n = AppLocalizations.of(context)!;
    final productUuid = item.productUuid?.trim() ?? '';
    final repo = ref.read(inventoryRepositoryProvider);
    final labels = productUuid.isEmpty
        ? await repo.allDistinctBatchLabels()
        : await repo.distinctBatchLabels(productUuid);
    if (!mounted) return;
    final exclusive =
        ref.read(operatingDefaultsProvider).exclusiveBatchLabels;
    final filtered = labels
        .where((l) => !ReturnBatchLabels.isDamagedLabel(l))
        .toList();
    final picked = await showBatchLabelPickerSheet(
      context: context,
      labels: filtered,
      exclusiveLabels: exclusive,
      title: l10n.selectBatch,
      subtitle: l10n.lotBatchOnReceive,
      allowCustom: true,
      customLabelHint: l10n.addExclusiveBatchLabelCustom,
    );
    if (picked == null || !mounted) return;
    final controller = _batchByItem[item.uuid];
    if (controller == null) return;
    setState(() => controller.text = picked.trim());
  }

  void _submit() {
    final lines = <
        ({
          String orderItemUuid,
          double quantity,
          String? batchLabel,
          DateTime? expiryDate,
        })>[];
    for (final entry in _qtyByItem.entries) {
      final qty = double.tryParse(entry.value.text.trim()) ?? 0;
      if (qty > 1e-9) {
        final batch = _batchByItem[entry.key]?.text.trim();
        lines.add((
          orderItemUuid: entry.key,
          quantity: qty,
          batchLabel: (batch == null || batch.isEmpty) ? null : batch,
          expiryDate: _expiryByItem[entry.key],
        ));
      }
    }
    final packages = <({String groupUuid, double packageQty})>[];
    final byGroup = {for (final g in widget.groups) g.uuid: g};
    for (final entry in _pkgByGroup.entries) {
      final raw = double.tryParse(entry.value.text.trim()) ?? 0;
      if (raw <= 1e-9) continue;
      final whole = raw.roundToDouble();
      final g = byGroup[entry.key];
      final open = g == null
          ? whole
          : OrdersRepository.openPackageQty(g);
      final qty = whole.clamp(0, open).toDouble();
      if (qty > 1e-9) {
        packages.add((groupUuid: entry.key, packageQty: qty));
      }
    }
    if (lines.isEmpty && packages.isEmpty) return;
    Navigator.pop(
      context,
      _ShipmentQtyResult(
        lines: lines,
        packages: packages,
        freight: double.tryParse(_freight.text.trim()) ?? 0,
        duty: double.tryParse(_duty.text.trim()) ?? 0,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final affix = AmountFormatter.currencyAffix(
      ref.watch(currencySymbolProvider),
      isRtl: isRtl,
    );
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    final byId = {for (final i in widget.items) i.uuid: i};

    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _isSale ? l10n.deliverShipment : l10n.receiveShipment,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              if (!_isSale) ...[
                const SizedBox(height: 8),
                Text(
                  l10n.receiveShipmentHint,
                  style: theme.textTheme.bodySmall?.copyWith(color: muted),
                ),
              ],
              if (_isSale && _pkgByGroup.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  l10n.wholePackagesOnly,
                  style: theme.textTheme.bodySmall?.copyWith(color: muted),
                ),
              ],
              const SizedBox(height: 12),
              if (_qtyByItem.isEmpty && _pkgByGroup.isEmpty)
                Text(
                  l10n.deliveryPending,
                  style: theme.textTheme.bodyMedium,
                )
              else ...[
                for (final entry in _pkgByGroup.entries) ...[
                  Builder(
                    builder: (context) {
                      final group = widget.groups
                          .where((g) => g.uuid == entry.key)
                          .firstOrNull;
                      if (group == null) return const SizedBox.shrink();
                      final open = OrdersRepository.openPackageQty(group);
                      final qty =
                          double.tryParse(entry.value.text.trim()) ?? 0;
                      final accent = orderTypeColor(widget.order.orderType);
                      final unitLabel = group.unit.trim().isEmpty
                          ? l10n.bundlePackage
                          : group.unit.trim();
                      void setPkg(double next) {
                        final clamped = next.clamp(0, open).toDouble();
                        entry.value.text = clamped <= 0
                            ? ''
                            : AmountFormatter.formatQuantity(clamped);
                        setState(() {});
                      }

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
                          decoration: BoxDecoration(
                            color: accent.withValues(alpha: 0.07),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: accent.withValues(alpha: 0.28),
                            ),
                          ),
                          child: IntrinsicHeight(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Container(
                                  width: 3,
                                  decoration: BoxDecoration(
                                    color: accent.withValues(alpha: 0.75),
                                    borderRadius: BorderRadius.circular(2),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.center,
                                        children: [
                                          Icon(
                                            Icons.inventory_2_outlined,
                                            size: 16,
                                            color: accent,
                                          ),
                                          const SizedBox(width: 6),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  group.nameSnapshot,
                                                  maxLines: 2,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: theme
                                                      .textTheme.titleSmall
                                                      ?.copyWith(
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                                const SizedBox(height: 2),
                                                Text(
                                                  l10n.packagesProgress(
                                                    AmountFormatter
                                                        .formatQuantity(
                                                      OrdersRepository
                                                          .netDeliveredPackageQty(
                                                              group),
                                                    ),
                                                    AmountFormatter
                                                        .formatQuantity(
                                                      OrdersRepository
                                                          .netObligationPackageQty(
                                                              group),
                                                    ),
                                                  ),
                                                  textDirection:
                                                      TextDirection.ltr,
                                                  style: theme
                                                      .textTheme.labelSmall
                                                      ?.copyWith(
                                                    color: muted,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          DecoratedBox(
                                            decoration: BoxDecoration(
                                              color: theme.colorScheme.surface
                                                  .withValues(alpha: 0.85),
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                              border: Border.all(
                                                color: theme.dividerColor
                                                    .withValues(alpha: 0.4),
                                              ),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                IconButton(
                                                  onPressed: qty <= 0
                                                      ? null
                                                      : () => setPkg(qty - 1),
                                                  visualDensity:
                                                      VisualDensity.compact,
                                                  constraints:
                                                      const BoxConstraints(
                                                    minWidth: 36,
                                                    minHeight: 40,
                                                  ),
                                                  icon: const Icon(
                                                    Icons.remove,
                                                    size: 18,
                                                  ),
                                                ),
                                                SizedBox(
                                                  width: 56,
                                                  child: LtrNumberField(
                                                    controller: entry.value,
                                                    textAlign: TextAlign.center,
                                                    decoration:
                                                        const InputDecoration(
                                                      isDense: true,
                                                      border: InputBorder.none,
                                                      enabledBorder:
                                                          InputBorder.none,
                                                      focusedBorder:
                                                          InputBorder.none,
                                                      filled: false,
                                                      contentPadding:
                                                          EdgeInsets.symmetric(
                                                        vertical: 8,
                                                      ),
                                                      hintText: '0',
                                                    ),
                                                    onChanged: (value) {
                                                      final parsed =
                                                          double.tryParse(
                                                        value.trim(),
                                                      );
                                                      if (parsed == null) {
                                                        setState(() {});
                                                        return;
                                                      }
                                                      if (parsed >
                                                          open + 1e-9) {
                                                        setPkg(open);
                                                      } else {
                                                        setState(() {});
                                                      }
                                                    },
                                                  ),
                                                ),
                                                IconButton(
                                                  onPressed: qty + 1e-9 >= open
                                                      ? null
                                                      : () => setPkg(qty + 1),
                                                  visualDensity:
                                                      VisualDensity.compact,
                                                  constraints:
                                                      const BoxConstraints(
                                                    minWidth: 36,
                                                    minHeight: 40,
                                                  ),
                                                  icon: const Icon(
                                                    Icons.add,
                                                    size: 18,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 6),
                                      Row(
                                        children: [
                                          Text(
                                            '${AmountFormatter.formatQuantity(open)} $unitLabel',
                                            style: theme.textTheme.labelSmall
                                                ?.copyWith(color: muted),
                                          ),
                                          const Spacer(),
                                          TextButton(
                                            onPressed: qty + 1e-9 >= open
                                                ? null
                                                : () => setPkg(open),
                                            style: TextButton.styleFrom(
                                              visualDensity:
                                                  VisualDensity.compact,
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 8,
                                              ),
                                              minimumSize: Size.zero,
                                              tapTargetSize: MaterialTapTargetSize
                                                  .shrinkWrap,
                                            ),
                                            child: Text(l10n.fillOpenQuantity),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ],
                for (final entry in _qtyByItem.entries) ...[
                  Builder(
                    builder: (context) {
                      final item = byId[entry.key]!;
                      final open = _openQty(item);
                      final qty =
                          double.tryParse(entry.value.text.trim()) ?? 0;
                      final available = widget.availableByItem[item.uuid];
                      final stockShort = _isSale &&
                          available != null &&
                          qty > available + 1e-9;
                      final accent = orderTypeColor(widget.order.orderType);
                      final outlineColor = stockShort
                          ? AppColors.warning.withValues(alpha: 0.45)
                          : accent.withValues(alpha: 0.22);
                      final fillColor = stockShort
                          ? AppColors.warning.withValues(alpha: 0.1)
                          : theme.colorScheme.surfaceContainerHighest
                              .withValues(alpha: 0.4);
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
                          decoration: BoxDecoration(
                            color: fillColor,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: outlineColor),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          item.productNameSnapshot,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: theme.textTheme.titleSmall
                                              ?.copyWith(
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          _isSale
                                              ? l10n.deliveredQtyProgress(
                                                  AmountFormatter
                                                      .formatQuantity(
                                                    OrdersRepository
                                                        .netDeliveredQty(item),
                                                  ),
                                                  AmountFormatter
                                                      .formatQuantity(
                                                    OrdersRepository
                                                        .netObligationQty(item),
                                                  ),
                                                )
                                              : l10n.receivedQtyProgress(
                                                  AmountFormatter
                                                      .formatQuantity(
                                                    OrdersRepository
                                                        .netReceivedQty(item),
                                                  ),
                                                  AmountFormatter
                                                      .formatQuantity(
                                                    OrdersRepository
                                                        .netObligationQty(
                                                            item),
                                                  ),
                                                ),
                                          textDirection: TextDirection.ltr,
                                          style: theme.textTheme.labelSmall
                                              ?.copyWith(
                                            color: muted,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  DecoratedBox(
                                    decoration: BoxDecoration(
                                      color: theme.colorScheme.surface
                                          .withValues(alpha: 0.85),
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: theme.dividerColor
                                            .withValues(alpha: 0.4),
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        IconButton(
                                          onPressed: qty <= 0
                                              ? null
                                              : () => _nudgeQty(
                                                    item.uuid,
                                                    -1,
                                                    open,
                                                  ),
                                          visualDensity: VisualDensity.compact,
                                          constraints: const BoxConstraints(
                                            minWidth: 36,
                                            minHeight: 40,
                                          ),
                                          icon: const Icon(Icons.remove,
                                              size: 18),
                                        ),
                                        SizedBox(
                                          width: 56,
                                          child: LtrNumberField(
                                            controller: entry.value,
                                            textAlign: TextAlign.center,
                                            decoration: InputDecoration(
                                              isDense: true,
                                              border: InputBorder.none,
                                              enabledBorder: InputBorder.none,
                                              focusedBorder: InputBorder.none,
                                              filled: false,
                                              contentPadding:
                                                  const EdgeInsets.symmetric(
                                                vertical: 8,
                                              ),
                                              hintText: '0',
                                            ),
                                            onChanged: (value) {
                                              final parsed = double.tryParse(
                                                  value.trim());
                                              if (parsed == null) {
                                                setState(() {});
                                                return;
                                              }
                                              if (parsed > open + 1e-9) {
                                                _setQty(item.uuid, open, open);
                                              } else {
                                                setState(() {});
                                              }
                                            },
                                          ),
                                        ),
                                        IconButton(
                                          onPressed: qty + 1e-9 >= open
                                              ? null
                                              : () => _nudgeQty(
                                                    item.uuid,
                                                    1,
                                                    open,
                                                  ),
                                          visualDensity: VisualDensity.compact,
                                          constraints: const BoxConstraints(
                                            minWidth: 36,
                                            minHeight: 40,
                                          ),
                                          icon:
                                              const Icon(Icons.add, size: 18),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Row(
                                children: [
                                  Text(
                                    '${AmountFormatter.formatQuantity(open)} ${item.unit}',
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: muted,
                                    ),
                                  ),
                                  const Spacer(),
                                  TextButton(
                                    onPressed: qty + 1e-9 >= open
                                        ? null
                                        : () =>
                                            _setQty(item.uuid, open, open),
                                    style: TextButton.styleFrom(
                                      visualDensity: VisualDensity.compact,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                      ),
                                      minimumSize: Size.zero,
                                      tapTargetSize:
                                          MaterialTapTargetSize.shrinkWrap,
                                    ),
                                    child: Text(l10n.fillOpenQuantity),
                                  ),
                                ],
                              ),
                              if (stockShort)
                                Padding(
                                  padding: const EdgeInsets.only(top: 4),
                                  child: Text(
                                    l10n.orderLineStockShort(
                                      AmountFormatter.formatQuantity(
                                          available!),
                                    ),
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: AppColors.warning,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              if (!_isSale) ...[
                                const SizedBox(height: 8),
                                TextFormField(
                                  controller: _batchByItem[item.uuid],
                                  decoration: InputDecoration(
                                    labelText: l10n.lotBatchOnReceive,
                                    filled: true,
                                    isDense: true,
                                    suffixIcon: IconButton(
                                      tooltip: l10n.selectBatch,
                                      onPressed: () =>
                                          _pickReceiveBatchLabel(item),
                                      icon: const Icon(
                                        Icons.list_alt_outlined,
                                      ),
                                    ),
                                  ),
                                  textCapitalization:
                                      TextCapitalization.characters,
                                ),
                                const SizedBox(height: 8),
                                InkWell(
                                  onTap: () => _pickExpiry(item.uuid),
                                  borderRadius: BorderRadius.circular(12),
                                  child: InputDecorator(
                                    decoration: InputDecoration(
                                      labelText: l10n.lotExpiryOnReceive,
                                      filled: true,
                                      isDense: true,
                                      suffixIcon: IconButton(
                                        icon: Icon(
                                          _expiryByItem[item.uuid] != null
                                              ? Icons.clear
                                              : Icons.event_outlined,
                                          size: 20,
                                        ),
                                        onPressed: () {
                                          if (_expiryByItem[item.uuid] !=
                                              null) {
                                            setState(() => _expiryByItem
                                                .remove(item.uuid));
                                          } else {
                                            _pickExpiry(item.uuid);
                                          }
                                        },
                                      ),
                                    ),
                                    child: Text(
                                      _expiryByItem[item.uuid] != null
                                          ? AppDateFormatter.formatDate(
                                              _expiryByItem[item.uuid]!,
                                              pattern: ref
                                                  .watch(userProfileProvider)
                                                  .dateFormat,
                                            )
                                          : l10n.selectDate,
                                      style: theme.textTheme.bodyMedium
                                          ?.copyWith(
                                        color: _expiryByItem[item.uuid] != null
                                            ? null
                                            : muted,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ],
              if (!_isSale && _qtyByItem.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  l10n.landedCostHint,
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 8),
                LtrNumberField(
                  controller: _freight,
                  decoration: InputDecoration(
                    labelText: l10n.inboundFreight,
                    prefixText: affix.prefixText,
                    suffixText: affix.suffixText,
                    filled: true,
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 8),
                LtrNumberField(
                  controller: _duty,
                  decoration: InputDecoration(
                    labelText: l10n.importDuty,
                    prefixText: affix.prefixText,
                    suffixText: affix.suffixText,
                    filled: true,
                    isDense: true,
                  ),
                ),
              ],
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      child: Text(l10n.cancel),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: (_qtyByItem.isEmpty && _pkgByGroup.isEmpty)
                          ? null
                          : _submit,
                      child: Text(
                        _isSale
                            ? l10n.deliverShipment
                            : l10n.receiveShipment,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PurchaseReturnResult {
  final List<({String orderItemUuid, double quantity, String? batchLabel})>
      lines;
  final String disposition;
  final String? notes;

  const _PurchaseReturnResult({
    required this.lines,
    required this.disposition,
    this.notes,
  });

  bool get hasWork => lines.isNotEmpty;
}

class _PurchaseReturnSheet extends ConsumerStatefulWidget {
  final Order order;
  final List<OrderItem> items;

  const _PurchaseReturnSheet({
    required this.order,
    required this.items,
  });

  @override
  ConsumerState<_PurchaseReturnSheet> createState() =>
      _PurchaseReturnSheetState();
}

class _PurchaseReturnSheetState extends ConsumerState<_PurchaseReturnSheet> {
  late final Map<String, TextEditingController> _qtyByItem;
  late final Map<String, String?> _batchByItem;
  late final Map<String, List<String>> _labelsByItem;
  late final Map<String, double> _availableByItem;
  late final TextEditingController _notesController;
  String _disposition = OrderReturnDisposition.replacement;
  bool _loadingStock = true;

  @override
  void initState() {
    super.initState();
    _qtyByItem = {};
    _batchByItem = {};
    _labelsByItem = {};
    _availableByItem = {};
    for (final item in widget.items) {
      if (item.productUuid == null || item.productUuid!.trim().isEmpty) {
        continue;
      }
      if (item.receivedQuantity <= 1e-9) continue;
      _qtyByItem[item.uuid] = TextEditingController(
        text: AmountFormatter.formatQuantity(item.receivedQuantity),
      );
      _batchByItem[item.uuid] = null;
      _labelsByItem[item.uuid] = const [];
      _availableByItem[item.uuid] = 0;
    }
    _notesController = TextEditingController();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadStockMeta());
  }

  @override
  void dispose() {
    for (final c in _qtyByItem.values) {
      c.dispose();
    }
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _loadStockMeta() async {
    final repo = ref.read(inventoryRepositoryProvider);
    for (final item in widget.items) {
      if (!_qtyByItem.containsKey(item.uuid)) continue;
      final productUuid = item.productUuid!.trim();
      final labels = await repo.openBatchLabels(productUuid);
      final available = await repo.availableQuantity(productUuid: productUuid);
      _labelsByItem[item.uuid] = labels;
      _availableByItem[item.uuid] = available;
      _clampQtyToMax(item.uuid);
    }
    if (!mounted) return;
    setState(() => _loadingStock = false);
  }

  double _maxReturnQty(OrderItem item) {
    final received = item.receivedQuantity;
    final available = _availableByItem[item.uuid] ?? 0;
    return received < available ? received : available;
  }

  void _clampQtyToMax(String itemUuid) {
    final item = widget.items.where((i) => i.uuid == itemUuid).firstOrNull;
    final controller = _qtyByItem[itemUuid];
    if (item == null || controller == null) return;
    final maxQty = _maxReturnQty(item);
    final current = double.tryParse(controller.text.trim()) ?? 0;
    if (current > maxQty + 1e-9) {
      controller.text = maxQty <= 1e-9
          ? ''
          : AmountFormatter.formatQuantity(maxQty);
    }
  }

  Future<void> _pickBatchLabel(OrderItem item) async {
    final l10n = AppLocalizations.of(context)!;
    final productUuid = item.productUuid?.trim() ?? '';
    if (productUuid.isEmpty) return;
    final labels = _labelsByItem[item.uuid] ?? const <String>[];
    final exclusive =
        ref.read(operatingDefaultsProvider).exclusiveBatchLabels;
    final picked = await showBatchLabelPickerSheet(
      context: context,
      labels: labels,
      exclusiveLabels: exclusive,
      title: l10n.selectBatch,
      subtitle: l10n.returnBatchLabelHint,
      clearOptionLabel: l10n.returnFromAnyOpenStock,
    );
    if (picked == null || !mounted) return;

    final scoped = picked.trim().isEmpty ? null : picked.trim();
    final available = await ref.read(inventoryRepositoryProvider).availableQuantity(
          productUuid: productUuid,
          batchLabel: scoped,
        );
    if (!mounted) return;
    setState(() {
      _batchByItem[item.uuid] = scoped;
      _availableByItem[item.uuid] = available;
      _clampQtyToMax(item.uuid);
    });
  }

  double _creditPreview() {
    var total = 0.0;
    final byId = {for (final i in widget.items) i.uuid: i};
    for (final entry in _qtyByItem.entries) {
      final qty = (double.tryParse(entry.value.text.trim()) ?? 0)
          .clamp(0, double.infinity)
          .toDouble();
      if (qty <= 1e-9) continue;
      final item = byId[entry.key];
      if (item == null) continue;
      final use = qty.clamp(0, _maxReturnQty(item)).toDouble();
      final unit = item.discountedUnitPrice ?? item.unitPrice;
      total += unit * use;
    }
    return total;
  }

  Future<void> _submit() async {
    final lines =
        <({String orderItemUuid, double quantity, String? batchLabel})>[];
    final byId = {for (final i in widget.items) i.uuid: i};
    for (final entry in _qtyByItem.entries) {
      final raw = double.tryParse(entry.value.text.trim()) ?? 0;
      if (raw <= 1e-9) continue;
      final item = byId[entry.key];
      if (item == null) continue;
      final maxQty = _maxReturnQty(item);
      final qty = raw.clamp(0, maxQty).toDouble();
      if (qty > 1e-9) {
        lines.add((
          orderItemUuid: entry.key,
          quantity: qty,
          batchLabel: _batchByItem[entry.key],
        ));
      }
    }
    if (lines.isEmpty) return;

    if (_disposition == OrderReturnDisposition.claimed) {
      final credit = _creditPreview();
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => _ClaimConfirmDialog(
          credit: credit,
          amountText: formatOrderAmount(ref, credit),
          accent: AppColors.receivableColor,
        ),
      );
      if (confirmed != true || !mounted) return;
    }

    final notes = _notesController.text.trim();
    Navigator.pop(
      context,
      _PurchaseReturnResult(
        lines: lines,
        disposition: _disposition,
        notes: notes.isEmpty ? null : notes,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    final accent = AppColors.expenseColor;
    final isClaimed = _disposition == OrderReturnDisposition.claimed;
    final creditPreview = isClaimed ? _creditPreview() : 0.0;
    final byId = {for (final i in widget.items) i.uuid: i};
    final exclusiveKeys =
        ref.watch(operatingDefaultsProvider).exclusiveBatchLabelKeys;

    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                l10n.returnPurchaseGoods,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                l10n.returnPurchaseHint,
                style: theme.textTheme.bodySmall?.copyWith(color: muted),
              ),
              const SizedBox(height: 12),
              if (_qtyByItem.isEmpty)
                Text(
                  l10n.noReceiptsYet,
                  style: theme.textTheme.bodyMedium,
                )
              else if (_loadingStock)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: Center(child: CircularProgressIndicator()),
                )
              else ...[
                for (final entry in _qtyByItem.entries) ...[
                  Builder(
                    builder: (context) {
                      final item = byId[entry.key];
                      if (item == null) return const SizedBox.shrink();
                      final maxQty = _maxReturnQty(item);
                      final qty =
                          double.tryParse(entry.value.text.trim()) ?? 0;
                      final unitLabel =
                          item.unit.trim().isEmpty ? '' : item.unit.trim();
                      final batch = _batchByItem[item.uuid];
                      final available = _availableByItem[item.uuid] ?? 0;

                      void setQty(double next) {
                        final clamped = next.clamp(0, maxQty).toDouble();
                        entry.value.text = clamped <= 0
                            ? ''
                            : AmountFormatter.formatQuantity(clamped);
                        setState(() {});
                      }

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
                          decoration: BoxDecoration(
                            color: accent.withValues(alpha: 0.05),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: muted.withValues(alpha: 0.35),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      item.productNameSnapshot,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.textTheme.titleSmall
                                          ?.copyWith(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  DecoratedBox(
                                    decoration: BoxDecoration(
                                      color: theme.colorScheme.surface
                                          .withValues(alpha: 0.85),
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: theme.dividerColor
                                            .withValues(alpha: 0.4),
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        IconButton(
                                          onPressed: qty <= 0
                                              ? null
                                              : () => setQty(qty - 1),
                                          visualDensity:
                                              VisualDensity.compact,
                                          constraints: const BoxConstraints(
                                            minWidth: 36,
                                            minHeight: 40,
                                          ),
                                          icon: const Icon(Icons.remove,
                                              size: 18),
                                        ),
                                        SizedBox(
                                          width: 56,
                                          child: LtrNumberField(
                                            controller: entry.value,
                                            textAlign: TextAlign.center,
                                            decoration: const InputDecoration(
                                              isDense: true,
                                              border: InputBorder.none,
                                              enabledBorder: InputBorder.none,
                                              focusedBorder: InputBorder.none,
                                              filled: false,
                                              contentPadding:
                                                  EdgeInsets.symmetric(
                                                      vertical: 8),
                                              hintText: '0',
                                            ),
                                            onChanged: (_) {
                                              final parsed = double.tryParse(
                                                entry.value.text.trim(),
                                              );
                                              if (parsed != null &&
                                                  parsed > maxQty + 1e-9) {
                                                setQty(maxQty);
                                              } else {
                                                setState(() {});
                                              }
                                            },
                                          ),
                                        ),
                                        IconButton(
                                          onPressed: qty + 1e-9 >= maxQty
                                              ? null
                                              : () => setQty(qty + 1),
                                          visualDensity:
                                              VisualDensity.compact,
                                          constraints: const BoxConstraints(
                                            minWidth: 36,
                                            minHeight: 40,
                                          ),
                                          icon: const Icon(Icons.add,
                                              size: 18),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      [
                                        AmountFormatter.formatQuantity(
                                          item.receivedQuantity,
                                        ),
                                        if (unitLabel.isNotEmpty) unitLabel,
                                        l10n.partiallyReceived,
                                      ].join(' · '),
                                      style: theme.textTheme.labelSmall
                                          ?.copyWith(color: muted),
                                    ),
                                  ),
                                  TextButton(
                                    onPressed: qty + 1e-9 >= maxQty
                                        ? null
                                        : () => setQty(maxQty),
                                    style: TextButton.styleFrom(
                                      visualDensity: VisualDensity.compact,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                      ),
                                      minimumSize: Size.zero,
                                      tapTargetSize:
                                          MaterialTapTargetSize.shrinkWrap,
                                    ),
                                    child: Text(l10n.fillOpenQuantity),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              InkWell(
                                onTap: () => _pickBatchLabel(item),
                                borderRadius: BorderRadius.circular(12),
                                child: InputDecorator(
                                  decoration: InputDecoration(
                                    labelText: l10n.selectBatch,
                                    filled: true,
                                    isDense: true,
                                    suffixIcon: const Icon(
                                      Icons.arrow_drop_down,
                                      size: 22,
                                    ),
                                  ),
                                  child: ExclusiveAwareBatchLabel(
                                    text: (batch == null || batch.isEmpty)
                                        ? l10n.returnFromAnyOpenStock
                                        : batch,
                                    exclusive: batch != null &&
                                        isExclusiveBatchLabel(
                                          batch,
                                          exclusiveKeys,
                                        ),
                                    style: theme.textTheme.bodyMedium
                                        ?.copyWith(
                                      color: (batch == null || batch.isEmpty)
                                          ? muted
                                          : null,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                l10n.returnStockAvailable(
                                  AmountFormatter.formatQuantity(available),
                                ),
                                textDirection: TextDirection.ltr,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: muted,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ],
                const SizedBox(height: 4),
                Text(
                  l10n.returnDispositionLabel,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                SegmentedButton<String>(
                  segments: [
                    ButtonSegment(
                      value: OrderReturnDisposition.replacement,
                      label: Text(l10n.returnDispositionReplacement),
                      icon: const Icon(Icons.replay_outlined, size: 18),
                    ),
                    ButtonSegment(
                      value: OrderReturnDisposition.claimed,
                      label: Text(l10n.returnDispositionClaimed),
                      icon: const Icon(Icons.verified_outlined, size: 18),
                    ),
                  ],
                  selected: {_disposition},
                  onSelectionChanged: (next) {
                    if (next.isEmpty) return;
                    setState(() => _disposition = next.first);
                  },
                ),
                const SizedBox(height: 8),
                Text(
                  isClaimed
                      ? l10n.returnDispositionClaimedHint
                      : l10n.returnDispositionReplacementHint,
                  style: theme.textTheme.bodySmall?.copyWith(color: muted),
                ),
                if (isClaimed && creditPreview > 1e-9) ...[
                  const SizedBox(height: 8),
                  Text(
                    '${l10n.returnCredit}: ${formatOrderAmount(ref, creditPreview)}',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: accent,
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                TextFormField(
                  controller: _notesController,
                  maxLines: 2,
                  decoration: InputDecoration(
                    labelText: l10n.notesLabel,
                    filled: true,
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: _submit,
                  icon: const Icon(Icons.assignment_return_outlined),
                  label: Text(l10n.returnPurchaseGoods),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                    backgroundColor: accent,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _CostResult {
  final double amount;
  final String accountUuid;
  final DateTime date;
  final String? description;

  const _CostResult(
    this.amount,
    this.accountUuid,
    this.date,
    this.description,
  );
}

class _CostDialog extends ConsumerStatefulWidget {
  const _CostDialog();

  @override
  ConsumerState<_CostDialog> createState() => _CostDialogState();
}

class _CostDialogState extends ConsumerState<_CostDialog> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _descriptionController = TextEditingController();
  String? _accountUuid;
  DateTime _date = DateTime.now();

  @override
  void dispose() {
    _amountController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked == null || !mounted) return;
    setState(() => _date = picked);
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    if (_accountUuid == null) return;
    final desc = _descriptionController.text.trim();
    Navigator.pop(
      context,
      _CostResult(
        double.parse(_amountController.text.trim()),
        _accountUuid!,
        _date,
        desc.isEmpty ? null : desc,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final accounts =
        ref.watch(accountsStreamProvider).value ?? const <Account>[];
    final dateFormat = ref.watch(userProfileProvider).dateFormat;
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final affix = AmountFormatter.currencyAffix(
      ref.watch(currencySymbolProvider),
      isRtl: isRtl,
    );

    return AlertDialog(
      title: Text(l10n.addRelatedCost),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                l10n.relatedCostHint,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              LtrNumberField(
                controller: _amountController,
                autofocus: true,
                decoration: InputDecoration(
                  labelText: l10n.amount,
                  prefixText: affix.prefixText,
                  suffixText: affix.suffixText,
                ),
                validator: (value) {
                  final number = double.tryParse(value?.trim() ?? '');
                  if (number == null || number <= 0) {
                    return l10n.amountGreaterThanZero;
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _descriptionController,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  labelText: l10n.chargeDescription,
                ),
              ),
              const SizedBox(height: 12),
              AccountPickerField(
                selectedAccount: accounts
                    .where((a) => a.uuid == _accountUuid)
                    .firstOrNull,
                label: l10n.selectAccount,
                onChanged: (account) =>
                    setState(() => _accountUuid = account?.uuid),
              ),
              const SizedBox(height: 12),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.event_outlined),
                title: Text(l10n.date),
                subtitle: Text(
                  AppDateFormatter.formatDate(_date, pattern: dateFormat),
                ),
                onTap: _pickDate,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.cancel),
        ),
        FilledButton(onPressed: _submit, child: Text(l10n.save)),
      ],
    );
  }
}

class _ReturnPackagesResult {
  final List<({String groupUuid, double packageQty})> packages;
  final List<({String orderItemUuid, double quantity})> lines;
  final String disposition;
  final String? notes;

  const _ReturnPackagesResult({
    required this.packages,
    required this.lines,
    required this.disposition,
    this.notes,
  });

  bool get hasWork => packages.isNotEmpty || lines.isNotEmpty;
}

class _ReturnPackagesSheet extends ConsumerStatefulWidget {
  final Order order;
  final List<OrderLineGroup> groups;
  final List<OrderItem> items;

  const _ReturnPackagesSheet({
    required this.order,
    required this.groups,
    required this.items,
  });

  @override
  ConsumerState<_ReturnPackagesSheet> createState() =>
      _ReturnPackagesSheetState();
}

class _ReturnPackagesSheetState extends ConsumerState<_ReturnPackagesSheet> {
  late final Map<String, TextEditingController> _pkgByGroup;
  late final Map<String, TextEditingController> _qtyByItem;
  late final TextEditingController _notesController;
  String _disposition = OrderReturnDisposition.replacement;

  @override
  void initState() {
    super.initState();
    _pkgByGroup = {};
    for (final g in widget.groups) {
      if (g.deliveredPackageQty <= 1e-9) continue;
      _pkgByGroup[g.uuid] = TextEditingController(
        text: AmountFormatter.formatQuantity(g.deliveredPackageQty),
      );
    }
    _qtyByItem = {};
    for (final item in widget.items) {
      if (item.groupUuid != null && item.groupUuid!.trim().isNotEmpty) {
        continue;
      }
      if (item.deliveredQuantity <= 1e-9) continue;
      if (item.productUuid == null || item.productUuid!.trim().isEmpty) {
        continue;
      }
      _qtyByItem[item.uuid] = TextEditingController(
        text: AmountFormatter.formatQuantity(item.deliveredQuantity),
      );
    }
    _notesController = TextEditingController();
  }

  @override
  void dispose() {
    for (final c in _pkgByGroup.values) {
      c.dispose();
    }
    for (final c in _qtyByItem.values) {
      c.dispose();
    }
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final l10n = AppLocalizations.of(context)!;
    final packages = <({String groupUuid, double packageQty})>[];
    final byId = {for (final g in widget.groups) g.uuid: g};
    for (final entry in _pkgByGroup.entries) {
      final raw = double.tryParse(entry.value.text.trim()) ?? 0;
      if (raw <= 1e-9) continue;
      final whole = raw.roundToDouble();
      final g = byId[entry.key];
      final open = g?.deliveredPackageQty ?? 0;
      final qty = whole.clamp(0, open).toDouble();
      if (qty > 1e-9) {
        packages.add((groupUuid: entry.key, packageQty: qty));
      }
    }

    final lines = <({String orderItemUuid, double quantity})>[];
    final itemsById = {for (final i in widget.items) i.uuid: i};
    for (final entry in _qtyByItem.entries) {
      final raw = double.tryParse(entry.value.text.trim()) ?? 0;
      if (raw <= 1e-9) continue;
      final item = itemsById[entry.key];
      final open = item?.deliveredQuantity ?? 0;
      final qty = raw.clamp(0, open).toDouble();
      if (qty > 1e-9) {
        lines.add((orderItemUuid: entry.key, quantity: qty));
      }
    }
    if (packages.isEmpty && lines.isEmpty) return;

    if (_disposition == OrderReturnDisposition.claimed) {
      final credit = _creditPreview();
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => _ClaimConfirmDialog(
          credit: credit,
          amountText: formatOrderAmount(ref, credit),
          accent: AppColors.payableColor,
        ),
      );
      if (confirmed != true || !mounted) return;
    }

    final notes = _notesController.text.trim();
    Navigator.pop(
      context,
      _ReturnPackagesResult(
        packages: packages,
        lines: lines,
        disposition: _disposition,
        notes: notes.isEmpty ? null : notes,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    final accent = AppColors.expenseColor;
    final isClaimed = _disposition == OrderReturnDisposition.claimed;
    final creditPreview = isClaimed ? _creditPreview() : 0.0;
    final hasRows = _pkgByGroup.isNotEmpty || _qtyByItem.isNotEmpty;

    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                l10n.returnPackages,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                l10n.returnPackagesGoodsOnlyHint,
                style: theme.textTheme.bodySmall?.copyWith(color: muted),
              ),
              if (_pkgByGroup.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  l10n.wholePackagesReturnOnly,
                  style: theme.textTheme.bodySmall?.copyWith(color: muted),
                ),
              ],
              const SizedBox(height: 12),
              if (!hasRows)
                Text(
                  l10n.noPackagesToReturn,
                  style: theme.textTheme.bodyMedium,
                )
              else ...[
                if (_pkgByGroup.isNotEmpty) ...[
                  Text(
                    l10n.deliveryLinePackage,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  for (final entry in _pkgByGroup.entries)
                    _buildPackageCard(
                      entry: entry,
                      accent: accent,
                      muted: muted,
                      l10n: l10n,
                      theme: theme,
                    ),
                ],
                if (_qtyByItem.isNotEmpty) ...[
                  if (_pkgByGroup.isNotEmpty) const SizedBox(height: 8),
                  Text(
                    l10n.deliveryLineIndividual,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  for (final entry in _qtyByItem.entries)
                    _buildItemCard(
                      entry: entry,
                      accent: accent,
                      muted: muted,
                      l10n: l10n,
                      theme: theme,
                    ),
                ],
                const SizedBox(height: 4),
                Text(
                  l10n.returnDispositionLabel,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                SegmentedButton<String>(
                  segments: [
                    ButtonSegment(
                      value: OrderReturnDisposition.replacement,
                      label: Text(l10n.returnDispositionReplacement),
                      icon: const Icon(Icons.replay_outlined, size: 18),
                    ),
                    ButtonSegment(
                      value: OrderReturnDisposition.claimed,
                      label: Text(l10n.returnDispositionClaimed),
                      icon: const Icon(Icons.verified_outlined, size: 18),
                    ),
                  ],
                  selected: {_disposition},
                  onSelectionChanged: (next) {
                    if (next.isEmpty) return;
                    setState(() => _disposition = next.first);
                  },
                ),
                const SizedBox(height: 8),
                Text(
                  isClaimed
                      ? l10n.returnDispositionClaimedHint
                      : l10n.returnDispositionReplacementHint,
                  style: theme.textTheme.bodySmall?.copyWith(color: muted),
                ),
                if (isClaimed && creditPreview > 1e-9) ...[
                  const SizedBox(height: 8),
                  Text(
                    '${l10n.returnCredit}: ${formatOrderAmount(ref, creditPreview)}',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: accent,
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                TextFormField(
                  controller: _notesController,
                  maxLines: 2,
                  decoration: InputDecoration(
                    labelText: l10n.notesLabel,
                    filled: true,
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: _submit,
                  icon: const Icon(Icons.assignment_return_outlined),
                  label: Text(l10n.confirmReturnPackages),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                    backgroundColor: accent,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  double _creditPreview() {
    var total = 0.0;
    final byId = {for (final g in widget.groups) g.uuid: g};
    for (final entry in _pkgByGroup.entries) {
      final qty = (double.tryParse(entry.value.text.trim()) ?? 0)
          .roundToDouble()
          .clamp(0, double.infinity)
          .toDouble();
      if (qty <= 1e-9) continue;
      final g = byId[entry.key];
      if (g == null) continue;
      final use = qty.clamp(0, g.deliveredPackageQty).toDouble();
      total += (g.discountedUnitPrice ?? g.unitPrice) * use;
    }
    final itemsById = {for (final i in widget.items) i.uuid: i};
    for (final entry in _qtyByItem.entries) {
      final qty = (double.tryParse(entry.value.text.trim()) ?? 0)
          .clamp(0, double.infinity)
          .toDouble();
      if (qty <= 1e-9) continue;
      final item = itemsById[entry.key];
      if (item == null) continue;
      final use = qty.clamp(0, item.deliveredQuantity).toDouble();
      total += OrdersRepository.saleLineUnitPrice(item) * use;
    }
    return total;
  }

  Widget _buildItemCard({
    required MapEntry<String, TextEditingController> entry,
    required Color accent,
    required Color muted,
    required AppLocalizations l10n,
    required ThemeData theme,
  }) {
    final item = widget.items.where((i) => i.uuid == entry.key).firstOrNull;
    if (item == null) return const SizedBox.shrink();
    final open = item.deliveredQuantity;
    final qty = double.tryParse(entry.value.text.trim()) ?? 0;
    final unitLabel = item.unit.trim().isEmpty ? '' : item.unit.trim();

    void setQty(double next) {
      final clamped = next.clamp(0, open).toDouble();
      entry.value.text =
          clamped <= 0 ? '' : AmountFormatter.formatQuantity(clamped);
      setState(() {});
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
        decoration: BoxDecoration(
          color: accent.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: muted.withValues(alpha: 0.35)),
        ),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                width: 3,
                decoration: BoxDecoration(
                  color: muted.withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.shopping_bag_outlined,
                            size: 16, color: muted),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.productNameSnapshot,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.titleSmall
                                    ?.copyWith(fontWeight: FontWeight.w600),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                l10n.deliveryLineIndividual,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: muted,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        DecoratedBox(
                          decoration: BoxDecoration(
                            color: theme.colorScheme.surface
                                .withValues(alpha: 0.85),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color:
                                  theme.dividerColor.withValues(alpha: 0.4),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                onPressed:
                                    qty <= 0 ? null : () => setQty(qty - 1),
                                visualDensity: VisualDensity.compact,
                                constraints: const BoxConstraints(
                                  minWidth: 36,
                                  minHeight: 40,
                                ),
                                icon: const Icon(Icons.remove, size: 18),
                              ),
                              SizedBox(
                                width: 56,
                                child: LtrNumberField(
                                  controller: entry.value,
                                  textAlign: TextAlign.center,
                                  decoration: const InputDecoration(
                                    isDense: true,
                                    border: InputBorder.none,
                                    enabledBorder: InputBorder.none,
                                    focusedBorder: InputBorder.none,
                                    filled: false,
                                    contentPadding:
                                        EdgeInsets.symmetric(vertical: 8),
                                    hintText: '0',
                                  ),
                                  onChanged: (_) {
                                    final parsed = double.tryParse(
                                      entry.value.text.trim(),
                                    );
                                    if (parsed != null &&
                                        parsed > open + 1e-9) {
                                      setQty(open);
                                    } else {
                                      setState(() {});
                                    }
                                  },
                                ),
                              ),
                              IconButton(
                                onPressed: qty + 1e-9 >= open
                                    ? null
                                    : () => setQty(qty + 1),
                                visualDensity: VisualDensity.compact,
                                constraints: const BoxConstraints(
                                  minWidth: 36,
                                  minHeight: 40,
                                ),
                                icon: const Icon(Icons.add, size: 18),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Text(
                          [
                            AmountFormatter.formatQuantity(open),
                            if (unitLabel.isNotEmpty) unitLabel,
                            l10n.deliveryLineIndividual,
                          ].join(' · '),
                          style: theme.textTheme.labelSmall
                              ?.copyWith(color: muted),
                        ),
                        const Spacer(),
                        TextButton(
                          onPressed: qty + 1e-9 >= open
                              ? null
                              : () => setQty(open),
                          style: TextButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                            padding:
                                const EdgeInsets.symmetric(horizontal: 8),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: Text(l10n.fillOpenQuantity),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPackageCard({
    required MapEntry<String, TextEditingController> entry,
    required Color accent,
    required Color muted,
    required AppLocalizations l10n,
    required ThemeData theme,
  }) {
    final group =
        widget.groups.where((g) => g.uuid == entry.key).firstOrNull;
    if (group == null) return const SizedBox.shrink();
    final open = group.deliveredPackageQty;
    final qty = double.tryParse(entry.value.text.trim()) ?? 0;
    final unitLabel = group.unit.trim().isEmpty
        ? l10n.bundlePackage
        : group.unit.trim();

    void setPkg(double next) {
      final clamped = next.clamp(0, open).toDouble();
      entry.value.text =
          clamped <= 0 ? '' : AmountFormatter.formatQuantity(clamped);
      setState(() {});
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
        decoration: BoxDecoration(
          color: accent.withValues(alpha: 0.07),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: accent.withValues(alpha: 0.28)),
        ),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                width: 3,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.75),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.inventory_2_outlined,
                            size: 16, color: accent),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                group.nameSnapshot,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.titleSmall
                                    ?.copyWith(fontWeight: FontWeight.w600),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                l10n.packagesDeliveredCount(
                                  AmountFormatter.formatQuantity(open),
                                ),
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: muted,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        DecoratedBox(
                          decoration: BoxDecoration(
                            color: theme.colorScheme.surface
                                .withValues(alpha: 0.85),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color:
                                  theme.dividerColor.withValues(alpha: 0.4),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                onPressed:
                                    qty <= 0 ? null : () => setPkg(qty - 1),
                                visualDensity: VisualDensity.compact,
                                constraints: const BoxConstraints(
                                  minWidth: 36,
                                  minHeight: 40,
                                ),
                                icon: const Icon(Icons.remove, size: 18),
                              ),
                              SizedBox(
                                width: 56,
                                child: LtrNumberField(
                                  controller: entry.value,
                                  textAlign: TextAlign.center,
                                  decoration: const InputDecoration(
                                    isDense: true,
                                    border: InputBorder.none,
                                    enabledBorder: InputBorder.none,
                                    focusedBorder: InputBorder.none,
                                    filled: false,
                                    contentPadding:
                                        EdgeInsets.symmetric(vertical: 8),
                                    hintText: '0',
                                  ),
                                  onChanged: (_) {
                                    final parsed = double.tryParse(
                                      entry.value.text.trim(),
                                    );
                                    if (parsed != null &&
                                        parsed > open + 1e-9) {
                                      setPkg(open);
                                    } else {
                                      setState(() {});
                                    }
                                  },
                                ),
                              ),
                              IconButton(
                                onPressed: qty + 1e-9 >= open
                                    ? null
                                    : () => setPkg(qty + 1),
                                visualDensity: VisualDensity.compact,
                                constraints: const BoxConstraints(
                                  minWidth: 36,
                                  minHeight: 40,
                                ),
                                icon: const Icon(Icons.add, size: 18),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Text(
                          '${AmountFormatter.formatQuantity(open)} $unitLabel',
                          style: theme.textTheme.labelSmall
                              ?.copyWith(color: muted),
                        ),
                        const Spacer(),
                        TextButton(
                          onPressed: qty + 1e-9 >= open
                              ? null
                              : () => setPkg(open),
                          style: TextButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                            padding:
                                const EdgeInsets.symmetric(horizontal: 8),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: Text(l10n.fillOpenQuantity),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
