import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flowkarobar/features/dashboard/domain/dashboard_widget_models.dart';
import 'package:flowkarobar/features/dashboard/domain/dashboard_widget_preset.dart';
import 'package:flowkarobar/features/settings/presentation/providers/settings_provider.dart';
import 'package:flowkarobar/shared/providers/database_provider.dart';
import 'package:flowkarobar/shared/providers/shared_preferences_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _kUserPresets = 'dashboard_widget_presets_v1';
const _kSelectedPreset = 'dashboard_widget_selected_preset_v1';
const _kHiddenPresets = 'dashboard_widget_hidden_presets_v1';
const _kMigrated = 'dashboard_widget_presets_migrated_v1';

class DashboardPresetCatalog {
  final List<DashboardWidgetPreset> visible;
  final List<DashboardWidgetPreset> hidden;
  final String selectedId;

  const DashboardPresetCatalog({
    required this.visible,
    required this.hidden,
    required this.selectedId,
  });

  DashboardWidgetPreset get selected {
    for (final preset in [...visible, ...hidden]) {
      if (preset.id == selectedId) return preset;
    }
    for (final preset in DashboardWidgetPresets.builtIn) {
      if (preset.id == selectedId) return preset;
    }
    return DashboardWidgetPresets.sales;
  }
}

