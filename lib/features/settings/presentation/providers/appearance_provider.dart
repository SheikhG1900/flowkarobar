import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flowkarobar/core/theme/app_colors.dart';
import 'package:flowkarobar/features/businesses/domain/business_color_palette.dart';
import 'package:flowkarobar/features/businesses/presentation/providers/business_provider.dart';
import 'package:flowkarobar/features/settings/data/user_preferences_repository.dart';
import 'package:flowkarobar/features/settings/domain/appearance_colors.dart';
import 'package:flowkarobar/features/settings/domain/appearance_preset.dart';
import 'package:flowkarobar/features/settings/presentation/providers/settings_provider.dart';
import 'package:flowkarobar/shared/providers/shared_preferences_provider.dart';

class AppearanceColorsNotifier extends Notifier<AppearanceColors> {
  @override
  AppearanceColors build() {
    // Reload when the active business DB changes (prefs live per business).
    final repo = ref.watch(userPreferencesRepositoryProvider);
    _load(repo);
    return AppearanceColors.empty;
  }

  Future<void> _load(UserPreferencesRepository repo) async {
    final raw = await repo.getAppearanceColorsJson();
    // Ignore stale loads if the business switched again mid-await.
    if (!ref.mounted) return;
    if (raw == null || raw.isEmpty) {
      state = AppearanceColors.empty;
      return;
    }
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      state = AppearanceColors.fromJson(map);
    } catch (_) {
      state = AppearanceColors.empty;
    }
  }

  Future<void> _persist(AppearanceColors next) async {
    state = next;
    final repo = ref.read(userPreferencesRepositoryProvider);
    if (next.isEmpty) {
      await repo.clearAppearanceColors();
    } else {
      await repo.setAppearanceColorsJson(jsonEncode(next.toJson()));
    }
  }

  Future<void> setRoleColor({
    required AppearanceColorRole role,
    required Brightness brightness,
    required Color color,
  }) async {
    final isLight = brightness == Brightness.light;
    final AppearanceColors next;
    switch (role) {
      case AppearanceColorRole.income:
        next = isLight
            ? state.copyWith(incomeLight: color)
            : state.copyWith(incomeDark: color);
        break;
      case AppearanceColorRole.expense:
        next = isLight
            ? state.copyWith(expenseLight: color)
            : state.copyWith(expenseDark: color);
        break;
      case AppearanceColorRole.receivable:
        next = isLight
            ? state.copyWith(receivableLight: color)
            : state.copyWith(receivableDark: color);
        break;
      case AppearanceColorRole.payable:
        next = isLight
            ? state.copyWith(payableLight: color)
            : state.copyWith(payableDark: color);
        break;
      case AppearanceColorRole.background:
        next = isLight
            ? state.copyWith(backgroundLight: color)
            : state.copyWith(backgroundDark: color);
        break;
      case AppearanceColorRole.card:
        next = isLight
            ? state.copyWith(cardLight: color)
            : state.copyWith(cardDark: color);
        break;
      case AppearanceColorRole.text:
        next = isLight
            ? state.copyWith(textLight: color)
            : state.copyWith(textDark: color);
        break;
      case AppearanceColorRole.textSecondary:
        next = isLight
            ? state.copyWith(textSecondaryLight: color)
            : state.copyWith(textSecondaryDark: color);
        break;
      case AppearanceColorRole.dashboard:
        next = isLight
            ? state.copyWith(dashboardLight: color)
            : state.copyWith(dashboardDark: color);
        break;
      case AppearanceColorRole.orders:
        next = isLight
            ? state.copyWith(ordersLight: color)
            : state.copyWith(ordersDark: color);
        break;
      case AppearanceColorRole.stock:
        next = isLight
            ? state.copyWith(stockLight: color)
            : state.copyWith(stockDark: color);
        break;
      case AppearanceColorRole.more:
        next = isLight
            ? state.copyWith(moreLight: color)
            : state.copyWith(moreDark: color);
        break;
      case AppearanceColorRole.transactions:
        next = isLight
            ? state.copyWith(transactionsLight: color)
            : state.copyWith(transactionsDark: color);
        break;
      case AppearanceColorRole.contacts:
        next = isLight
            ? state.copyWith(contactsLight: color)
            : state.copyWith(contactsDark: color);
        break;
      case AppearanceColorRole.accounts:
        next = isLight
            ? state.copyWith(accountsLight: color)
            : state.copyWith(accountsDark: color);
        break;
      case AppearanceColorRole.analytics:
        next = isLight
            ? state.copyWith(analyticsLight: color)
            : state.copyWith(analyticsDark: color);
        break;
      case AppearanceColorRole.catalogs:
        next = isLight
            ? state.copyWith(catalogsLight: color)
            : state.copyWith(catalogsDark: color);
        break;
      case AppearanceColorRole.categories:
        next = isLight
            ? state.copyWith(categoriesLight: color)
            : state.copyWith(categoriesDark: color);
        break;
      case AppearanceColorRole.production:
        next = isLight
            ? state.copyWith(productionLight: color)
            : state.copyWith(productionDark: color);
        break;
      case AppearanceColorRole.schemePrimary:
        next = isLight
            ? state.copyWith(schemePrimaryLight: color)
            : state.copyWith(schemePrimaryDark: color);
        break;
      case AppearanceColorRole.schemeOnPrimary:
        next = isLight
            ? state.copyWith(schemeOnPrimaryLight: color)
            : state.copyWith(schemeOnPrimaryDark: color);
        break;
      case AppearanceColorRole.schemePrimaryContainer:
        next = isLight
            ? state.copyWith(schemePrimaryContainerLight: color)
            : state.copyWith(schemePrimaryContainerDark: color);
        break;
      case AppearanceColorRole.schemeOnPrimaryContainer:
        next = isLight
            ? state.copyWith(schemeOnPrimaryContainerLight: color)
            : state.copyWith(schemeOnPrimaryContainerDark: color);
        break;
      case AppearanceColorRole.schemeSecondary:
        next = isLight
            ? state.copyWith(schemeSecondaryLight: color)
            : state.copyWith(schemeSecondaryDark: color);
        break;
      case AppearanceColorRole.schemeOnSecondary:
        next = isLight
            ? state.copyWith(schemeOnSecondaryLight: color)
            : state.copyWith(schemeOnSecondaryDark: color);
        break;
      case AppearanceColorRole.schemeSecondaryContainer:
        next = isLight
            ? state.copyWith(schemeSecondaryContainerLight: color)
            : state.copyWith(schemeSecondaryContainerDark: color);
        break;
      case AppearanceColorRole.schemeOnSecondaryContainer:
        next = isLight
            ? state.copyWith(schemeOnSecondaryContainerLight: color)
            : state.copyWith(schemeOnSecondaryContainerDark: color);
        break;
      case AppearanceColorRole.schemeSurface:
        next = isLight
            ? state.copyWith(schemeSurfaceLight: color)
            : state.copyWith(schemeSurfaceDark: color);
        break;
      case AppearanceColorRole.schemeOnSurface:
        next = isLight
            ? state.copyWith(schemeOnSurfaceLight: color)
            : state.copyWith(schemeOnSurfaceDark: color);
        break;
      case AppearanceColorRole.schemeSurfaceContainerHighest:
        next = isLight
            ? state.copyWith(schemeSurfaceContainerHighestLight: color)
            : state.copyWith(schemeSurfaceContainerHighestDark: color);
        break;
      case AppearanceColorRole.schemeOnSurfaceVariant:
        next = isLight
            ? state.copyWith(schemeOnSurfaceVariantLight: color)
            : state.copyWith(schemeOnSurfaceVariantDark: color);
        break;
      case AppearanceColorRole.schemeOutline:
        next = isLight
            ? state.copyWith(schemeOutlineLight: color)
            : state.copyWith(schemeOutlineDark: color);
        break;
      case AppearanceColorRole.schemeOutlineVariant:
        next = isLight
            ? state.copyWith(schemeOutlineVariantLight: color)
            : state.copyWith(schemeOutlineVariantDark: color);
        break;
    }
    await _persist(next);
  }

  Future<void> clearRoleColor({
    required AppearanceColorRole role,
    required Brightness brightness,
  }) async {
    final isLight = brightness == Brightness.light;
    final AppearanceColors next;
    switch (role) {
      case AppearanceColorRole.income:
        next = isLight
            ? state.copyWith(clearIncomeLight: true)
            : state.copyWith(clearIncomeDark: true);
        break;
      case AppearanceColorRole.expense:
        next = isLight
            ? state.copyWith(clearExpenseLight: true)
            : state.copyWith(clearExpenseDark: true);
        break;
      case AppearanceColorRole.receivable:
        next = isLight
            ? state.copyWith(clearReceivableLight: true)
            : state.copyWith(clearReceivableDark: true);
        break;
      case AppearanceColorRole.payable:
        next = isLight
            ? state.copyWith(clearPayableLight: true)
            : state.copyWith(clearPayableDark: true);
        break;
      case AppearanceColorRole.background:
        next = isLight
            ? state.copyWith(clearBackgroundLight: true)
            : state.copyWith(clearBackgroundDark: true);
        break;
      case AppearanceColorRole.card:
        next = isLight
            ? state.copyWith(clearCardLight: true)
            : state.copyWith(clearCardDark: true);
        break;
      case AppearanceColorRole.text:
        next = isLight
            ? state.copyWith(clearTextLight: true)
            : state.copyWith(clearTextDark: true);
        break;
      case AppearanceColorRole.textSecondary:
        next = isLight
            ? state.copyWith(clearTextSecondaryLight: true)
            : state.copyWith(clearTextSecondaryDark: true);
        break;
      case AppearanceColorRole.dashboard:
        next = isLight
            ? state.copyWith(clearDashboardLight: true)
            : state.copyWith(clearDashboardDark: true);
        break;
      case AppearanceColorRole.orders:
        next = isLight
            ? state.copyWith(clearOrdersLight: true)
            : state.copyWith(clearOrdersDark: true);
        break;
      case AppearanceColorRole.stock:
        next = isLight
            ? state.copyWith(clearStockLight: true)
            : state.copyWith(clearStockDark: true);
        break;
      case AppearanceColorRole.more:
        next = isLight
            ? state.copyWith(clearMoreLight: true)
            : state.copyWith(clearMoreDark: true);
        break;
      case AppearanceColorRole.transactions:
        next = isLight
            ? state.copyWith(clearTransactionsLight: true)
            : state.copyWith(clearTransactionsDark: true);
        break;
      case AppearanceColorRole.contacts:
        next = isLight
            ? state.copyWith(clearContactsLight: true)
            : state.copyWith(clearContactsDark: true);
        break;
      case AppearanceColorRole.accounts:
        next = isLight
            ? state.copyWith(clearAccountsLight: true)
            : state.copyWith(clearAccountsDark: true);
        break;
      case AppearanceColorRole.analytics:
        next = isLight
            ? state.copyWith(clearAnalyticsLight: true)
            : state.copyWith(clearAnalyticsDark: true);
        break;
      case AppearanceColorRole.catalogs:
        next = isLight
            ? state.copyWith(clearCatalogsLight: true)
            : state.copyWith(clearCatalogsDark: true);
        break;
      case AppearanceColorRole.categories:
        next = isLight
            ? state.copyWith(clearCategoriesLight: true)
            : state.copyWith(clearCategoriesDark: true);
        break;
      case AppearanceColorRole.production:
        next = isLight
            ? state.copyWith(clearProductionLight: true)
            : state.copyWith(clearProductionDark: true);
        break;
      case AppearanceColorRole.schemePrimary:
        next = isLight
            ? state.copyWith(clearSchemePrimaryLight: true)
            : state.copyWith(clearSchemePrimaryDark: true);
        break;
      case AppearanceColorRole.schemeOnPrimary:
        next = isLight
            ? state.copyWith(clearSchemeOnPrimaryLight: true)
            : state.copyWith(clearSchemeOnPrimaryDark: true);
        break;
      case AppearanceColorRole.schemePrimaryContainer:
        next = isLight
            ? state.copyWith(clearSchemePrimaryContainerLight: true)
            : state.copyWith(clearSchemePrimaryContainerDark: true);
        break;
      case AppearanceColorRole.schemeOnPrimaryContainer:
        next = isLight
            ? state.copyWith(clearSchemeOnPrimaryContainerLight: true)
            : state.copyWith(clearSchemeOnPrimaryContainerDark: true);
        break;
      case AppearanceColorRole.schemeSecondary:
        next = isLight
            ? state.copyWith(clearSchemeSecondaryLight: true)
            : state.copyWith(clearSchemeSecondaryDark: true);
        break;
      case AppearanceColorRole.schemeOnSecondary:
        next = isLight
            ? state.copyWith(clearSchemeOnSecondaryLight: true)
            : state.copyWith(clearSchemeOnSecondaryDark: true);
        break;
      case AppearanceColorRole.schemeSecondaryContainer:
        next = isLight
            ? state.copyWith(clearSchemeSecondaryContainerLight: true)
            : state.copyWith(clearSchemeSecondaryContainerDark: true);
        break;
      case AppearanceColorRole.schemeOnSecondaryContainer:
        next = isLight
            ? state.copyWith(clearSchemeOnSecondaryContainerLight: true)
            : state.copyWith(clearSchemeOnSecondaryContainerDark: true);
        break;
      case AppearanceColorRole.schemeSurface:
        next = isLight
            ? state.copyWith(clearSchemeSurfaceLight: true)
            : state.copyWith(clearSchemeSurfaceDark: true);
        break;
      case AppearanceColorRole.schemeOnSurface:
        next = isLight
            ? state.copyWith(clearSchemeOnSurfaceLight: true)
            : state.copyWith(clearSchemeOnSurfaceDark: true);
        break;
      case AppearanceColorRole.schemeSurfaceContainerHighest:
        next = isLight
            ? state.copyWith(clearSchemeSurfaceContainerHighestLight: true)
            : state.copyWith(clearSchemeSurfaceContainerHighestDark: true);
        break;
      case AppearanceColorRole.schemeOnSurfaceVariant:
        next = isLight
            ? state.copyWith(clearSchemeOnSurfaceVariantLight: true)
            : state.copyWith(clearSchemeOnSurfaceVariantDark: true);
        break;
      case AppearanceColorRole.schemeOutline:
        next = isLight
            ? state.copyWith(clearSchemeOutlineLight: true)
            : state.copyWith(clearSchemeOutlineDark: true);
        break;
      case AppearanceColorRole.schemeOutlineVariant:
        next = isLight
            ? state.copyWith(clearSchemeOutlineVariantLight: true)
            : state.copyWith(clearSchemeOutlineVariantDark: true);
        break;
    }
    await _persist(next);
  }

  Future<void> resetMode(Brightness brightness) async {
    await _persist(state.resetMode(brightness));
  }

  Future<void> resetAll() async {
    await _persist(AppearanceColors.empty);
  }

  /// Replace the whole appearance profile (e.g. apply a SharedPreferences preset).
  Future<void> applyColors(AppearanceColors colors) async {
    await _persist(colors);
  }
}

