import 'package:drift/drift.dart' as drift;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import 'package:flowkarobar/core/database/database.dart';
import 'package:flowkarobar/core/theme/app_colors.dart';
import 'package:flowkarobar/core/utils/amount_formatter.dart';
import 'package:flowkarobar/core/utils/toast_utils.dart';
import 'package:flowkarobar/features/inventory/presentation/providers/inventory_provider.dart';
import 'package:flowkarobar/features/orders/presentation/widgets/order_entity_pickers.dart';
import 'package:flowkarobar/features/production/domain/production_models.dart';
import 'package:flowkarobar/features/production/presentation/providers/production_provider.dart';
import 'package:flowkarobar/l10n/app_localizations.dart';
import 'package:flowkarobar/shared/providers/currency_provider.dart';
import 'package:flowkarobar/features/settings/presentation/providers/settings_provider.dart';
import 'package:flowkarobar/shared/widgets/batch_label_widgets.dart';
import 'package:flowkarobar/shared/widgets/form_section_card.dart';
import 'package:flowkarobar/shared/widgets/gradient_button.dart';

final _decimalFormatters = [
  FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*')),
];

double _parse(TextEditingController c) =>
    double.tryParse(c.text.trim()) ?? 0;

class _RInput {
  String? lineUuid;
  Product product;
  final TextEditingController qty;
  String consumeMode;
  String? batchLabel;

  _RInput({
    required this.product,
    double quantity = 1,
    this.lineUuid,
  })  : qty = TextEditingController(
          text: AmountFormatter.formatQuantity(quantity),
        ),
        consumeMode = ProductionConsumeMode.auto;

  void dispose() => qty.dispose();
}

class _ROutput {
  String? lineUuid;
  Product product;
  final TextEditingController qty;
  final TextEditingController weight;

  _ROutput({
    required this.product,
    double quantity = 1,
    double costWeight = 1,
    this.lineUuid,
  })  : qty = TextEditingController(
          text: AmountFormatter.formatQuantity(quantity),
        ),
        weight = TextEditingController(
          text: AmountFormatter.formatQuantity(costWeight),
        );

  void dispose() {
    qty.dispose();
    weight.dispose();
  }
}

class _RCharge {
  String? lineUuid;
  final TextEditingController description;
  final TextEditingController amount;

  _RCharge({
    String desc = '',
    double amountValue = 0,
    this.lineUuid,
  })  : description = TextEditingController(text: desc),
        amount = TextEditingController(
          text: amountValue <= 0
              ? ''
              : AmountFormatter.formatQuantity(amountValue),
        );

  void dispose() {
    description.dispose();
    amount.dispose();
  }
}

class AddRecipeScreen extends ConsumerStatefulWidget {
  final String? existingUuid;

  const AddRecipeScreen({super.key, this.existingUuid});

  @override
  ConsumerState<AddRecipeScreen> createState() => _AddRecipeScreenState();
}

