import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flowkarobar/core/database/database.dart';
import 'package:flowkarobar/features/inventory/data/inventory_repository.dart';
import 'package:flowkarobar/features/inventory/domain/batch_models.dart';
import 'package:flowkarobar/features/inventory/domain/product_stock_filter.dart';
import 'package:flowkarobar/shared/providers/database_provider.dart';

final inventoryRepositoryProvider = Provider<InventoryRepository>((ref) {
  final db = ref.watch(databaseProvider);
  return InventoryRepository(db);
});

final productCategoriesStreamProvider =
    StreamProvider<List<ProductCategory>>((ref) {
  return ref.watch(inventoryRepositoryProvider).watchAllCategories();
});

final productsStreamProvider = StreamProvider<List<Product>>((ref) {
  return ref.watch(inventoryRepositoryProvider).watchAllProducts();
});

final productStreamProvider =
    StreamProvider.family<Product?, String>((ref, productUuid) {
  return ref.watch(inventoryRepositoryProvider).watchProduct(productUuid);
});

final lowStockProductsStreamProvider = StreamProvider<List<Product>>((ref) {
  return ref.watch(inventoryRepositoryProvider).watchLowStockProducts();
});

final expiringBatchesStreamProvider =
    StreamProvider.family<List<ProductBatche>, int>((ref, days) {
  return ref
      .watch(inventoryRepositoryProvider)
      .watchExpiringSoonBatches(daysThreshold: days);
});

/// Per-product expiry alert for remaining lots in the dashboard window.
final productExpiryAlertsProvider =
    Provider<AsyncValue<Map<String, ProductExpiryAlert>>>((ref) {
  final batchesAsync = ref.watch(
    expiringBatchesStreamProvider(productExpiringLotsDaysThreshold),
  );
  return batchesAsync.whenData((lots) {
    final alerts = <String, ProductExpiryAlert>{};
    for (final lot in lots) {
      final next = expiryAlertForDate(lot.expiryDate);
      if (next == ProductExpiryAlert.none) continue;
      final current = alerts[lot.productUuid] ?? ProductExpiryAlert.none;
      if (current == ProductExpiryAlert.expired) continue;
      alerts[lot.productUuid] = next;
    }
    return alerts;
  });
});

/// Open DAMAGED-pool remaining qty + distinct product count (dashboard).
final damagedStockSummaryProvider =
    StreamProvider<({int productCount, double quantity})>((ref) {
  return ref.watch(inventoryRepositoryProvider).watchDamagedStockSummary();
});

final damagedProductIdsProvider = StreamProvider<Set<String>>((ref) {
  return ref.watch(inventoryRepositoryProvider).watchDamagedProductIds();
});

final productBatchesStreamProvider =
    StreamProvider.family<List<ProductBatche>, String>((ref, productUuid) {
  return ref
      .watch(inventoryRepositoryProvider)
      .watchBatchesForProduct(productUuid);
});

/// PO / receipt context keyed by lot uuid for a product's purchase lots.
final productLotSourcesProvider = FutureProvider.autoDispose
    .family<Map<String, LotPurchaseContext>, String>((ref, productUuid) async {
  final batchesAsync = ref.watch(productBatchesStreamProvider(productUuid));
  final batches = batchesAsync.value;
  if (batches == null || batches.isEmpty) return const {};
  return ref.read(inventoryRepositoryProvider).getLotPurchaseContexts(batches);
});
