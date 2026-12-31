import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flowkarobar/features/dashboard/domain/dashboard_widget_models.dart';
import 'package:flowkarobar/features/dashboard/presentation/providers/dashboard_pinned_items_provider.dart';
import 'package:flowkarobar/features/dashboard/presentation/providers/dashboard_widget_provider.dart';
import 'package:flowkarobar/features/dashboard/presentation/widgets/dashboard_entity_widget_card.dart';
import 'package:flowkarobar/l10n/app_localizations.dart';

class DashboardPinnedItemsWidget extends ConsumerWidget {
  const DashboardPinnedItemsWidget({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pinsAsync = ref.watch(dashboardPinnedItemsProvider);
    final reorderMode = ref.watch(dashboardReorderModeProvider);
    final expandedPref = ref.watch(dashboardPinnedItemsExpandedProvider);
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final pins = pinsAsync.value ?? [];
    if (pins.isEmpty && !reorderMode) return const SizedBox.shrink();

    final expanded = reorderMode || expandedPref;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: reorderMode
                  ? null
                  : () => ref
                      .read(dashboardPinnedItemsExpandedProvider.notifier)
                      .toggle(),
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        l10n.pinnedItems,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (pins.isNotEmpty)
                      Padding(
                        padding: const EdgeInsetsDirectional.only(end: 6),
                        child: Text(
                          '${pins.length}',
                          textDirection: TextDirection.ltr,
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    Tooltip(
                      message: expanded
                          ? l10n.dashboardPinnedItemsCollapse
                          : l10n.dashboardPinnedItemsExpand,
                      child: AnimatedRotation(
                        turns: expanded ? 0.5 : 0,
                        duration: const Duration(milliseconds: 200),
                        child: Icon(
                          Icons.expand_more,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeInOut,
            alignment: Alignment.topCenter,
            child: expanded
                ? Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: _PinnedItemsBody(
                      pins: pins,
                      reorderMode: reorderMode,
                    ),
                  )
                : const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }
}

class _PinnedItemsBody extends ConsumerWidget {
  final List<DashboardWidgetConfig> pins;
  final bool reorderMode;

  const _PinnedItemsBody({
    required this.pins,
    required this.reorderMode,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    if (pins.isEmpty) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(
          l10n.dashboardPinnedItemsEmpty,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      );
    }
    if (reorderMode) {
      return ReorderableListView(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        buildDefaultDragHandles: false,
        onReorder: (oldIndex, newIndex) {
          if (newIndex > oldIndex) newIndex--;
          ref
              .read(dashboardPinnedItemsProvider.notifier)
              .reorder(oldIndex, newIndex);
        },
        children: [
          for (var i = 0; i < pins.length; i++)
            KeyedSubtree(
              key: ValueKey('pin-${pins[i].kind.name}-${pins[i].entityUuid}'),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ReorderableDragStartListener(
                    index: i,
                    child: Padding(
                      padding:
                          const EdgeInsetsDirectional.only(end: 8, top: 16),
                      child: Icon(
                        Icons.drag_handle,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  Expanded(
                    child: DashboardEntityWidgetCard(
                      config: pins[i],
                    ),
                  ),
                ],
              ),
            ),
        ],
      );
    }
    return Column(
      children: [
        for (var i = 0; i < pins.length; i++)
          DashboardEntityWidgetCard(
            config: pins[i],
          ),
      ],
    );
  }
}
