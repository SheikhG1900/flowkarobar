import 'package:flutter/material.dart';
import 'package:flowpaisa/core/database/database.dart';
import 'package:flowpaisa/core/theme/app_colors.dart';
import 'package:flowpaisa/core/utils/amount_formatter.dart';
import 'package:flowpaisa/core/utils/date_formatter.dart';
import 'package:flowpaisa/features/accounts/presentation/widgets/account_card_background_patterns.dart';
import 'package:flowpaisa/features/orders/domain/order_aging.dart';
import 'package:flowpaisa/features/orders/domain/order_balance.dart';
import 'package:flowpaisa/features/orders/presentation/screens/order_detail_screen.dart';
import 'package:flowpaisa/l10n/app_localizations.dart';
import 'package:flowpaisa/shared/widgets/form_section_card.dart';

/// Aging report card: optional gradient hero total + bucket grid.
///
/// When [orders] + [orderType] are provided, non-empty buckets open a sheet of
/// matching open orders (tappable → order detail).
class AgingBreakdownCard extends StatelessWidget {
  final String title;
  final AgingBreakdown breakdown;
  final Color accent;
  final AppCurrency currency;
  final IconData? icon;
  final List<Order>? orders;
  final String? orderType;
  final String? dateFormat;
  /// When true (and not [heroHeader]), show total opposite the section title.
  final bool showTotal;
  /// When false, render only the strip + grid.
  final bool showSectionHeader;
  /// Gradient hero total on top of the same card (dashboard / contact style).
  final bool heroHeader;
  /// Gradient for [heroHeader]; defaults from [accent] family.
  final LinearGradient? heroGradient;
  final VoidCallback? onHeroLongPress;

  const AgingBreakdownCard({
    super.key,
    required this.title,
    required this.breakdown,
    required this.accent,
    required this.currency,
    this.icon,
    this.orders,
    this.orderType,
    this.dateFormat,
    this.showTotal = false,
    this.showSectionHeader = true,
    this.heroHeader = false,
    this.heroGradient,
    this.onHeroLongPress,
  });

  static Color bucketColor(AgingBucket bucket, Color accent) {
    switch (bucket) {
      case AgingBucket.current:
        return accent;
      case AgingBucket.d1to30:
        return AppColors.warning;
      case AgingBucket.d31to60:
        return AppColors.warningOrange;
      case AgingBucket.d61to90:
        return const Color(0xFFEF6C00);
      case AgingBucket.d90plus:
        return AppColors.error;
    }
  }

  static String bucketLabel(AppLocalizations l10n, AgingBucket bucket) {
    switch (bucket) {
      case AgingBucket.current:
        return l10n.agingCurrent;
      case AgingBucket.d1to30:
        return l10n.aging1to30;
      case AgingBucket.d31to60:
        return l10n.aging31to60;
      case AgingBucket.d61to90:
        return l10n.aging61to90;
      case AgingBucket.d90plus:
        return l10n.aging90Plus;
    }
  }

