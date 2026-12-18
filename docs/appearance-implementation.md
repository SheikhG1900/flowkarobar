# Appearance Customization — Finflow Implementation Spec

Reusable prompt/spec for the Appearance feature in **Finflow** (Flutter + Riverpod + Material 3).

Adapted from the older cashbook Appearance design. In this app:

| Older cashbook term | Finflow term |
|---------------------|--------------|
| Cashbook / workspace | **Business** (`activeBusinessProvider`) |
| Cashbook color | **Business accent** (`Business.color` / `foreColor`) |
| Per-cashbook DB prefs | Per-**business** DB `user_preferences` |
| Bottom tabs: Dashboard / Transactions / Analytics / Settings | Shell tabs: **Dashboard / Orders / Stock / More** |

Finflow has **more feature surfaces** than the old cashbook shell. Module chrome is split into **shell** (nav) and **feature** (screens opened from More / FABs).

---

## 1. Goals

Premium Appearance editor for:

1. **Money colors** — income, expense, receivable, payable  
2. **Surfaces** — background, card, text, secondary text  
3. **Modules** — shell + feature chrome (nav, FABs, list accents)  
4. **Advanced ColorScheme** — primary / onPrimary / primaryContainer / onPrimaryContainer / secondary / onSecondary / secondaryContainer / onSecondaryContainer  

Also:

- Separate **light** and **dark** override profiles  
- Live preview with tappable color spots  
- Hue + shade ribbon picker  
- Active look persisted **per business**  
- **Named presets** in SharedPreferences (device-wide, reusable across businesses)  
- **5 built-in elegant presets**  
- Premium-gated (same pattern as other premium settings)  
- l10n: **EN + HI + UR**

---

## 2. Critical design rules

| Concern | Rule |
|--------|------|
| Business accent | Owns **ThemeData / ColorScheme base primary** (lerp from `activeBusiness.color`). **Not** edited in Appearance — edited on business create/edit. |
| Shell modules | Independent of business accent. Nav selected colors / indicators use `AppColors.*SectionColor` getters, **not** `activeBusiness.color`. |
| Orders vs Transactions | **Orders** is a primary shell tab. **Transactions** remains a feature module (More / dashboard links). Each has its own section color. Defaults are fixed section colors — never business accent. |
| Active Appearance | Stored **per business DB**: `user_preferences.appearance_colors`. |
| Presets | SharedPreferences `appearance_presets_v1` (device-wide). Applying a preset writes into the **current** business Appearance. |
| Reload on switch | Appearance provider must `watch` prefs/DB tied to `activeBusiness` so switching business reloads Appearance. |
| Theme vs AppColors | Surfaces + money + modules → `AppColors.bindAppearanceOverrides`. ColorScheme Advanced → `AppTheme.lightTheme/darkTheme` optional overrides. |
| Gradients | Money / section gradients **derived from getters** after bind (not forever-hardcoded const-only). |

### Current code debt to fix during implementation

`HomeScreen._getSectionColor` today:

- Dashboard → `activeCashbook.foreColor` (business accent)  
- Orders → `AppColors.incomeColor`  
- Stock → `AppColors.expenseColor`  
- More → `AppColors.settingsSectionColor`  

**Target:** all four use Appearance-backed section getters (`dashboardSectionColor`, `ordersSectionColor`, `stockSectionColor`, `moreSectionColor`) with fixed factory defaults. Do not use business accent for module chrome.

---

## 3. Module map (Finflow)

### 3.1 Shell modules (bottom nav / NavigationRail)

| Index | Screen | Appearance role | Default getter (new or existing) |
|------:|--------|-----------------|----------------------------------|
| 0 | Dashboard | `dashboard` | `AppColors.dashboardSectionColor` |
| 1 | Orders | `orders` | `AppColors.ordersSectionColor` (**add**; do not reuse income) |
| 2 | Stock (`ProductsListScreen`) | `stock` | `AppColors.stockSectionColor` (**add**; do not reuse expense) |
| 3 | More | `more` | `AppColors.moreSectionColor` (**add** or alias `settingsSectionColor`) |

