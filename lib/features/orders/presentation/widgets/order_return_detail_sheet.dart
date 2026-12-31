import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flowkarobar/core/theme/app_colors.dart';
import 'package:flowkarobar/core/utils/amount_formatter.dart';
import 'package:flowkarobar/core/utils/date_formatter.dart';
import 'package:flowkarobar/core/utils/toast_utils.dart';
import 'package:flowkarobar/features/orders/data/orders_repository.dart';
import 'package:flowkarobar/features/orders/domain/order_return_disposition.dart';
import 'package:flowkarobar/features/orders/domain/order_shipment.dart';
import 'package:flowkarobar/features/orders/domain/return_batch_labels.dart';
import 'package:flowkarobar/features/orders/presentation/providers/orders_provider.dart';
import 'package:flowkarobar/features/orders/presentation/widgets/order_widgets.dart';
import 'package:flowkarobar/features/settings/presentation/providers/settings_provider.dart';
import 'package:flowkarobar/l10n/app_localizations.dart';
import 'package:flowkarobar/shared/widgets/batch_label_widgets.dart';

/// Shared return detail drawer used from order detail and the Returns list.
Future<void> showOrderReturnDetailSheet({
  required BuildContext context,
  required WidgetRef ref,
  required OrderReturnView returnView,
  required String dateFormat,
  VoidCallback? onMutated,
  VoidCallback? onOpenOrder,
}) {
  final l10n = AppLocalizations.of(context)!;
  final theme = Theme.of(context);
  final muted = theme.colorScheme.onSurfaceVariant;
  final dateText = AppDateFormatter.formatDate(
    returnView.at,
    pattern: dateFormat,
  );
  final dispositionColor =
      returnView.isClaimed ? AppColors.payableColor : AppColors.info;
  final dispositionLabel = returnView.isClaimed
      ? l10n.returnDispositionClaimed
      : l10n.returnDispositionReplacement;
  final seqLabel = returnView.returnSeq != null && returnView.returnSeq! > 0
      ? l10n.deliverySequence(returnView.returnSeq!)
      : returnView.returnNumber;
  final notes = returnView.notes?.trim();
  final showCredit = returnView.isClaimed && returnView.creditAmount > 1e-9;
  final typeColor = orderTypeColor(returnView.orderType);
  final sideLabel =
      returnView.isSale ? l10n.saleReturn : l10n.purchaseReturn;
  final orderLabel = returnView.orderNumber.trim().isNotEmpty
      ? returnView.orderNumber
      : l10n.orderDetails;

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) {
      return Container(
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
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
                  child: _ReturnDetailHeaderCard(
                    accent: dispositionColor,
                    title: '$dateText · $seqLabel',
                    heroAmount: showCredit
                        ? formatOrderAmount(ref, returnView.creditAmount)
                        : null,
                    heroAmountLabel: showCredit ? l10n.returnCredit : null,
                    metaChips: [
                      _ReturnSheetMetaChip(
                        icon: returnView.isSale
                            ? Icons.point_of_sale_rounded
                            : Icons.shopping_cart_outlined,
                        label: sideLabel,
                      ),
                      if (returnView.orderNumber.trim().isNotEmpty)
                        _ReturnSheetMetaChip(
                          icon: Icons.receipt_long_outlined,
                          label: returnView.orderNumber,
                        ),
                      _ReturnSheetMetaChip(
                        icon: returnView.isClaimed
                            ? Icons.paid_outlined
                            : Icons.replay_outlined,
                        label: dispositionLabel,
                      ),
                      if (returnView.hasPackageLines)
                        _ReturnSheetMetaChip(
                          icon: Icons.inventory_2_outlined,
                          label: l10n.deliveryLinePackage,
                        ),
                      if (returnView.hasStandaloneLines)
                        _ReturnSheetMetaChip(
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
                        for (var i = 0; i < returnView.lines.length; i++) ...[
                          if (i > 0) const SizedBox(height: 8),
                          _ReturnShipmentLineRow(
                            line: returnView.lines[i].toShipmentLine(),
                            accent: dispositionColor,
                            exclusiveBatchLabelKeys: ref
                                .watch(operatingDefaultsProvider)
                                .exclusiveBatchLabelKeys,
                          ),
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
                      if (!returnView.isClaimed) ...[
                        const SizedBox(height: 12),
                        FutureBuilder<({bool canClaim, double credit})>(
                          future: ref
                              .read(ordersRepositoryProvider)
                              .previewClaimReturnEligibility(returnView.uuid),
                          builder: (context, snap) {
                            final canClaim = snap.data?.canClaim ?? false;
                            final credit = snap.data?.credit ?? 0.0;
                            final loading =
                                snap.connectionState != ConnectionState.done;
                            return _ReturnSheetActionTile(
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
                                context: context,
                                sheetContext: sheetContext,
                                ref: ref,
                                returnView: returnView,
                                credit: credit,
                                onMutated: onMutated,
                              ),
                            );
                          },
                        ),
                      ],
                      if (onOpenOrder != null) ...[
                        const SizedBox(height: 4),
                        _ReturnSheetActionTile(
                          icon: Icons.open_in_new_rounded,
                          color: typeColor,
                          title: l10n.openRelatedOrder,
                          subtitle: orderLabel,
                          onTap: () {
                            Navigator.pop(sheetContext);
                            onOpenOrder();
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

void _toastAfterSheetClosed(
  BuildContext context,
  BuildContext sheetContext,
  void Function() showToast,
) {
  if (sheetContext.mounted) {
    Navigator.pop(sheetContext);
  }
  WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!context.mounted) return;
    showToast();
  });
}

Future<void> _claimReplacement({
  required BuildContext context,
  required BuildContext sheetContext,
  required WidgetRef ref,
  required OrderReturnView returnView,
  required double credit,
  VoidCallback? onMutated,
}) async {
  final l10n = AppLocalizations.of(context)!;
  final repo = ref.read(ordersRepositoryProvider);
  if (!context.mounted) return;

  final accent =
      returnView.isSale ? AppColors.payableColor : AppColors.receivableColor;
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => _ReturnClaimConfirmDialog(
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

class _ReturnDetailHeaderCard extends StatelessWidget {
  final Color accent;
  final String title;
  final List<Widget> metaChips;
  final String? notes;
  final String? heroAmount;
  final String? heroAmountLabel;

  const _ReturnDetailHeaderCard({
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

class _ReturnSheetMetaChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _ReturnSheetMetaChip({required this.icon, required this.label});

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

class _ReturnSheetActionTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;
  final bool enabled;

  const _ReturnSheetActionTile({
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
                            color: !enabled ? muted : null,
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

class _ReturnShipmentLineRow extends StatelessWidget {
  final OrderShipmentLineView line;
  final Color accent;
  final Set<String> exclusiveBatchLabelKeys;

  const _ReturnShipmentLineRow({
    required this.line,
    required this.accent,
    this.exclusiveBatchLabelKeys = const {},
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final muted = theme.colorScheme.onSurfaceVariant;
    final fromPackage = line.isFromPackage;
    final kindColor = fromPackage ? accent : muted;
    final batch = line.batchLabel?.trim() ?? '';
    final hasBatch = batch.isNotEmpty;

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
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        line.productName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (hasBatch) ...[
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          batch,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: isExclusiveBatchLabel(
                              batch,
                              exclusiveBatchLabelKeys,
                            )
                                ? AppColors.warning
                                : muted,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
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

class _ReturnClaimConfirmDialog extends StatelessWidget {
  final double credit;
  final String amountText;
  final Color accent;

  const _ReturnClaimConfirmDialog({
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
              fontSize: AmountFormatter.getFontSize(credit).clamp(28.0, 40.0),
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
