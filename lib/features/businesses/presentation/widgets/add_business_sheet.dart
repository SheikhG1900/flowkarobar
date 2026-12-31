import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flowkarobar/features/businesses/domain/models/business.dart';
import 'package:flowkarobar/features/businesses/presentation/providers/business_provider.dart';
import 'package:flowkarobar/core/theme/app_colors.dart';
import 'package:flowkarobar/features/businesses/domain/business_color_palette.dart';
import 'package:flowkarobar/core/utils/toast_utils.dart';
import 'package:flowkarobar/features/premium/domain/premium_gate.dart';
import 'package:flowkarobar/features/premium/domain/premium_provider.dart';
import 'package:flowkarobar/shared/widgets/gradient_button.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:flowkarobar/l10n/app_localizations.dart';

class AddBusinessSheet extends ConsumerStatefulWidget {
  final Business? business;

  const AddBusinessSheet({super.key, this.business});

  @override
  ConsumerState<AddBusinessSheet> createState() => _AddBusinessSheetState();
}

class _AddBusinessSheetState extends ConsumerState<AddBusinessSheet> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late String _selectedColor;
  late String _selectedIcon;
  bool _isLoading = false;

  final List<IconData> _businessIcons = [
    Symbols.business_center,
    Symbols.account_balance_wallet,
    Symbols.flight,
    Symbols.home,
    Symbols.shopping_cart,
    Symbols.restaurant,
    Symbols.directions_car,
    Symbols.work,
    Symbols.school,
    Symbols.medical_services,
    Symbols.sports_esports,
    Symbols.payments,
    Symbols.savings,
    Symbols.water_drop,
    Symbols.construction,
    Symbols.celebration,
    Symbols.apartment,
    Symbols.card_giftcard,
    Symbols.pets,
    Symbols.fitness_center,
  ];

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.business?.name ?? '');
    _selectedColor =
        widget.business?.colorCode ?? BusinessColorPalette.variants[0][0];

    String initialIcon = widget.business?.iconCodePoint ??
        Symbols.business_center.codePoint.toString();
    if (initialIcon == 'business_center' || initialIcon == 'water_drop') {
      initialIcon = Symbols.business_center.codePoint.toString();
    }
    _selectedIcon = initialIcon;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final isDark = theme.brightness == Brightness.dark;
    final isEdit = widget.business != null;
    final isPremium = ref.watch(premiumProvider).isPremium;
    final usedCount = ref.watch(businessesProvider).length;
    final limit = PremiumGate.cashbookTotalLimit;
    final canAdd = isPremium || usedCount < limit;

    return Container(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom +
            MediaQuery.of(context).padding.bottom +
            20,
      ),
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    isEdit ? l10n.editCashbook : l10n.newCashbook,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              if (!isEdit && !canAdd)
                Container(
                  padding: const EdgeInsets.all(12),
                  margin: const EdgeInsets.only(bottom: 20),
                  decoration: BoxDecoration(
                    color: AppColors.warning.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                        color: AppColors.warning.withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.lock,
                          size: 20, color: AppColors.warning),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          l10n.freeLimitReached,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: AppColors.warning,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              TextFormField(
                controller: _nameController,
                decoration: InputDecoration(
                  labelText: l10n.cashbookName,
                  hintText: l10n.cashbookNameHint,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  prefixIcon: const Icon(Icons.book_outlined),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return l10n.pleaseEnterName;
                  }
                  return null;
                },
                autofocus: !isEdit,
                textCapitalization: TextCapitalization.words,
                enabled: isEdit || canAdd,
              ),
              const SizedBox(height: 24),
              Text(l10n.selectIcon, style: theme.textTheme.titleMedium),
              const SizedBox(height: 12),
              SizedBox(
                height: 100,
                child: GridView.builder(
                  scrollDirection: Axis.horizontal,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 8,
                  ),
                  itemCount: _businessIcons.length,
                  itemBuilder: (context, index) {
                    final iconData = _businessIcons[index];
                    final iconCode = iconData.codePoint.toString();
                    final isSelected = _selectedIcon == iconCode;
                    final color = Color(
                        int.parse(_selectedColor.replaceAll('#', '0xFF')));
                    return InkWell(
                      onTap: (isEdit || canAdd)
                          ? () => setState(() => _selectedIcon = iconCode)
                          : null,
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        decoration: BoxDecoration(
                          color: isSelected
                              ? color.withValues(alpha: 0.15)
                              : theme.colorScheme.surfaceContainerHighest
                                  .withValues(alpha: 0.3),
                          border: Border.all(
                            color: isSelected ? color : Colors.transparent,
                            width: 2,
                          ),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          iconData,
                          color: isSelected
                              ? color
                              : theme.iconTheme.color?.withValues(alpha: 0.5),
                          size: 24,
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 24),
              Text(l10n.selectColor, style: theme.textTheme.titleMedium),
              const SizedBox(height: 12),
              SizedBox(
                height: 210,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: BusinessColorPalette.variants.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(width: 16),
                  itemBuilder: (context, index) {
                    final variants = BusinessColorPalette.variants[index];
                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      children: variants.map((colorHex) {
                        final color = BusinessColorPalette.parse(colorHex);
                        final isSelected = BusinessColorPalette.sameHex(
                          _selectedColor,
                          colorHex,
                        );
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: InkWell(
                            onTap: (isEdit || canAdd)
                                ? () =>
                                    setState(() => _selectedColor = colorHex)
                                : null,
                            borderRadius: BorderRadius.circular(25),
                            child: Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: color,
                                shape: BoxShape.circle,
                                border: isSelected
                                    ? Border.all(
                                        color: isDark
                                            ? Colors.white
                                            : Colors.black,
                                        width: 3,
                                      )
                                    : null,
                                boxShadow: isSelected
                                    ? [
                                        BoxShadow(
                                          color: color.withValues(alpha: 0.4),
                                          blurRadius: 8,
                                          spreadRadius: 2,
                                        )
                                      ]
                                    : null,
                              ),
                              child: isSelected
                                  ? Icon(Icons.check,
                                      size: 24,
                                      color: color.computeLuminance() > 0.5
                                          ? Colors.black
                                          : Colors.white)
                                  : null,
                            ),
                          ),
                        );
                      }).toList(),
                    );
                  },
                ),
              ),
              const SizedBox(height: 32),
              if (!isEdit && !canAdd)
                GradientButton(
                  onPressed: () {
                    Navigator.pop(context);
                    PremiumGate.showPremiumDialog(context);
                  },
                  icon: Icons.star,
                  label: l10n.upgradeToPremium,
                )
              else
                GradientButton(
                  onPressed: _save,
                  isLoading: _isLoading,
                  label: isEdit ? l10n.updateCashbook : l10n.createCashbook,
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context)!;
    if (_formKey.currentState!.validate()) {
      setState(() => _isLoading = true);
      try {
        if (widget.business != null) {
          await ref.read(businessesProvider.notifier).updateBusiness(
                widget.business!.copyWith(
                  name: _nameController.text.trim(),
                  colorCode: _selectedColor,
                  iconCodePoint: _selectedIcon,
                ),
              );
          if (mounted) {
            ToastUtils.showSuccessToast(context, ref, l10n.cashbookUpdated);
            Navigator.pop(context);
          }
        } else {
          await ref.read(businessesProvider.notifier).addBusiness(
                name: _nameController.text.trim(),
                colorCode: _selectedColor,
                iconCodePoint: _selectedIcon,
              );
          if (mounted) {
            ToastUtils.showSuccessToast(context, ref, l10n.cashbookCreated);
            Navigator.pop(context);
          }
        }
      } catch (e) {
        if (mounted) {
          ToastUtils.showErrorToast(
              context, ref, l10n.errorOccurred(e.toString()));
        }
      } finally {
        if (mounted) {
          setState(() => _isLoading = false);
        }
      }
    }
  }
}