### 3.2 Feature modules (More / secondary entry points)

Customize chrome for FABs, AppBars, and list accents where the feature already uses a section/money color:

| Feature | Appearance role | Default / current usage |
|---------|-----------------|-------------------------|
| Transactions | `transactions` | `transactionsSectionColor` |
| Contacts | `contacts` | today often `receivableColor` — give dedicated `contactsSectionColor` |
| Accounts | `accounts` | today `transactionsSectionColor` — dedicated `accountsSectionColor` |
| Analytics | `analytics` | `analyticsSectionColor` |
| Catalogs | `catalogs` | today `incomeColor` — dedicated `catalogsSectionColor` |
| Categories | `categories` | today `expenseColor` — dedicated `categoriesSectionColor` |
| Production | `production` | dedicated `productionSectionColor` (if FABs/lists need chrome) |

**Editor UX:** group Modules panel as:

1. **Shell** — Dashboard, Orders, Stock, More  
2. **Features** — Transactions, Contacts, Accounts, Analytics, Catalogs, Categories, Production  

Ship shell modules in v1; feature modules can land in the same model/JSON even if some UI wiring follows in a fast follow — prefer **model-complete** so presets stay stable.

### 3.3 Explicitly out of Appearance

- Business accent color  
- Semantic status colors that are not money/module chrome (e.g. pure `error` / `warning` system alerts) unless already part of Advanced scheme  
- Font / language / theme mode (existing settings screens)

---

## 4. File layout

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
      user_preferences_repository.dart  # keyAppearanceColors
    presentation/
      providers/appearance_provider.dart
      screens/appearance_customization_screen.dart
  features/more/...           # entry tile → Appearance screen
  main.dart                   # MaterialApp theme + watch resolved provider
  l10n/                       # en / hi / ur
```

---

## 5. Data model

### 5.1 `AppearanceColors`

Nullable overrides; **Light + Dark for every role**.

**Money:**  
`incomeLight/Dark`, `expenseLight/Dark`, `receivableLight/Dark`, `payableLight/Dark`

**Surfaces:**  
`background*`, `card*`, `text*`, `textSecondary*`

**Shell modules:**  
`dashboard*`, `orders*`, `stock*`, `more*`

**Feature modules:**  
`transactions*`, `contacts*`, `accounts*`, `analytics*`, `catalogs*`, `categories*`, `production*`

**ColorScheme Advanced:**  
`schemePrimary*`, `schemeOnPrimary*`, `schemePrimaryContainer*`, `schemeOnPrimaryContainer*`,  
`schemeSecondary*`, `schemeOnSecondary*`, `schemeSecondaryContainer*`, `schemeOnSecondaryContainer*`

Required APIs:

- `empty`, `isEmpty`  
- `copyWith` with `clearX` flags (null out a field)  
- `resetMode(Brightness)` — clear only that mode’s fields  
- `toJson` / `fromJson` — colors as `#RRGGBB`  
- Ignore legacy keys if present: `accentLight/Dark`, old cashbook-only `settings*` → map `settings*` → `more*` on read for forward compatibility  

### 5.2 `AppearanceColorRole` enum

All roles above. Extensions:

- `swatchKind` → `money` | `surfaceFill` | `surfaceText` (picker filter)  
- `isShellModule` → dashboard / orders / stock / more  
- `isFeatureModule` → transactions / contacts / accounts / analytics / catalogs / categories / production  
- `isAdvancedScheme` → scheme* roles  

### 5.3 `ResolvedAppearanceColors`

```
resolve(overrides, brightness, businessAccent) {
  money/surfaces/modules = override ?? factoryDefault
  // module defaults = fixed AppColors.default*SectionColor — NEVER businessAccent
  scheme* = AppTheme.applySchemeOverrides(
    AppTheme.baseColorScheme(brightness, businessAccent),
    overrides...
  )
}
```

Also: `forRole(role)`, `defaultForRole(role, brightness, businessAccent?)`.

### 5.4 `AppearancePreset`

