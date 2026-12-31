import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flowkarobar/core/database/database.dart';
import 'package:flowkarobar/core/theme/app_colors.dart';
import 'package:flowkarobar/core/utils/amount_formatter.dart';
import 'package:flowkarobar/core/utils/date_formatter.dart';
import 'package:flowkarobar/features/inventory/domain/batch_models.dart';
import 'package:flowkarobar/features/inventory/presentation/screens/product_details_screen.dart';
import 'package:flowkarobar/features/orders/domain/order_balance.dart';
import 'package:flowkarobar/features/orders/presentation/screens/order_detail_screen.dart';
import 'package:flowkarobar/features/orders/presentation/widgets/order_widgets.dart';
import 'package:flowkarobar/features/production/domain/production_models.dart';
import 'package:flowkarobar/features/production/presentation/screens/production_order_detail_screen.dart';
import 'package:flowkarobar/features/settings/presentation/providers/settings_provider.dart';
import 'package:flowkarobar/features/transactions/domain/transaction_related_context.dart';
import 'package:flowkarobar/features/transactions/presentation/providers/transactions_provider.dart';
import 'package:flowkarobar/l10n/app_localizations.dart';
import 'package:flowkarobar/shared/providers/currency_provider.dart';
import 'package:flowkarobar/shared/widgets/hover_border_card.dart';

class TransactionRelatedSection extends ConsumerWidget {
  final String transactionUuid;

  const TransactionRelatedSection({
    super.key,
    required this.transactionUuid,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final relatedAsync =
        ref.watch(transactionRelatedContextProvider(transactionUuid));
    final currency = ref.watch(currentCurrencyProvider).value;
    final l10n = AppLocalizations.of(context)!;

    return relatedAsync.when(
      skipLoadingOnRefresh: true,
      skipLoadingOnReload: true,
      data: (related) {
        if (related.isEmpty || currency == null) {
          return const SizedBox.shrink();
        }
        return Column(
          key: const ValueKey('tx-details-related-column'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (related.order != null) ...[
              _RelatedOrderCard(
                related: related.order!,
                currency: currency,
              ),
              const SizedBox(height: 16),
            ],
            if (related.lot != null) ...[
              _RelatedLotCard(related: related.lot!),
              const SizedBox(height: 16),
            ],
            if (related.lotPurchase != null) ...[
              _RelatedPurchaseSourceCard(purchase: related.lotPurchase!),
              const SizedBox(height: 16),
            ],
            if (related.lot?.productionOrder != null) ...[
              _RelatedProductionCard(order: related.lot!.productionOrder!),
              const SizedBox(height: 16),
            ],
          ],
        );
      },
      loading: () => const SizedBox.shrink(),
      error: (err, _) => Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Text(l10n.errorOccurred(err.toString())),
      ),
    );
  }
}

class _RelatedOrderCard extends StatelessWidget {
  final TransactionRelatedOrder related;
  final AppCurrency currency;

  const _RelatedOrderCard({
    required this.related,
    required this.currency,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final order = related.order;
    final isSale = related.isSale;
    final accent =
        isSale ? AppColors.receivableColor : AppColors.payableColor;
    final due = orderBalanceDue(order);

    return HoverBorderCard(
      key: const ValueKey('tx-details-related-order'),
      accent: accent,
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => OrderDetailScreen(orderUuid: order.uuid),
          ),
        );
      },
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _LeadingIcon(
                icon: isSale
                    ? Icons.point_of_sale_outlined
                    : Icons.shopping_bag_outlined,
                color: accent,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isSale ? l10n.sale : l10n.purchase,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: accent,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      order.orderNumber,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right,
                  color: theme.colorScheme.onSurfaceVariant),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OrderStatusChip(
                label: _roleLabel(l10n, related.role),
                color: accent,
              ),
              OrderStatusChip(
                label: paymentStatusLabel(l10n, order.paymentStatus),
                color: paymentStatusColor(order.orderType, order.paymentStatus),
              ),
              OrderStatusChip(
                label: deliveryStatusLabel(
                  l10n,
                  order.deliveryStatus,
                  isPurchase: !isSale,
                ),
                color: deliveryStatusColor(order.deliveryStatus),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _AmountLine(
            label: l10n.total,
            amount: order.totalAmount,
            currency: currency,
          ),
          if (due > 0.001) ...[
            const SizedBox(height: 4),
            _AmountLine(
              label: l10n.balanceDue,
              amount: due,
              currency: currency,
              color: accent,
            ),
          ],
        ],
      ),
    );
  }
}

class _RelatedLotCard extends StatelessWidget {
  final TransactionRelatedLot related;

