import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flowkarobar/features/dashboard/domain/dashboard_widget_models.dart';
import 'package:flowkarobar/features/dashboard/domain/dashboard_widget_preset.dart';
import 'package:flowkarobar/features/dashboard/presentation/providers/dashboard_pinned_items_provider.dart';
import 'package:flowkarobar/features/dashboard/presentation/providers/dashboard_widget_preset_provider.dart';
import 'package:flowkarobar/features/settings/presentation/providers/settings_provider.dart';

export 'package:flowkarobar/features/dashboard/domain/dashboard_widget_preset.dart'
    show
        defaultDashboardWidgetLayout,
        defaultDashboardWidgetKinds,
        kDefaultSellerQuickActionCodes;

class DashboardWidgetLayoutNotifier
    extends AsyncNotifier<List<DashboardWidgetConfig>> {
  // Keep track of last known configs for each kind to restore them when toggled back on
  static final Map<DashboardWidgetKind, DashboardWidgetConfig>
      _lastKnownConfigs = {};

  @override
  Future<List<DashboardWidgetConfig>> build() async {
    await ref.read(dashboardWidgetPresetsProvider.notifier).ensureMigrated();
    final selected = ref.watch(dashboardSelectedPresetProvider);
    final list = sanitizePresetWidgets(selected.widgets);

    for (final config in list) {
      _lastKnownConfigs[config.kind] = config;
    }

    if (list.isEmpty) return defaultDashboardWidgetLayout;
    return list;
  }

  static Map<DashboardWidgetKind, DashboardWidgetConfig> get lastKnownConfigs =>
      _lastKnownConfigs;

  Future<void> setLayout(List<DashboardWidgetConfig> configs) async {
    final next = sanitizePresetWidgets(configs);
    state = AsyncData(next);

    for (final config in next) {
      _lastKnownConfigs[config.kind] = config;
    }

    await ref
        .read(dashboardWidgetPresetsProvider.notifier)
        .updateSelectedWidgets(next);
  }

  Future<void> addWidget(DashboardWidgetConfig config) async {
    if (config.kind.isEntity) {
      await ref.read(dashboardPinnedItemsProvider.notifier).pin(config);
      return;
    }
    final current = state.value ?? await future;
    await setLayout([...current, config]);
  }

  Future<void> removeAt(int index) async {
    final current = state.value ?? defaultDashboardWidgetLayout;
    if (index < 0 || index >= current.length) return;
    final next = List<DashboardWidgetConfig>.from(current)..removeAt(index);
    await setLayout(next);
  }

  Future<void> updateWidget(int index, DashboardWidgetConfig config) async {
    final current = state.value ?? defaultDashboardWidgetLayout;
    if (index < 0 || index >= current.length) return;
    final next = List<DashboardWidgetConfig>.from(current);
    next[index] = config;
    await setLayout(next);
  }

  Future<void> removeConfigs(Iterable<DashboardWidgetConfig> configs) async {
    final current = state.value ?? defaultDashboardWidgetLayout;
    final toRemove = configs.toSet();
    final next = current.where((c) => !toRemove.contains(c)).toList();
    if (next.length == current.length) return;
    await setLayout(next);
  }

  /// clears all duplicate entries of that kind. Entity pins are unchanged.
  Future<void> setSummaryKindOnDashboard(
      DashboardWidgetKind kind, bool on) async {
    if (kind.isEntity) return;
    final current = state.value ?? defaultDashboardWidgetLayout;
    if (on) {
      if (current.any((c) => c.kind == kind)) return;

      // Restore previous config if it exists in the "last known" history
      // or use a default one.
      DashboardWidgetConfig newConfig =
          _lastKnownConfigs[kind] ?? DashboardWidgetConfig(kind: kind);

      // If it's quickActions and we don't have a last known, default to the
      // seller quick actions.
      if (kind == DashboardWidgetKind.quickActions &&
          newConfig.quickActionCodes == null) {
        newConfig = newConfig.copyWith(
            quickActionCodes: kDefaultSellerQuickActionCodes);
      }

      // If it's accountsSlider and we don't have a last known, we can just use the default
      // (which is already newConfig)

      await setLayout([...current, newConfig]);
    } else {
      final next = current.where((c) => c.kind != kind).toList();
      if (next.length == current.length) return;
      await setLayout(next);
    }
  }

  Future<void> reorder(int from, int to) async {
    final current = state.value ?? defaultDashboardWidgetLayout;
    if (from < 0 || from >= current.length || to < 0 || to >= current.length) {
      return;
    }
    final next = List<DashboardWidgetConfig>.from(current);
    final item = next.removeAt(from);
    next.insert(to, item);
    await setLayout(next);
  }

  Future<void> setQuickActionsOnDashboard(int index, List<String> codes) async {
    final current = state.value ?? defaultDashboardWidgetLayout;
    if (index < 0 || index >= current.length) return;
    final next = List<DashboardWidgetConfig>.from(current);
    next[index] = next[index].copyWith(quickActionCodes: codes);
    await setLayout(next);
  }

  /// Whether the given entity is already pinned (for entity kinds).
  bool isPinned(DashboardWidgetKind kind, String? entityUuid) {
    final pins = ref.read(dashboardPinnedItemsProvider).value;
    if (pins == null || entityUuid == null || !kind.isEntity) return false;
    return pins.any((c) => c.kind == kind && c.entityUuid == entityUuid);
  }

  Future<void> unpin(DashboardWidgetKind kind, String entityUuid) {
    return ref
        .read(dashboardPinnedItemsProvider.notifier)
        .unpin(kind, entityUuid);
  }
}

