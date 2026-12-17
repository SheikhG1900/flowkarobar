# Appearance Customization — Implementation Spec (Reusable Prompt)

Use this as a prompt/spec to recreate the same system in another Flutter app (Riverpod + Material 3).

This document describes the Appearance feature as implemented in Flowpaisa / cashbook: money colors, surfaces, module chrome, ColorScheme advanced roles, live preview, and device-wide named presets.

---

## 1. Goals

Build a **premium Appearance editor** that lets users customize:

1. **Money colors** — income, expense, receivable, payable
2. **Surfaces** — background, card, text, secondary text
3. **Modules** — per-tab/section chrome (dashboard, transactions, analytics, settings) for bottom nav / task bar / FABs
4. **Advanced ColorScheme** — primary / onPrimary / primaryContainer / onPrimaryContainer / secondary / onSecondary / secondaryContainer / onSecondaryContainer

Also:

- Separate **light** and **dark** profiles
- Live preview with tappable color spots
- Hue + shade ribbon picker
- Per-workspace/cashbook persistence of active look
- **Named presets** in SharedPreferences (device-wide, shareable across workspaces)
- **5 built-in elegant presets**

---

## 2. Critical design rules

| Concern | Rule |
|--------|------|
| Workspace accent (cashbook color) | Owns **ThemeData / ColorScheme base primary** (lerp from accent). **Not** edited in Appearance. |
| Modules → Transactions | **Independent** of workspace accent. Default = fixed `defaultTransactionsSectionColor`, never cashbook color. |
| Active Appearance | Stored **per workspace/cashbook DB** (`user_preferences.appearance_colors`). |
| Presets | Stored in **SharedPreferences** so they work across workspaces. Applying a preset writes into the **current** workspace Appearance. |
| Reload on switch | Appearance provider must `watch` the active DB/prefs repo so switching workspace reloads Appearance. |
| Theme vs AppColors | Surfaces + money + modules → bind into `AppColors` getters. ColorScheme Advanced → passed into `AppTheme.lightTheme/darkTheme` as optional overrides. |

---

## 3. File layout

```
lib/
  core/theme/
    app_colors.dart          # defaults + bindAppearanceOverrides + section getters
    app_theme.dart            # baseColorScheme + applySchemeOverrides + ThemeData
  features/settings/
    domain/
      appearance_colors.dart  # model, roles, resolve, swatches
      appearance_preset.dart  # preset model + 5 built-ins
    data/
      user_preferences_repository.dart  # appearance_colors JSON key
    presentation/
      providers/appearance_provider.dart
      screens/appearance_customization_screen.dart
  l10n/  # en/hi/ur (or your locales)
```

### Key source files in this repo

| Path | Role |
|------|------|
| `lib/features/settings/domain/appearance_colors.dart` | Model, roles, resolve, swatch helpers |
| `lib/features/settings/domain/appearance_preset.dart` | Preset model + built-in palettes |
| `lib/features/settings/presentation/providers/appearance_provider.dart` | Load/save, resolve bind, presets CRUD |
| `lib/features/settings/presentation/screens/appearance_customization_screen.dart` | Editor UI |
| `lib/core/theme/app_colors.dart` | Runtime getters + bind |
| `lib/core/theme/app_theme.dart` | ColorScheme build + ThemeData |
| `lib/main.dart` | MaterialApp theme wiring |

---

## 4. Data model

### 4.1 `AppearanceColors`

Nullable overrides, **Light + Dark for every role**:

**Money:** `incomeLight/Dark`, `expenseLight/Dark`, `receivableLight/Dark`, `payableLight/Dark`

**Surfaces:** `background*`, `card*`, `text*`, `textSecondary*`

**Modules:** `dashboard*`, `transactions*`, `analytics*`, `settings*`

**ColorScheme Advanced:**  
`schemePrimary*`, `schemeOnPrimary*`, `schemePrimaryContainer*`, `schemeOnPrimaryContainer*`,  
`schemeSecondary*`, `schemeOnSecondary*`, `schemeSecondaryContainer*`, `schemeOnSecondaryContainer*`

Required APIs:

- `empty`, `isEmpty`
- `copyWith` with `clearX` flags (null out a field)
- `resetMode(Brightness)` — clear only that mode’s fields
- `toJson` / `fromJson` — colors as `#RRGGBB` strings (ignore legacy `accentLight/Dark`)

### 4.2 `AppearanceColorRole` enum