final appearanceColorsProvider =
    NotifierProvider<AppearanceColorsNotifier, AppearanceColors>(
  AppearanceColorsNotifier.new,
);

/// Resolved colors for the active theme brightness (+ binds AppColors).
final resolvedAppearanceColorsProvider =
    Provider<ResolvedAppearanceColors>((ref) {
  final overrides = ref.watch(appearanceColorsProvider);
  final themeMode = ref.watch(themeModeProvider);
  final businessAccent = ref.watch(activeBusinessProvider).color;

  final platformBrightness =
      WidgetsBinding.instance.platformDispatcher.platformBrightness;
  final brightness = switch (themeMode) {
    ThemeMode.light => Brightness.light,
    ThemeMode.dark => Brightness.dark,
    ThemeMode.system => platformBrightness,
  };

  final resolved = ResolvedAppearanceColors.resolve(
    overrides: overrides,
    brightness: brightness,
    businessAccent: businessAccent,
  );
  final light = ResolvedAppearanceColors.resolve(
    overrides: overrides,
    brightness: Brightness.light,
    businessAccent: businessAccent,
  );
  final dark = ResolvedAppearanceColors.resolve(
    overrides: overrides,
    brightness: Brightness.dark,
    businessAccent: businessAccent,
  );

  AppColors.bindAppearanceOverrides(
    income: resolved.income,
    expense: resolved.expense,
    receivable: resolved.receivable,
    payable: resolved.payable,
    lightBackground: light.background,
    darkBackground: dark.background,
    lightCard: light.card,
    darkCard: dark.card,
    lightText: light.text,
    darkText: dark.text,
    lightTextSecondary: light.textSecondary,
    darkTextSecondary: dark.textSecondary,
    dashboard: resolved.dashboard,
    orders: resolved.orders,
    stock: resolved.stock,
    more: resolved.more,
    transactions: resolved.transactions,
    contacts: resolved.contacts,
    accounts: resolved.accounts,
    analytics: resolved.analytics,
    catalogs: resolved.catalogs,
    categories: resolved.categories,
    production: resolved.production,
  );

  return resolved;
});