```
id, name, colors: AppearanceColors, isBuiltIn, createdAt?
toJson/fromJson
previewSwatches(brightness) → ~5–6 dots
  (e.g. income, expense, schemePrimary, dashboard, orders, stock)
```

Built-in IDs (unchanged):

- `builtin_ocean_mist`  
- `builtin_midnight_graphite`  
- `builtin_forest_ledger`  
- `builtin_rose_gold`  
- `builtin_arctic_minimal`  

Each built-in fills light+dark money, surfaces, **all shell + feature modules**, and scheme roles.

---

## 6. Storage

### Per business (active DB)

```
user_preferences key: "appearance_colors"
value: JSON of AppearanceColors.toJson()
```

Add `UserPreferencesRepository.keyAppearanceColors = 'appearance_colors'` with get/set helpers.

### Device-wide presets

```
SharedPreferences key: "appearance_presets_v1"
value: JSON array of user AppearancePreset only (built-ins live in code)
```

---

## 7. Providers (Riverpod)

### `appearanceColorsProvider` (Notifier)

- `build()`: `watch(userPreferencesRepositoryProvider)` → `_load()` (reload on business switch; ignore stale if `!ref.mounted`)  
- `setRoleColor(role, brightness, color)`  
- `clearRoleColor(role, brightness)`  
- `resetMode`, `resetAll`  
- `applyColors(AppearanceColors)` — full replace (presets)  

### `resolvedAppearanceColorsProvider`

- Watch appearance + `themeModeProvider` + `activeBusinessProvider` (accent)  
- Resolve light & dark  
- Call `AppColors.bindAppearanceOverrides(...)` with:  
  - money for **current** brightness  
  - surfaces for **both** light and dark  
  - modules for **current** brightness  
- Return current resolved  

### `appearancePresetsProvider` (Notifier)

- State = `builtIn + userPresets`  
- `saveCurrentAs(name)`  
- `apply(id)` → current business only  
- `delete(id)` — user presets only  

---

## 8. Theme integration

### `AppColors`

- Private static `_appearance*` fields  
- Public getters for money, surfaces, shell + feature section colors  
- Keep `default*` constants for resolve fallbacks  
- Gradients derived from getters after bind  
- `bindAppearanceOverrides(...)` from resolved provider  

### `AppTheme`

```
baseColorScheme(brightness, primaryColor)  // business accent → ColorScheme
applySchemeOverrides(base, {primary, onPrimary, ...})

lightTheme(..., primaryColor: businessAccent, schemePrimary: ..., ...)
darkTheme(...)
```

`MaterialApp` (`main.dart`):

1. `watch(resolvedAppearanceColorsProvider)` (side-effect bind)  
2. Pass business accent as `primaryColor`  
3. Pass Advanced scheme overrides for **light and dark** themes separately  

### Module chrome wiring

- `HomeScreen` bottom nav / rail → `_getSectionColor` uses shell section getters  
- Feature screens: FABs / accents prefer feature section getters (Transactions → `transactionsSectionColor`, etc.)  
- Optional local `Theme` wrap on feature screens so leftover `theme.primary` usages don’t show business accent blue  

---

## 9. UI — Appearance screen

Entry: **More → Appearance** (near Theme). Premium gate before editor or on save/apply (match existing premium patterns).

Structure (top → bottom):

1. Short description  
2. **Light / Dark** `SegmentedButton` (edit profile only; does not change app theme mode)  
3. **Presets** — horizontal cards; Save as preset; apply; delete user presets  
4. **Live preview** — surfaces + money rows + spot buttons; FAB preview uses **Orders** (or Transactions) section color  
5. **Modules → Shell** panel  
6. **Modules → Features** panel  
7. **Advanced** ColorScheme panel  
8. Optional `kDebugMode` ThemeData dump  

### Color picker sheet

- Curated hue seeds + shade ladder  
- Neighbor hue blends  
- Reset-to-default  
- Filter by `AppearanceSwatchKind`  

### Localization

- All labels EN + HI + UR  
- Built-in preset **display** names via l10n; user names stored as typed  

---

## 10. Five built-in presets