class DashboardWidgetPresetsNotifier extends Notifier<DashboardPresetCatalog> {
  @override
  DashboardPresetCatalog build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    // Reload pin-unrelated cashbook DB only so first-run migration can read
    // the active cashbook's legacy layout.
    ref.watch(databaseProvider);
    return _read(prefs);
  }

  DashboardPresetCatalog _read(SharedPreferences prefs) {
    final users =
        DashboardWidgetPreset.listFromJson(prefs.getString(_kUserPresets));
    final hidden = _hiddenPresetIds(prefs);
    final selectedId = DashboardWidgetPresets.remapLegacyId(
      prefs.getString(_kSelectedPreset) ?? DashboardWidgetPresets.defaultId,
    );
    final all = [...DashboardWidgetPresets.builtIn, ...users];
    return DashboardPresetCatalog(
      visible: all.where((p) => !hidden.contains(p.id)).toList(),
      hidden: all.where((p) => hidden.contains(p.id)).toList(),
      selectedId: selectedId,
    );
  }

  Set<String> _decodeIds(String? raw) {
    if (raw == null || raw.isEmpty) return {};
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list.map((e) => e as String).toSet();
    } catch (_) {
      return {};
    }
  }

  Set<String> _hiddenPresetIds(SharedPreferences prefs) {
    return {
      for (final id in _decodeIds(prefs.getString(_kHiddenPresets)))
        if (id != DashboardWidgetPresets.legacyFullId)
          DashboardWidgetPresets.remapLegacyId(id),
    };
  }

  Future<void> ensureMigrated() async {
    final prefs = ref.read(sharedPreferencesProvider);
    if (prefs.getBool(_kMigrated) == true) return;

    final repo = ref.read(userPreferencesRepositoryProvider);
    final layoutJson = await repo.getDashboardWidgetLayout();
    final layout = DashboardWidgetConfig.listFromJson(layoutJson);
    var summaries = sanitizePresetWidgets(layout);
    final hadPins = layout.any((c) => c.kind.isEntity);
    if (hadPins &&
        summaries.isNotEmpty &&
        !summaries.any((c) => c.kind == DashboardWidgetKind.pinnedItems)) {
      summaries = [
        ...summaries,
        const DashboardWidgetConfig(kind: DashboardWidgetKind.pinnedItems),
      ];
    }

    var users =
        DashboardWidgetPreset.listFromJson(prefs.getString(_kUserPresets));
    var selected = prefs.getString(_kSelectedPreset);

    if (summaries.isNotEmpty) {
      final current = DashboardWidgetPreset(
        id: DashboardWidgetPresets.migratedCurrentId,
        name: 'Current',
        widgets: summaries,
        createdAt: DateTime.now(),
      );
      users = [
        ...users.where((p) => p.id != current.id),
        current,
      ];
      selected = current.id;
      await prefs.setString(
          _kUserPresets, DashboardWidgetPreset.listToJson(users));
    }

    selected = DashboardWidgetPresets.remapLegacyId(
      selected ?? DashboardWidgetPresets.defaultId,
    );
    await prefs.setString(_kSelectedPreset, selected);
    await prefs.setBool(_kMigrated, true);
    state = _read(prefs);
  }

  List<DashboardWidgetPreset> get _userOnly {
    final prefs = ref.read(sharedPreferencesProvider);
    return DashboardWidgetPreset.listFromJson(prefs.getString(_kUserPresets));
  }

  Future<void> _persistUsers(List<DashboardWidgetPreset> users) async {
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.setString(
        _kUserPresets, DashboardWidgetPreset.listToJson(users));
    state = _read(prefs);
  }

  Future<void> select(String id) async {
    final prefs = ref.read(sharedPreferencesProvider);
    final resolved = DashboardWidgetPresets.remapLegacyId(id);
    await prefs.setString(_kSelectedPreset, resolved);
    final hidden = _hiddenPresetIds(prefs)..remove(resolved);
    await prefs.setString(_kHiddenPresets, jsonEncode(hidden.toList()));
    state = _read(prefs);
  }

  Future<DashboardWidgetPreset> saveCurrentAs(String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError('Preset name is required');
    }
    final preset = DashboardWidgetPreset(
      id: 'user_${DateTime.now().millisecondsSinceEpoch}',
      name: trimmed,
      widgets: state.selected.widgets,
      createdAt: DateTime.now(),
    );
    await _persistUsers([..._userOnly, preset]);
    await select(preset.id);
    return preset;
  }

  /// Built-ins stay intact. Editing one forks a custom copy and selects it.
  Future<DashboardWidgetPreset> ensureMutableSelected() async {
    final selected = state.selected;
    if (!selected.isBuiltIn) return selected;
    final copy = DashboardWidgetPreset(
      id: 'user_${DateTime.now().millisecondsSinceEpoch}',
      name: '${selected.name} custom',
      widgets: selected.widgets,
      createdAt: DateTime.now(),
    );
    await _persistUsers([..._userOnly, copy]);
    await select(copy.id);
    return copy;
  }

  Future<void> updateSelectedWidgets(
      List<DashboardWidgetConfig> widgets) async {
    final mutable = await ensureMutableSelected();
    final users = _userOnly;
    final index = users.indexWhere((p) => p.id == mutable.id);
    if (index < 0) return;
    final next = [...users];
    next[index] = mutable.copyWith(widgets: sanitizePresetWidgets(widgets));
    await _persistUsers(next);
  }

  /// Hides a preset from the strip without deleting it. Returns false when
  /// this is the last visible preset.
  Future<bool> hide(String id) async {
    if (state.visible.length <= 1) return false;
    final prefs = ref.read(sharedPreferencesProvider);
    final hidden = _hiddenPresetIds(prefs)..add(id);
    await prefs.setString(_kHiddenPresets, jsonEncode(hidden.toList()));
    if (state.selectedId == id) {
      final remaining = state.visible.where((p) => p.id != id).toList();
      final fallback = remaining.isNotEmpty
          ? remaining.first.id
          : DashboardWidgetPresets.defaultId;
      await prefs.setString(_kSelectedPreset, fallback);
    }
    state = _read(prefs);
    return true;
  }

  Future<void> showHidden(String id) async {
    await select(id);
  }

  Future<bool> renameCustom(String id, String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return false;
    final users = _userOnly;
    final index = users.indexWhere((p) => p.id == id);
    if (index < 0) return false;
    final next = [...users];
    next[index] = users[index].copyWith(name: trimmed);
    await _persistUsers(next);
    return true;
  }

  Future<void> deleteCustom(String id) async {
    final users = _userOnly.where((p) => p.id != id).toList();
    final prefs = ref.read(sharedPreferencesProvider);
    final hidden = _hiddenPresetIds(prefs)..remove(id);
    await prefs.setString(_kHiddenPresets, jsonEncode(hidden.toList()));
    await _persistUsers(users);
    if (state.selectedId == id) {
      await select(DashboardWidgetPresets.defaultId);
    }
  }
}

final dashboardWidgetPresetsProvider =
    NotifierProvider<DashboardWidgetPresetsNotifier, DashboardPresetCatalog>(
  DashboardWidgetPresetsNotifier.new,
);

final dashboardSelectedPresetProvider = Provider<DashboardWidgetPreset>((ref) {
  return ref.watch(dashboardWidgetPresetsProvider).selected;
});
