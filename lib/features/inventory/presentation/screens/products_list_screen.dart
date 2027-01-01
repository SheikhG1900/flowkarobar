import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flowkarobar/core/database/database.dart';
import 'package:flowkarobar/core/theme/app_colors.dart';
import 'package:flowkarobar/core/utils/amount_formatter.dart';
import 'package:flowkarobar/core/utils/toast_utils.dart';
import 'package:flowkarobar/features/catalog/presentation/screens/add_selling_product_screen.dart';
import 'package:flowkarobar/features/catalog/presentation/screens/selling_products_list_screen.dart';
import 'package:flowkarobar/features/inventory/domain/product_stock_filter.dart';
import 'package:flowkarobar/features/inventory/presentation/providers/inventory_provider.dart';
import 'package:flowkarobar/features/inventory/presentation/screens/add_product_screen.dart';
import 'package:flowkarobar/features/inventory/presentation/screens/product_details_screen.dart';
import 'package:flowkarobar/features/orders/presentation/widgets/order_entity_pickers.dart';
import 'package:flowkarobar/features/orders/presentation/widgets/order_widgets.dart';
import 'package:flowkarobar/features/premium/domain/premium_gate.dart';
import 'package:flowkarobar/features/premium/domain/premium_provider.dart';
import 'package:flowkarobar/features/production/presentation/screens/production_orders_list_screen.dart';
import 'package:flowkarobar/l10n/app_localizations.dart';
import 'package:flowkarobar/shared/widgets/app_floating_action_button.dart';
import 'package:flowkarobar/shared/widgets/hover_border_card.dart';
import 'package:flowkarobar/shared/widgets/pending_sync_badge.dart';
import 'package:flowkarobar/shared/widgets/shell_bottom_fab_inset.dart';
import 'package:flowkarobar/shared/widgets/swipeable_list_item.dart';
import 'package:material_symbols_icons/symbols.dart';

/// Sentinel filter value for products with no category.
const _uncategorizedFilter = '__uncategorized__';

class ProductsListScreen extends ConsumerStatefulWidget {
  final ProductStockAlertFilter initialStockFilter;

  const ProductsListScreen({
    super.key,
    this.initialStockFilter = ProductStockAlertFilter.all,
  });

  @override
  ConsumerState<ProductsListScreen> createState() => _ProductsListScreenState();
}