final dashboardWidgetLayoutProvider = AsyncNotifierProvider<
    DashboardWidgetLayoutNotifier,
    List<DashboardWidgetConfig>>(DashboardWidgetLayoutNotifier.new);

/// Whether reorder mode is enabled for dashboard widgets. Default is false.
class DashboardReorderModeNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void toggle() => state = !state;

  void set(bool value) => state = value;
}

final dashboardReorderModeProvider =
    NotifierProvider<DashboardReorderModeNotifier, bool>(
        DashboardReorderModeNotifier.new);

/// Dashboard visibility states: visible, edit, hidden.
enum DashboardVisibility { visible, edit, hidden }

class DashboardVisibilityNotifier extends Notifier<DashboardVisibility> {
  @override
  DashboardVisibility build() {
    // Initialize from existing providers to maintain backward compatibility
    final showWidgetArea = ref.read(showDashboardWidgetAreaProvider);
    final reorderMode = ref.read(dashboardReorderModeProvider);

    if (!showWidgetArea) return DashboardVisibility.hidden;
    if (reorderMode) return DashboardVisibility.edit;
    return DashboardVisibility.visible;
  }

  void next() {
    switch (state) {
      case DashboardVisibility.visible:
        state = DashboardVisibility.edit;
        ref.read(dashboardReorderModeProvider.notifier).set(true);
        break;
      case DashboardVisibility.edit:
        state = DashboardVisibility.hidden;
        ref.read(dashboardReorderModeProvider.notifier).set(false);
        ref.read(showDashboardWidgetAreaProvider.notifier).setVisibility(false);
        break;
      case DashboardVisibility.hidden:
        state = DashboardVisibility.visible;
        ref.read(dashboardReorderModeProvider.notifier).set(false);
        ref.read(showDashboardWidgetAreaProvider.notifier).setVisibility(true);
        break;
    }
  }

  void setVisibility(DashboardVisibility visibility) {
    if (state == visibility) return;

    final oldState = state;
    state = visibility;

    switch (visibility) {
      case DashboardVisibility.visible:
        ref.read(dashboardReorderModeProvider.notifier).set(false);
        // Only update persistent storage if we are coming from hidden
        if (oldState == DashboardVisibility.hidden) {
          ref
              .read(showDashboardWidgetAreaProvider.notifier)
              .setVisibility(true);
        }
        break;
      case DashboardVisibility.edit:
        ref.read(dashboardReorderModeProvider.notifier).set(true);
        // Only update persistent storage if we are coming from hidden
        if (oldState == DashboardVisibility.hidden) {
          ref
              .read(showDashboardWidgetAreaProvider.notifier)
              .setVisibility(true);
        }
        break;
      case DashboardVisibility.hidden:
        ref.read(dashboardReorderModeProvider.notifier).set(false);
        ref.read(showDashboardWidgetAreaProvider.notifier).setVisibility(false);
        break;
    }
  }
}

final dashboardVisibilityProvider =
    NotifierProvider<DashboardVisibilityNotifier, DashboardVisibility>(
        DashboardVisibilityNotifier.new);

/// Effective layout for the selected shared preset. Pinned entities live in
/// [dashboardPinnedItemsProvider] and render inside the Pinned Items widget.
final effectiveDashboardWidgetLayoutProvider =
    FutureProvider<List<DashboardWidgetConfig>>((ref) async {
  ref.watch(dashboardPinnedItemsProvider);
  final layoutAsync = ref.watch(dashboardWidgetLayoutProvider);
  return layoutAsync.value ?? defaultDashboardWidgetLayout;
});
