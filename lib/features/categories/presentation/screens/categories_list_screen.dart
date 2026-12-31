import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flowkarobar/core/theme/app_colors.dart';
import 'package:flowkarobar/core/utils/amount_formatter.dart';
import 'package:flowkarobar/core/utils/localization_helper.dart';
import 'package:flowkarobar/core/utils/toast_utils.dart';
import 'package:flowkarobar/features/categories/domain/category_catalog.dart';
import 'package:flowkarobar/features/categories/domain/category_stock_models.dart';
import 'package:flowkarobar/features/categories/presentation/providers/categories_provider.dart';
import 'package:flowkarobar/features/categories/presentation/screens/add_category_screen.dart';
import 'package:flowkarobar/features/categories/presentation/screens/category_details_screen.dart';
import 'package:flowkarobar/features/categories/presentation/screens/edit_category_screen.dart';
import 'package:flowkarobar/features/orders/presentation/widgets/order_entity_pickers.dart';
import 'package:flowkarobar/features/orders/presentation/widgets/order_widgets.dart';
import 'package:flowkarobar/features/premium/domain/premium_gate.dart';
import 'package:flowkarobar/features/premium/domain/premium_provider.dart';
import 'package:flowkarobar/l10n/app_localizations.dart';
import 'package:flowkarobar/shared/providers/currency_provider.dart';
import 'package:flowkarobar/shared/widgets/app_floating_action_button.dart';
import 'package:flowkarobar/shared/widgets/hover_border_card.dart';
import 'package:flowkarobar/shared/widgets/pending_sync_badge.dart';
import 'package:flowkarobar/shared/widgets/swipeable_list_item.dart';
import 'package:material_symbols_icons/symbols.dart';

class CategoriesListScreen extends ConsumerWidget {
  /// Kept for call-site compatibility; income/expense tabs were removed.
  final int initialIndex;
  const CategoriesListScreen({super.key, this.initialIndex = 0});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final rowsAsync = ref.watch(catalogCategoryRowsProvider);
    final currency = ref.watch(currentCurrencyProvider).value;
    final bottom = MediaQuery.viewPaddingOf(context).bottom;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.categories),
      ),
      floatingActionButton: AppFloatingActionButton(
        heroTag: 'categories_list_fab',
        tooltip: l10n.addCategory,
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AddCategoryScreen()),
          );
        },
        child: const Icon(Icons.add),
      ),
      body: rowsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text(l10n.errorOccurred(e.toString()))),
        data: (rows) {
          if (rows.isEmpty) {
            return OrderEmptyState(
              icon: Symbols.category,
              message: l10n.noCategoriesYet,
              color: theme.colorScheme.primary,
            );
          }

          final totalStock = rows.fold<double>(
            0,
            (sum, row) => sum + row.stock.stockValue,
          );

          return ListView.builder(
            padding: EdgeInsets.fromLTRB(16, 8, 16, 88 + bottom),
            itemCount: rows.length + 1,
            itemBuilder: (context, index) {
              if (index == 0) {
                return _OverallStockHeader(
                  stockValue: totalStock,
                  currency: currency,
                );
              }
              final row = rows[index - 1];
              return _CategoryStockCard(row: row, currency: currency);
            },
          );
        },
      ),
    );
  }
}

class _OverallStockHeader extends StatelessWidget {
  final double stockValue;
  final dynamic currency;

