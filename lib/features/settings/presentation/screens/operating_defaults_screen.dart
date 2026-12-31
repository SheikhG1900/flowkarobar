import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flowkarobar/core/theme/app_colors.dart';
import 'package:flowkarobar/core/utils/amount_formatter.dart';
import 'package:flowkarobar/core/utils/toast_utils.dart';
import 'package:flowkarobar/features/inventory/presentation/providers/inventory_provider.dart';
import 'package:flowkarobar/features/orders/domain/return_batch_labels.dart';
import 'package:flowkarobar/features/settings/presentation/providers/settings_provider.dart';
import 'package:flowkarobar/l10n/app_localizations.dart';
import 'package:flowkarobar/shared/widgets/batch_label_widgets.dart';
import 'package:flowkarobar/shared/widgets/form_section_card.dart';
import 'package:flowkarobar/shared/widgets/gradient_button.dart';
import 'package:flowkarobar/shared/widgets/ltr_number_field.dart';

/// Business operating constants (default sales tax, exclusive batch labels).
class OperatingDefaultsScreen extends ConsumerStatefulWidget {
  const OperatingDefaultsScreen({super.key});

  @override
  ConsumerState<OperatingDefaultsScreen> createState() =>
      _OperatingDefaultsScreenState();
}

class _OperatingDefaultsScreenState
    extends ConsumerState<OperatingDefaultsScreen> {
  final _formKey = GlobalKey<FormState>();
  final _taxRateController = TextEditingController();
  bool _hydrated = false;
  bool _saving = false;
  late Set<String> _exclusiveSelected;

  @override
  void initState() {
    super.initState();
    _exclusiveSelected = {};
  }

  @override
  void dispose() {
    _taxRateController.dispose();
    super.dispose();
  }

  void _hydrateFromState(OperatingDefaultsState defaults) {
    if (_hydrated) return;
    _taxRateController.text = defaults.defaultSalesTaxRate <= 0
        ? ''
        : AmountFormatter.formatQuantity(defaults.defaultSalesTaxRate);
    _exclusiveSelected = {
      ReturnBatchLabels.damaged,
      for (final label in defaults.exclusiveBatchLabels) label.trim(),
    }..removeWhere((e) => e.isEmpty);
    _hydrated = true;
  }

  void _addExclusive(String label) {
    final trimmed = label.trim();
    if (trimmed.isEmpty) return;
    setState(() {
      final lower = trimmed.toLowerCase();
      _exclusiveSelected.removeWhere((e) => e.toLowerCase() == lower);
      _exclusiveSelected.add(
        ReturnBatchLabels.isDamagedLabel(trimmed)
            ? ReturnBatchLabels.damaged
            : trimmed,
      );
    });
  }

  void _removeExclusive(String label) {
    if (ReturnBatchLabels.isDamagedLabel(label)) return;
    final lower = label.trim().toLowerCase();
    if (lower.isEmpty) return;
    setState(() {
      _exclusiveSelected.removeWhere((e) => e.toLowerCase() == lower);
    });
  }

  Future<void> _pickExclusiveLabel() async {
    final l10n = AppLocalizations.of(context)!;
    final known = await ref
        .read(inventoryRepositoryProvider)
        .allDistinctBatchLabels();
    if (!mounted) return;
    final selectedKeys = normalizeExclusiveBatchLabels(_exclusiveSelected);
    final available = known
        .where((label) => !selectedKeys.contains(label.trim().toLowerCase()))
        .toList();
    final picked = await showBatchLabelPickerSheet(
      context: context,
      labels: available,
      exclusiveLabels: const [],
      title: l10n.addExclusiveBatchLabel,
      allowCustom: true,
      customLabelHint: l10n.addExclusiveBatchLabelCustom,
      subtitle: l10n.exclusiveBatchLabelsHint,
    );
    if (picked == null) return;
    _addExclusive(picked);
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context)!;
    if (!_formKey.currentState!.validate()) return;

    final rate = double.tryParse(_taxRateController.text.trim()) ?? 0;
    setState(() => _saving = true);
    try {
      final notifier = ref.read(operatingDefaultsProvider.notifier);
      await notifier.setDefaultSalesTaxRate(rate);
      await notifier.setExclusiveBatchLabels(_exclusiveSelected.toList());
      if (!mounted) return;
      ToastUtils.showSuccessToast(context, ref, l10n.operatingDefaultsSaved);
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ToastUtils.showErrorToast(context, ref, l10n.errorOccurred(e.toString()));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final defaults = ref.watch(operatingDefaultsProvider);
    _hydrateFromState(defaults);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.operatingDefaults),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            Text(
              l10n.operatingDefaultsHint,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            FormSectionCard(
              title: l10n.orders,
              icon: Icons.receipt_long_outlined,
              accentColor: AppColors.receivableColor,
              children: [
                LtrNumberField(
                  controller: _taxRateController,
                  decoration: InputDecoration(
                    labelText: l10n.defaultSalesTaxPercent,
                    helperText: l10n.defaultSalesTaxPercentHint,
                    prefixIcon: const Icon(Icons.percent_outlined),
                    suffixText: '%',
                    filled: true,
                  ),
                  validator: (value) {
                    final text = value?.trim() ?? '';
                    if (text.isEmpty) return null;
                    final number = double.tryParse(text);
                    if (number == null || number < 0) {
                      return l10n.invalidNumber;
                    }
                    return null;
                  },
                ),
              ],
            ),
            const SizedBox(height: 16),
            FormSectionCard(
              title: l10n.exclusiveBatchLabelsTitle,
              icon: Icons.lock_outline,
              accentColor: AppColors.warning,
              children: [
                Text(
                  l10n.exclusiveBatchLabelsHint,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  l10n.damagedBatchLabelSystemHint,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.warning,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 12),
                if (_exclusiveSelected.isEmpty)
                  Text(
                    l10n.exclusiveBatchLabelsNoneSelected,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  )
                else
                  Column(
                    children: [
                      for (final label in (_exclusiveSelected.toList()
                        ..sort(
                          (a, b) {
                            final aDamaged =
                                ReturnBatchLabels.isDamagedLabel(a);
                            final bDamaged =
                                ReturnBatchLabels.isDamagedLabel(b);
                            if (aDamaged != bDamaged) {
                              return aDamaged ? -1 : 1;
                            }
                            return a
                                .toLowerCase()
                                .compareTo(b.toLowerCase());
                          },
                        ))) ...[
                        BatchLabelOptionTile(
                          title: label,
                          exclusive: true,
                          emphasizeDamaged:
                              ReturnBatchLabels.isDamagedLabel(label),
                          selected: true,
                          onDelete: ReturnBatchLabels.isDamagedLabel(label)
                              ? null
                              : () => _removeExclusive(label),
                        ),
                        const SizedBox(height: 8),
                      ],
                    ],
                  ),
                const SizedBox(height: 4),
                OutlinedButton.icon(
                  onPressed: _pickExclusiveLabel,
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 14,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(Icons.add),
                  label: Text(l10n.addExclusiveBatchLabel),
                ),
              ],
            ),
            const SizedBox(height: 20),
            GradientButton(
              label: l10n.save,
              icon: Icons.check_rounded,
              isLoading: _saving,
              width: double.infinity,
              gradient: AppColors.getPrimaryGradient(
                AppColors.settingsSectionColor,
              ),
              onPressed: _saving ? null : _save,
            ),
          ],
        ),
      ),
    );
  }
}