class _ProductsListScreenState extends ConsumerState<ProductsListScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final _search = TextEditingController();
  String _query = '';

  /// `null` = all categories.
  String? _categoryFilter;
  late ProductStockAlertFilter _stockFilter;

  @override
  void initState() {
    super.initState();
    _stockFilter = widget.initialStockFilter;
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) setState(() {});
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _search.dispose();
    super.dispose();
  }

  /// Called after [SwipeableListItem] (or hover pill) already confirmed delete.
  Future<void> _deleteProduct(Product product) async {
    final l10n = AppLocalizations.of(context)!;
    try {
      await ref.read(inventoryRepositoryProvider).deleteProduct(product.uuid);
      if (mounted) {
        ToastUtils.showSuccessToast(context, ref, l10n.productDeleted);
      }
    } catch (e) {
      if (mounted) {
        ToastUtils.showErrorToast(
            context, ref, l10n.errorOccurred(e.toString()));
      }
    }
  }

  void _openEditor({Product? product}) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddProductScreen(existing: product),
      ),
    );
  }

  Future<void> _openSellingEditor() async {
    if (!PremiumGate.ensurePremium(context, ref)) return;
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => const AddSellingProductScreen(),
      ),
    );
  }

  void _openDetails(Product product) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            ProductDetailsScreen(productUuid: product.uuid),
      ),
    );
  }

  List<Product> _filtered(
    List<Product> products, {
    required Map<String, ProductExpiryAlert> expiryAlerts,
    required Set<String> damagedProductIds,
  }) {
    Iterable<Product> items = products;
    final filter = _categoryFilter;
    if (filter == _uncategorizedFilter) {
      items = items.where((p) => p.categoryUuid == null);
    } else if (filter != null) {
      items = items.where((p) => p.categoryUuid == filter);
    }

    switch (_stockFilter) {
      case ProductStockAlertFilter.all:
        break;
      case ProductStockAlertFilter.lowStock:
        items = items.where(productIsLowStock);
        break;
      case ProductStockAlertFilter.outOfStock:
        items = items.where(productIsOutOfStock);
        break;
      case ProductStockAlertFilter.expiring:
        items = items.where(
          (p) =>
              (expiryAlerts[p.uuid] ?? ProductExpiryAlert.none) !=
              ProductExpiryAlert.none,
        );
        break;
      case ProductStockAlertFilter.damaged:
        items = items.where((p) => damagedProductIds.contains(p.uuid));
        break;
    }

    final q = _query.trim().toLowerCase();
    if (q.isNotEmpty) {
      items = items.where((p) {
        final name = p.name.toLowerCase();
        final sku = (p.sku ?? '').toLowerCase();
        return name.contains(q) || sku.contains(q);
      });
    }
    return items.toList();
  }

  /// Builds flat list entries: optional section headers + products.
  List<_ListEntry> _buildEntries({
    required List<Product> products,
    required Map<String, ProductCategory> categoriesById,
    required AppLocalizations l10n,
    required Map<String, ProductExpiryAlert> expiryAlerts,
    required Set<String> damagedProductIds,
  }) {
    final filtered = _filtered(
      products,
      expiryAlerts: expiryAlerts,
      damagedProductIds: damagedProductIds,
    );
    if (filtered.isEmpty) return const [];

    // Single-category filter → no section headers.
    if (_categoryFilter != null) {
      return [for (final p in filtered) _ListEntry.product(p)];
    }

    final grouped = <String?, List<Product>>{};
    for (final p in filtered) {
      grouped.putIfAbsent(p.categoryUuid, () => []).add(p);
    }

    final categoryIds = grouped.keys.toList()
      ..sort((a, b) {
        if (a == null) return 1;
        if (b == null) return -1;
        final an = categoriesById[a]?.name ?? '';
        final bn = categoriesById[b]?.name ?? '';
        return an.toLowerCase().compareTo(bn.toLowerCase());
      });

    final entries = <_ListEntry>[];
    for (final id in categoryIds) {
      final title = id == null
          ? l10n.uncategorized
          : (categoriesById[id]?.name ?? l10n.uncategorized);
      entries.add(_ListEntry.header(title));
      for (final p in grouped[id]!) {
        entries.add(_ListEntry.product(p));
      }
    }
    return entries;
  }

  Widget _buildProductsTab(
    BuildContext context, {
    required AppLocalizations l10n,
    required ThemeData theme,
  }) {
    final productsAsync = ref.watch(productsStreamProvider);
    final categoriesAsync = ref.watch(productCategoriesStreamProvider);

    return productsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text(l10n.errorOccurred(e.toString()))),
      data: (products) {
        if (products.isEmpty) {
          return OrderEmptyState(
            icon: Icons.inventory_2_outlined,
            message: l10n.noProductsYet,
            color: theme.colorScheme.primary,
          );
        }

        final categories =
            categoriesAsync.value ?? const <ProductCategory>[];
        final categoriesById = {
          for (final c in categories) c.uuid: c,
        };

        final usedCategoryIds = products
            .map((p) => p.categoryUuid)
            .whereType<String>()
            .toSet();
        final chipCategories = categories
            .where((c) => usedCategoryIds.contains(c.uuid))
            .toList()
          ..sort(
            (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
          );
        final hasUncategorized =
            products.any((p) => p.categoryUuid == null);

        final expiryAlerts =
            ref.watch(productExpiryAlertsProvider).value ?? const {};
        final damagedProductIds =
            ref.watch(damagedProductIdsProvider).value ?? const <String>{};

        final entries = _buildEntries(
          products: products,
          categoriesById: categoriesById,
          l10n: l10n,
          expiryAlerts: expiryAlerts,
          damagedProductIds: damagedProductIds,
        );

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (chipCategories.isNotEmpty || hasUncategorized)
              _CategoryFilterBar(
                allLabel: l10n.all,
                uncategorizedLabel: l10n.uncategorized,
                categories: chipCategories,
                showUncategorized: hasUncategorized,
                selected: _categoryFilter,
                onSelected: (value) =>
                    setState(() => _categoryFilter = value),
              ),
            _StockStatusFilterBar(
              selected: _stockFilter,
              onSelected: (value) => setState(() => _stockFilter = value),
            ),
            Expanded(
              child: entries.isEmpty
                  ? Center(
                      child: Text(
                        l10n.noResultsFound,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    )
                  : ListView.builder(
                      padding: EdgeInsets.fromLTRB(
                        16,
                        8,
                        16,
                        16 + ShellFabPadding.clearanceOf(context),
                      ),
                      itemCount: entries.length,
                      itemBuilder: (context, index) {
                        final entry = entries[index];
                        if (entry.isHeader) {
                          return Padding(
                            padding: EdgeInsets.only(
                              top: index == 0 ? 4 : 16,
                              bottom: 8,
                              left: 4,
                              right: 4,
                            ),
                            child: Text(
                              entry.header!,
                              style: theme.textTheme.titleSmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.2,
                              ),
                            ),
                          );
                        }

                        final product = entry.product!;
                        final category = product.categoryUuid == null
                            ? null
                            : categoriesById[product.categoryUuid];

                        final accent = parseCategoryColor(
                          category?.color,
                          AppColors.incomeColor,
                        );
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: SwipeableListItem(
                            key: ValueKey('product-swipe-${product.uuid}'),
                            enableEdit: true,
                            enableDelete: true,
                            editBackgroundColor: accent,
                            deleteBackgroundColor: AppColors.error,
                            borderRadius: 20,
                            confirmTitle: l10n.deleteProduct,
                            confirmMessage:
                                l10n.deleteProductConfirm(product.name),
                            onEdit: () => _openEditor(product: product),
                            onDelete: () => _deleteProduct(product),
                            child: _ProductCard(
                              product: product,
                              category: category,
                              expiryAlert: expiryAlerts[product.uuid] ??
                                  ProductExpiryAlert.none,
                              onTap: () => _openDetails(product),
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final onSellingTab = _tabController.index == 1;
    final isPremium = ref.watch(premiumProvider).isPremiumActive;
    final accent = onSellingTab
        ? AppColors.receivableColor
        : theme.colorScheme.primary;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.stock),
        actions: [
          IconButton(
            tooltip: l10n.productionOrders,
            icon: const Icon(Icons.precision_manufacturing_outlined),
            onPressed: () {
              if (!PremiumGate.ensurePremium(context, ref)) return;
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const ProductionOrdersListScreen(),
                ),
              );
            },
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: [
            Tab(text: l10n.products),
            Tab(text: l10n.sellingProducts),
          ],
        ),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              controller: _search,
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                hintText: l10n.search,
                prefixIcon: const Icon(Icons.search),
                filled: true,
                isDense: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        onPressed: () {
                          _search.clear();
                          setState(() => _query = '');
                        },
                        icon: const Icon(Icons.clear),
                      ),
              ),
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildProductsTab(context, l10n: l10n, theme: theme),
                isPremium
                    ? SellingProductsListScreen(
                        showAppBar: false,
                        showFab: false,
                        showSearch: false,
                        externalSearchQuery: _query,
                      )
                    : PremiumGate.lockedBody(context),
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: onSellingTab && !isPremium
          ? null
          : ShellFabPadding(
              child: AppFloatingActionButton(
                heroTag: 'stock_list_fab',
                backgroundColor: onSellingTab ? accent : null,
                foregroundColor: onSellingTab ? Colors.white : null,
                tooltip: onSellingTab ? l10n.newSellingProduct : l10n.addProduct,
                onPressed: () {
                  if (onSellingTab) {
                    _openSellingEditor();
                  } else {
                    _openEditor();
                  }
                },
                child: const Icon(Icons.add),
              ),
            ),
    );
  }
}

