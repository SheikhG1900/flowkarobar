import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flowkarobar/core/theme/app_colors.dart';
import 'package:flowkarobar/core/utils/toast_utils.dart';
import 'package:flowkarobar/features/businesses/domain/business_color_palette.dart';
import 'package:flowkarobar/features/businesses/presentation/providers/business_provider.dart';
import 'package:flowkarobar/features/premium/domain/premium_gate.dart';
import 'package:flowkarobar/features/premium/presentation/screens/premium_screen.dart';
import 'package:flowkarobar/features/settings/domain/appearance_colors.dart';
import 'package:flowkarobar/features/settings/domain/appearance_preset.dart';
import 'package:flowkarobar/features/settings/presentation/providers/appearance_provider.dart';
import 'package:flowkarobar/l10n/app_localizations.dart';
import 'package:flowkarobar/shared/widgets/premium_badge.dart';
import 'package:material_symbols_icons/symbols.dart';

/// Premium live-preview appearance editor (money, surfaces, shell + feature
/// modules, advanced ColorScheme).
/// Business accent is edited via the preview header (not premium-gated).
class AppearanceCustomizationScreen extends ConsumerStatefulWidget {
  const AppearanceCustomizationScreen({super.key});

  @override
  ConsumerState<AppearanceCustomizationScreen> createState() =>
      _AppearanceCustomizationScreenState();
}

class _AppearanceCustomizationScreenState
    extends ConsumerState<AppearanceCustomizationScreen> {
  late Brightness _editBrightness;
  var _brightnessInitialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_brightnessInitialized) {
      _editBrightness = Theme.of(context).brightness;
      _brightnessInitialized = true;
    }
  }

  ResolvedAppearanceColors _resolvedForEdit() {
    final overrides = ref.watch(appearanceColorsProvider);
    final businessAccent = ref.watch(activeBusinessProvider).color;
    return ResolvedAppearanceColors.resolve(
      overrides: overrides,
      brightness: _editBrightness,
      businessAccent: businessAccent,
    );
  }

  Future<void> _pickBusinessColor() async {
    final l10n = AppLocalizations.of(context)!;
    final business = ref.read(activeBusinessProvider);
    final resolved = _resolvedForEdit();
    final result = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => _BusinessAccentColorPickerSheet(
        title: l10n.appearanceCashbookColor,
        currentHex: business.colorCode,
        themeSuggestions: [
          resolved.schemePrimary,
          resolved.dashboard,
          resolved.orders,
        ],
      ),
    );
    if (result == null || !mounted) return;
    if (BusinessColorPalette.sameHex(result, business.colorCode)) return;
    await ref.read(businessesProvider.notifier).updateBusiness(
          business.copyWith(colorCode: result),
        );
    if (!mounted) return;
    ToastUtils.showSuccessToast(context, ref, l10n.cashbookUpdated);
  }

  Future<void> _pickColor(AppearanceColorRole role) async {
    if (!PremiumGate.isPremium(ref)) {
      PremiumGate.showPremiumDialog(context);
      return;
    }
    final resolved = _resolvedForEdit();
    final current = resolved.forRole(role);
    final defaultColor = ResolvedAppearanceColors.defaultForRole(
      role,
      _editBrightness,
      businessAccent: ref.read(activeBusinessProvider).color,
    );
    final result = await showModalBottomSheet<Object>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => _AppearanceColorPickerSheet(
        title: _roleLabel(AppLocalizations.of(ctx)!, role),
        current: current,
        defaultColor: defaultColor,
        brightness: _editBrightness,
        kind: role.swatchKind,
      ),
    );
    if (result == null || !mounted) return;
    if (identical(result, _AppearanceColorPick.reset)) {
      await ref.read(appearanceColorsProvider.notifier).clearRoleColor(
            role: role,
            brightness: _editBrightness,
          );
      return;
    }
    if (result is Color) {
      await ref.read(appearanceColorsProvider.notifier).setRoleColor(
            role: role,
            brightness: _editBrightness,
            color: result,
          );
    }
  }

  String _roleLabel(AppLocalizations l10n, AppearanceColorRole role) {
    switch (role) {
      case AppearanceColorRole.income:
        return l10n.income;
      case AppearanceColorRole.expense:
        return l10n.expenses;
      case AppearanceColorRole.receivable:
        return l10n.receivableTag;
      case AppearanceColorRole.payable:
        return l10n.payableTag;
      case AppearanceColorRole.background:
        return l10n.appearanceBackground;
      case AppearanceColorRole.card:
        return l10n.appearanceCard;
      case AppearanceColorRole.text:
        return l10n.appearanceText;
      case AppearanceColorRole.textSecondary:
        return l10n.appearanceTextSecondary;
      case AppearanceColorRole.dashboard:
        return l10n.dashboard;
      case AppearanceColorRole.orders:
        return l10n.orders;
      case AppearanceColorRole.stock:
        return l10n.stock;
      case AppearanceColorRole.more:
        return l10n.more;
      case AppearanceColorRole.transactions:
        return l10n.transactions;
      case AppearanceColorRole.contacts:
        return l10n.contacts;
      case AppearanceColorRole.accounts:
        return l10n.accounts;
      case AppearanceColorRole.analytics:
        return l10n.analytics;
      case AppearanceColorRole.catalogs:
        return l10n.catalogs;
      case AppearanceColorRole.categories:
        return l10n.categories;
      case AppearanceColorRole.production:
        return l10n.productionOrders;
      case AppearanceColorRole.schemePrimary:
        return l10n.appearanceSchemePrimary;
      case AppearanceColorRole.schemeOnPrimary:
        return l10n.appearanceSchemeOnPrimary;
      case AppearanceColorRole.schemePrimaryContainer:
        return l10n.appearanceSchemePrimaryContainer;
      case AppearanceColorRole.schemeOnPrimaryContainer:
        return l10n.appearanceSchemeOnPrimaryContainer;
      case AppearanceColorRole.schemeSecondary:
        return l10n.appearanceSchemeSecondary;
      case AppearanceColorRole.schemeOnSecondary:
        return l10n.appearanceSchemeOnSecondary;
      case AppearanceColorRole.schemeSecondaryContainer:
        return l10n.appearanceSchemeSecondaryContainer;
      case AppearanceColorRole.schemeOnSecondaryContainer:
        return l10n.appearanceSchemeOnSecondaryContainer;
      case AppearanceColorRole.schemeSurface:
        return l10n.appearanceSchemeSurface;
      case AppearanceColorRole.schemeOnSurface:
        return l10n.appearanceSchemeOnSurface;
      case AppearanceColorRole.schemeSurfaceContainerHighest:
        return l10n.appearanceSchemeSurfaceContainerHighest;
      case AppearanceColorRole.schemeOnSurfaceVariant:
        return l10n.appearanceSchemeOnSurfaceVariant;
      case AppearanceColorRole.schemeOutline:
        return l10n.appearanceSchemeOutline;
      case AppearanceColorRole.schemeOutlineVariant:
        return l10n.appearanceSchemeOutlineVariant;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final isPremium = PremiumGate.isPremium(ref);
    final resolved = _resolvedForEdit();
    final businessColor = ref.watch(activeBusinessProvider).color;
    final isLightEdit = _editBrightness == Brightness.light;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(l10n.appearanceCustomization),
            if (!isPremium) ...[
              const SizedBox(width: 8),
              const PremiumBadge(isSmall: true, showLock: true),
            ],
          ],
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          Text(
            l10n.appearanceCustomizationDesc,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),
          SegmentedButton<Brightness>(
            segments: [
              ButtonSegment(
                value: Brightness.light,
                label: Text(l10n.light),
                icon: const Icon(Icons.light_mode, size: 18),
              ),
              ButtonSegment(
                value: Brightness.dark,
                label: Text(l10n.dark),
                icon: const Icon(Icons.dark_mode, size: 18),
              ),
            ],
            selected: {_editBrightness},
            onSelectionChanged: (s) {
              setState(() => _editBrightness = s.first);
            },
          ),
          const SizedBox(height: 20),
          _AppearancePresetsPanel(
            editBrightness: _editBrightness,
            isPremium: isPremium,
            l10n: l10n,
            theme: theme,
            onRequirePremium: () => PremiumGate.showPremiumDialog(context),
          ),
          const SizedBox(height: 16),
          _AppearancePreviewCard(
            isLight: isLightEdit,
            resolved: resolved,
            businessColor: businessColor,
            onPick: _pickColor,
            onPickBusinessColor: _pickBusinessColor,
            l10n: l10n,
            theme: theme,
          ),
          const SizedBox(height: 24),
          _ModulesSectionPanel(
            resolved: resolved,
            onPick: _pickColor,
            l10n: l10n,
            theme: theme,
          ),
          const SizedBox(height: 24),
          _AdvancedSchemePanel(
            resolved: resolved,
            onPick: _pickColor,
            l10n: l10n,
            theme: theme,
          ),
          if (kDebugMode) ...[
            const SizedBox(height: 24),
            _ThemeColorsDebugPanel(
              theme: theme,
              businessColor: businessColor,
            ),
          ],
          if (!isPremium) ...[
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const PremiumScreen()),
                );
              },
              icon: const Icon(Icons.workspace_premium),
              label: Text(l10n.unlockPremium),
            ),
          ],
        ],
      ),
    );
  }
}

