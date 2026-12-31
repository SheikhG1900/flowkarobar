import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flowkarobar/core/constants/app_constants.dart';
import 'package:flowkarobar/core/database/database.dart';
import 'package:flowkarobar/features/catalog/domain/catalog_pricing.dart';
import 'package:flowkarobar/features/inventory/domain/batch_models.dart';
import 'package:flowkarobar/features/inventory/domain/order_costing.dart';
import 'package:flowkarobar/features/orders/domain/return_batch_labels.dart';
import 'package:uuid/uuid.dart';

/// One FEFO allocation slice when consuming across lots.
class BatchAllocation {
  final String batchUuid;
  final double quantity;
  final double effectiveCost;

  const BatchAllocation({
    required this.batchUuid,
    required this.quantity,
    required this.effectiveCost,
  });
}

/// One line to receive against a PO item (1 shipment line → 1 lot).
class ReceiveLineInput {
  final String orderItemUuid;
  final double quantity;
  final String? batchLabel;
  final DateTime? manufactureDate;
  final DateTime? expiryDate;

  const ReceiveLineInput({
    required this.orderItemUuid,
    required this.quantity,
    this.batchLabel,
    this.manufactureDate,
    this.expiryDate,
  });
}

class InventoryRepository {
  final AppDatabase _db;

  InventoryRepository(this._db);

  // ==========================================
  // Product Categories
  // ==========================================

  Stream<List<ProductCategory>> watchAllCategories() {
    return (_db.select(_db.productCategories)
          ..where((c) => c.isDeleted.equals(false))
          ..orderBy([(c) => OrderingTerm.asc(c.name)]))
        .watch();
  }

  Future<String> createCategory(ProductCategoriesCompanion category) async {
    final uuid =
        category.uuid.present ? category.uuid.value : const Uuid().v4();
    await _db.into(_db.productCategories).insert(
          category.copyWith(
            uuid: Value(uuid),
            isNotSynced: const Value(true),
          ),
        );
    return uuid;
  }

  Future<bool> updateCategory(ProductCategory category) {
    return _db
        .update(_db.productCategories)
        .replace(category.copyWith(isNotSynced: true));
  }