class _ListEntry {
  final String? header;
  final Product? product;

  const _ListEntry._({this.header, this.product});

  factory _ListEntry.header(String title) => _ListEntry._(header: title);

  factory _ListEntry.product(Product product) =>
      _ListEntry._(product: product);

  bool get isHeader => header != null;
}

class _CategoryFilterBar extends StatelessWidget {
  final String allLabel;
  final String uncategorizedLabel;
  final List<ProductCategory> categories;
  final bool showUncategorized;
  final String? selected;
  final ValueChanged<String?> onSelected;

  const _CategoryFilterBar({
    required this.allLabel,
    required this.uncategorizedLabel,
    required this.categories,
    required this.showUncategorized,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;

    Widget chip({
      required String label,
      required bool isSelected,
      required VoidCallback onTap,
      Color? accent,
      IconData? icon,
    }) {
      final color = accent ?? primary;
      return Padding(
        padding: const EdgeInsetsDirectional.only(end: 8),
        child: FilterChip(
          showCheckmark: false,
          avatar: icon == null
              ? null
              : Icon(
                  icon,
                  size: 14,
                  color: isSelected
                      ? color
                      : theme.colorScheme.onSurfaceVariant
                          .withValues(alpha: 0.7),
                ),
          label: Text(label),
          selected: isSelected,
          onSelected: (_) => onTap(),
          backgroundColor: theme.colorScheme.surface,
          selectedColor: color.withValues(alpha: 0.15),
          side: BorderSide(
            color: isSelected
                ? color
                : theme.colorScheme.outline.withValues(alpha: 0.4),
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          labelStyle: theme.textTheme.bodyMedium?.copyWith(
            color: isSelected ? color : theme.colorScheme.onSurfaceVariant,
            fontWeight: isSelected ? FontWeight.bold : null,
            fontSize: 12,
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: LayoutBuilder(
        builder: (context, constraints) {
          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: ConstrainedBox(
              constraints: BoxConstraints(minWidth: constraints.maxWidth),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  chip(
                    label: allLabel,
                    isSelected: selected == null,
                    onTap: () => onSelected(null),
                  ),
                  ...categories.map((c) {
                    final accent = parseCategoryColor(c.color, primary);
                    return chip(
                      label: c.name,
                      isSelected: selected == c.uuid,
                      accent: accent,
                      icon: categoryIconData(c),
                      onTap: () => onSelected(c.uuid),
                    );
                  }),
                  if (showUncategorized)
                    chip(
                      label: uncategorizedLabel,
                      isSelected: selected == _uncategorizedFilter,
                      icon: Symbols.category,
                      onTap: () => onSelected(_uncategorizedFilter),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _StockStatusFilterBar extends StatelessWidget {
  final ProductStockAlertFilter selected;
  final ValueChanged<ProductStockAlertFilter> onSelected;

  const _StockStatusFilterBar({
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final primary = theme.colorScheme.primary;

    Widget chip({
      required String label,
      required ProductStockAlertFilter value,
      required Color accent,
      IconData? icon,
      Key? key,
    }) {
      final isSelected = selected == value;
      return Padding(
        padding: const EdgeInsetsDirectional.only(end: 8),
        child: FilterChip(
          key: key,
          showCheckmark: false,
          avatar: icon == null
              ? null
              : Icon(
                  icon,
                  size: 14,
                  color: isSelected
                      ? accent
                      : theme.colorScheme.onSurfaceVariant
                          .withValues(alpha: 0.7),
                ),
          label: Text(label),
          selected: isSelected,
          onSelected: (_) => onSelected(value),
          backgroundColor: theme.colorScheme.surface,
          selectedColor: accent.withValues(alpha: 0.15),
          side: BorderSide(
            color: isSelected
                ? accent
                : theme.colorScheme.outline.withValues(alpha: 0.4),
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          labelStyle: theme.textTheme.bodyMedium?.copyWith(
            color: isSelected ? accent : theme.colorScheme.onSurfaceVariant,
            fontWeight: isSelected ? FontWeight.bold : null,
            fontSize: 12,
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
      child: LayoutBuilder(
        builder: (context, constraints) {
          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: ConstrainedBox(
              constraints: BoxConstraints(minWidth: constraints.maxWidth),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  chip(
                    key: const ValueKey('stock-filter-all'),
                    label: l10n.all,
                    value: ProductStockAlertFilter.all,
                    accent: primary,
                  ),
                  chip(
                    key: const ValueKey('stock-filter-low'),
                    label: l10n.lowStock,
                    value: ProductStockAlertFilter.lowStock,
                    accent: AppColors.warning,
                    icon: Icons.warning_amber_rounded,
                  ),
                  chip(
                    key: const ValueKey('stock-filter-out'),
                    label: l10n.outOfStock,
                    value: ProductStockAlertFilter.outOfStock,
                    accent: AppColors.expenseColor,
                    icon: Icons.remove_shopping_cart_outlined,
                  ),
                  chip(
                    key: const ValueKey('stock-filter-expiring'),
                    label: l10n.expiring,
                    value: ProductStockAlertFilter.expiring,
                    accent: AppColors.warning,
                    icon: Icons.hourglass_bottom_rounded,
                  ),
                  chip(
                    key: const ValueKey('stock-filter-damaged'),
                    label: l10n.damagedStock,
                    value: ProductStockAlertFilter.damaged,
                    accent: AppColors.warning,
                    icon: Icons.broken_image_outlined,
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _ProductLeading extends StatelessWidget {
  final Product product;
  final ProductCategory? category;
  final String serviceTooltip;

  const _ProductLeading({
    required this.product,
    required this.category,
    required this.serviceTooltip,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final avatar = productLeadingAvatar(
      product: product,
      category: category,
    );
    final showSync = product.isNotSynced == true;
    final showService = product.isService;

    if (!showService && !showSync) return avatar;

    final badgeColor = theme.colorScheme.primary;
    Widget body = SizedBox(
      width: 44,
      height: 44,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(child: Center(child: avatar)),
          if (showService)
            Positioned(
              right: -2,
              bottom: -2,
              child: Container(
                width: 18,
                height: 18,
                decoration: BoxDecoration(
                  color: theme.colorScheme.surface,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: badgeColor.withValues(alpha: 0.35),
                    width: 1,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: badgeColor.withValues(alpha: 0.2),
                      blurRadius: 4,
                      offset: const Offset(0, 1),
                    ),
                  ],
                ),
                child: Icon(
                  Icons.miscellaneous_services_outlined,
                  size: 11,
                  color: badgeColor,
                ),
              ),
            ),
          if (showSync)
            Positioned(
              right: showService ? -2 : -3,
              top: showService ? -2 : null,
              bottom: showService ? null : -3,
              child: const PendingSyncCornerBadge(iconSize: 11),
            ),
        ],
      ),
    );

    if (showService) {
      body = Tooltip(message: serviceTooltip, child: body);
    }
    return body;
  }
}

class _ProductCard extends StatelessWidget {
  final Product product;
  final ProductCategory? category;
  final ProductExpiryAlert expiryAlert;
  final VoidCallback onTap;

  const _ProductCard({
    required this.product,
    required this.category,
    required this.expiryAlert,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final isLowStock = productIsLowStock(product);
    final isExpired = expiryAlert == ProductExpiryAlert.expired;
    final isExpiring = expiryAlert == ProductExpiryAlert.expiring;
    final accent = isExpired
        ? AppColors.error
        : (isLowStock || isExpiring)
            ? AppColors.warning
            : parseCategoryColor(category?.color, AppColors.incomeColor);

    final muted = theme.colorScheme.onSurfaceVariant;
    final stockColor = isLowStock
        ? AppColors.warning
        : theme.colorScheme.onSurface;

    return HoverBorderCard(
      accent: accent,
      onTap: onTap,
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          _ProductLeading(
            product: product,
            category: category,
            serviceTooltip: l10n.serviceProduct,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product.name,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (product.sku != null &&
                    product.sku!.trim().isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    product.sku!,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
                if (isLowStock || isExpired || isExpiring) ...[
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      if (isLowStock)
                        OrderStatusChip(
                          label: l10n.lowStock,
                          color: AppColors.warning,
                          icon: Icons.warning_amber_rounded,
                        ),
                      if (isExpired)
                        OrderStatusChip(
                          label: l10n.expired,
                          color: AppColors.error,
                          icon: Icons.event_busy_outlined,
                        )
                      else if (isExpiring)
                        OrderStatusChip(
                          label: l10n.expiring,
                          color: AppColors.warning,
                          icon: Icons.hourglass_bottom_rounded,
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          if (!product.isService) ...[
            const SizedBox(width: 8),
            Directionality(
              textDirection: TextDirection.ltr,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    AmountFormatter.formatQuantity(product.stockQuantity),
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: stockColor,
                      fontWeight: FontWeight.w700,
                      height: 1,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    product.unit,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: isLowStock ? AppColors.warning : muted,
                      fontWeight: FontWeight.w600,
                      height: 1,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