bool _sameAppearanceColors(AppearanceColors a, AppearanceColors b) {
  final left = a.toJson();
  final right = b.toJson();
  if (left.length != right.length) return false;
  for (final key in left.keys) {
    if ((left[key] ?? '') != (right[key] ?? '')) return false;
  }
  return true;
}

String? _presetAccentHex(AppearancePreset preset) {
  if (preset.cashbookColorCode != null &&
      preset.cashbookColorCode!.trim().isNotEmpty) {
    return BusinessColorPalette.toHex(
      BusinessColorPalette.parse(preset.cashbookColorCode!),
    );
  }
  final accent =
      preset.colors.schemePrimaryLight ?? preset.colors.dashboardLight;
  return accent != null ? BusinessColorPalette.toHex(accent) : null;
}

bool _isPresetActive(WidgetRef ref, AppearancePreset preset) {
  final current = ref.watch(appearanceColorsProvider);
  if (!_sameAppearanceColors(current, preset.colors)) return false;
  final expected = _presetAccentHex(preset);
  if (expected == null) return true;
  return BusinessColorPalette.sameHex(
    expected,
    ref.watch(activeBusinessProvider).colorCode,
  );
}

String _presetDisplayName(AppLocalizations l10n, AppearancePreset preset) {
  switch (preset.id) {
    case AppearancePresets.defaultId:
      return l10n.appearancePresetDefault;
    case AppearancePresets.oceanMistId:
      return l10n.appearancePresetOceanMist;
    case AppearancePresets.midnightGraphiteId:
      return l10n.appearancePresetMidnightGraphite;
    case AppearancePresets.forestLedgerId:
      return l10n.appearancePresetForestLedger;
    case AppearancePresets.roseGoldId:
      return l10n.appearancePresetRoseGold;
    case AppearancePresets.arcticMinimalId:
      return l10n.appearancePresetArcticMinimal;
    case AppearancePresets.obsidianGrayId:
      return l10n.appearancePresetObsidianGray;
    default:
      return preset.name;
  }
}

class _AppearancePresetsPanel extends ConsumerWidget {
  final Brightness editBrightness;
  final bool isPremium;
  final AppLocalizations l10n;
  final ThemeData theme;
  final VoidCallback onRequirePremium;

