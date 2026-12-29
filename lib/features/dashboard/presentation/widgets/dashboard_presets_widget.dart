import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flowpaisa/core/utils/toast_utils.dart';
import 'package:flowpaisa/features/dashboard/domain/dashboard_widget_kind_meta.dart';
import 'package:flowpaisa/features/dashboard/domain/dashboard_widget_preset.dart';
import 'package:flowpaisa/features/dashboard/presentation/providers/dashboard_widget_preset_provider.dart';
import 'package:flowpaisa/l10n/app_localizations.dart';

String dashboardPresetDisplayName(
    AppLocalizations l10n, DashboardWidgetPreset preset) {
  switch (preset.id) {
    case DashboardWidgetPresets.salesId:
      return l10n.dashboardPresetSales;
    case DashboardWidgetPresets.purchasesId:
      return l10n.dashboardPresetPurchases;
    case DashboardWidgetPresets.stockId:
      return l10n.dashboardPresetStock;
    case DashboardWidgetPresets.creditsId:
      return l10n.dashboardPresetCredits;
    case DashboardWidgetPresets.assetsId:
      return l10n.dashboardPresetAssets;
    case DashboardWidgetPresets.profitId:
      return l10n.dashboardPresetProfit;
    case DashboardWidgetPresets.migratedCurrentId:
      final stored = preset.name.trim();
      if (stored.isEmpty || stored == 'Current') {
        return l10n.dashboardPresetCurrent;
      }
      return stored;
    default:
      return preset.name;
  }
}

Future<void> showDashboardPresetRenameDialog(
  BuildContext context,
  WidgetRef ref,
  DashboardWidgetPreset preset,
) async {
  if (preset.isBuiltIn) return;
  final l10n = AppLocalizations.of(context)!;
  final controller = TextEditingController(
    text: dashboardPresetDisplayName(l10n, preset),
  );
  final String? name;
  try {
    name = await showDialog<String>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: Text(l10n.dashboardRenamePresetTitle),
          content: TextField(
            controller: controller,
            autofocus: true,
            decoration: InputDecoration(hintText: l10n.dashboardSavePresetHint),
            onSubmitted: (value) => Navigator.pop(ctx, value),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, controller.text),
              child: Text(l10n.rename),
            ),
          ],
        );
      },
    );
  } finally {
    controller.dispose();
  }
  if (name == null || name.trim().isEmpty) return;
  final renamed = await ref
      .read(dashboardWidgetPresetsProvider.notifier)
      .renameCustom(preset.id, name);
  if (renamed && context.mounted) {
    ToastUtils.showSuccessToast(context, ref, l10n.dashboardPresetRenamed);
  }
}

class DashboardPresetsWidget extends ConsumerWidget {
  const DashboardPresetsWidget({super.key});

  String _presetName(AppLocalizations l10n, DashboardWidgetPreset preset) =>
      dashboardPresetDisplayName(l10n, preset);

  Future<void> _savePreset(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context)!;
    final controller = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: Text(l10n.dashboardSavePresetTitle),
          content: TextField(
            controller: controller,
            autofocus: true,
            decoration: InputDecoration(hintText: l10n.dashboardSavePresetHint),
            onSubmitted: (value) => Navigator.pop(ctx, value),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, controller.text),
              child: Text(l10n.save),
            ),
          ],
        );
      },
    );
    if (name == null || name.trim().isEmpty) return;
    await ref.read(dashboardWidgetPresetsProvider.notifier).saveCurrentAs(name);
    if (context.mounted) {
      ToastUtils.showSuccessToast(context, ref, l10n.dashboardPresetSaved);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final catalog = ref.watch(dashboardWidgetPresetsProvider);

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.dashboardPresets,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: () => _savePreset(context, ref),
                icon: const Icon(Icons.bookmark_add_outlined, size: 18),
                label: Text(l10n.dashboardSavePreset),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 108,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: catalog.visible.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (context, index) {
                final preset = catalog.visible[index];
                final selected = preset.id == catalog.selectedId;
                return _DashboardPresetCard(
                  title: _presetName(l10n, preset),
                  isBuiltIn: preset.isBuiltIn,
                  builtInLabel: l10n.appearancePresetBuiltIn,
                  selected: selected,
                  icons: [
                    for (final widget in preset.widgets)
                      (
                        icon: dashboardKindMetaFor(l10n, widget.kind)?.icon ??
                            Icons.widgets_outlined,
                        color: dashboardKindMetaFor(l10n, widget.kind)?.color ??
                            dashboardWidgetModuleColor(widget.kind),
                      ),
                  ],
                  onRename: preset.isBuiltIn
                      ? null
                      : () => showDashboardPresetRenameDialog(
                            context,
                            ref,
                            preset,
                          ),
                  onTap: () async {
                    await ref
                        .read(dashboardWidgetPresetsProvider.notifier)
                        .select(preset.id);
                    if (context.mounted) {
                      ToastUtils.showSuccessToast(
                          context, ref, l10n.dashboardPresetApplied);
                    }
                  },
                  onHide: () async {
                    final hidden = await ref
                        .read(dashboardWidgetPresetsProvider.notifier)
                        .hide(preset.id);
                    if (!context.mounted) return;
                    if (hidden) {
                      ToastUtils.showSuccessToast(
                          context, ref, l10n.dashboardPresetHidden);
                    } else {
                      ToastUtils.showErrorToast(
                          context, ref, l10n.dashboardKeepOnePreset);
                    }
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _DashboardPresetCard extends StatelessWidget {
  final String title;
  final bool isBuiltIn;
  final String builtInLabel;
  final bool selected;
  final List<({IconData icon, Color color})> icons;
  final VoidCallback onTap;
  final VoidCallback? onHide;
  final VoidCallback? onRename;

  const _DashboardPresetCard({
    required this.title,
    required this.isBuiltIn,
    required this.builtInLabel,
    required this.selected,
    required this.icons,
    required this.onTap,
    this.onHide,
    this.onRename,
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
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    return Material(
      color: selected
          ? theme.colorScheme.primary.withValues(alpha: 0.10)
          : theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.55),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        onLongPress: onRename,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          width: 156,
          padding: const EdgeInsets.fromLTRB(12, 8, 6, 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected
                  ? theme.colorScheme.primary
                  : theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
              width: selected ? 2 : 1,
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
                  if (onRename != null)
                    _iconButton(
                      icon: Icons.edit_outlined,
                      color: theme.colorScheme.primary,
                      tooltip: l10n.rename,
                      onPressed: onRename!,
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
                        for (final preview
                            in icons.take(onHide != null ? 4 : 5))
                          Padding(
                            padding: const EdgeInsetsDirectional.only(end: 4),
                            child: Icon(
                              preview.icon,
                              size: 16,
                              color: preview.color,
                            ),
                          ),
                        if (icons.length > (onHide != null ? 4 : 5))
                          Text(
                            '+${icons.length - (onHide != null ? 4 : 5)}',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (onHide != null)
                    _iconButton(
                      icon: Icons.close,
                      color: theme.colorScheme.onSurfaceVariant,
                      tooltip: l10n.dashboardPresetRemoveFromList,
                      onPressed: onHide!,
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
