import 'package:flutter/material.dart';
import 'package:flowpaisa/core/database/database.dart';
import 'package:flowpaisa/core/theme/app_colors.dart';
import 'package:flowpaisa/core/utils/amount_formatter.dart';
import 'package:flowpaisa/features/orders/domain/order_aging.dart';
import 'package:flowpaisa/l10n/app_localizations.dart';
import 'package:flowpaisa/shared/widgets/form_section_card.dart';

/// Elegant aging report: 2-column label/value grid.
class AgingBreakdownCard extends StatelessWidget {
  final String title;
  final AgingBreakdown breakdown;
  final Color accent;
  final AppCurrency currency;
  final IconData? icon;

  const AgingBreakdownCard({
    super.key,
    required this.title,
    required this.breakdown,
    required this.accent,
    required this.currency,
    this.icon,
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

  @override
  Widget build(BuildContext context) {
    if (breakdown.isEmpty) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final isLight = theme.brightness == Brightness.light;
    final buckets = AgingBucket.values;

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
      );
    }

    return FormSectionCard(
      title: title,
      icon: icon ?? Icons.timelapse_outlined,
      accentColor: accent,
      // Tighter top padding so title→grid gap matches other sections.
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Thin proportion strip — secondary to the grid.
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
        ),
      ],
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

  const _AgingGridCell({
    required this.label,
    required this.amount,
    required this.color,
    required this.hasValue,
    required this.isLight,
    required this.muted,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final fillAlpha = hasValue ? (isLight ? 0.08 : 0.14) : (isLight ? 0.03 : 0.06);
    final railAlpha = hasValue ? 1.0 : 0.35;

    return Container(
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
                      color: hasValue
                          ? color
                          : muted.withValues(alpha: 0.55),
                      height: 1.15,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