  const _AppearancePresetsPanel({
    required this.editBrightness,
    required this.isPremium,
    required this.l10n,
    required this.theme,
    required this.onRequirePremium,
  });

  Future<void> _savePreset(BuildContext context, WidgetRef ref) async {
    if (!isPremium) {
      onRequirePremium();
      return;
    }
    final controller = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: Text(l10n.appearanceSavePresetTitle),
          content: TextField(
            controller: controller,
            autofocus: true,
            decoration: InputDecoration(
              hintText: l10n.appearanceSavePresetHint,
            ),
            textCapitalization: TextCapitalization.words,
            onSubmitted: (v) => Navigator.pop(ctx, v.trim()),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, controller.text.trim()),
              child: Text(l10n.save),
            ),
          ],
        );
      },
    );
    if (name == null) return;
    if (name.isEmpty) {
      if (context.mounted) {
        ToastUtils.showErrorToast(
            context, ref, l10n.appearancePresetNameRequired);
      }
      return;
    }
    await ref.read(appearancePresetsProvider.notifier).saveCurrentAs(name);
    if (context.mounted) {
      ToastUtils.showSuccessToast(context, ref, l10n.appearancePresetSaved);
    }
  }

  Future<void> _apply(BuildContext context, WidgetRef ref, String id) async {
    if (!isPremium) {
      onRequirePremium();
      return;
    }
    await ref.read(appearancePresetsProvider.notifier).apply(id);
    if (context.mounted) {
      ToastUtils.showSuccessToast(context, ref, l10n.appearancePresetApplied);
    }
  }

  Future<void> _update(
    BuildContext context,
    WidgetRef ref,
    AppearancePreset preset,
  ) async {
    if (!isPremium) {
      onRequirePremium();
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.appearancePresetUpdate),
        content: Text(
          l10n.appearancePresetUpdateConfirm(
            _presetDisplayName(l10n, preset),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l10n.confirm),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await ref
        .read(appearancePresetsProvider.notifier)
        .updateWithCurrent(preset.id);
    if (context.mounted) {
      ToastUtils.showSuccessToast(context, ref, l10n.appearancePresetUpdated);
    }
  }

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    AppearancePreset preset,
  ) async {
    if (!isPremium) {
      onRequirePremium();
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.appearancePresetDelete),
        content: Text(
          l10n.appearancePresetDeleteConfirm(
            _presetDisplayName(l10n, preset),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(
              backgroundColor: theme.colorScheme.error,
              foregroundColor: theme.colorScheme.onError,
            ),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await ref.read(appearancePresetsProvider.notifier).delete(preset.id);
    if (context.mounted) {
      ToastUtils.showSuccessToast(context, ref, l10n.appearancePresetDeleted);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final presets = ref.watch(appearancePresetsProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.appearancePresets,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    l10n.appearancePresetsDesc,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            FilledButton.tonalIcon(
              onPressed: () => _savePreset(context, ref),
              icon: const Icon(Icons.bookmark_add_outlined, size: 18),
              label: Text(l10n.appearanceSavePreset),
            ),
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 108,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: presets.length,
            separatorBuilder: (context, index) => const SizedBox(width: 10),
            itemBuilder: (context, index) {
              final preset = presets[index];
              final swatches = preset.previewSwatches(editBrightness);
              return _PresetCard(
                title: _presetDisplayName(l10n, preset),
                isBuiltIn: preset.isBuiltIn,
                builtInLabel: l10n.appearancePresetBuiltIn,
                swatches: swatches,
                theme: theme,
                isSelected: _isPresetActive(ref, preset),
                onTap: () => _apply(context, ref, preset.id),
                onUpdate: preset.isBuiltIn
                    ? null
                    : () => _update(context, ref, preset),
                onDelete: preset.isBuiltIn
                    ? null
                    : () => _delete(context, ref, preset),
                updateTooltip: l10n.appearancePresetUpdate,
                deleteTooltip: l10n.appearancePresetDelete,
              );
            },
          ),
        ),
      ],
    );
  }
}

class _PresetCard extends StatelessWidget {
  final String title;
  final bool isBuiltIn;
  final String builtInLabel;
  final List<Color> swatches;
  final ThemeData theme;
  final bool isSelected;
  final VoidCallback onTap;
  final VoidCallback? onUpdate;
  final VoidCallback? onDelete;
  final String? updateTooltip;
  final String? deleteTooltip;

  const _PresetCard({
    required this.title,
    required this.isBuiltIn,
    required this.builtInLabel,
    required this.swatches,
    required this.theme,
    required this.isSelected,
    required this.onTap,
    this.onUpdate,
    this.onDelete,
    this.updateTooltip,
    this.deleteTooltip,
  });