class _AddRecipeScreenState extends ConsumerState<AddRecipeScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _notes = TextEditingController();
  final _inputs = <_RInput>[];
  final _outputs = <_ROutput>[];
  final _charges = <_RCharge>[];
  bool _saving = false;
  bool _loading = false;

  bool get _isEditing => widget.existingUuid != null;

  @override
  void initState() {
    super.initState();
    if (_isEditing) {
      _loading = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => _load());
    }
  }

  Future<void> _load() async {
    final repo = ref.read(recipeRepositoryProvider);
    final inv = ref.read(inventoryRepositoryProvider);
    final recipe = await repo.getRecipe(widget.existingUuid!);
    if (recipe == null || !mounted) {
      if (mounted) {
        setState(() => _loading = false);
        Navigator.pop(context);
      }
      return;
    }

    final inputs = await repo.getInputs(recipe.uuid);
    final outputs = await repo.getOutputs(recipe.uuid);
    final charges = await repo.getCharges(recipe.uuid);

    _name.text = recipe.name;
    _notes.text = recipe.notes ?? '';

    for (final i in inputs) {
      final p = await inv.getProduct(i.productUuid);
      if (p == null) continue;
      final line = _RInput(
        product: p,
        quantity: i.quantity,
        lineUuid: i.uuid,
      );
      line.consumeMode = ProductionConsumeMode.all.contains(i.consumeMode)
          ? i.consumeMode
          : ProductionConsumeMode.auto;
      final batch = i.batchLabel?.trim();
      line.batchLabel =
          line.consumeMode == ProductionConsumeMode.batch &&
                  batch != null &&
                  batch.isNotEmpty
              ? batch
              : null;
      _inputs.add(line);
    }
    for (final o in outputs) {
      final p = await inv.getProduct(o.productUuid);
      if (p == null) continue;
      _outputs.add(
        _ROutput(
          product: p,
          quantity: o.quantity,
          costWeight: o.costWeight,
          lineUuid: o.uuid,
        ),
      );
    }
    for (final c in charges) {
      _charges.add(
        _RCharge(
          desc: c.description,
          amountValue: c.amount,
          lineUuid: c.uuid,
        ),
      );
    }
    if (mounted) setState(() => _loading = false);
  }

  @override
  void dispose() {
    _name.dispose();
    _notes.dispose();
    for (final i in _inputs) {
      i.dispose();
    }
    for (final o in _outputs) {
      o.dispose();
    }
    for (final c in _charges) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickProduct({required bool forInput}) async {
    final result = await showOrderProductPicker(context: context, ref: ref);
    final product = result?.value;
    if (product == null || !mounted) return;
    if (product.isService) {
      ToastUtils.showErrorToast(
        context,
        ref,
        AppLocalizations.of(context)!.isServiceProduct,
      );
      return;
    }
    setState(() {
      if (forInput) {
        _inputs.add(_RInput(product: product));
      } else {
        _outputs.add(_ROutput(product: product));
      }
    });
  }

  Future<void> _pickBatch(_RInput line) async {
    final l10n = AppLocalizations.of(context)!;
    final batches = await ref
        .read(inventoryRepositoryProvider)
        .openBatchLabels(line.product.uuid);
    if (!mounted) return;
    if (batches.isEmpty) {
      ToastUtils.showErrorToast(context, ref, l10n.noOpenLots);
      return;
    }
    final exclusive =
        ref.read(operatingDefaultsProvider).exclusiveBatchLabels;
    final picked = await showBatchLabelPickerSheet(
      context: context,
      labels: batches,
      exclusiveLabels: exclusive,
    );
    if (picked == null) return;
    setState(() {
      line.batchLabel = picked;
      line.consumeMode = ProductionConsumeMode.batch;
    });
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context)!;
    if (!_formKey.currentState!.validate()) return;
    if (_name.text.trim().isEmpty) {
      ToastUtils.showErrorToast(context, ref, l10n.fieldRequired);
      return;
    }
    if (_inputs.isEmpty) {
      ToastUtils.showErrorToast(context, ref, l10n.atLeastOneInput);
      return;
    }
    if (_outputs.isEmpty) {
      ToastUtils.showErrorToast(context, ref, l10n.atLeastOneOutput);
      return;
    }
    for (final i in _inputs) {
      if (i.consumeMode == ProductionConsumeMode.batch &&
          (i.batchLabel == null || i.batchLabel!.trim().isEmpty)) {
        ToastUtils.showErrorToast(context, ref, l10n.selectBatch);
        return;
      }
    }

    setState(() => _saving = true);
    try {
      final repo = ref.read(recipeRepositoryProvider);
      final inputRows = _inputs
          .map(
            (i) => RecipeInputsCompanion.insert(
              uuid: i.lineUuid ?? const Uuid().v4(),
              recipeUuid: '',
              productUuid: i.product.uuid,
              productNameSnapshot: i.product.name,
              quantity: _parse(i.qty),
              consumeMode: drift.Value(i.consumeMode),
              batchLabel: drift.Value(
                i.consumeMode == ProductionConsumeMode.batch
                    ? i.batchLabel
                    : null,
              ),
              unit: drift.Value(i.product.unit),
            ),
          )
          .toList();
      final outputRows = _outputs
          .map(
            (o) => RecipeOutputsCompanion.insert(
              uuid: o.lineUuid ?? const Uuid().v4(),
              recipeUuid: '',
              productUuid: o.product.uuid,
              productNameSnapshot: o.product.name,
              quantity: _parse(o.qty),
              costWeight: drift.Value(
                _parse(o.weight) <= 0 ? 1.0 : _parse(o.weight),
              ),
              unit: drift.Value(o.product.unit),
            ),
          )
          .toList();
      final chargeRows = _charges
          .where((c) => c.description.text.trim().isNotEmpty)
          .map(
            (c) => RecipeChargesCompanion.insert(
              uuid: c.lineUuid ?? const Uuid().v4(),
              recipeUuid: '',
              description: c.description.text.trim(),
              amount: drift.Value(_parse(c.amount)),
            ),
          )
          .toList();

      final notes = _notes.text.trim();
      if (_isEditing) {
        await repo.updateRecipe(
          recipeUuid: widget.existingUuid!,
          name: _name.text.trim(),
          notes: notes.isEmpty ? null : notes,
          inputs: inputRows,
          outputs: outputRows,
          charges: chargeRows,
        );
      } else {
        await repo.createRecipe(
          name: _name.text.trim(),
          notes: notes.isEmpty ? null : notes,
          inputs: inputRows,
          outputs: outputRows,
          charges: chargeRows,
        );
      }
      if (!mounted) return;
      ToastUtils.showSuccessToast(context, ref, l10n.recipeSaved);
      Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ToastUtils.showErrorToast(
            context, ref, l10n.errorOccurred(e.toString()));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final affix = AmountFormatter.currencyAffix(
      ref.watch(currencySymbolProvider),
      isRtl: isRtl,
    );
    final accent = AppColors.info;

    if (_loading) {
      return Scaffold(
        appBar: AppBar(
          title: Text(_isEditing ? l10n.editRecipe : l10n.newRecipe),
        ),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? l10n.editRecipe : l10n.newRecipe),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: GradientButton(
            label: l10n.save,
            isLoading: _saving,
            width: double.infinity,
            gradient: AppColors.getPrimaryGradient(accent),
            onPressed: _saving ? null : _save,
          ),
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            FormSectionCard(
              title: l10n.sectionDetails,
              icon: Icons.menu_book_outlined,
              accentColor: accent,
              children: [
                TextFormField(
                  controller: _name,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    labelText: l10n.recipeName,
                    filled: true,
                  ),
                  validator: (v) =>
                      v == null || v.trim().isEmpty ? l10n.fieldRequired : null,
                ),
                TextFormField(
                  controller: _notes,
                  maxLines: 2,
                  decoration: InputDecoration(
                    labelText: l10n.notesLabel,
                    filled: true,
                  ),
                ),
              ],
            ),
            FormSectionCard(
              title: l10n.sectionInputs,
              icon: Icons.input_rounded,
              accentColor: AppColors.expenseColor,
              trailing: TextButton.icon(
                onPressed: () => _pickProduct(forInput: true),
                icon: const Icon(Icons.add, size: 18),
                label: Text(l10n.addInput),
              ),
              children: [
                if (_inputs.isEmpty)
                  Text(
                    l10n.atLeastOneInput,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                for (var i = 0; i < _inputs.length; i++) ...[
                  if (i > 0) const Divider(height: 20),
                  _inputCard(_inputs[i], l10n, theme),
                ],
              ],
            ),
            FormSectionCard(
              title: l10n.sectionCharges,
              icon: Icons.payments_outlined,
              accentColor: AppColors.payableColor,
              trailing: TextButton.icon(
                onPressed: () => setState(() => _charges.add(_RCharge())),
                icon: const Icon(Icons.add, size: 18),
                label: Text(l10n.addCharge),
              ),
              children: [
                for (var i = 0; i < _charges.length; i++) ...[
                  if (i > 0) const SizedBox(height: 10),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 3,
                        child: TextFormField(
                          controller: _charges[i].description,
                          decoration: InputDecoration(
                            labelText: l10n.chargeDescription,
                            filled: true,
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        flex: 2,
                        child: TextFormField(
                          controller: _charges[i].amount,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          inputFormatters: _decimalFormatters,
                          decoration: InputDecoration(
                            labelText: l10n.amount,
                            prefixText: affix.prefixText,
                            suffixText: affix.suffixText,
                            filled: true,
                            isDense: true,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () =>
                            setState(() => _charges.removeAt(i).dispose()),
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                ],
              ],
            ),
            FormSectionCard(
              title: l10n.sectionOutputs,
              icon: Icons.output_rounded,
              accentColor: AppColors.incomeColor,
              trailing: TextButton.icon(
                onPressed: () => _pickProduct(forInput: false),
                icon: const Icon(Icons.add, size: 18),
                label: Text(l10n.addOutput),
              ),
              children: [
                if (_outputs.isEmpty)
                  Text(
                    l10n.atLeastOneOutput,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                for (var i = 0; i < _outputs.length; i++) ...[
                  if (i > 0) const Divider(height: 20),
                  _outputCard(_outputs[i], l10n),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _inputCard(_RInput line, AppLocalizations l10n, ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                line.product.name,
                style: theme.textTheme.titleSmall
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
            IconButton(
              onPressed: () => setState(() {
                _inputs.remove(line);
                line.dispose();
              }),
              icon: const Icon(Icons.close),
            ),
          ],
        ),
        TextFormField(
          controller: line.qty,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: _decimalFormatters,
          decoration: InputDecoration(
            labelText: l10n.plannedQty,
            suffixText: line.product.unit,
            filled: true,
            isDense: true,
          ),
          validator: (v) {
            final n = double.tryParse(v?.trim() ?? '');
            if (n == null || n <= 0) return l10n.pleaseEnterValidNumber;
            return null;
          },
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: [
            ChoiceChip(
              label: Text(l10n.consumeModeAuto),
              selected: line.consumeMode == ProductionConsumeMode.auto,
              onSelected: (_) => setState(() {
                line.consumeMode = ProductionConsumeMode.auto;
                line.batchLabel = null;
              }),
            ),
            ChoiceChip(
              label: ExclusiveAwareBatchLabel(
                text: line.batchLabel == null || line.batchLabel!.isEmpty
                    ? l10n.consumeModeBatch
                    : '${l10n.consumeModeBatch}: ${line.batchLabel}',
                exclusive: line.consumeMode == ProductionConsumeMode.batch &&
                    isExclusiveBatchLabel(
                      line.batchLabel,
                      ref.watch(operatingDefaultsProvider)
                          .exclusiveBatchLabelKeys,
                    ),
              ),
              selected: line.consumeMode == ProductionConsumeMode.batch,
              onSelected: (_) => _pickBatch(line),
            ),
          ],
        ),
      ],
    );
  }

  Widget _outputCard(_ROutput line, AppLocalizations l10n) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                line.product.name,
                style: Theme.of(context)
                    .textTheme
                    .titleSmall
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
            IconButton(
              onPressed: () => setState(() {
                _outputs.remove(line);
                line.dispose();
              }),
              icon: const Icon(Icons.close),
            ),
          ],
        ),
        Row(
          children: [
            Expanded(
              child: TextFormField(
                controller: line.qty,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: _decimalFormatters,
                decoration: InputDecoration(
                  labelText: l10n.plannedQty,
                  suffixText: line.product.unit,
                  filled: true,
                  isDense: true,
                ),
                validator: (v) {
                  final n = double.tryParse(v?.trim() ?? '');
                  if (n == null || n <= 0) return l10n.pleaseEnterValidNumber;
                  return null;
                },
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TextFormField(
                controller: line.weight,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: _decimalFormatters,
                decoration: InputDecoration(
                  labelText: l10n.costWeight,
                  filled: true,
                  isDense: true,
                  suffixIcon: Tooltip(
                    message: l10n.costWeightHint,
                    child: Icon(
                      Icons.info_outline,
                      size: 18,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