  const _OverallStockHeader({
    required this.stockValue,
    required this.currency,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    if (currency == null) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: theme.cardColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: theme.dividerColor.withValues(alpha: 0.5),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  l10n.stockValue,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(width: 8),
                _OverallChip(label: l10n.overall),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              l10n.categoryCurrentOnHand,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              AmountFormatter.formatWithCurrency(stockValue, currency),
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: AppColors.receivableColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OverallChip extends StatelessWidget {
  final String label;
  const _OverallChip({required this.label});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: theme.colorScheme.primary.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: theme.textTheme.labelSmall?.copyWith(
          color: theme.colorScheme.primary,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _CategoryStockCard extends ConsumerWidget {
  final CategoryCatalogRow row;
  final dynamic currency;

  const _CategoryStockCard({
    required this.row,
    required this.currency,
  });

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context)!;
    final category = row.category;
    if (category == null) return;
    final repo = ref.read(categoriesRepositoryProvider);

    if (CategoryCatalog.isSystemCashCategory(category.uuid)) {
      ToastUtils.showErrorToast(context, ref, l10n.categoryCannotDeleteSystem);
      return;
    }
    if (await repo.categoryHasProducts(category.uuid)) {
      if (context.mounted) {
        ToastUtils.showErrorToast(context, ref, l10n.categoryCannotDeleteInUse);
      }
      return;
    }

    final hasTransactions = await repo.categoryHasTransactions(category.uuid);
    try {
      await repo.softDeleteCategory(category.uuid);
      if (context.mounted) {
        ToastUtils.showSuccessToast(
          context,
          ref,
          hasTransactions
              ? l10n.categoryHiddenSuccessfully
              : l10n.categoryDeletedSuccessfully,
        );
      }
    } catch (e) {
      if (context.mounted) {
        ToastUtils.showErrorToast(
            context, ref, l10n.errorOccurred(e.toString()));
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final category = row.category;
    final isUncategorized = row.isUncategorized;
    final color = isUncategorized
        ? theme.colorScheme.onSurfaceVariant
        : parseCategoryColor(category?.color, theme.colorScheme.primary);
    final isPremium = ref.watch(premiumProvider).isPremium;
    final mapped = category == null
        ? null
        : ref.watch(categoriesListProvider).value
            ?.where((c) => c.uuid == category.uuid)
            .firstOrNull;
    final isLocked = !isPremium &&
        mapped != null &&
        !mapped.isDefault &&
        mapped.addSeq > PremiumGate.categoryTotalLimit;
    final name = isUncategorized
        ? l10n.uncategorized
        : LocalizationHelper.getLocalizedCategoryName(context, category!.name);

    if (currency == null) return const SizedBox.shrink();

    final card = HoverBorderCard(
      accent: color,
      onTap: isLocked
          ? () => PremiumGate.showPremiumDialog(context)
          : () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => CategoryDetailsScreen(
                    categoryUuid: isUncategorized
                        ? CategoryCatalog.uncategorizedUuid
                        : category!.uuid,
                  ),
                ),
              );
            },
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: Icon(
                  isUncategorized
                      ? Symbols.category
                      : categoryIconData(category),
                  color: color,
                ),
              ),
              if (category?.isNotSynced == true)
                const Positioned(
                  right: -2,
                  top: -2,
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
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  l10n.categoryProductCount(row.stock.productCount),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                if (row.stock.lowStockCount > 0 ||
                    row.stock.outOfStockCount > 0) ...[
                  const SizedBox(height: 2),
                  Text(
                    [
                      if (row.stock.lowStockCount > 0)
                        l10n.categoryLowStockCount(row.stock.lowStockCount),
                      if (row.stock.outOfStockCount > 0)
                        l10n.categoryOutOfStockCount(row.stock.outOfStockCount),
                    ].join(' · '),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: AppColors.warning,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                l10n.overall,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                AmountFormatter.formatWithCurrency(
                  row.stock.stockValue,
                  currency,
                ),
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ],
      ),
    );

    if (isUncategorized) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: card,
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: SwipeableListItem(
        enableEdit: true,
        enableDelete: true,
        editBackgroundColor: color,
        deleteBackgroundColor: AppColors.error,
        borderRadius: 20,
        onEdit: isLocked
            ? null
            : () async {
                final mappedCategory =
                    await ref.read(categoriesRepositoryProvider).getCategoryByUuid(
                          category!.uuid,
                        );
                if (mappedCategory == null || !context.mounted) return;
                await Navigator.push<bool>(
                  context,
                  MaterialPageRoute(
                    builder: (_) => EditCategoryScreen(category: mappedCategory),
                  ),
                );
              },
        onDelete: isLocked ? null : () => _delete(context, ref),
        child: card,
      ),
    );
  }
}