  Widget _iconButton({
    required IconData icon,
    required Color color,
    required String tooltip,
    required VoidCallback onPressed,
  }) {
    return IconButton(
      visualDensity: VisualDensity.compact,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
      tooltip: tooltip,
      icon: Icon(icon, size: 18, color: color),
      onPressed: onPressed,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.55),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          width: 156,
          padding: const EdgeInsets.fromLTRB(12, 8, 6, 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isSelected
                  ? theme.colorScheme.primary
                  : theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
              width: isSelected ? 2 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (onUpdate != null)
                    _iconButton(
                      icon: Symbols.save,
                      color: theme.colorScheme.primary,
                      tooltip: updateTooltip ?? '',
                      onPressed: onUpdate!,
                    ),
                ],
              ),
              if (isBuiltIn)
                Text(
                  builtInLabel,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              const Spacer(),
              Row(
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        for (final c in swatches.take(5)) ...[
                          Container(
                            width: 18,
                            height: 18,
                            margin: const EdgeInsetsDirectional.only(end: 4),
                            decoration: BoxDecoration(
                              color: c,
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.black12),
                              boxShadow: [
                                BoxShadow(
                                  color: c.withValues(alpha: 0.35),
                                  blurRadius: 4,
                                  offset: const Offset(0, 1),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (onDelete != null)
                    _iconButton(
                      icon: Icons.close,
                      color: theme.colorScheme.onSurfaceVariant,
                      tooltip: deleteTooltip ??
                          MaterialLocalizations.of(context).deleteButtonTooltip,
                      onPressed: onDelete!,
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AppearancePreviewCard extends StatelessWidget {
  final bool isLight;
  final ResolvedAppearanceColors resolved;
  final Color businessColor;
  final Future<void> Function(AppearanceColorRole role) onPick;
  final VoidCallback onPickBusinessColor;
  final AppLocalizations l10n;
  final ThemeData theme;

  const _AppearancePreviewCard({
    required this.isLight,
    required this.resolved,
    required this.businessColor,
    required this.onPick,
    required this.onPickBusinessColor,
    required this.l10n,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    final bg = resolved.background;
    final card = resolved.card;
    final text = resolved.text;
    final muted = resolved.textSecondary;
    final headerFg =
        businessColor.computeLuminance() > 0.55 ? Colors.black87 : Colors.white;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: theme.colorScheme.outlineVariant.withValues(alpha: 0.4),
            ),
            boxShadow: [
              BoxShadow(
                color: businessColor.withValues(alpha: 0.12),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          // Don't clip — spot-button shadows need to paint past child bounds.
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ClipRRect(
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(20)),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(16, 10, 8, 10),
                  decoration: BoxDecoration(
                    gradient: AppColors.getPrimaryGradient(businessColor),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          l10n.appearancePreviewTitle,
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: headerFg,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      Tooltip(
                        message: l10n.appearanceCashbookColor,
                        child: IconButton(
                          onPressed: onPickBusinessColor,
                          icon: Icon(
                            Icons.palette_outlined,
                            color: headerFg,
                          ),
                          style: IconButton.styleFrom(
                            backgroundColor: headerFg.withValues(alpha: 0.14),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 18),
                child: Column(
                  children: [
                    // Surface text sample + spots
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsetsDirectional.fromSTEB(
                              14, 12, 44, 12),
                          decoration: BoxDecoration(
                            color: card,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: muted.withValues(alpha: 0.25),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l10n.appearanceText,
                                style: TextStyle(
                                  color: text,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                l10n.appearanceTextSecondary,
                                style: TextStyle(
                                  color: muted,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Positioned.directional(
                          textDirection: Directionality.of(context),
                          top: 4,
                          end: 4,
                          child: _ColorSpotButton(
                            color: text,
                            tooltip: l10n.appearanceText,
                            onTap: () => onPick(AppearanceColorRole.text),
                            mini: true,
                          ),
                        ),
                        Positioned.directional(
                          textDirection: Directionality.of(context),
                          bottom: 4,
                          end: 4,
                          child: _ColorSpotButton(
                            color: muted,
                            tooltip: l10n.appearanceTextSecondary,
                            onTap: () =>
                                onPick(AppearanceColorRole.textSecondary),
                            mini: true,
                          ),
                        ),
                        Positioned.directional(
                          textDirection: Directionality.of(context),
                          top: 4,
                          start: 4,
                          child: _ColorSpotButton(
                            color: card,
                            tooltip: l10n.appearanceCard,
                            onTap: () => onPick(AppearanceColorRole.card),
                            mini: true,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    _MoneyPreviewRow(
                      label: l10n.income,
                      amount: '+ 1,200',
                      color: resolved.income,
                      cardColor: card,
                      textColor: text,
                      onPick: () => onPick(AppearanceColorRole.income),
                    ),
                    const SizedBox(height: 10),
                    _MoneyPreviewRow(
                      label: l10n.expenses,
                      amount: '- 450',
                      color: resolved.expense,
                      cardColor: card,
                      textColor: text,
                      onPick: () => onPick(AppearanceColorRole.expense),
                    ),
                    const SizedBox(height: 10),
                    _MoneyPreviewRow(
                      label: l10n.receivableTag,
                      amount: '800',
                      color: resolved.receivable,
                      cardColor: card,
                      textColor: text,
                      onPick: () => onPick(AppearanceColorRole.receivable),
                    ),
                    const SizedBox(height: 10),
                    _MoneyPreviewRow(
                      label: l10n.payableTag,
                      amount: '300',
                      color: resolved.payable,
                      cardColor: card,
                      textColor: text,
                      onPick: () => onPick(AppearanceColorRole.payable),
                    ),
                    const SizedBox(height: 18),
                    Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: IgnorePointer(
                        child: FloatingActionButton.extended(
                          onPressed: () {},
                          backgroundColor: resolved.orders,
                          foregroundColor: Colors.white,
                          shape: const StadiumBorder(),
                          icon: const Icon(Icons.add),
                          label: Text(l10n.add),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Positioned.directional(
          textDirection: Directionality.of(context),
          bottom: 10,
          start: 10,
          child: _ColorSpotButton(
            color: bg,
            tooltip: l10n.appearanceBackground,
            onTap: () => onPick(AppearanceColorRole.background),
          ),
        ),
      ],
    );
  }
}

/// Debug-only: named ThemeData / ColorScheme / AppColors swatches.
/// Label text is painted in the color itself so you can spot the blue quickly.
class _ThemeColorsDebugPanel extends StatelessWidget {
  final ThemeData theme;
  final Color businessColor;

  const _ThemeColorsDebugPanel({
    required this.theme,
    required this.businessColor,
  });

  static String _hex(Color c) {
    final r =
        (c.r * 255).round().clamp(0, 255).toRadixString(16).padLeft(2, '0');
    final g =
        (c.g * 255).round().clamp(0, 255).toRadixString(16).padLeft(2, '0');
    final b =
        (c.b * 255).round().clamp(0, 255).toRadixString(16).padLeft(2, '0');
    return '#$r$g$b'.toUpperCase();
  }

  List<(String, Color)> _entries() {
    final cs = theme.colorScheme;
    return [
      ('business.color', businessColor),
      ('ThemeData.primaryColor', theme.primaryColor),
      ('ThemeData.scaffoldBackgroundColor', theme.scaffoldBackgroundColor),
      ('ThemeData.canvasColor', theme.canvasColor),
      ('ThemeData.cardColor', theme.cardColor),
      ('ThemeData.dividerColor', theme.dividerColor),
      ('ThemeData.focusColor', theme.focusColor),
      ('ThemeData.hoverColor', theme.hoverColor),
      ('ThemeData.highlightColor', theme.highlightColor),
      ('ThemeData.splashColor', theme.splashColor),
      ('ThemeData.unselectedWidgetColor', theme.unselectedWidgetColor),
      ('ThemeData.secondaryHeaderColor', theme.secondaryHeaderColor),
      ('ThemeData.hintColor', theme.hintColor),
      ('ThemeData.disabledColor', theme.disabledColor),
      ('ColorScheme.primary ★ SegmentedButton', cs.primary),
      ('ColorScheme.onPrimary', cs.onPrimary),
      ('ColorScheme.primaryContainer', cs.primaryContainer),
      ('ColorScheme.onPrimaryContainer', cs.onPrimaryContainer),
      ('ColorScheme.secondary', cs.secondary),
      ('ColorScheme.onSecondary', cs.onSecondary),
      ('ColorScheme.secondaryContainer', cs.secondaryContainer),
      ('ColorScheme.onSecondaryContainer', cs.onSecondaryContainer),
      ('ColorScheme.tertiary', cs.tertiary),
      ('ColorScheme.onTertiary', cs.onTertiary),
      ('ColorScheme.tertiaryContainer', cs.tertiaryContainer),
      ('ColorScheme.onTertiaryContainer', cs.onTertiaryContainer),
      ('ColorScheme.error', cs.error),
      ('ColorScheme.onError', cs.onError),
      ('ColorScheme.errorContainer', cs.errorContainer),
      ('ColorScheme.onErrorContainer', cs.onErrorContainer),
      ('ColorScheme.surface', cs.surface),
      ('ColorScheme.onSurface', cs.onSurface),
      ('ColorScheme.surfaceContainerHighest', cs.surfaceContainerHighest),
      ('ColorScheme.onSurfaceVariant', cs.onSurfaceVariant),
      ('ColorScheme.outline', cs.outline),
      ('ColorScheme.outlineVariant', cs.outlineVariant),
      ('ColorScheme.shadow', cs.shadow),
      ('ColorScheme.scrim', cs.scrim),
      ('ColorScheme.inverseSurface', cs.inverseSurface),
      ('ColorScheme.onInverseSurface', cs.onInverseSurface),
      ('ColorScheme.inversePrimary', cs.inversePrimary),
      ('AppColors.brightCyan', AppColors.brightCyan),
      ('AppColors.electricBlue', AppColors.electricBlue),
      ('AppColors.dashboardSectionColor', AppColors.dashboardSectionColor),
      ('AppColors.ordersSectionColor', AppColors.ordersSectionColor),
      ('AppColors.stockSectionColor', AppColors.stockSectionColor),
      ('AppColors.moreSectionColor', AppColors.moreSectionColor),
      (
        'AppColors.transactionsSectionColor',
        AppColors.transactionsSectionColor
      ),
      ('AppColors.contactsSectionColor', AppColors.contactsSectionColor),
      ('AppColors.accountsSectionColor', AppColors.accountsSectionColor),
      ('AppColors.analyticsSectionColor', AppColors.analyticsSectionColor),
      ('AppColors.catalogsSectionColor', AppColors.catalogsSectionColor),
      ('AppColors.categoriesSectionColor', AppColors.categoriesSectionColor),
      ('AppColors.productionSectionColor', AppColors.productionSectionColor),
      ('AppColors.incomeColor', AppColors.incomeColor),
      ('AppColors.expenseColor', AppColors.expenseColor),
      ('AppColors.receivableColor', AppColors.receivableColor),
      ('AppColors.payableColor', AppColors.payableColor),
      ('AppColors.lightBackground', AppColors.lightBackground),
      ('AppColors.darkBackground', AppColors.darkBackground),
      ('AppColors.lightCard', AppColors.lightCard),
      ('AppColors.darkCard', AppColors.darkCard),
      ('AppColors.lightText', AppColors.lightText),
      ('AppColors.darkText', AppColors.darkText),
      ('AppColors.lightTextSecondary', AppColors.lightTextSecondary),
      ('AppColors.darkTextSecondary', AppColors.darkTextSecondary),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final entries = _entries();
    // Checker-ish backdrop so both light and dark swatches stay readable.
    final rowBgA = theme.brightness == Brightness.dark
        ? const Color(0xFF1E1E1E)
        : const Color(0xFFF5F5F5);
    final rowBgB = theme.brightness == Brightness.dark
        ? const Color(0xFF2A2A2A)
        : Colors.white;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'ThemeData colors (debug)',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Label text is drawn in that color. ★ = SegmentedButton selection.',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: theme.colorScheme.outlineVariant.withValues(alpha: 0.6),
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              for (var i = 0; i < entries.length; i++)
                _ThemeColorDebugRow(
                  name: entries[i].$1,
                  color: entries[i].$2,
                  hex: _hex(entries[i].$2),
                  background: i.isEven ? rowBgA : rowBgB,
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ThemeColorDebugRow extends StatelessWidget {
  final String name;
  final Color color;
  final String hex;
  final Color background;

  const _ThemeColorDebugRow({
    required this.name,
    required this.color,
    required this.hex,
    required this.background,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: background,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: Colors.black26),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: TextStyle(
                    color: color,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
                Text(
                  hex,
                  style: TextStyle(
                    color: color,
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Module chrome colors: Shell (Dashboard, Orders, Stock, More) and
/// Features (Transactions, Contacts, Accounts, Analytics, Catalogs,
/// Categories, Production).
class _ModulesSectionPanel extends StatelessWidget {
  final ResolvedAppearanceColors resolved;
  final Future<void> Function(AppearanceColorRole role) onPick;
  final AppLocalizations l10n;
  final ThemeData theme;

  const _ModulesSectionPanel({
    required this.resolved,
    required this.onPick,
    required this.l10n,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    final shell = <(AppearanceColorRole, String, Color)>[
      (AppearanceColorRole.dashboard, l10n.dashboard, resolved.dashboard),
      (AppearanceColorRole.orders, l10n.orders, resolved.orders),
      (AppearanceColorRole.stock, l10n.stock, resolved.stock),
      (AppearanceColorRole.more, l10n.more, resolved.more),
    ];
    final features = <(AppearanceColorRole, String, Color)>[
      (
        AppearanceColorRole.transactions,
        l10n.transactions,
        resolved.transactions
      ),
      (AppearanceColorRole.contacts, l10n.contacts, resolved.contacts),
      (AppearanceColorRole.accounts, l10n.accounts, resolved.accounts),
      (AppearanceColorRole.analytics, l10n.analytics, resolved.analytics),
      (AppearanceColorRole.catalogs, l10n.catalogs, resolved.catalogs),
      (AppearanceColorRole.categories, l10n.categories, resolved.categories),
      (
        AppearanceColorRole.production,
        l10n.productionOrders,
        resolved.production
      ),
    ];

    Widget group(
        String title, List<(AppearanceColorRole, String, Color)> rows) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              title,
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w700,
                color: theme.colorScheme.primary,
              ),
            ),
          ),
          for (final (role, label, color) in rows) ...[
            _SectionChromeRow(
              label: label,
              color: color,
              onPick: () => onPick(role),
              theme: theme,
            ),
            const SizedBox(height: 8),
          ],
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.appearanceModules,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          l10n.appearanceModulesDesc,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 12),
        group(l10n.appearanceModulesShell, shell),
        const SizedBox(height: 8),
        group(l10n.appearanceModulesFeatures, features),
      ],
    );
  }
}

/// Advanced ColorScheme primary/secondary/surface/outline role pickers.
class _AdvancedSchemePanel extends StatelessWidget {
  final ResolvedAppearanceColors resolved;
  final Future<void> Function(AppearanceColorRole role) onPick;
  final AppLocalizations l10n;
  final ThemeData theme;

  const _AdvancedSchemePanel({
    required this.resolved,
    required this.onPick,
    required this.l10n,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    final roles = <(AppearanceColorRole, String, Color)>[
      (
        AppearanceColorRole.schemePrimary,
        l10n.appearanceSchemePrimary,
        resolved.schemePrimary
      ),
      (
        AppearanceColorRole.schemeOnPrimary,
        l10n.appearanceSchemeOnPrimary,
        resolved.schemeOnPrimary
      ),
      (
        AppearanceColorRole.schemePrimaryContainer,
        l10n.appearanceSchemePrimaryContainer,
        resolved.schemePrimaryContainer
      ),
      (
        AppearanceColorRole.schemeOnPrimaryContainer,
        l10n.appearanceSchemeOnPrimaryContainer,
        resolved.schemeOnPrimaryContainer
      ),
      (
        AppearanceColorRole.schemeSecondary,
        l10n.appearanceSchemeSecondary,
        resolved.schemeSecondary
      ),
      (
        AppearanceColorRole.schemeOnSecondary,
        l10n.appearanceSchemeOnSecondary,
        resolved.schemeOnSecondary
      ),
      (
        AppearanceColorRole.schemeSecondaryContainer,
        l10n.appearanceSchemeSecondaryContainer,
        resolved.schemeSecondaryContainer
      ),
      (
        AppearanceColorRole.schemeOnSecondaryContainer,
        l10n.appearanceSchemeOnSecondaryContainer,
        resolved.schemeOnSecondaryContainer
      ),
      (
        AppearanceColorRole.schemeSurface,
        l10n.appearanceSchemeSurface,
        resolved.schemeSurface
      ),
      (
        AppearanceColorRole.schemeOnSurface,
        l10n.appearanceSchemeOnSurface,
        resolved.schemeOnSurface
      ),
      (
        AppearanceColorRole.schemeSurfaceContainerHighest,
        l10n.appearanceSchemeSurfaceContainerHighest,
        resolved.schemeSurfaceContainerHighest
      ),
      (
        AppearanceColorRole.schemeOnSurfaceVariant,
        l10n.appearanceSchemeOnSurfaceVariant,
        resolved.schemeOnSurfaceVariant
      ),
      (
        AppearanceColorRole.schemeOutline,
        l10n.appearanceSchemeOutline,
        resolved.schemeOutline
      ),
      (
        AppearanceColorRole.schemeOutlineVariant,
        l10n.appearanceSchemeOutlineVariant,
        resolved.schemeOutlineVariant
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.appearanceAdvanced,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          l10n.appearanceAdvancedDesc,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 12),
        for (final (role, label, color) in roles) ...[
          _SectionChromeRow(
            label: label,
            color: color,
            onPick: () => onPick(role),
            theme: theme,
          ),
          const SizedBox(height: 8),
        ],
      ],
    );
  }
}

class _SectionChromeRow extends StatelessWidget {
  final String label;
  final Color color;
  final VoidCallback onPick;
  final ThemeData theme;

  const _SectionChromeRow({
    required this.label,
    required this.color,
    required this.onPick,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.55),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onPick,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: color.withValues(alpha: 0.4)),
          ),
          child: Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(8),
                  boxShadow: [
                    BoxShadow(
                      color: color.withValues(alpha: 0.35),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              _ColorSpotButton(
                color: color,
                tooltip: label,
                onTap: onPick,
                mini: true,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MoneyPreviewRow extends StatelessWidget {
  final String label;
  final String amount;
  final Color color;
  final Color cardColor;
  final Color textColor;
  final VoidCallback onPick;

  const _MoneyPreviewRow({
    required this.label,
    required this.amount,
    required this.color,
    required this.cardColor,
    required this.textColor,
    required this.onPick,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: double.infinity,
          // Extra end padding so amount clears the spot + its shadow pad.
          padding: const EdgeInsetsDirectional.fromSTEB(14, 12, 44, 12),
          decoration: BoxDecoration(
            color: cardColor,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: color.withValues(alpha: 0.25)),
          ),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.circle, color: color, size: 14),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    color: textColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                amount,
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
        Positioned.directional(
          textDirection: Directionality.of(context),
          top: 4,
          end: 4,
          child: _ColorSpotButton(
            color: color,
            tooltip: label,
            onTap: onPick,
            mini: true,
          ),
        ),
      ],
    );
  }
}

class _ColorSpotButton extends StatelessWidget {
  final Color color;
  final String tooltip;
  final VoidCallback onTap;
  final bool mini;

  const _ColorSpotButton({
    required this.color,
    required this.tooltip,
    required this.onTap,
    this.mini = false,
  });

  @override
  Widget build(BuildContext context) {
    final size = mini ? 28.0 : 34.0;
    // Padding keeps the drop shadow inside this widget's layout bounds
    // so parent clips / tight Stacks don't crop it.
    return Tooltip(
      message: tooltip,
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Material(
          color: color,
          elevation: 3,
          shadowColor: Colors.black.withValues(alpha: 0.45),
          shape: const CircleBorder(
            side: BorderSide(color: Colors.white, width: 2),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            customBorder: const CircleBorder(),
            child: SizedBox(
              width: size,
              height: size,
              child: Icon(
                Icons.palette_outlined,
                size: mini ? 14 : 16,
                color: color.computeLuminance() > 0.55
                    ? Colors.black87
                    : Colors.white,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Sentinel returned from the color picker when the user resets to default.
class _AppearanceColorPick {
  static const reset = Object();
}

class _AppearanceColorPickerSheet extends StatefulWidget {
  final String title;
  final Color current;
  final Color defaultColor;
  final Brightness brightness;
  final AppearanceSwatchKind kind;

  const _AppearanceColorPickerSheet({
    required this.title,
    required this.current,
    required this.defaultColor,
    required this.brightness,
    this.kind = AppearanceSwatchKind.money,
  });

  @override
  State<_AppearanceColorPickerSheet> createState() =>
      _AppearanceColorPickerSheetState();
}

class _AppearanceColorPickerSheetState
    extends State<_AppearanceColorPickerSheet> {
  late Color _selected;
  late AppearanceHueFamily _family;

  @override
  void initState() {
    super.initState();
    _selected = widget.current;
    _family = AppearanceSwatches.nearestFamily(
      widget.current,
      widget.brightness,
      kind: widget.kind,
    );
  }

  bool _sameColor(Color a, Color b) => a.toARGB32() == b.toARGB32();

  Widget _swatch({
    required Color color,
    required bool selected,
    required VoidCallback onTap,
    double size = 36,
  }) {
    final theme = Theme.of(context);
    // Padding keeps the drop shadow inside the clipped ribbon bounds
    // without letting circles paint outside the bottom sheet.
    return Padding(
      padding: const EdgeInsets.all(4),
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(
              color: selected ? theme.colorScheme.onSurface : Colors.white,
              width: selected ? 3 : 2,
            ),
            boxShadow: [
              BoxShadow(
                color: color.withValues(alpha: 0.28),
                blurRadius: selected ? 5 : 3,
                spreadRadius: 0,
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final families =
        AppearanceSwatches.familiesFor(widget.brightness, kind: widget.kind);
    final shades = _family.shades;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.outlineVariant,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                widget.title,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                widget.brightness == Brightness.light
                    ? l10n.appearancePickLightSafe
                    : l10n.appearancePickDarkSafe,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                l10n.appearancePickHue,
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 10),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(
                  children: [
                    for (final family in families) ...[
                      _swatch(
                        color: family.seed,
                        selected: _sameColor(family.seed, _family.seed),
                        onTap: () {
                          setState(() {
                            _family = family;
                            // Keep current shade index when possible.
                            final idx = shades.indexWhere(
                              (c) => _sameColor(c, _selected),
                            );
                            if (idx >= 0 && idx < family.shades.length) {
                              _selected = family.shades[idx];
                            } else {
                              // Mid shade of the new family.
                              _selected = family.shades[
                                  (family.shades.length / 2).floor().clamp(
                                        0,
                                        family.shades.length - 1,
                                      )];
                            }
                          });
                        },
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Text(
                l10n.appearancePickShade,
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                l10n.appearancePickShadeHint,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 10),
              // Ribbon: previous neighbor → blends → selected → blends → next
              ...[
                for (final row in AppearanceSwatches.ribbonShadeRows(
                  selected: _family,
                  families: families,
                  brightness: widget.brightness,
                  kind: widget.kind,
                )) ...[
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: row.isSelectedHue
                            ? Border.all(
                                color: theme.colorScheme.outlineVariant,
                              )
                            : null,
                        color: row.isSelectedHue
                            ? theme.colorScheme.surfaceContainerHighest
                                .withValues(alpha: 0.35)
                            : null,
                      ),
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: row.isSelectedHue ? 8 : 0,
                          vertical: row.isSelectedHue ? 4 : 0,
                        ),
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          // Keep default clip so circles stay inside the drawer;
                          // swatch padding absorbs shadow without overflowing.
                          padding: const EdgeInsets.symmetric(vertical: 2),
                          child: Row(
                            children: [
                              // Mini seed marker for this ribbon lane
                              Container(
                                width: 10,
                                height: 28,
                                margin: const EdgeInsetsDirectional.only(
                                  start: 4,
                                  end: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: row.seed,
                                  borderRadius: BorderRadius.circular(4),
                                  border: Border.all(
                                    color: Colors.white,
                                    width: 1,
                                  ),
                                ),
                              ),
                              for (final c in row.shades)
                                _swatch(
                                  color: c,
                                  selected: _sameColor(c, _selected),
                                  onTap: () => setState(() => _selected = c),
                                  size: row.isSelectedHue
                                      ? 40
                                      : (row.isBlend ? 30 : 34),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
              const SizedBox(height: 12),
              Row(
                children: [
                  _swatch(
                    color: widget.defaultColor,
                    selected: _sameColor(_selected, widget.defaultColor),
                    onTap: () =>
                        setState(() => _selected = widget.defaultColor),
                    size: 36,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(
                        context,
                        _AppearanceColorPick.reset,
                      ),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: Text(l10n.resetToDefault),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      onPressed: () => Navigator.pop(context, _selected),
                      style: FilledButton.styleFrom(
                        backgroundColor: _selected,
                        foregroundColor: _selected.computeLuminance() > 0.55
                            ? Colors.black
                            : Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: Text(l10n.save),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Picks the active business accent (header / theme primary).
class _BusinessAccentColorPickerSheet extends StatefulWidget {
  final String title;
  final String currentHex;
  final List<Color> themeSuggestions;

  const _BusinessAccentColorPickerSheet({
    required this.title,
    required this.currentHex,
    required this.themeSuggestions,
  });

  @override
  State<_BusinessAccentColorPickerSheet> createState() =>
      _BusinessAccentColorPickerSheetState();
}

class _BusinessAccentColorPickerSheetState
    extends State<_BusinessAccentColorPickerSheet> {
  late String _selectedHex;

  @override
  void initState() {
    super.initState();
    _selectedHex = BusinessColorPalette.toHex(
      BusinessColorPalette.parse(widget.currentHex),
    );
  }

  Widget _swatch({
    required String hex,
    required bool selected,
    required VoidCallback onTap,
  }) {
    final color = BusinessColorPalette.parse(hex);
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.all(4),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(
              color: selected ? theme.colorScheme.onSurface : Colors.white,
              width: selected ? 3 : 2,
            ),
            boxShadow: [
              BoxShadow(
                color: color.withValues(alpha: 0.35),
                blurRadius: selected ? 8 : 3,
                spreadRadius: selected ? 1 : 0,
              ),
            ],
          ),
          child: selected
              ? Icon(
                  Icons.check,
                  size: 22,
                  color: color.computeLuminance() > 0.55
                      ? Colors.black
                      : Colors.white,
                )
              : null,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final suggestionEntries = <(String, Color)>[
      if (widget.themeSuggestions.isNotEmpty)
        (l10n.appearanceSchemePrimary, widget.themeSuggestions[0]),
      if (widget.themeSuggestions.length > 1)
        (l10n.dashboard, widget.themeSuggestions[1]),
      if (widget.themeSuggestions.length > 2)
        (l10n.orders, widget.themeSuggestions[2]),
    ];
    // Deduplicate suggestion hexes while keeping first label.
    final seen = <String>{};
    final uniqueSuggestions = <(String, String)>[];
    for (final entry in suggestionEntries) {
      final hex = BusinessColorPalette.toHex(entry.$2);
      if (seen.add(hex)) {
        uniqueSuggestions.add((entry.$1, hex));
      }
    }

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.outlineVariant,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                widget.title,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                l10n.appearanceCashbookColorDesc,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              if (uniqueSuggestions.isNotEmpty) ...[
                const SizedBox(height: 16),
                Text(
                  l10n.appearanceCashbookColorFromTheme,
                  style: theme.textTheme.labelLarge,
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 4,
                  runSpacing: 4,
                  children: [
                    for (final entry in uniqueSuggestions)
                      Tooltip(
                        message: entry.$1,
                        child: _swatch(
                          hex: entry.$2,
                          selected: BusinessColorPalette.sameHex(
                            _selectedHex,
                            entry.$2,
                          ),
                          onTap: () => setState(() => _selectedHex = entry.$2),
                        ),
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 16),
              Text(
                l10n.selectColor,
                style: theme.textTheme.labelLarge,
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 210,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: BusinessColorPalette.variants.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(width: 12),
                  itemBuilder: (context, index) {
                    final variants = BusinessColorPalette.variants[index];
                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (final hex in variants)
                          _swatch(
                            hex: hex,
                            selected: BusinessColorPalette.sameHex(
                              _selectedHex,
                              hex,
                            ),
                            onTap: () => setState(() => _selectedHex = hex),
                          ),
                      ],
                    );
                  },
                ),
              ),
              const SizedBox(height: 8),
              FilledButton(
                onPressed: () => Navigator.pop(context, _selectedHex),
                style: FilledButton.styleFrom(
                  backgroundColor: BusinessColorPalette.parse(_selectedHex),
                  foregroundColor: BusinessColorPalette.parse(_selectedHex)
                              .computeLuminance() >
                          0.55
                      ? Colors.black
                      : Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                child: Text(l10n.save),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