/// Built-in + user appearance presets. User presets are device-wide
/// (SharedPreferences) so they can be applied to any business.
class AppearancePresetsNotifier extends Notifier<List<AppearancePreset>> {
  static const _prefsKey = 'appearance_presets_v1';

  @override
  List<AppearancePreset> build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    return [...AppearancePresets.builtIn, ..._loadUserPresets(prefs)];
  }

  List<AppearancePreset> _loadUserPresets(SharedPreferences prefs) {
    try {
      final raw = prefs.getString(_prefsKey);
      if (raw == null || raw.isEmpty) return const [];
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .whereType<Map>()
          .map((e) => AppearancePreset.fromJson(Map<String, dynamic>.from(e)))
          .where((p) => p.id.isNotEmpty && !p.isBuiltIn)
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<void> _persistUser(List<AppearancePreset> userPresets) async {
    final prefs = ref.read(sharedPreferencesProvider);
    final encoded =
        jsonEncode(userPresets.map((p) => p.toJson()).toList(growable: false));
    await prefs.setString(_prefsKey, encoded);
    state = [...AppearancePresets.builtIn, ...userPresets];
  }

  List<AppearancePreset> get _userOnly =>
      state.where((p) => !p.isBuiltIn).toList();

  /// Save the current business appearance as a named, cross-business preset.
  /// Includes the live-preview header accent (`Business.colorCode`).
  Future<AppearancePreset> saveCurrentAs(String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError('Preset name is required');
    }
    final colors = ref.read(appearanceColorsProvider);
    final business = ref.read(activeBusinessProvider);
    final preset = AppearancePreset(
      id: 'user_${DateTime.now().millisecondsSinceEpoch}',
      name: trimmed,
      colors: colors,
      isBuiltIn: false,
      createdAt: DateTime.now(),
      cashbookColorCode: BusinessColorPalette.toHex(business.color),
    );
    await _persistUser([..._userOnly, preset]);
    return preset;
  }

  Future<void> apply(String id) async {
    AppearancePreset? preset;
    for (final p in state) {
      if (p.id == id) {
        preset = p;
        break;
      }
    }
    if (preset == null) return;
    await ref
        .read(appearanceColorsProvider.notifier)
        .applyColors(preset.colors);

    // Restore business accent (preview header / theme primary).
    final String? hex;
    if (preset.cashbookColorCode != null &&
        preset.cashbookColorCode!.trim().isNotEmpty) {
      hex = BusinessColorPalette.toHex(
        BusinessColorPalette.parse(preset.cashbookColorCode!),
      );
    } else {
      // Built-ins and older customs: derive from scheme primary / dashboard.
      final accent =
          preset.colors.schemePrimaryLight ?? preset.colors.dashboardLight;
      hex = accent != null ? BusinessColorPalette.toHex(accent) : null;
    }
    if (hex == null) return;
    final business = ref.read(activeBusinessProvider);
    if (BusinessColorPalette.sameHex(hex, business.colorCode)) return;
    await ref.read(businessesProvider.notifier).updateBusiness(
          business.copyWith(colorCode: hex),
        );
  }

  /// Overwrite a custom preset with the current appearance + business accent.
  Future<void> updateWithCurrent(String id) async {
    final users = _userOnly;
    final index = users.indexWhere((p) => p.id == id);
    if (index < 0) return;
    final existing = users[index];
    final colors = ref.read(appearanceColorsProvider);
    final business = ref.read(activeBusinessProvider);
    final updated = AppearancePreset(
      id: existing.id,
      name: existing.name,
      colors: colors,
      isBuiltIn: false,
      createdAt: existing.createdAt ?? DateTime.now(),
      cashbookColorCode: BusinessColorPalette.toHex(business.color),
    );
    final next = [...users];
    next[index] = updated;
    await _persistUser(next);
  }

  Future<void> delete(String id) async {
    final next = _userOnly.where((p) => p.id != id).toList();
    await _persistUser(next);
  }
}

final appearancePresetsProvider =
    NotifierProvider<AppearancePresetsNotifier, List<AppearancePreset>>(
  AppearancePresetsNotifier.new,
);