  void _showBucketOrders(BuildContext context, AgingBucket bucket) {
    final type = orderType;
    final source = orders;
    if (type == null || source == null) return;

    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final color = bucketColor(bucket, accent);
    final label = bucketLabel(l10n, bucket);
    final matched = ordersInAgingBucket(
      source,
      orderType: type,
      bucket: bucket,
    );
    final pattern = dateFormat;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.55,
          minChildSize: 0.35,
          maxChildSize: 0.9,
          builder: (context, scrollController) {
            return Column(
              children: [
                const SizedBox(height: 8),
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.onSurfaceVariant
                        .withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  child: Row(
                    children: [
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          '$title · $label',
                          style: theme.textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                      ),
                      Text(
                        AmountFormatter.formatWithCurrency(
                          breakdown.amountFor(bucket),
                          currency,
                        ),
                        textDirection: TextDirection.ltr,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: color,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: matched.isEmpty
                      ? Center(
                          child: Text(
                            l10n.noOrdersFound,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        )
                      : ListView.separated(
                          controller: scrollController,
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                          itemCount: matched.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 8),
                          itemBuilder: (context, index) {
                            final order = matched[index];
                            final due = orderBalanceDue(order);
                            final dueDate = order.dueDate ?? order.orderDate;
                            return Material(
                              color: theme.cardColor,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                                side: BorderSide(
                                  color: theme.dividerColor
                                      .withValues(alpha: 0.5),
                                ),
                              ),
                              child: ListTile(
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                title: Text(
                                  order.orderNumber,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w600),
                                ),
                                subtitle: Text(
                                  '${l10n.dueDate}: ${AppDateFormatter.formatDate(dueDate, pattern: pattern)}',
                                ),
                                trailing: Text(
                                  AmountFormatter.formatWithCurrency(
                                      due, currency),
                                  textDirection: TextDirection.ltr,
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: color,
                                  ),
                                ),
                                onTap: () {
                                  Navigator.pop(sheetContext);
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => OrderDetailScreen(
                                          orderUuid: order.uuid),
                                    ),
                                  );
                                },
                              ),
                            );
                          },
                        ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildGrid(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final isLight = theme.brightness == Brightness.light;
    final buckets = AgingBucket.values;
    final canDrill = orders != null && orderType != null;

    Widget cell(AgingBucket bucket) {
      final amount = breakdown.amountFor(bucket);
      final hasValue = amount > 0.001;
      final color = bucketColor(bucket, accent);
      final amountText = hasValue
          ? AmountFormatter.formatWithCurrency(amount, currency)
          : '—';

      return _AgingGridCell(
        label: bucketLabel(l10n, bucket),
        amount: amountText,
        color: color,
        hasValue: hasValue,
        isLight: isLight,
        muted: theme.colorScheme.onSurfaceVariant,
        onTap: canDrill && hasValue
            ? () => _showBucketOrders(context, bucket)
            : null,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: SizedBox(
            height: 4,
            child: Row(
              textDirection: TextDirection.ltr,
              children: [
                for (final b in buckets)
                  if (breakdown.amountFor(b) > 0.001)
                    Expanded(
                      flex: (breakdown.amountFor(b) * 1000)
                          .round()
                          .clamp(1, 1000000),
                      child: ColoredBox(color: bucketColor(b, accent)),
                    ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(child: cell(AgingBucket.current)),
            const SizedBox(width: 8),
            Expanded(child: cell(AgingBucket.d1to30)),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(child: cell(AgingBucket.d31to60)),
            const SizedBox(width: 8),
            Expanded(child: cell(AgingBucket.d61to90)),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(child: cell(AgingBucket.d90plus)),
            const SizedBox(width: 8),
            const Expanded(child: SizedBox.shrink()),
          ],
        ),
      ],
    );
  }

  Widget _buildHeroCard(BuildContext context) {
    final theme = Theme.of(context);
    final headerIcon = icon ?? Icons.timelapse_outlined;
    final gradient = heroGradient ??
        LinearGradient(
          colors: [accent, accent.withValues(alpha: 0.82)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        );
    final totalStr =
        AmountFormatter.formatWithCurrency(breakdown.total, currency);

    return Material(
      color: theme.cardColor,
      elevation: 1.5,
      shadowColor: theme.shadowColor.withValues(alpha: 0.04),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: theme.dividerColor.withValues(alpha: 0.55),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ClipRect(
            child: DecoratedBox(
              decoration: BoxDecoration(gradient: gradient),
              child: Stack(
                clipBehavior: Clip.hardEdge,
                children: [
                  accountCardDecorativeBackgroundIcon(
                    headerIcon,
                    offset: -8,
                    size: 88,
                    opacity: 0.16,
                    mirrorInRtl: true,
                  ),
                  Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onLongPress: onHeroLongPress,
                      hoverColor: Colors.transparent,
                      highlightColor: Colors.transparent,
                      splashColor: Colors.white.withValues(alpha: 0.06),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(12, 12, 12, 14),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  headerIcon,
                                  color: Colors.white.withValues(alpha: 0.9),
                                  size: 14,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  title,
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    color: Colors.white.withValues(alpha: 0.9),
                                    fontWeight: FontWeight.w500,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              totalStr,
                              textDirection: TextDirection.ltr,
                              style: theme.textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.bold,
                                fontSize: 22,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
            child: _buildGrid(context),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (breakdown.isEmpty) return const SizedBox.shrink();

    if (heroHeader) return _buildHeroCard(context);

    final grid = _buildGrid(context);
    if (!showSectionHeader) return grid;

    return FormSectionCard(
      title: title,
      icon: icon ?? Icons.timelapse_outlined,
      accentColor: accent,
      subtitle: showTotal
          ? AmountFormatter.formatWithCurrency(breakdown.total, currency)
          : null,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
      children: [grid],
    );
  }
}

class _AgingGridCell extends StatelessWidget {
  final String label;
  final String amount;
  final Color color;
  final bool hasValue;
  final bool isLight;
  final Color muted;
  final VoidCallback? onTap;

  const _AgingGridCell({
    required this.label,
    required this.amount,
    required this.color,
    required this.hasValue,
    required this.isLight,
    required this.muted,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final fillAlpha =
        hasValue ? (isLight ? 0.08 : 0.14) : (isLight ? 0.03 : 0.06);
    final railAlpha = hasValue ? 1.0 : 0.35;

    final body = Container(
      padding: const EdgeInsets.fromLTRB(0, 10, 12, 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: fillAlpha),
        borderRadius: BorderRadius.circular(12),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              width: 3,
              margin: const EdgeInsetsDirectional.only(end: 10),
              decoration: BoxDecoration(
                color: color.withValues(alpha: railAlpha),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: muted.withValues(alpha: hasValue ? 0.95 : 0.65),
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.15,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    amount,
                    textDirection: TextDirection.ltr,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: hasValue ? color : muted.withValues(alpha: 0.55),
                      height: 1.15,
                    ),
                  ),
                ],
              ),
            ),
            if (onTap != null)
              Icon(
                Icons.chevron_right,
                size: 16,
                color: muted.withValues(alpha: 0.55),
              ),
          ],
        ),
      ),
    );

    if (onTap == null) return body;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: body,
      ),
    );
  }
}
