import 'package:flutter/material.dart';
import 'package:flowkarobar/core/theme/app_colors.dart';
import 'package:flowkarobar/features/orders/domain/return_batch_labels.dart';
import 'package:flowkarobar/l10n/app_localizations.dart';

/// Case-insensitive exclusive-label matching (always includes system DAMAGED).
Set<String> normalizeExclusiveBatchLabels(Iterable<String> labels) {
  return {
    for (final raw in labels)
      if (raw.trim().isNotEmpty) raw.trim().toLowerCase(),
    ReturnBatchLabels.damaged.toLowerCase(),
  };
}

bool isExclusiveBatchLabel(String? label, Set<String> exclusiveNormalized) {
  if (ReturnBatchLabels.isDamagedLabel(label)) return true;
  final n = label?.trim().toLowerCase() ?? '';
  if (n.isEmpty) return false;
  return exclusiveNormalized.contains(n);
}

IconData batchLabelLeadingIcon(String? label) {
  if (ReturnBatchLabels.isDamagedLabel(label)) {
    return Icons.report_gmailerrorred_outlined;
  }
  return Icons.qr_code_2_outlined;
}

Color batchLabelAccent({
  required String? label,
  required bool exclusive,
  required ColorScheme scheme,
}) {
  if (ReturnBatchLabels.isDamagedLabel(label)) return AppColors.warning;
  if (exclusive) return AppColors.warning;
  return scheme.primary;
}

/// Compact badge for exclusive batch labels.
class ExclusiveBatchLabelBadge extends StatelessWidget {
  final bool compact;

  const ExclusiveBatchLabelBadge({super.key, this.compact = false});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final color = AppColors.warning;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 6 : 8,
        vertical: compact ? 2 : 3,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.lock_outline, size: compact ? 10 : 12, color: color),
          SizedBox(width: compact ? 3 : 4),
          Text(
            l10n.exclusiveBatchLabel,
            style: theme.textTheme.labelSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
              fontSize: compact ? 9 : 10,
              height: 1.1,
            ),
          ),
        ],
      ),
    );
  }
}

/// Compact badge for the system DAMAGED pool (distinct from user exclusive).
class DamagedBatchLabelBadge extends StatelessWidget {
  final bool compact;

  const DamagedBatchLabelBadge({super.key, this.compact = false});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final color = AppColors.warning;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 6 : 8,
        vertical: compact ? 2 : 3,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.report_gmailerrorred_outlined,
            size: compact ? 10 : 12,
            color: color,
          ),
          SizedBox(width: compact ? 3 : 4),
          Text(
            l10n.damagedBatchLabel,
            style: theme.textTheme.labelSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w800,
              fontSize: compact ? 9 : 10,
              height: 1.1,
            ),
          ),
        ],
      ),
    );
  }
}

/// Text + optional damaged / exclusive badge (chips, pickers, footers).
class ExclusiveAwareBatchLabel extends StatelessWidget {
  final String text;
  final bool exclusive;
  final TextStyle? style;
  final int maxLines;

  const ExclusiveAwareBatchLabel({
    super.key,
    required this.text,
    required this.exclusive,
    this.style,
    this.maxLines = 1,
  });

  @override
  Widget build(BuildContext context) {
    final damaged = ReturnBatchLabels.isDamagedLabel(text);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          text,
          maxLines: maxLines,
          overflow: TextOverflow.ellipsis,
          style: style,
        ),
        if (damaged) ...[
          const SizedBox(width: 6),
          const DamagedBatchLabelBadge(compact: true),
        ] else if (exclusive) ...[
          const SizedBox(width: 6),
          const ExclusiveBatchLabelBadge(compact: true),
        ],
      ],
    );
  }
}

/// Outlined batch-label row used in pickers and settings lists.
class BatchLabelOptionTile extends StatelessWidget {
  final String title;
  final String? subtitle;
  final IconData? icon;
  final bool exclusive;
  final bool selected;
  final bool emphasizeDamaged;
  final Widget? trailing;
  final VoidCallback? onTap;
  final VoidCallback? onDelete;