All roles above. Extensions:

- `swatchKind` → `money` | `surfaceFill` | `surfaceText` (picker filter)
- `isModuleSection` → dashboard/transactions/analytics/settings
- `isAdvancedScheme` → scheme* roles

### 4.3 `ResolvedAppearanceColors`

Always-resolved colors for a brightness:

```
resolve(overrides, brightness, workspaceAccent) {
  money/surfaces/modules = override ?? factoryDefault
  // transactions module default = defaultTransactionsSectionColor (NOT workspaceAccent)
  scheme* = AppTheme.applySchemeOverrides(
    AppTheme.baseColorScheme(brightness, workspaceAccent),
    overrides...
  )
}
```

Also: `forRole(role)`, `defaultForRole(role, brightness, workspaceAccent?)`.

### 4.4 `AppearancePreset`

```
id, name, colors: AppearanceColors, isBuiltIn, createdAt?
toJson/fromJson
previewSwatches(brightness) → ~5 dots (income, expense, primary, dashboard, transactions)
```

Built-in IDs:

- `builtin_ocean_mist`
- `builtin_midnight_graphite`
- `builtin_forest_ledger`
- `builtin_rose_gold`
- `builtin_arctic_minimal`

Each built-in fills light+dark money, surfaces, modules, and scheme roles with a cohesive palette.

---

## 5. Storage

### Per workspace (active DB)

```
user_preferences key: "appearance_colors"
value: JSON of AppearanceColors.toJson()
```

### Device-wide presets

```
SharedPreferences key: "appearance_presets_v1"
value: JSON array of user AppearancePreset only (built-ins are code, not stored)
```

---

## 6. Providers (Riverpod)

### `appearanceColorsProvider` (Notifier)

- `build()`: `watch(userPreferencesRepositoryProvider)` → `_load()` (reload on workspace switch; ignore stale if `!ref.mounted`)
- `setRoleColor(role, brightness, color)`
- `clearRoleColor(role, brightness)`
- `resetMode`, `resetAll`
- `applyColors(AppearanceColors)` — full replace (for presets)

### `resolvedAppearanceColorsProvider`

- Watch appearance + themeMode + workspace accent
- Resolve light & dark
- Call `AppColors.bindAppearanceOverrides(...)` with:
  - money for **current** brightness
  - surfaces for **both** light and dark
  - modules for **current** brightness
- Return current resolved

### `appearancePresetsProvider` (Notifier)

- State = `builtIn + userPresets`
- `saveCurrentAs(name)` — snapshot current AppearanceColors into SharedPreferences
- `apply(id)` — `appearanceColorsProvider.applyColors(preset.colors)`
- `delete(id)` — user presets only

---

## 7. Theme integration

### `AppColors`

- Private static `_appearance*` fields
- Public getters: `incomeColor`, `expenseColor`, … `lightBackground`, `dashboardSectionColor`, `transactionsSectionColor`, …
- Defaults as `default*` constants
- Money/section **gradients derived from getters** (not hardcoded const gradients)
- `bindAppearanceOverrides(...)` called from resolved provider

### `AppTheme`

```
baseColorScheme(brightness, primaryColor)  // workspace accent → ColorScheme
applySchemeOverrides(base, {primary, onPrimary, ...})  // nullable overlay

lightTheme(..., primaryColor: workspaceAccent, schemePrimary: ..., ...)
darkTheme(...)
```

`MaterialApp` must:

1. `watch(resolvedAppearanceColorsProvider)` (side-effect bind)
2. Pass workspace accent as `primaryColor`
3. Pass Advanced scheme overrides from `appearanceColorsProvider` separately for light and dark themes

### Module chrome wiring

- Bottom nav / NavigationRail selected colors → `AppColors.*SectionColor` via `_getSectionColor(index)`
- Do **not** use workspace accent for module chrome
- Transactions screen: optionally wrap in local `Theme` that sets `colorScheme.primary` / FAB theme to `AppColors.transactionsSectionColor` so leftover `theme.primary` usages don’t show cashbook/workspace blue

---

## 8. UI — Appearance screen

Structure (top → bottom):

1. Description
2. **Light / Dark** `SegmentedButton` (edit profile only; doesn’t change app theme mode by itself)
3. **Presets** — horizontal cards (swatches + name); Save as preset; apply on tap; delete user presets
4. **Live preview card** — surfaces + money rows + spot buttons; FAB preview uses Modules transactions color
5. **Modules** panel — dashboard / transactions / analytics / settings rows
6. **Advanced** panel — ColorScheme roles
7. Optional `kDebugMode` ThemeData dump panel