| Name | Feel |
|------|------|
| Ocean Mist | Soft teal/sky, cool finance |
| Midnight Graphite | Indigo/charcoal, evening books |
| Forest Ledger | Sage green + terracotta |
| Rose Gold | Blush/champagne, warm refined |
| Arctic Minimal | Slate/neutral, quiet precise |

Each includes light + dark money, surfaces, shell + feature modules, and scheme roles.

---

## 11. Implementation checklist

- [ ] `AppearanceColors` + roles (shell + feature) + resolve + JSON (+ legacy `settings` → `more` map)  
- [ ] `AppColors`: new section defaults (`orders`, `stock`, `more`, feature modules) + `bindAppearanceOverrides` + derived gradients  
- [ ] `AppTheme.baseColorScheme` + `applySchemeOverrides`  
- [ ] Wire `MaterialApp` + watch resolved provider  
- [ ] Per-business load/save; reload on business switch  
- [ ] Fix `HomeScreen._getSectionColor` → section getters  
- [ ] Appearance screen: preview, shell/feature modules, advanced, picker  
- [ ] Wire priority feature screens to section getters (transactions, contacts, accounts, analytics at minimum)  
- [ ] Presets: 5 built-ins + SharedPreferences CRUD  
- [ ] Apply preset → current business only  
- [ ] More entry + premium gate  
- [ ] l10n EN/HI/UR  

---

## 12. Anti-patterns

1. Defaulting Orders / Transactions / Stock module chrome to business accent  
2. Editing Appearance without binding `AppColors` / rebuilding theme  
3. Binding ColorScheme Advanced for only one brightness into both themes  
4. Keeping Appearance Notifier across business switch without watching DB/prefs  
5. Storing presets only in business DB (blocks cross-business reuse)  
6. Hardcoded `Colors.blue` / brand cyan for nav instead of section getters  
7. Putting business accent into the Appearance editor  
8. Reusing money colors (`incomeColor` / `expenseColor`) as permanent stand-ins for Orders/Stock section chrome  

---

## 13. Runtime flow

```
User edits Appearance / applies preset
        │
        ▼
appearanceColorsProvider ──persist──► per-business user_preferences
        │
        ▼
resolvedAppearanceColorsProvider
        ├── AppColors.bindAppearanceOverrides (money/surfaces/modules)
        └── MaterialApp rebuild
                ├── AppTheme.*(primaryColor: businessAccent)
                └── scheme* overrides from Appearance Advanced
```

Presets:

```
Save  → SharedPreferences appearance_presets_v1 (device-wide)
Apply → appearanceColorsProvider.applyColors → current business only
```

---

## 14. Prompt (Finflow)

```text
Implement Flutter Material 3 Appearance customization in Finflow (Riverpod):

1) AppearanceColors: nullable light/dark overrides for money (income/expense/receivable/payable), surfaces (background/card/text/textSecondary), shell modules (dashboard/orders/stock/more), feature modules (transactions/contacts/accounts/analytics/catalogs/categories/production), and ColorScheme advanced roles. JSON #RRGGBB, copyWith+clear, resetMode, resolve with defaults. Map legacy settings* → more*.

2) Business accent stays OUT of Appearance; it drives AppTheme.baseColorScheme via activeBusiness.color. Module defaults are fixed section colors — NEVER business accent. Fix HomeScreen._getSectionColor to use section getters.

3) AppColors.bindAppearanceOverrides for money/surfaces/modules; AppTheme.applySchemeOverrides for Advanced. MaterialApp watches resolved provider and passes scheme overrides into light and dark themes.

4) Active Appearance per business DB (user_preferences.appearance_colors); provider watches prefs so business switch reloads. Named presets in SharedPreferences (device-wide). Ship 5 built-ins (Ocean Mist, Midnight Graphite, Forest Ledger, Rose Gold, Arctic Minimal) with full light+dark palettes including all modules.

5) UI: More → Appearance (premium). Light/Dark edit toggle, presets strip, live preview, Shell + Features module panels, Advanced panel, hue+shade picker, EN/HI/UR l10n. Nav/FABs use module section getters, not business primary.
```