  const BatchLabelOptionTile({
    super.key,
    required this.title,
    this.subtitle,
    this.icon,
    this.exclusive = false,
    this.selected = false,
    this.emphasizeDamaged = false,
    this.trailing,
    this.onTap,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final damaged =
        emphasizeDamaged || ReturnBatchLabels.isDamagedLabel(title);
    final accent = batchLabelAccent(
      label: title,
      exclusive: exclusive || damaged,
      scheme: theme.colorScheme,
    );
    final borderColor = selected || damaged
        ? accent.withValues(alpha: damaged ? 0.45 : 0.55)
        : theme.dividerColor.withValues(alpha: 0.55);
    final fill = damaged
        ? AppColors.warning.withValues(alpha: 0.06)
        : (selected
            ? accent.withValues(alpha: 0.06)
            : theme.colorScheme.surface);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          curve: Curves.easeOut,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: fill,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: borderColor),
          ),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: accent.withValues(alpha: 0.22)),
                ),
                child: Icon(
                  icon ?? batchLabelLeadingIcon(title),
                  size: 18,
                  color: accent,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: damaged ? AppColors.warning : null,
                      ),
                    ),
                    if (subtitle != null && subtitle!.trim().isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: muted,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (damaged)
                const DamagedBatchLabelBadge(compact: true)
              else if (exclusive)
                const ExclusiveBatchLabelBadge(compact: true),
              if (trailing != null) ...[
                const SizedBox(width: 6),
                trailing!,
              ],
              if (onDelete != null) ...[
                const SizedBox(width: 4),
                IconButton(
                  tooltip: MaterialLocalizations.of(context).deleteButtonTooltip,
                  onPressed: onDelete,
                  visualDensity: VisualDensity.compact,
                  icon: Icon(
                    Icons.close_rounded,
                    size: 18,
                    color: muted,
                  ),
                ),
              ] else if (onTap != null) ...[
                const SizedBox(width: 4),
                Icon(
                  Icons.chevron_right_rounded,
                  color: muted.withValues(alpha: 0.7),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Bottom sheet to pick a batch label, with exclusive indicators.
///
/// When [allowCustom] is true, a text field lets the user enter a new label.
Future<String?> showBatchLabelPickerSheet({
  required BuildContext context,
  required List<String> labels,
  required Iterable<String> exclusiveLabels,
  String? title,
  bool allowCustom = false,
  String? customLabelHint,
  String? subtitle,
  /// When set, shows a first row that pops `''` (caller treats as “any / clear”).
  String? clearOptionLabel,
}) {
  if (labels.isEmpty && !allowCustom && clearOptionLabel == null) {
    return Future.value(null);
  }

  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    showDragHandle: false,
    builder: (context) => _BatchLabelPickerSheet(
      labels: labels,
      exclusiveLabels: exclusiveLabels,
      title: title,
      allowCustom: allowCustom,
      customLabelHint: customLabelHint,
      subtitle: subtitle,
      clearOptionLabel: clearOptionLabel,
    ),
  );
}

class _BatchLabelPickerSheet extends StatefulWidget {
  final List<String> labels;
  final Iterable<String> exclusiveLabels;
  final String? title;
  final bool allowCustom;
  final String? customLabelHint;
  final String? subtitle;
  final String? clearOptionLabel;

  const _BatchLabelPickerSheet({
    required this.labels,
    required this.exclusiveLabels,
    this.title,
    this.allowCustom = false,
    this.customLabelHint,
    this.subtitle,
    this.clearOptionLabel,
  });

  @override
  State<_BatchLabelPickerSheet> createState() => _BatchLabelPickerSheetState();
}

class _BatchLabelPickerSheetState extends State<_BatchLabelPickerSheet> {
  static const _searchThreshold = 5;

  late final TextEditingController _customController;
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _customController = TextEditingController();
    _searchController = TextEditingController();
  }

  @override
  void dispose() {
    _customController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _submitCustom() {
    final label = _customController.text.trim();
    if (label.isEmpty) return;
    Navigator.pop(context, label);
  }

  List<String> _sortedFilteredLabels(Set<String> exclusive) {
    final query = _searchController.text.trim().toLowerCase();
    final labels = widget.labels.where((label) {
      if (query.isEmpty) return true;
      return label.toLowerCase().contains(query);
    }).toList()
      ..sort((a, b) {
        final aDamaged = ReturnBatchLabels.isDamagedLabel(a);
        final bDamaged = ReturnBatchLabels.isDamagedLabel(b);
        if (aDamaged != bDamaged) return aDamaged ? -1 : 1;
        final aEx = isExclusiveBatchLabel(a, exclusive);
        final bEx = isExclusiveBatchLabel(b, exclusive);
        if (aEx != bEx) return aEx ? -1 : 1;
        return a.toLowerCase().compareTo(b.toLowerCase());
      });
    return labels;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final exclusive = normalizeExclusiveBatchLabels(widget.exclusiveLabels);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final maxHeight = MediaQuery.sizeOf(context).height * 0.72;
    final showSearch = widget.labels.length > _searchThreshold;
    final filteredLabels = _sortedFilteredLabels(exclusive);
    // Cap height + Expanded list so overflow scrolls inside the sheet.
    final scrollableList = showSearch ||
        filteredLabels.length > _searchThreshold ||
        widget.allowCustom;

    Widget labelList({required bool expand}) {
      if (filteredLabels.isEmpty) {
        final empty = Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Text(
            l10n.exclusiveBatchLabelsEmpty,
            style: theme.textTheme.bodyMedium?.copyWith(color: muted),
          ),
        );
        return expand ? Expanded(child: empty) : empty;
      }

      final list = ListView.separated(
        shrinkWrap: !expand,
        physics: expand
            ? const AlwaysScrollableScrollPhysics()
            : const NeverScrollableScrollPhysics(),
        itemCount: filteredLabels.length,
        separatorBuilder: (_, __) => const SizedBox(height: 8),
        itemBuilder: (context, index) {
          final label = filteredLabels[index];
          final isExclusive = isExclusiveBatchLabel(label, exclusive);
          return BatchLabelOptionTile(
            title: label,
            exclusive: isExclusive,
            emphasizeDamaged: ReturnBatchLabels.isDamagedLabel(label),
            onTap: () => Navigator.pop(context, label),
          );
        },
      );
      return expand ? Expanded(child: list) : list;
    }

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(bottom: bottomInset),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxHeight),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize:
                  scrollableList ? MainAxisSize.max : MainAxisSize.min,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 14),
                    decoration: BoxDecoration(
                      color: muted.withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                Text(
                  widget.title ?? l10n.selectBatch,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  widget.subtitle ?? l10n.exclusiveBatchLabelPickerHint,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: muted,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 14),
                if (showSearch) ...[
                  TextField(
                    controller: _searchController,
                    onChanged: (_) => setState(() {}),
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      hintText: l10n.search,
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _searchController.text.isEmpty
                          ? null
                          : IconButton(
                              tooltip: MaterialLocalizations.of(context)
                                  .deleteButtonTooltip,
                              onPressed: () {
                                _searchController.clear();
                                setState(() {});
                              },
                              icon: const Icon(Icons.close_rounded),
                            ),
                      filled: true,
                      isDense: true,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                if (widget.clearOptionLabel != null) ...[
                  BatchLabelOptionTile(
                    title: widget.clearOptionLabel!,
                    icon: Icons.all_inclusive_outlined,
                    onTap: () => Navigator.pop(context, ''),
                  ),
                  const SizedBox(height: 10),
                ],
                if (widget.allowCustom) ...[
                  Container(
                    padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: theme.dividerColor.withValues(alpha: 0.55),
                      ),
                      color: theme.colorScheme.surfaceContainerHighest
                          .withValues(alpha: 0.35),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.edit_outlined, size: 18, color: muted),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: _customController,
                            decoration: InputDecoration(
                              labelText: widget.customLabelHint ??
                                  l10n.addExclusiveBatchLabelCustom,
                              border: InputBorder.none,
                              isDense: true,
                            ),
                            textCapitalization: TextCapitalization.characters,
                            textInputAction: TextInputAction.done,
                            onSubmitted: (_) => _submitCustom(),
                          ),
                        ),
                        const SizedBox(width: 4),
                        IconButton.filledTonal(
                          onPressed: _submitCustom,
                          tooltip: widget.customLabelHint ??
                              l10n.addExclusiveBatchLabelCustom,
                          icon: const Icon(Icons.add),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                if (filteredLabels.isEmpty &&
                    !widget.allowCustom &&
                    !showSearch)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Text(
                      l10n.exclusiveBatchLabelsEmpty,
                      style:
                          theme.textTheme.bodyMedium?.copyWith(color: muted),
                    ),
                  )
                else
                  labelList(expand: scrollableList),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