### Color picker sheet

- Curated hue seeds + shade ladder (white → black, same hue)
- Neighbor hue blends in a ribbon
- Reset-to-default action
- Filter by `AppearanceSwatchKind`

### Gating

- Treat Appearance as premium (or your gate); same gate for save/apply preset

### Localization

- All labels EN + other locales (HI/UR in this app)
- Built-in preset **display** names via l10n; user preset names stored as typed

---

## 9. Five built-in preset concepts

| Name | Feel |
|------|------|
| Ocean Mist | Soft teal/sky, cool finance |
| Midnight Graphite | Indigo/charcoal, evening books |
| Forest Ledger | Sage green + terracotta |
| Rose Gold | Blush/champagne, warm refined |
| Arctic Minimal | Slate/neutral, quiet precise |

Each includes light + dark money, surfaces, modules, and scheme roles.

---

## 10. Implementation checklist

- [ ] `AppearanceColors` + roles + resolve + JSON
- [ ] `AppColors.bindAppearanceOverrides` + section getters/gradients
- [ ] `AppTheme.baseColorScheme` + `applySchemeOverrides`
- [ ] Wire `MaterialApp` theme/darkTheme + watch resolved provider
- [ ] Per-workspace load/save; reload on workspace switch
- [ ] Appearance screen: preview, modules, advanced, picker
- [ ] Module nav/FAB use section getters; Transactions ≠ workspace accent
- [ ] Presets model + 5 built-ins + SharedPreferences CRUD
- [ ] Apply preset → current workspace Appearance
- [ ] l10n for all UI + built-in names

---

## 11. Anti-patterns to avoid

1. Defaulting Transactions module to workspace accent
2. Editing Appearance but not rebuilding theme / not binding `AppColors`
3. Only binding ColorScheme for current brightness into both themes
4. Keeping Appearance Notifier state across workspace switch without watching DB
5. Storing presets only in workspace DB (defeats cross-workspace reuse)
6. Using hardcoded `Colors.blue` / brand cyan for module chrome instead of section getters
7. Putting workspace accent into the Appearance editor

---

## 12. Prompt you can paste into another app

```text
Implement Flutter Material 3 Appearance customization (Riverpod) matching this architecture:

1) AppearanceColors: nullable light/dark overrides for money (income/expense/receivable/payable), surfaces (background/card/text/textSecondary), modules (dashboard/transactions/analytics/settings), and ColorScheme advanced (primary/onPrimary/primaryContainer/onPrimaryContainer/secondary/onSecondary/secondaryContainer/onSecondaryContainer). JSON #RRGGBB, copyWith+clear flags, resetMode, resolve with defaults.

2) Workspace accent color stays OUT of Appearance; it drives AppTheme.baseColorScheme. Modules Transactions default is a fixed section color, NEVER the workspace accent.

3) AppColors.bindAppearanceOverrides for money/surfaces/modules getters; AppTheme.applySchemeOverrides for Advanced. MaterialApp watches resolved provider and passes scheme overrides into light/dark themes.

4) Active Appearance persisted per workspace/DB; provider watches prefs repo so switching workspace reloads. Named presets in SharedPreferences (device-wide): save current, apply to current workspace, delete user presets. Ship 5 built-in elegant presets (Ocean Mist, Midnight Graphite, Forest Ledger, Rose Gold, Arctic Minimal) with full light+dark palettes.

5) UI: Light/Dark edit toggle, presets strip, live preview with spot pickers, Modules panel, Advanced ColorScheme panel, hue+shade ribbon picker, localization, premium gate if applicable. Nav/FABs use module section getters, not workspace primary.
```

---

## 13. Runtime flow (summary)

```
User edits Appearance / applies preset
        │
        ▼
appearanceColorsProvider ──persist──► per-workspace user_preferences
        │
        ▼
resolvedAppearanceColorsProvider
        ├── AppColors.bindAppearanceOverrides (money/surfaces/modules)
        └── MaterialApp rebuild
                ├── AppTheme.*(primaryColor: workspaceAccent)
                └── scheme* overrides from Appearance Advanced
```

Presets:

```
Save  → SharedPreferences appearance_presets_v1 (device-wide)
Apply → appearanceColorsProvider.applyColors → current workspace only
```
