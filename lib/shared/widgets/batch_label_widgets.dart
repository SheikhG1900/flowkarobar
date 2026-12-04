import 'package:flutter/material.dart';
import 'package:flowpaisa/core/theme/app_colors.dart';
import 'package:flowpaisa/features/orders/domain/return_batch_labels.dart';
import 'package:flowpaisa/l10n/app_localizations.dart';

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
        horizontal: compact ? 5 : 7,
        vertical: compact ? 1 : 2,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0),
        borderRadius: BorderRadius.circular(99),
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
        horizontal: compact ? 5 : 7,
        vertical: compact ? 1 : 2,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(99),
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
}) {
  if (labels.isEmpty && !allowCustom) return Future.value(null);

  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: allowCustom,
    builder: (context) => _BatchLabelPickerSheet(
      labels: labels,
      exclusiveLabels: exclusiveLabels,
      title: title,
      allowCustom: allowCustom,
      customLabelHint: customLabelHint,
      subtitle: subtitle,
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

  const _BatchLabelPickerSheet({
    required this.labels,
    required this.exclusiveLabels,
    this.title,
    this.allowCustom = false,
    this.customLabelHint,
    this.subtitle,
  });

  @override
  State<_BatchLabelPickerSheet> createState() => _BatchLabelPickerSheetState();
}

class _BatchLabelPickerSheetState extends State<_BatchLabelPickerSheet> {
  late final TextEditingController _customController;

  @override
  void initState() {
    super.initState();
    _customController = TextEditingController();
  }

  @override
  void dispose() {
    _customController.dispose();
    super.dispose();
  }

  void _submitCustom() {
    final label = _customController.text.trim();
    if (label.isEmpty) return;
    Navigator.pop(context, label);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final exclusive = normalizeExclusiveBatchLabels(widget.exclusiveLabels);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(bottom: bottomInset),
        child: ListView(
          shrinkWrap: true,
          children: [
            ListTile(
              title: Text(widget.title ?? l10n.selectBatch),
              subtitle: Text(
                widget.subtitle ?? l10n.exclusiveBatchLabelPickerHint,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            if (widget.allowCustom) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 8, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _customController,
                        decoration: InputDecoration(
                          labelText: widget.customLabelHint ??
                              l10n.addExclusiveBatchLabelCustom,
                          filled: true,
                          isDense: true,
                        ),
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) => _submitCustom(),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filledTonal(
                      onPressed: _submitCustom,
                      tooltip: widget.customLabelHint ??
                          l10n.addExclusiveBatchLabelCustom,
                      icon: const Icon(Icons.add),
                    ),
                  ],
                ),
              ),
              if (widget.labels.isNotEmpty)
                const Divider(height: 1),
            ],
            for (final label in widget.labels)
              ListTile(
                title: Text(label),
                trailing: ReturnBatchLabels.isDamagedLabel(label)
                    ? const DamagedBatchLabelBadge(compact: true)
                    : (isExclusiveBatchLabel(label, exclusive)
                        ? const ExclusiveBatchLabelBadge(compact: true)
                        : null),
                onTap: () => Navigator.pop(context, label),
              ),
          ],
        ),
      ),
    );
  }
}
