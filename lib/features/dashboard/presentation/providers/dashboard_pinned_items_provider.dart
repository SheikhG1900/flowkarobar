import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flowkarobar/features/accounts/presentation/providers/accounts_provider.dart';
import 'package:flowkarobar/features/categories/presentation/providers/categories_provider.dart';
import 'package:flowkarobar/features/contacts/presentation/providers/contacts_provider.dart';
import 'package:flowkarobar/features/dashboard/domain/dashboard_widget_models.dart';
import 'package:flowkarobar/features/orders/presentation/providers/orders_provider.dart';
import 'package:flowkarobar/features/settings/data/user_preferences_repository.dart';
import 'package:flowkarobar/features/settings/presentation/providers/settings_provider.dart';
import 'package:flowkarobar/features/transactions/presentation/providers/transactions_provider.dart';
import 'package:flowkarobar/shared/providers/database_provider.dart';
import 'package:flowkarobar/shared/providers/shared_preferences_provider.dart';

class DashboardPinnedItemsNotifier
    extends AsyncNotifier<List<DashboardWidgetConfig>> {
  @override
  Future<List<DashboardWidgetConfig>> build() async {
    ref.watch(databaseProvider);
    final repo = ref.read(userPreferencesRepositoryProvider);
    await _migrateFromLegacyLayout(repo);
    final json = await repo.getDashboardPinnedItems();
    final pins = DashboardWidgetConfig.listFromJson(json)
        .where((c) => c.kind.isEntity && c.entityUuid != null)
        .toList();
    return _dropMissing(pins);
  }

  Future<void> _migrateFromLegacyLayout(UserPreferencesRepository repo) async {
    final existing = await repo.getDashboardPinnedItems();
    if (existing != null) return;
    final layoutJson = await repo.getDashboardWidgetLayout();
    final layout = DashboardWidgetConfig.listFromJson(layoutJson);
    final pins = layout.where((c) => c.kind.isEntity).toList();
    await repo.setDashboardPinnedItems(DashboardWidgetConfig.listToJson(pins));
  }

  Future<List<DashboardWidgetConfig>> _dropMissing(
      List<DashboardWidgetConfig> pins) async {
    final txRepo = ref.read(transactionsRepositoryProvider);
    final catRepo = ref.read(categoriesRepositoryProvider);
    final contactRepo = ref.read(contactsRepositoryProvider);
    final ordersRepo = ref.read(ordersRepositoryProvider);
    final accRepo = ref.read(accountsRepositoryProvider);

    final kept = <DashboardWidgetConfig>[];
    for (final config in pins) {
      final uuid = config.entityUuid;
      if (uuid == null) continue;
      var exists = false;
      switch (config.kind) {
        case DashboardWidgetKind.transaction:
          exists = await txRepo.getTransactionByUuid(uuid) != null;
        case DashboardWidgetKind.category:
          exists = await catRepo.getCategoryByUuid(uuid) != null;
        case DashboardWidgetKind.contact:
          exists = await contactRepo.getContactByUuid(uuid) != null;
        case DashboardWidgetKind.payable:
          final payableOrder = await ordersRepo.getOrder(uuid);
          exists =
              payableOrder != null && payableOrder.orderType == 'PURCHASE';
        case DashboardWidgetKind.receivable:
          final receivableOrder = await ordersRepo.getOrder(uuid);
          exists =
              receivableOrder != null && receivableOrder.orderType == 'SALE';
        case DashboardWidgetKind.account:
          exists = await accRepo.getAccountByUuid(uuid) != null;
        default:
          exists = false;
      }
      if (exists) kept.add(config);
    }
    if (kept.length != pins.length) {
      await _persist(kept);
    }
    return kept;
  }

  Future<void> _persist(List<DashboardWidgetConfig> pins) async {
    final repo = ref.read(userPreferencesRepositoryProvider);
    await repo.setDashboardPinnedItems(DashboardWidgetConfig.listToJson(pins));
  }

  Future<List<DashboardWidgetConfig>> _current() async {
    return state.value ?? await future;
  }

  Future<void> setPins(List<DashboardWidgetConfig> pins) async {
    final next =
        pins.where((c) => c.kind.isEntity && c.entityUuid != null).toList();
    state = AsyncData(next);
    await _persist(next);
  }

  bool isPinned(DashboardWidgetKind kind, String? entityUuid) {
    if (entityUuid == null || !kind.isEntity) return false;
    final current = state.value ?? [];
    return current.any((c) => c.kind == kind && c.entityUuid == entityUuid);
  }

  Future<void> pin(DashboardWidgetConfig config) async {
    if (!config.kind.isEntity || config.entityUuid == null) return;
    final current = await _current();
    if (current.any(
        (c) => c.kind == config.kind && c.entityUuid == config.entityUuid)) {
      return;
    }
    await setPins([...current, config]);
  }

  Future<void> unpin(DashboardWidgetKind kind, String entityUuid) async {
    final current = await _current();
    final next = current
        .where((c) => !(c.kind == kind && c.entityUuid == entityUuid))
        .toList();
    if (next.length == current.length) return;
    await setPins(next);
  }

  Future<void> removeAt(int index) async {
    final current = await _current();
    if (index < 0 || index >= current.length) return;
    final next = List<DashboardWidgetConfig>.from(current)..removeAt(index);
    await setPins(next);
  }

  Future<void> reorder(int from, int to) async {
    final current = await _current();
    if (from < 0 || from >= current.length || to < 0 || to >= current.length) {
      return;
    }
    final next = List<DashboardWidgetConfig>.from(current);
    final item = next.removeAt(from);
    next.insert(to, item);
    await setPins(next);
  }
}

final dashboardPinnedItemsProvider = AsyncNotifierProvider<
    DashboardPinnedItemsNotifier,
    List<DashboardWidgetConfig>>(DashboardPinnedItemsNotifier.new);

const _kPinnedItemsExpanded = 'dashboard_pinned_items_expanded_v1';

class DashboardPinnedItemsExpandedNotifier extends Notifier<bool> {
  @override
  bool build() {
    return ref
            .watch(sharedPreferencesProvider)
            .getBool(_kPinnedItemsExpanded) ??
        true;
  }

  Future<void> toggle() async {
    final next = !state;
    state = next;
    await ref
        .read(sharedPreferencesProvider)
        .setBool(_kPinnedItemsExpanded, next);
  }
}

final dashboardPinnedItemsExpandedProvider =
    NotifierProvider<DashboardPinnedItemsExpandedNotifier, bool>(
        DashboardPinnedItemsExpandedNotifier.new);