  const _RelatedLotCard({required this.related});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final lot = related.lot;
    final product = related.product;
    final accent =
        related.isDamaged ? AppColors.warning : AppColors.expenseColor;
    final productName = product?.name.trim().isNotEmpty == true
        ? product!.name
        : (related.lot.productUuid);
    final unit = product?.unit.trim() ?? '';
    final label = lot.batchLabel.trim();

    return HoverBorderCard(
      key: const ValueKey('tx-details-related-lot'),
      accent: accent,
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ProductDetailsScreen(productUuid: lot.productUuid),
          ),
        );
      },
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _LeadingIcon(
                icon: related.isDamaged
                    ? Icons.report_gmailerrorred_outlined
                    : Icons.inventory_2_outlined,
                color: accent,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      related.isDamaged
                          ? l10n.txRelatedDamagedLot
                          : l10n.txRelatedLot,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: accent,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      productName,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right,
                  color: theme.colorScheme.onSurfaceVariant),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (related.isDamaged)
                OrderStatusChip(
                  label: l10n.damagedStock,
                  color: AppColors.warning,
                ),
              if (label.isNotEmpty)
                OrderStatusChip(
                  label: label,
                  color: accent,
                ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Text(
                l10n.txRelatedOnHand,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const Spacer(),
              Directionality(
                textDirection: TextDirection.ltr,
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: AmountFormatter.formatQuantity(
                            lot.remainingQuantity),
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (unit.isNotEmpty)
                        TextSpan(
                          text: ' $unit',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RelatedPurchaseSourceCard extends StatelessWidget {
  final LotPurchaseContext purchase;

  const _RelatedPurchaseSourceCard({required this.purchase});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final accent = AppColors.payableColor;

    return HoverBorderCard(
      key: const ValueKey('tx-details-related-lot-purchase'),
      accent: accent,
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => OrderDetailScreen(orderUuid: purchase.orderUuid),
          ),
        );
      },
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          _LeadingIcon(
            icon: Icons.shopping_bag_outlined,
            color: accent,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.txRelatedSourcePurchase,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: accent,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  purchase.orderNumber,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (purchase.supplierName != null &&
                    purchase.supplierName!.trim().isNotEmpty)
                  Text(
                    purchase.supplierName!,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ),
          Icon(Icons.chevron_right,
              color: theme.colorScheme.onSurfaceVariant),
        ],
      ),
    );
  }
}

class _RelatedProductionCard extends ConsumerWidget {
  final ProductionOrder order;

  const _RelatedProductionCard({required this.order});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final accent = theme.colorScheme.primary;
    final dateFormat = ref.watch(userProfileProvider).dateFormat;
    final statusLabel = switch (order.status) {
      ProductionStatus.completed => l10n.productionCompleted,
      ProductionStatus.cancelled => l10n.productionCancelled,
      _ => l10n.productionDraft,
    };

    return HoverBorderCard(
      key: const ValueKey('tx-details-related-production'),
      accent: accent,
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) =>
                ProductionOrderDetailScreen(orderUuid: order.uuid),
          ),
        );
      },
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          _LeadingIcon(
            icon: Icons.precision_manufacturing_outlined,
            color: accent,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.productionOrder,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: accent,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  order.productionNumber,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  AppDateFormatter.formatDate(
                    order.productionDate,
                    pattern: dateFormat,
                  ),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          OrderStatusChip(
            label: statusLabel,
            color: accent,
          ),
          Icon(Icons.chevron_right,
              color: theme.colorScheme.onSurfaceVariant),
        ],
      ),
    );
  }
}

class _LeadingIcon extends StatelessWidget {
  final IconData icon;
  final Color color;

  const _LeadingIcon({required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icon, color: color),
    );
  }
}

class _AmountLine extends StatelessWidget {
  final String label;
  final double amount;
  final AppCurrency currency;
  final Color? color;

  const _AmountLine({
    required this.label,
    required this.amount,
    required this.currency,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Text(
          label,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const Spacer(),
        Text(
          AmountFormatter.formatWithCurrency(amount, currency),
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }
}

String _roleLabel(AppLocalizations l10n, TransactionOrderRole role) {
  switch (role) {
    case TransactionOrderRole.collection:
      return l10n.txRelatedCollection;
    case TransactionOrderRole.payment:
      return l10n.txRelatedPayment;
    case TransactionOrderRole.customerRefund:
      return l10n.txRelatedCustomerRefund;
    case TransactionOrderRole.supplierRefund:
      return l10n.txRelatedSupplierRefund;
    case TransactionOrderRole.orderCost:
      return l10n.txRelatedOrderCost;
  }
}