  Future<int> deleteCategory(String uuid) {
    return (_db.update(_db.productCategories)
          ..where((c) => c.uuid.equals(uuid)))
        .write(
      ProductCategoriesCompanion(
        isDeleted: const Value(true),
        isNotSynced: const Value(true),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  // ==========================================
  // Products
  // ==========================================

  Stream<List<Product>> watchAllProducts() {
    return (_db.select(_db.products)
          ..where((p) => p.isDeleted.equals(false))
          ..orderBy([(p) => OrderingTerm.asc(p.name)]))
        .watch();
  }

  /// One-shot list for pickers (avoids StreamProvider.future hangs).
  Future<List<Product>> getAllProducts() {
    return (_db.select(_db.products)
          ..where((p) => p.isDeleted.equals(false))
          ..orderBy([(p) => OrderingTerm.asc(p.name)]))
        .get();
  }

  Future<List<ProductCategory>> getAllCategories() {
    return (_db.select(_db.productCategories)
          ..where((c) => c.isDeleted.equals(false))
          ..orderBy([(c) => OrderingTerm.asc(c.name)]))
        .get();
  }

  Stream<List<Product>> watchLowStockProducts() {
    return (_db.select(_db.products)
          ..where((p) =>
              p.isDeleted.equals(false) &
              p.stockQuantity.isSmallerThan(p.minStockAlert)))
        .watch();
  }

  Future<Product?> getProduct(String uuid) {
    return (_db.select(_db.products)
          ..where((p) => p.uuid.equals(uuid) & p.isDeleted.equals(false)))
        .getSingleOrNull();
  }

  Stream<Product?> watchProduct(String uuid) {
    return (_db.select(_db.products)
          ..where((p) => p.uuid.equals(uuid) & p.isDeleted.equals(false)))
        .watch()
        .map((rows) => rows.isEmpty ? null : rows.first);
  }

  Future<ProductCategory?> getCategory(String uuid) {
    return (_db.select(_db.productCategories)
          ..where((c) => c.uuid.equals(uuid) & c.isDeleted.equals(false)))
        .getSingleOrNull();
  }

  Future<String> createProduct(ProductsCompanion product) async {
    final uuid = product.uuid.present ? product.uuid.value : const Uuid().v4();
    await _db.into(_db.products).insert(
          product.copyWith(
            uuid: Value(uuid),
            isNotSynced: const Value(true),
          ),
        );
    return uuid;
  }

  /// Creates a product and, when [openingQuantity] > 0, an OPENING manual lot.
  Future<String> createProductWithOpeningStock({
    required ProductsCompanion product,
    double openingQuantity = 0,
  }) async {
    return _db.transaction(() async {
      final uuid = await createProduct(
        product.copyWith(stockQuantity: const Value(0.0)),
      );
      if (openingQuantity > 0) {
        final cost =
            product.purchasePrice.present ? product.purchasePrice.value : 0.0;
        await receiveIntoBatch(
          productUuid: uuid,
          quantity: openingQuantity,
          effectiveCost: cost,
          isManual: true,
          manualType: ManualBatchType.opening,
          batchLabel: 'OPENING',
        );
      }
      return uuid;
    });
  }

  Future<bool> updateProduct(Product product) {
    return _db
        .update(_db.products)
        .replace(product.copyWith(isNotSynced: true));
  }

  Future<int> deleteProduct(String uuid) {
    return (_db.update(_db.products)..where((p) => p.uuid.equals(uuid))).write(
      ProductsCompanion(
        isDeleted: const Value(true),
        isNotSynced: const Value(true),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  // ==========================================
  // Product Batches (lots / FEFO)
  // ==========================================

  Stream<List<ProductBatche>> watchBatchesForProduct(String productUuid) {
    return (_db.select(_db.productBatches)
          ..where((b) =>
              b.productUuid.equals(productUuid) & b.isDeleted.equals(false))
          ..orderBy([
            (b) => OrderingTerm.asc(b.expiryDate),
            (b) => OrderingTerm.asc(b.createdAt),
          ]))
        .watch();
  }

  Stream<List<ProductBatche>> watchExpiringSoonBatches(
      {int daysThreshold = 60}) {
    final thresholdDate = DateTime.now().add(Duration(days: daysThreshold));
    return (_db.select(_db.productBatches)
          ..where((b) =>
              b.isDeleted.equals(false) &
              b.expiryDate.isSmallerThanValue(thresholdDate) &
              b.totalQuantity.isBiggerThan(b.consumedQuantity))
          ..orderBy([(b) => OrderingTerm.asc(b.expiryDate)]))
        .watch();
  }

  Stream<List<ProductBatche>> _watchOpenBatches() {
    return (_db.select(_db.productBatches)
          ..where((b) =>
              b.isDeleted.equals(false) &
              b.totalQuantity.isBiggerThan(b.consumedQuantity)))
        .watch();
  }

  Iterable<ProductBatche> _openDamagedLots(List<ProductBatche> lots) {
    return lots.where(
      (l) => ReturnBatchLabels.isDamagedLabel(l.batchLabel) && l.isOpen,
    );
  }

  /// Open DAMAGED-pool lots: remaining qty and distinct product count.
  Stream<({int productCount, double quantity})> watchDamagedStockSummary() {
    return _watchOpenBatches().map((lots) {
      final productIds = <String>{};
      var qty = 0.0;
      for (final lot in _openDamagedLots(lots)) {
        productIds.add(lot.productUuid);
        qty += lot.remainingQuantity;
      }
      return (productCount: productIds.length, quantity: qty);
    });
  }

  /// Product uuids that currently have remaining damaged-pool stock.
  Stream<Set<String>> watchDamagedProductIds() {
    return _watchOpenBatches().map((lots) {
      return {for (final lot in _openDamagedLots(lots)) lot.productUuid};
    });
  }

  Future<ProductBatche?> getBatch(String uuid) {
    return (_db.select(_db.productBatches)
          ..where((b) => b.uuid.equals(uuid) & b.isDeleted.equals(false)))
        .getSingleOrNull();
  }

  /// Lot by uuid including soft-deleted (for revive / locked-line checks).
  Future<ProductBatche?> getBatchAny(String uuid) {
    return (_db.select(_db.productBatches)..where((b) => b.uuid.equals(uuid)))
        .getSingleOrNull();
  }

  /// Clear soft-delete on a lot so it can receive qty again.
  Future<void> reviveLot(String lotUuid) async {
    final lot = await getBatchAny(lotUuid);
    if (lot == null) {
      throw StateError('Lot not found: $lotUuid');
    }
    if (!lot.isDeleted) return;
    await (_db.update(_db.productBatches)..where((b) => b.uuid.equals(lotUuid)))
        .write(
      ProductBatchesCompanion(
        isDeleted: const Value(false),
        isNotSynced: const Value(true),
        updatedAt: Value(DateTime.now()),
      ),
    );
    await refreshProductStockCache(lot.productUuid);
  }

  /// Ensure [label] is in exclusive batch labels (AUTO FEFO skip).
  Future<void> ensureExclusiveBatchLabel(String label) async {
    final trimmed = label.trim();
    if (trimmed.isEmpty) return;
    final key = trimmed.toLowerCase();
    final existing = await _exclusiveBatchLabelKeys();
    if (existing.contains(key)) return;

    final row = await (_db.select(_db.userPreferences)
          ..where((p) => p.key.equals('exclusive_batch_labels')))
        .getSingleOrNull();
    final list = <String>[];
    final seen = <String>{};
    if (row?.value != null && row!.value.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(row.value);
        if (decoded is List) {
          for (final item in decoded) {
            final s = item?.toString().trim() ?? '';
            if (s.isEmpty) continue;
            final k = s.toLowerCase();
            if (seen.contains(k)) continue;
            seen.add(k);
            list.add(s);
          }
        }
      } catch (_) {}
    }
    if (!seen.contains(key)) {
      list.add(trimmed);
    }
    list.sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    final encoded = jsonEncode(list);
    final now = DateTime.now();
    if (row == null) {
      await _db.into(_db.userPreferences).insert(
            UserPreferencesCompanion(
              key: Value('exclusive_batch_labels'),
              value: Value(encoded),
              updatedAt: Value(now),
              isNotSynced: const Value(true),
            ),
          );
    } else {
      await (_db.update(_db.userPreferences)
            ..where((p) => p.key.equals('exclusive_batch_labels')))
          .write(
        UserPreferencesCompanion(
          value: Value(encoded),
          isDeleted: const Value(false),
          isNotSynced: const Value(true),
          updatedAt: Value(now),
        ),
      );
    }
  }

  /// Move on-hand qty off [sourceLotUuid] into [destLotUuid] or a new lot.
  ///
  /// Reduces source [ProductBatche.totalQuantity] (not consumed). Dest gets the
  /// same [effectiveCost]. Returns destination lot uuid.
  Future<String> moveOnHandToLot({
    required String sourceLotUuid,
    required double quantity,
    String? destLotUuid,
    required String destBatchLabel,
    String? destDescription,
    bool reviveDestIfDeleted = true,
  }) async {
    if (quantity <= 1e-9) {
      throw ArgumentError('move quantity must be > 0');
    }
    final source = await getBatch(sourceLotUuid);
    if (source == null) {
      throw StateError('Source lot not found: $sourceLotUuid');
    }
    final rem = source.remainingQuantity;
    if (quantity > rem + 1e-9) {
      throw StateError(
        'Insufficient lot qty to move: need $quantity, remaining $rem',
      );
    }

    final nextTotal = source.totalQuantity - quantity;
    if (nextTotal + 1e-9 < source.consumedQuantity) {
      throw StateError('Move would make total < consumed on $sourceLotUuid');
    }

    await (_db.update(_db.productBatches)
          ..where((b) => b.uuid.equals(sourceLotUuid)))
        .write(
      ProductBatchesCompanion(
        totalQuantity: Value(nextTotal),
        isNotSynced: const Value(true),
        updatedAt: Value(DateTime.now()),
      ),
    );

    final label =
        destBatchLabel.trim().isEmpty ? 'DAMAGED' : destBatchLabel.trim();
    String destUuid;
    if (destLotUuid != null && destLotUuid.trim().isNotEmpty) {
      destUuid = destLotUuid.trim();
      var dest = await getBatchAny(destUuid);
      if (dest == null) {
        throw StateError('Destination lot not found: $destUuid');
      }
      if (dest.isDeleted) {
        if (!reviveDestIfDeleted) {
          throw StateError('Destination lot is deleted: $destUuid');
        }
        await reviveLot(destUuid);
        dest = await getBatchAny(destUuid);
        if (dest == null) {
          throw StateError('Destination lot not found after revive: $destUuid');
        }
      }
      final desc = destDescription?.trim();
      await (_db.update(_db.productBatches)
            ..where((b) => b.uuid.equals(destUuid)))
          .write(
        ProductBatchesCompanion(
          totalQuantity: Value(dest.totalQuantity + quantity),
          batchLabel: Value(label),
          description:
              desc == null || desc.isEmpty ? const Value.absent() : Value(desc),
          isNotSynced: const Value(true),
          updatedAt: Value(DateTime.now()),
        ),
      );
    } else {
      destUuid = await receiveIntoBatch(
        productUuid: source.productUuid,
        quantity: quantity,
        effectiveCost: source.effectiveCost,
        isManual: true,
        manualType: ManualBatchType.adjustment,
        batchLabel: label,
        description: destDescription,
        sourceLotUuid: sourceLotUuid,
      );
    }

    await refreshProductStockCache(source.productUuid);
    return destUuid;
  }

  /// Resolves PO + supplier + receipt date for a purchase lot.
  Future<LotPurchaseContext?> getLotPurchaseContext(ProductBatche lot) async {
    if (lot.isManual) return null;
    final orderItemId = lot.orderItemUuid;
    if (orderItemId == null || orderItemId.isEmpty) return null;

    final item = await (_db.select(_db.orderItems)
          ..where(
              (oi) => oi.uuid.equals(orderItemId) & oi.isDeleted.equals(false)))
        .getSingleOrNull();
    if (item == null) return null;

    final order = await (_db.select(_db.orders)
          ..where(
              (o) => o.uuid.equals(item.orderUuid) & o.isDeleted.equals(false)))
        .getSingleOrNull();
    if (order == null) return null;

    String? supplierName;
    final contactUuid = order.contactUuid;
    if (contactUuid != null && contactUuid.isNotEmpty) {
      final contact = await (_db.select(_db.contacts)
            ..where(
                (c) => c.uuid.equals(contactUuid) & c.isDeleted.equals(false)))
          .getSingleOrNull();
      supplierName = contact?.name;
    }

    DateTime? receivedAt;
    final shipmentLineId = lot.shipmentLineUuid;
    if (shipmentLineId != null && shipmentLineId.isNotEmpty) {
      final line = await (_db.select(_db.goodsReceiptLines)
            ..where((l) =>
                l.uuid.equals(shipmentLineId) & l.isDeleted.equals(false)))
          .getSingleOrNull();
      if (line != null) {
        final receipt = await (_db.select(_db.goodsReceipts)
              ..where((r) =>
                  r.uuid.equals(line.receiptUuid) & r.isDeleted.equals(false)))
            .getSingleOrNull();
        receivedAt = receipt?.receivedAt;
      }
    }

    return LotPurchaseContext(
      orderUuid: order.uuid,
      orderNumber: order.orderNumber,
      orderDate: order.orderDate,
      supplierName: supplierName,
      receivedAt: receivedAt,
    );
  }

  Future<Map<String, LotPurchaseContext>> getLotPurchaseContexts(
    Iterable<ProductBatche> lots,
  ) async {
    final map = <String, LotPurchaseContext>{};
    for (final lot in lots) {
      if (lot.isManual) continue;
      final ctx = await getLotPurchaseContext(lot);
      if (ctx != null) map[lot.uuid] = ctx;
    }
    return map;
  }

  /// Recomputes [Product.stockQuantity] from sum of lot remainings.
  Future<void> refreshProductStockCache(String productUuid) async {
    final row = await _db.customSelect(
      '''
      SELECT COALESCE(SUM(total_quantity - consumed_quantity), 0) AS rem
      FROM product_batches
      WHERE product_uuid = ? AND is_deleted = 0
      ''',
      variables: [Variable.withString(productUuid)],
    ).getSingle();
    final rem = row.read<double>('rem');
    final cached = rem < 0 ? 0.0 : rem;
    await (_db.update(_db.products)..where((p) => p.uuid.equals(productUuid)))
        .write(
      ProductsCompanion(
        stockQuantity: Value(cached),
        isNotSynced: const Value(true),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<String> createBatch(ProductBatchesCompanion batch) async {
    final uuid = batch.uuid.present ? batch.uuid.value : const Uuid().v4();

    // Keep empty labels empty — do not auto-generate LOT-/EXP- names.
    final batchNum =
        (batch.batchLabel.present ? batch.batchLabel.value : '').trim();

    await _db.into(_db.productBatches).insert(
          batch.copyWith(
            uuid: Value(uuid),
            batchLabel: Value(batchNum),
            isNotSynced: const Value(true),
          ),
        );

    final productUuid =
        batch.productUuid.present ? batch.productUuid.value : null;
    if (productUuid != null) {
      await refreshProductStockCache(productUuid);
    }
    return uuid;
  }

  /// Receive qty into a new lot (manual OPENING/PRODUCTION/ADJUSTMENT, or raw insert).
  Future<String> receiveIntoBatch({
    required String productUuid,
    required double quantity,
    required double effectiveCost,
    String? batchLabel,
    bool isManual = false,
    String? manualType,
    DateTime? manufactureDate,
    DateTime? expiryDate,
    String? description,
    double? retailPriceOverride,
    double? wholesalePriceOverride,
    String? shipmentLineUuid,
    String? orderItemUuid,
    String? sourceLotUuid,
  }) async {
    if (quantity <= 0) {
      throw ArgumentError('receive quantity must be > 0');
    }
    if (isManual &&
        (manualType == null || !ManualBatchType.all.contains(manualType))) {
      throw ArgumentError(
        'manualType required for manual lots: ${ManualBatchType.all.join("|")}',
      );
    }
    if (!isManual && shipmentLineUuid == null) {
      throw ArgumentError('purchase lots require shipmentLineUuid');
    }

    final desc = description?.trim();
    return createBatch(
      ProductBatchesCompanion.insert(
        uuid: const Uuid().v4(),
        productUuid: productUuid,
        batchLabel: Value((batchLabel ?? '').trim()),
        totalQuantity: Value(quantity),
        consumedQuantity: const Value(0.0),
        effectiveCost: Value(effectiveCost),
        isManual: Value(isManual),
        manualType: Value(isManual ? manualType : null),
        shipmentLineUuid: Value(isManual ? null : shipmentLineUuid),
        orderItemUuid: Value(isManual ? null : orderItemUuid),
        sourceLotUuid: Value(sourceLotUuid),
        manufactureDate: Value(manufactureDate),
        expiryDate: Value(expiryDate),
        description: Value(desc == null || desc.isEmpty ? null : desc),
        retailPriceOverride: Value(retailPriceOverride),
        wholesalePriceOverride: Value(wholesalePriceOverride),
      ),
    );
  }

  Future<bool> updateBatch(ProductBatche batch) async {
    final ok = await _db
        .update(_db.productBatches)
        .replace(batch.copyWith(isNotSynced: true));
    await refreshProductStockCache(batch.productUuid);
    return ok;
  }

  /// Move any lot (purchase or manual) to another virtual batch label and/or
  /// update its remarks. Batch/description are organizational only —
  /// qty/cost/lineage stay unchanged. Empty [batchLabel] clears the label
  /// (ungroups the lot). Empty [description] clears remarks.
  ///
  /// Blocks user edits involving the system [ReturnBatchLabels.damaged] pool.
  /// Return damage mark/reduce must use [relabelLotForDamagedPool] instead.
  Future<void> updateLotBatchLabel({
    required String lotUuid,
    String? batchLabel,
    String? description,
  }) async {
    final lot = await getBatch(lotUuid);
    if (lot == null) throw StateError('Lot not found: $lotUuid');

    final batchNum = (batchLabel ?? '').trim();
    final desc = description?.trim();
    final descValue = desc == null || desc.isEmpty ? null : desc;
    final batchUnchanged = batchNum == lot.batchLabel.trim();
    final currentDesc = lot.description?.trim();
    final currentDescValue =
        currentDesc == null || currentDesc.isEmpty ? null : currentDesc;
    final descUnchanged = currentDescValue == descValue;

    if (batchUnchanged && descUnchanged) return;

    if (!batchUnchanged &&
        (ReturnBatchLabels.isDamagedLabel(lot.batchLabel) ||
            ReturnBatchLabels.isDamagedLabel(batchNum))) {
      throw StateError(
        'DAMAGED is a system pool label and cannot be renamed here',
      );
    }

    await (_db.update(_db.productBatches)..where((b) => b.uuid.equals(lotUuid)))
        .write(
      ProductBatchesCompanion(
        batchLabel: Value(batchNum),
        description: Value(descValue),
        isNotSynced: const Value(true),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  /// System-only relabel for sale-return damage mark/reduce (DAMAGED ↔ sellable).
  Future<void> relabelLotForDamagedPool({
    required String lotUuid,
    required String batchLabel,
  }) async {
    final lot = await getBatchAny(lotUuid);
    if (lot == null) throw StateError('Lot not found: $lotUuid');

    final batchNum = batchLabel.trim();
    if (batchNum.isEmpty) {
      throw ArgumentError('batchLabel is required for damaged pool relabel');
    }
    if (batchNum == lot.batchLabel.trim()) return;
    await _writeLotBatchLabel(lotUuid, batchNum);
  }

  Future<void> _writeLotBatchLabel(String lotUuid, String batchNum) async {
    await (_db.update(_db.productBatches)..where((b) => b.uuid.equals(lotUuid)))
        .write(
      ProductBatchesCompanion(
        batchLabel: Value(batchNum),
        isNotSynced: const Value(true),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  /// Update a manual lot's remaining qty / cost / labels / dates.
  /// [remainingQuantity] is on-hand for this lot (total becomes consumed + remaining).
  /// Qty/labels are applied first so a fully consumed lot can regain remaining
  /// before a cost change. Cost uses [updateManualLotEffectiveCost] (may split).
  /// Returns the lot uuid that holds remaining stock after the update.
  Future<String> updateManualLot({
    required String lotUuid,
    required double remainingQuantity,
    required double effectiveCost,
    String? batchLabel,
    String? manualType,
    DateTime? manufactureDate,
    DateTime? expiryDate,
    String? description,
  }) async {
    final lot = await getBatch(lotUuid);
    if (lot == null) throw StateError('Lot not found: $lotUuid');
    if (!lot.isManual) {
      throw StateError('Purchase lots cannot be edited here');
    }
    if (remainingQuantity < -1e-9) {
      throw ArgumentError('remainingQuantity cannot be negative');
    }
    if (manualType != null && !ManualBatchType.all.contains(manualType)) {
      throw ArgumentError(
        'manualType must be one of: ${ManualBatchType.all.join("|")}',
      );
    }

    final newTotal = lot.consumedQuantity + remainingQuantity;

    String batchNum = (batchLabel ?? lot.batchLabel).trim();
    if (ReturnBatchLabels.isDamagedLabel(lot.batchLabel)) {
      // System DAMAGED pool: keep the label; qty/cost edits still allowed.
      batchNum = ReturnBatchLabels.damaged;
    } else if (ReturnBatchLabels.isDamagedLabel(batchNum)) {
      throw StateError(
        'DAMAGED is a system pool label and cannot be assigned here',
      );
    }
    // Empty batchLabel is allowed (unlabeled lot).

    final desc = description?.trim();
    await (_db.update(_db.productBatches)..where((b) => b.uuid.equals(lotUuid)))
        .write(
      ProductBatchesCompanion(
        totalQuantity: Value(newTotal),
        batchLabel: Value(batchNum),
        manualType: Value(manualType ?? lot.manualType),
        manufactureDate: Value(manufactureDate),
        expiryDate: Value(expiryDate),
        description: Value(desc == null || desc.isEmpty ? null : desc),
        isNotSynced: const Value(true),
        updatedAt: Value(DateTime.now()),
      ),
    );

    // Reprice after qty so restoring remaining on a closed lot can still split.
    final costLotUuid = remainingQuantity > 1e-9
        ? await updateManualLotEffectiveCost(
            lotUuid: lotUuid,
            newEffectiveCost: effectiveCost,
          )
        : lotUuid;

    await refreshProductStockCache(lot.productUuid);
    return costLotUuid;
  }

  /// Manual lots only: set cost in place if unused; else split remaining to a new lot.
  /// Returns the lot uuid that holds the new cost (same or new).
  Future<String> updateManualLotEffectiveCost({
    required String lotUuid,
    required double newEffectiveCost,
  }) async {
    final lot = await getBatch(lotUuid);
    if (lot == null) throw StateError('Lot not found: $lotUuid');
    if (!lot.isManual) {
      throw StateError(
          'Purchase lot cost is immutable; correct via PO/receive');
    }
    if ((newEffectiveCost - lot.effectiveCost).abs() < 1e-9) {
      return lotUuid;
    }

    if (lot.consumedQuantity <= 1e-9) {
      await (_db.update(_db.productBatches)
            ..where((b) => b.uuid.equals(lotUuid)))
          .write(
        ProductBatchesCompanion(
          effectiveCost: Value(newEffectiveCost),
          isNotSynced: const Value(true),
          updatedAt: Value(DateTime.now()),
        ),
      );
      return lotUuid;
    }

    final remaining = lot.remainingQuantity;
    if (remaining <= 1e-9) {
      // Nothing left to reprice; leave historical cost as-is.
      return lotUuid;
    }

    return _db.transaction(() async {
      // Close remaining on old lot without inventing consumption.
      await (_db.update(_db.productBatches)
            ..where((b) => b.uuid.equals(lotUuid)))
          .write(
        ProductBatchesCompanion(
          totalQuantity: Value(lot.consumedQuantity),
          isNotSynced: const Value(true),
          updatedAt: Value(DateTime.now()),
        ),
      );

      final newLotUuid = await receiveIntoBatch(
        productUuid: lot.productUuid,
        quantity: remaining,
        effectiveCost: newEffectiveCost,
        isManual: true,
        manualType: lot.manualType ?? ManualBatchType.adjustment,
        batchLabel: lot.batchLabel,
        manufactureDate: lot.manufactureDate,
        expiryDate: lot.expiryDate,
        description: lot.description,
        retailPriceOverride: lot.retailPriceOverride,
        wholesalePriceOverride: lot.wholesalePriceOverride,
        sourceLotUuid: lot.uuid,
      );
      return newLotUuid;
    });
  }

  /// Reduce manual (or any) lot total, not below consumed.
  Future<void> reduceLotTotalQuantity({
    required String lotUuid,
    required double newTotalQuantity,
  }) async {
    final lot = await getBatch(lotUuid);
    if (lot == null) throw StateError('Lot not found: $lotUuid');
    if (newTotalQuantity < lot.consumedQuantity - 1e-9) {
      throw StateError(
        'totalQuantity cannot be less than consumed (${lot.consumedQuantity})',
      );
    }
    await (_db.update(_db.productBatches)..where((b) => b.uuid.equals(lotUuid)))
        .write(
      ProductBatchesCompanion(
        totalQuantity: Value(newTotalQuantity),
        isNotSynced: const Value(true),
        updatedAt: Value(DateTime.now()),
      ),
    );
    await refreshProductStockCache(lot.productUuid);
  }

  /// Consume [quantity] from a specific lot.
  Future<void> consumeFromBatch({
    required String batchUuid,
    required double quantity,
  }) async {
    if (quantity <= 0) return;
    final batch = await getBatch(batchUuid);
    if (batch == null) {
      throw StateError('Batch not found: $batchUuid');
    }
    final remaining = batch.remainingQuantity;
    if (quantity > remaining + 1e-9) {
      throw StateError(
        'Insufficient lot qty: need $quantity, remaining $remaining',
      );
    }
    await (_db.update(_db.productBatches)
          ..where((b) => b.uuid.equals(batchUuid)))
        .write(
      ProductBatchesCompanion(
        consumedQuantity: Value(batch.consumedQuantity + quantity),
        isNotSynced: const Value(true),
        updatedAt: Value(DateTime.now()),
      ),
    );
    await refreshProductStockCache(batch.productUuid);
  }

  /// Discard damaged stock from a specific DAMAGED lot (consume, do not delete).
  ///
  /// Books a non-cash [EXPENSE] at lot effective cost so P&L reflects the loss
  /// without reducing a cash account. Links via [Transaction.lotUuid].
  /// Returns the expense transaction uuid.
  Future<String> discardDamagedLot({
    required String lotUuid,
    required double quantity,
    String? notes,
  }) async {
    if (quantity <= 1e-9) {
      throw ArgumentError('discard quantity must be > 0');
    }

    return _db.transaction(() async {
      final lot = await getBatch(lotUuid);
      if (lot == null) {
        throw StateError('Lot not found: $lotUuid');
      }
      if (!ReturnBatchLabels.isDamagedLabel(lot.batchLabel)) {
        throw StateError('Only DAMAGED lots can be discarded here');
      }
      final remaining = lot.remainingQuantity;
      if (quantity > remaining + 1e-9) {
        throw StateError(
          'Discard $quantity exceeds damaged remaining $remaining',
        );
      }

      final product = await getProduct(lot.productUuid);
      final productName = product?.name.trim().isNotEmpty == true
          ? product!.name.trim()
          : lot.productUuid;
      final unit = product?.unit.trim() ?? '';
      final unitCost = lot.effectiveCost;
      final amount = quantity * unitCost;
      final note = notes?.trim();
      final qtyText = quantity.toString();
      final descParts = <String>[
        'Damaged loss: $productName',
        unit.isEmpty ? qtyText : '$qtyText $unit',
        if (note != null && note.isNotEmpty) note,
      ];

      await consumeFromBatch(batchUuid: lotUuid, quantity: quantity);

      final txUuid = const Uuid().v4();
      final when = DateTime.now();
      await _db.into(_db.transactions).insert(
            TransactionsCompanion.insert(
              uuid: txUuid,
              amount: amount,
              type: 'EXPENSE',
              description: Value(descParts.join(' · ')),
              date: when,
              processedDate: Value(when),
              lotUuid: Value(lotUuid),
              categoryUuid: const Value(AppConstants.defaultCategoryDamaged),
              isAutoGenerated: const Value(true),
              isNotSynced: const Value(true),
            ),
          );
      return txUuid;
    });
  }

  /// Expenses recorded against a lot (e.g. damaged discards).
  Stream<List<Transaction>> watchLossesForLot(String lotUuid) {
    return (_db.select(_db.transactions)
          ..where((t) =>
              t.lotUuid.equals(lotUuid) &
              t.isDeleted.equals(false) &
              t.type.equals('EXPENSE'))
          ..orderBy([(t) => OrderingTerm.desc(t.date)]))
        .watch();
  }

  /// Restore qty onto a lot (sale return): reduce consumed, floored at 0.
  Future<void> restoreToBatch({
    required String batchUuid,
    required double quantity,
  }) async {
    if (quantity <= 0) return;
    final batch = await getBatch(batchUuid);
    if (batch == null) {
      throw StateError('Batch not found: $batchUuid');
    }
    final nextConsumed =
        (batch.consumedQuantity - quantity).clamp(0.0, double.infinity);
    await (_db.update(_db.productBatches)
          ..where((b) => b.uuid.equals(batchUuid)))
        .write(
      ProductBatchesCompanion(
        consumedQuantity: Value(nextConsumed.toDouble()),
        isNotSynced: const Value(true),
        updatedAt: Value(DateTime.now()),
      ),
    );
    await refreshProductStockCache(batch.productUuid);
  }

  /// Open-lot remaining for a product, optionally scoped to a batch label.
  Future<double> availableQuantity({
    required String productUuid,
    String? batchLabel,
  }) async {
    final lots = await _openLots(productUuid, batchLabel: batchLabel);
    return lots.fold<double>(0, (s, b) => s + b.remainingQuantity);
  }

  /// Max sale units fulfillable from current stock (product or selling-product kit).
  /// Returns null when stock does not apply (service / no trackable link).
  Future<double?> fulfillableSaleQuantity({
    String? productUuid,
    String? sellingProductUuid,
    bool isService = false,
  }) async {
    if (isService) return null;

    final spUuid = sellingProductUuid?.trim();
    if (spUuid != null && spUuid.isNotEmpty) {
      final components = await (_db.select(_db.sellingProductComponents)
            ..where((c) =>
                c.sellingProductUuid.equals(spUuid) &
                c.isDeleted.equals(false)))
          .get();
      if (components.isEmpty) return 0;

      double? minKits;
      var hasStockComponent = false;
      for (final component in components) {
        final product = await getProduct(component.productUuid);
        if (product == null) return 0;
        if (product.isService) continue;
        hasStockComponent = true;
        final perUnit = component.quantity;
        if (perUnit <= 1e-9) continue;
        final batchScope = component.consumeMode == SellingConsumeMode.batch
            ? component.batchLabel
            : null;
        final avail = await availableQuantity(
          productUuid: component.productUuid,
          batchLabel: batchScope,
        );
        final kits = avail / perUnit;
        final current = minKits;
        minKits = current == null || kits < current ? kits : current;
      }
      if (!hasStockComponent) return null;
      return minKits ?? 0;
    }

    final pUuid = productUuid?.trim();
    if (pUuid == null || pUuid.isEmpty) return null;
    final product = await getProduct(pUuid);
    if (product == null) return 0;
    if (product.isService) return null;
    return availableQuantity(productUuid: pUuid);
  }

  /// Remaining-qty weighted average unit cost of open lots (batch-scoped optional).
  Future<double> averageUnitCost({
    required String productUuid,
    String? batchLabel,
  }) async {
    final lots = await _openLots(productUuid, batchLabel: batchLabel);
    var qty = 0.0;
    var value = 0.0;
    for (final lot in lots) {
      final remaining = lot.remainingQuantity;
      if (remaining <= 1e-9) continue;
      qty += remaining;
      value += remaining * lot.effectiveCost;
    }
    if (qty <= 1e-9) return 0;
    return value / qty;
  }

  /// Distinct open batch labels for a product (for consume pickers).
  /// Includes exclusive labels so users can opt into them explicitly.
  Future<List<String>> openBatchLabels(String productUuid) async {
    final lots = await _openLots(productUuid, excludeExclusive: false);
    final set = <String>{};
    for (final lot in lots) {
      final n = lot.batchLabel.trim();
      if (n.isNotEmpty) set.add(n);
    }
    final list = set.toList()..sort();
    return list;
  }

  /// Distinct batch labels for a product (open or closed; for labeling pickers).
  Future<List<String>> distinctBatchLabels(String productUuid) async {
    final lots = await (_db.select(_db.productBatches)
          ..where((b) =>
              b.productUuid.equals(productUuid) & b.isDeleted.equals(false)))
        .get();
    final set = <String>{};
    for (final lot in lots) {
      final n = lot.batchLabel.trim();
      if (n.isNotEmpty) set.add(n);
    }
    final list = set.toList()..sort();
    return list;
  }

  /// All distinct batch labels across products (for settings).
  Future<List<String>> allDistinctBatchLabels() async {
    final lots = await (_db.select(_db.productBatches)
          ..where((b) => b.isDeleted.equals(false)))
        .get();
    final byLower = <String, String>{};
    for (final lot in lots) {
      final n = lot.batchLabel.trim();
      if (n.isEmpty) continue;
      byLower.putIfAbsent(n.toLowerCase(), () => n);
    }
    final list = byLower.values.toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return list;
  }

  Future<Set<String>> _exclusiveBatchLabelKeys() async {
    final keys = <String>{ReturnBatchLabels.damaged.toLowerCase()};
    final row = await (_db.select(_db.userPreferences)
          ..where((p) =>
              p.key.equals('exclusive_batch_labels') &
              p.isDeleted.equals(false)))
        .getSingleOrNull();
    final raw = row?.value;
    if (raw == null || raw.trim().isEmpty) return keys;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return keys;
      for (final item in decoded) {
        final n = item?.toString().trim().toLowerCase() ?? '';
        if (n.isNotEmpty) keys.add(n);
      }
      return keys;
    } catch (_) {
      return keys;
    }
  }

  Future<List<ProductBatche>> _openLots(
    String productUuid, {
    String? batchLabel,
    bool excludeExclusive = true,
  }) async {
    final query = _db.select(_db.productBatches)
      ..where((b) =>
          b.productUuid.equals(productUuid) &
          b.isDeleted.equals(false) &
          b.totalQuantity.isBiggerThan(b.consumedQuantity))
      ..orderBy([
        (b) => OrderingTerm.asc(b.expiryDate),
        (b) => OrderingTerm.asc(b.createdAt),
      ]);
    final lots = await query.get();
    final scope = batchLabel?.trim();
    if (scope != null && scope.isNotEmpty) {
      return lots.where((l) => l.batchLabel.trim() == scope).toList();
    }
    if (!excludeExclusive) return lots;
    final exclusive = await _exclusiveBatchLabelKeys();
    if (exclusive.isEmpty) return lots;
    return lots
        .where((l) => !exclusive.contains(l.batchLabel.trim().toLowerCase()))
        .toList();
  }

  /// FEFO allocation preview without writing (same order as [consumeFefo]).
  Future<List<BatchAllocation>> peekFefo({
    required String productUuid,
    required double quantity,
    String? batchLabel,
  }) async {
    if (quantity <= 0) return const [];
    final batches = await _openLots(productUuid, batchLabel: batchLabel);
    var need = quantity;
    final allocations = <BatchAllocation>[];
    for (final batch in batches) {
      if (need <= 1e-9) break;
      final take =
          batch.remainingQuantity < need ? batch.remainingQuantity : need;
      if (take <= 0) continue;
      allocations.add(
        BatchAllocation(
          batchUuid: batch.uuid,
          quantity: take,
          effectiveCost: batch.effectiveCost,
        ),
      );
      need -= take;
    }
    return allocations;
  }

  /// FEFO consume across lots. Optional [batchLabel] limits to that virtual batch.
  Future<List<BatchAllocation>> consumeFefo({
    required String productUuid,
    required double quantity,
    String? batchLabel,
  }) async {
    if (quantity <= 0) return const [];

    final batches = await _openLots(productUuid, batchLabel: batchLabel);

    final available =
        batches.fold<double>(0, (s, b) => s + b.remainingQuantity);
    if (quantity > available + 1e-9) {
      final scope = (batchLabel == null || batchLabel.trim().isEmpty)
          ? 'all lots'
          : 'batch "$batchLabel"';
      throw StateError(
        'Insufficient stock for $productUuid ($scope): need $quantity, have $available',
      );
    }

    var need = quantity;
    final allocations = <BatchAllocation>[];
    for (final batch in batches) {
      if (need <= 1e-9) break;
      final take =
          batch.remainingQuantity < need ? batch.remainingQuantity : need;
      if (take <= 0) continue;
      await (_db.update(_db.productBatches)
            ..where((b) => b.uuid.equals(batch.uuid)))
          .write(
        ProductBatchesCompanion(
          consumedQuantity: Value(batch.consumedQuantity + take),
          isNotSynced: const Value(true),
          updatedAt: Value(DateTime.now()),
        ),
      );
      allocations.add(
        BatchAllocation(
          batchUuid: batch.uuid,
          quantity: take,
          effectiveCost: batch.effectiveCost,
        ),
      );
      need -= take;
    }

    await refreshProductStockCache(productUuid);
    return allocations;
  }

  // ==========================================
  // Goods receipts (1 shipment line → 1 lot)
  // ==========================================

  /// Receives stock against a purchase order. Each [lines] entry creates one
  /// receipt line and one lot with frozen landed [effectiveCost].
  Future<String> receivePurchaseShipment({
    required String orderUuid,
    required List<ReceiveLineInput> lines,
    double freightAmount = 0,
    double dutyAmount = 0,
    DateTime? receivedAt,
    String? notes,
  }) async {
    if (lines.isEmpty) {
      throw ArgumentError('receive lines required');
    }

    return _db.transaction(() async {
      final order = await (_db.select(_db.orders)
            ..where(
                (o) => o.uuid.equals(orderUuid) & o.isDeleted.equals(false)))
          .getSingleOrNull();
      if (order == null) throw StateError('Order not found: $orderUuid');
      if (order.orderType != 'PURCHASE') {
        throw StateError('Goods receipt only for purchase orders');
      }

      final orderItems = await (_db.select(_db.orderItems)
            ..where((oi) =>
                oi.orderUuid.equals(orderUuid) & oi.isDeleted.equals(false)))
          .get();
      final byId = {for (final i in orderItems) i.uuid: i};

      // Validate open qty and build costing inputs for THIS shipment's lines
      // using full PO lines for discount weight, then scale landed onto received.
      final costInputs = orderItems
          .map((i) => OrderLineCostInput(
                id: i.uuid,
                quantity: i.quantity,
                unitPrice: i.unitPrice,
                lineDiscount: i.discountAmount,
              ))
          .toList();

      final plannedByLine = computePlannedUnitCosts(
        lines: costInputs,
        orderDiscount: orderHeaderDiscountResidual(
          orderDiscountAmount: order.discountAmount,
          lines: costInputs,
        ),
        freightAmount: 0,
        dutyAmount: 0,
      );

      // Landed share only across lines being received, by receive value weight.
      final receiveCostInputs = <OrderLineCostInput>[];
      for (final line in lines) {
        final item = byId[line.orderItemUuid];
        if (item == null) {
          throw StateError('Order item not found: ${line.orderItemUuid}');
        }
        final productUuid = item.productUuid;
        if (productUuid == null || productUuid.isEmpty) continue;
        final product = await getProduct(productUuid);
        if (product == null || product.isService) continue;
        if (line.quantity <= 0) {
          throw ArgumentError('receive qty must be > 0');
        }
        // openToReceive = max(0, ordered − claimed − received)
        final open =
            (item.quantity - item.claimedQuantity - item.receivedQuantity)
                .clamp(0, double.infinity)
                .toDouble();
        if (line.quantity > open + 1e-9) {
          throw StateError(
            'Receive ${line.quantity} exceeds open $open for ${item.productNameSnapshot}',
          );
        }
        final planned = plannedByLine[item.uuid] ?? item.unitPrice;
        receiveCostInputs.add(
          OrderLineCostInput(
            id: item.uuid,
            quantity: line.quantity,
            unitPrice: planned,
            lineDiscount: 0,
          ),
        );
      }

      final landedUnitByLine = computePlannedUnitCosts(
        lines: receiveCostInputs,
        orderDiscount: 0,
        freightAmount: freightAmount,
        dutyAmount: dutyAmount,
      );

      final receiptUuid = const Uuid().v4();
      final receiptSeq = await _nextReceiptSeq(orderUuid);
      await _db.into(_db.goodsReceipts).insert(
            GoodsReceiptsCompanion.insert(
              uuid: receiptUuid,
              orderUuid: orderUuid,
              receivedAt: receivedAt ?? DateTime.now(),
              freightAmount: Value(freightAmount),
              dutyAmount: Value(dutyAmount),
              notes: Value(notes),
              receiptSeq: Value(receiptSeq),
            ),
          );

      final receivedSoFar = <String, double>{
        for (final i in orderItems) i.uuid: i.receivedQuantity,
      };

      for (final line in lines) {
        final item = byId[line.orderItemUuid]!;
        final productUuid = item.productUuid;
        if (productUuid == null || productUuid.isEmpty) continue;
        final product = await getProduct(productUuid);
        if (product == null || product.isService) continue;

        final unitCost = landedUnitByLine[item.uuid] ??
            plannedByLine[item.uuid] ??
            item.unitPrice;

        final lineUuid = const Uuid().v4();
        await _db.into(_db.goodsReceiptLines).insert(
              GoodsReceiptLinesCompanion.insert(
                uuid: lineUuid,
                receiptUuid: receiptUuid,
                orderItemUuid: item.uuid,
                productUuid: productUuid,
                quantity: line.quantity,
                effectiveUnitCost: Value(unitCost),
                batchLabel: Value(line.batchLabel ?? ''),
                manufactureDate: Value(line.manufactureDate),
                expiryDate: Value(line.expiryDate),
              ),
            );

        final lotUuid = await receiveIntoBatch(
          productUuid: productUuid,
          quantity: line.quantity,
          effectiveCost: unitCost,
          isManual: false,
          batchLabel: line.batchLabel,
          manufactureDate: line.manufactureDate,
          expiryDate: line.expiryDate,
          shipmentLineUuid: lineUuid,
          orderItemUuid: item.uuid,
        );

        await (_db.update(_db.goodsReceiptLines)
              ..where((l) => l.uuid.equals(lineUuid)))
            .write(
          GoodsReceiptLinesCompanion(
            lotUuid: Value(lotUuid),
            isNotSynced: const Value(true),
            updatedAt: Value(DateTime.now()),
          ),
        );

        final nextReceived = (receivedSoFar[item.uuid] ?? 0) + line.quantity;
        receivedSoFar[item.uuid] = nextReceived;

        await (_db.update(_db.orderItems)
              ..where((oi) => oi.uuid.equals(item.uuid)))
            .write(
          OrderItemsCompanion(
            receivedQuantity: Value(nextReceived),
            purchasePriceSnapshot: Value(unitCost),
            batchUuid: Value(lotUuid),
            isNotSynced: const Value(true),
            updatedAt: Value(DateTime.now()),
          ),
        );

        await (_db.update(_db.products)
              ..where((p) => p.uuid.equals(productUuid)))
            .write(
          ProductsCompanion(
            purchasePrice: Value(unitCost),
            isNotSynced: const Value(true),
            updatedAt: Value(DateTime.now()),
          ),
        );
      }

      // Refresh delivery status from received vs ordered.
      await _refreshPurchaseDeliveryStatus(orderUuid);
      return receiptUuid;
    });
  }

  /// Next per-order receipt number (1-based). Includes soft-deleted so seq is never reused.
  Future<int> _nextReceiptSeq(String orderUuid) async {
    final row = await _db.customSelect(
      'SELECT MAX(receipt_seq) AS max_seq FROM goods_receipts '
      'WHERE order_uuid = ?',
      variables: [Variable<String>(orderUuid)],
    ).getSingle();
    final maxSeq = row.readNullable<int>('max_seq') ?? 0;
    return maxSeq + 1;
  }

  /// Public so purchase returns can recompute open/received status.
  Future<void> refreshPurchaseDeliveryStatus(String orderUuid) =>
      _refreshPurchaseDeliveryStatus(orderUuid);

  Future<void> _refreshPurchaseDeliveryStatus(String orderUuid) async {
    final items = await (_db.select(_db.orderItems)
          ..where((oi) =>
              oi.orderUuid.equals(orderUuid) & oi.isDeleted.equals(false)))
        .get();
    if (items.isEmpty) return;

    var allDone = true;
    var anyReceived = false;
    for (final i in items) {
      final productUuid = i.productUuid;
      if (productUuid == null || productUuid.isEmpty) continue;
      final product = await getProduct(productUuid);
      if (product == null || product.isService) continue;
      if (i.receivedQuantity > 1e-9) anyReceived = true;
      // Settled when received + claimed covers ordered (mirrors sale deliver).
      final obligation =
          (i.quantity - i.claimedQuantity).clamp(0, double.infinity);
      if (i.receivedQuantity + 1e-9 < obligation) allDone = false;
    }

    final status = allDone
        ? 'DELIVERED'
        : anyReceived
            ? 'PARTIALLY_DELIVERED'
            : 'PENDING';

    await (_db.update(_db.orders)..where((o) => o.uuid.equals(orderUuid)))
        .write(
      OrdersCompanion(
        deliveryStatus: Value(status),
        deliveredDate: Value(allDone ? DateTime.now() : null),
        isNotSynced: const Value(true),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  // ==========================================
  // Inventory Reconciliation
  // ==========================================

  /// Syncs product stock caches from lot remainings and refreshes WAC.
  Future<void> runFullInventoryReconciliation() async {
    await _db.transaction(() async {
      final products = await (_db.select(_db.products)
            ..where((p) => p.isDeleted.equals(false)))
          .get();

      for (final prod in products) {
        await refreshProductStockCache(prod.uuid);

        final purchaseItems = await _db
            .customSelect(
              '''
          SELECT oi.quantity, oi.unit_price, oi.discount_amount 
          FROM order_items oi
          JOIN orders o ON oi.order_uuid = o.uuid
          WHERE oi.product_uuid = ? 
            AND o.order_type = 'PURCHASE'
            AND (o.delivery_status = 'DELIVERED' OR o.delivery_status = 'SHIPPED')
            AND oi.is_deleted = 0 AND o.is_deleted = 0
          ''',
              variables: [Variable.withString(prod.uuid)],
            )
            .get()
            .then((rows) {
              return rows.map((r) {
                return {
                  'qty': r.read<double>('quantity'),
                  'unitPrice': r.read<double>('unit_price'),
                  'discount': r.read<double>('discount_amount'),
                };
              }).toList();
            });

        final purchaseReturns = await _db
            .customSelect(
              '''
          SELECT ri.quantity, ri.refund_unit_price 
          FROM order_return_items ri
          JOIN order_returns r ON ri.return_uuid = r.uuid
          WHERE ri.product_uuid = ? 
            AND r.order_type = 'PURCHASE'
            AND ri.is_deleted = 0 AND r.is_deleted = 0
          ''',
              variables: [Variable.withString(prod.uuid)],
            )
            .get()
            .then((rows) {
              return rows.map((r) {
                return {
                  'qty': r.read<double>('quantity'),
                  'refundPrice': r.read<double>('refund_unit_price'),
                };
              }).toList();
            });

        double totalQuantity = 0.0;
        double totalExpense = 0.0;

        for (final pItem in purchaseItems) {
          final qty = pItem['qty']!;
          final price = pItem['unitPrice']!;
          final discount = pItem['discount']!;
          totalQuantity += qty;
          totalExpense += (qty * price) - discount;
        }

        for (final pRet in purchaseReturns) {
          final qty = pRet['qty']!;
          final refundPrice = pRet['refundPrice']!;
          totalQuantity -= qty;
          totalExpense -= (qty * refundPrice);
        }

        double finalWac = prod.purchasePrice;
        if (totalQuantity > 0 && totalExpense >= 0) {
          finalWac = totalExpense / totalQuantity;
        }

        await (_db.update(_db.products)..where((p) => p.uuid.equals(prod.uuid)))
            .write(
          ProductsCompanion(
            purchasePrice: Value(finalWac),
            isNotSynced: const Value(true),
            updatedAt: Value(DateTime.now()),
          ),
        );
      }
    });
  }
}
