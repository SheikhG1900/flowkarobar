import 'package:flowkarobar/features/transactions/domain/models.dart';
import 'package:flowkarobar/features/businesses/presentation/providers/business_provider.dart';
import 'package:flowkarobar/features/transactions/presentation/providers/transactions_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flowkarobar/features/transactions/presentation/widgets/tag_selection_sheet.dart';
import 'package:flowkarobar/core/database/database.dart';
import 'package:flowkarobar/core/theme/app_colors.dart';
import 'package:flowkarobar/core/utils/toast_utils.dart';
import 'package:flowkarobar/features/transactions/presentation/providers/transaction_service_provider.dart';
import 'package:flowkarobar/shared/widgets/amount_snap_bar.dart';
import 'package:flowkarobar/features/categories/presentation/providers/categories_provider.dart';
import 'package:flowkarobar/features/categories/domain/category_monthly_hint_key.dart';
import 'package:flowkarobar/features/contacts/presentation/providers/contacts_provider.dart';
import 'package:flowkarobar/features/categories/presentation/screens/add_category_screen.dart';
import 'package:flowkarobar/features/contacts/presentation/screens/add_contact_screen.dart';
import 'package:flowkarobar/shared/widgets/gradient_button.dart';
import 'package:flowkarobar/core/services/in_app_review_service.dart';
import 'package:flowkarobar/core/utils/category_helper.dart';
import 'package:flowkarobar/core/utils/date_formatter.dart';
import 'package:flowkarobar/l10n/app_localizations.dart';
import 'package:flowkarobar/shared/providers/currency_provider.dart';
import 'package:flowkarobar/core/utils/icon_helper.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:flowkarobar/shared/widgets/dual_amount_progress_bar.dart';
import 'package:flowkarobar/features/premium/domain/premium_gate.dart';
import 'package:flowkarobar/features/premium/domain/premium_provider.dart';
import 'package:flowkarobar/features/transactions/presentation/widgets/transaction_attachment_section.dart';
import 'package:path/path.dart' as p;
import 'dart:io';
import 'package:flowkarobar/shared/widgets/amount_calculator_sheet.dart';
import 'package:flowkarobar/core/utils/amount_formatter.dart';
import 'package:flowkarobar/features/transactions/presentation/widgets/transaction_details_dialog.dart';
import 'package:flowkarobar/core/utils/tabular_parser.dart';
import 'package:flowkarobar/features/transactions/presentation/widgets/tabular_editor_sheet.dart';
import 'package:flowkarobar/features/accounts/presentation/widgets/account_picker.dart';
import 'package:flowkarobar/shared/widgets/voice_input_button.dart';
import 'add_transaction_screen.dart' show TxMoreOptionsSection;

class EditTransactionScreen extends ConsumerStatefulWidget {
  final Transaction transaction;
  final Category? category;
  final Contact? contact;
  final Account? account;

  const EditTransactionScreen({
    super.key,
    required this.transaction,
    this.category,
    this.contact,
    this.account,
  });

  @override
  ConsumerState<EditTransactionScreen> createState() =>
      _EditTransactionScreenState();
}

class _EditTransactionScreenState extends ConsumerState<EditTransactionScreen> {
  AppLocalizations get l10n => AppLocalizations.of(context)!;
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _descriptionFocusNode = FocusNode();

  String _selectedType = 'EXPENSE';
  DateTime _selectedDate = DateTime.now();
  bool _isLoading = false;

  Category? _selectedCategory;
  Contact? _selectedContact;
  String? _selectedContactUuid;

  bool _isProcessed = true;
  bool _isMoreOptionsExpanded = false;
  Account? _selectedAccount;

  /// `true` → processedDate cleared on save.
  bool get _saveIsPending => !_isProcessed;

  List<AttachmentItem> _attachments = [];
  final List<String> _pendingDeletions = [];
  List<String> _selectedTagUuids = [];

  // Tabular Description fields
  bool _isTabularMode = false;
  List<TabularRow> _tabularRows = [];
  String _tabularSummary = '';

  void _onAmountChanged() => setState(() {});

  @override
  void initState() {
    super.initState();
    _amountController.addListener(_onAmountChanged);
    // Initialize with existing transaction data
    _amountController.text = widget.transaction.amount.toStringAsFixed(2);
    if (TabularParser.isTabular(widget.transaction.description)) {
      final (summary, rows) =
          TabularParser.parse(widget.transaction.description);
      _isTabularMode = true;
      _tabularSummary = summary;
      _tabularRows = rows;
      _descriptionController.text = summary;
    } else {
      _descriptionController.text = widget.transaction.description ?? '';
    }
    _selectedType = widget.transaction.type;
    _selectedDate = widget.transaction.date;
    _selectedCategory = widget.category;
    _selectedContact = widget.contact;
    _selectedContactUuid = widget.transaction.contactUuid;
    _selectedAccount = widget.account;
    _isProcessed = widget.transaction.processedDate != null;

    _loadAttachments();
    _loadTags();
  }

  Future<void> _loadTags() async {
    final txRepo = ref.read(transactionsRepositoryProvider);
    final tags = await txRepo.getTagsForTransaction(widget.transaction.uuid);
    if (mounted) {
      setState(() {
        _selectedTagUuids = tags.map((t) => t.uuid).toList();
      });
    }
  }

  Future<void> _loadAttachments() async {
    final docRepo = ref.read(transactionDocumentsRepositoryProvider);
    final docs = await docRepo.getDocumentsForTransaction(widget.transaction.uuid);
    final docDir = await docRepo.getDocumentsDirectory();
    if (mounted) {
      setState(() {
        _attachments = docs.map<AttachmentItem>((doc) => AttachmentItem(
          uuid: doc.uuid,
          file: File(p.join(docDir.path, doc.fileName)),
          originalName: doc.originalName,
          mimeType: doc.mimeType ?? 'application/octet-stream',
          fileSize: doc.fileSize,
        )).toList();
      });
    }
  }

  @override
  void dispose() {
    _amountController.removeListener(_onAmountChanged);
    _amountController.dispose();
    _descriptionController.dispose();
    _descriptionFocusNode.dispose();
    super.dispose();
  }

  Future<void> _updateTransaction() async {
    final l10n = AppLocalizations.of(context)!;
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final service = ref.read(transactionServiceProvider);
      final amount = double.parse(_amountController.text);
      String? description = _descriptionController.text.isEmpty
          ? null
          : _descriptionController.text;

      if (_isTabularMode && _tabularRows.isNotEmpty) {
        description = TabularParser.serialize(
            _descriptionController.text, _tabularRows);
      }

      await service.updateTransaction(
          transactionUuid: widget.transaction.uuid,
          amount: amount,
          type: _selectedType,
          date: _selectedDate,
          description: description,
          contactUuid: _selectedContactUuid,
          categoryUuid: _selectedCategory?.uuid,
          accountUuid: _selectedAccount?.uuid,
          isPending: _saveIsPending,
        );

        // Update tags
        final txRepo = ref.read(transactionsRepositoryProvider);
        await txRepo.setTransactionTags(widget.transaction.uuid, _selectedTagUuids);

        // Process document deletions and additions
        final docRepo = ref.read(transactionDocumentsRepositoryProvider);
        for (final docUuid in _pendingDeletions) {
          await docRepo.deleteDocument(docUuid);
        }
        for (final att in _attachments) {
          if (att.uuid == null || att.uuid!.isEmpty) {
            await docRepo.addDocument(
              transactionUuid: widget.transaction.uuid,
              file: att.file,
              originalName: att.originalName,
              mimeType: att.mimeType,
            );
          } else if (!_pendingDeletions.contains(att.uuid)) {
            // It's an existing orphan document being linked
            await docRepo.linkExistingDocument(
              documentUuid: att.uuid!,
              transactionUuid: widget.transaction.uuid,
              customName: att.originalName,
            );
          }
        }

      if (mounted) {
        final capturedActiveColor = ref.read(activeBusinessProvider).color;

        Navigator.pop(context, true); // Return true to indicate success

        // Fetch updated transaction details for the toast action
        final repository = ref.read(transactionsRepositoryProvider);
        final transactionWithDetails = await repository
            .getTransactionWithDetailsByUuid(widget.transaction.uuid);

        if (transactionWithDetails != null) {
          ToastUtils.showSuccessToast(
            context,
            ref,
            l10n.transactionUpdated,
            actionLabel: l10n.open,
            onActionPressed: (snackContext) {
              showDialog(
                context: snackContext,
                builder: (dialogContext) => TransactionDetailsDialog(
                  transactionUuid: widget.transaction.uuid,
                ),
              );
            },
            color: capturedActiveColor,
          );
        } else {
          ToastUtils.showSuccessToast(context, ref, l10n.transactionUpdated);
        }
        ref.read(inAppReviewServiceProvider).maybeRequestReview();
      }
    } catch (e) {
      if (mounted) {
        ToastUtils.showErrorToast(
            context, ref, l10n.errorOccurred(e.toString()));
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _selectDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );

    if (picked != null) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  void _showCategoryPicker() {
    final l10n = AppLocalizations.of(context)!;
    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      isScrollControlled: true,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        minChildSize: 0.5,
        maxChildSize: 0.9,
        expand: false,
        builder: (context, scrollController) => Consumer(
          builder: (context, ref, _) {
            final categoriesAsync =
                ref.watch(smartCategoriesProvider(_selectedType));

            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      Text(
                        l10n.selectCategory,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                      TextButton.icon(
                        onPressed: () async {
                          // Navigate to Add Category Screen
                          final newCategory = await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => AddCategoryScreen(
                                initialType: _selectedType,
                              ),
                            ),
                          );

                          if (newCategory != null && newCategory is Category) {
                            setState(() {
                              _selectedCategory = newCategory;
                            });
                            Navigator.pop(context); // Close picker
                          }
                        },
                        icon: const Icon(Icons.add),
                        label: Text(l10n.addNew),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: categoriesAsync.when(
                    data: (categoriesWithUsage) {
                      if (categoriesWithUsage.isEmpty) {
                        return Center(
                          child: Text(l10n.noCategoriesFound),
                        );
                      }

                      return ListView.builder(
                        controller: scrollController,
                        itemCount: categoriesWithUsage.length,
                        itemBuilder: (context, index) {
                          final item = categoriesWithUsage[index];
                          final category = item.category;
                          final color = category.color != null
                              ? Color(int.parse(
                                  category.color!.replaceAll('#', '0xFF')))
                              : (_selectedType == 'EXPENSE'
                                  ? AppColors.expenseColor
                                  : AppColors.incomeColor);

                          return ListTile(
                            leading: Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: color.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                    color: color.withValues(alpha: 0.3)),
                              ),
                              alignment: Alignment.center,
                              child: Icon(
                                category.icon != null
                                    ? IconHelper.getIconData(category.icon)
                                    : Symbols.category,
                                color: color,
                                size: 24,
                              ),
                            ),
                            title: Text(
                                CategoryHelper.getCategoryName(category, l10n)),
                            trailing: _selectedCategory?.uuid == category.uuid
                                ? Icon(Icons.check_circle, color: color)
                                : null,
                            onTap: () {
                              setState(() {
                                _selectedCategory = category;
                              });
                              Navigator.pop(context);
                            },
                          );
                        },
                      );
                    },
                    loading: () =>
                        const Center(child: CircularProgressIndicator()),
                    error: (e, s) =>
                        Center(child: Text(l10n.errorOccurred(e.toString()))),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  void _showContactPicker() {
    final l10n = AppLocalizations.of(context)!;
    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      isScrollControlled: true,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        minChildSize: 0.5,
        maxChildSize: 0.9,
        expand: false,
        builder: (context, scrollController) => Consumer(
          builder: (context, ref, _) {
            final contactsAsync = ref.watch(smartContactsProvider);
            final theme = Theme.of(context);

            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      Text(
                        l10n.selectContact,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                      TextButton.icon(
                        onPressed: () async {
                          final newContact = await Navigator.push<Contact>(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const AddContactScreen()),
                          );
                          if (newContact != null && context.mounted) {
                            setState(() {
                              _selectedContact = newContact;
                              _selectedContactUuid = newContact.uuid;
                            });
                            Navigator.pop(context);
                          }
                        },
                        icon: const Icon(Icons.add),
                        label: Text(l10n.addNew),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: contactsAsync.when(
                    data: (contactsWithUsage) {
                      if (contactsWithUsage.isEmpty) {
                        return Center(
                          child: Text(l10n.noContactsFound),
                        );
                      }
                      return ListView.builder(
                        controller: scrollController,
                        itemCount: contactsWithUsage.length,
                        itemBuilder: (context, index) {
                          final item = contactsWithUsage[index];
                          final contact = item.contact;

                          return ListTile(
                            leading: Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                gradient:
                                    AppColors.getContactGradient(contact.name),
                                shape: BoxShape.circle,
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                contact.name.isNotEmpty
                                    ? contact.name[0].toUpperCase()
                                    : '?',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            title: Text(contact.name),
                            subtitle: contact.phone != null
                                ? Text(contact.phone!)
                                : null,
                            trailing: _selectedContactUuid == contact.uuid
                                ? Icon(Icons.check_circle,
                                    color: theme.colorScheme.primary)
                                : null,
                            onTap: () {
                              setState(() {
                                _selectedContact = contact;
                                _selectedContactUuid = contact.uuid;
                              });
                              Navigator.pop(context);
                            },
                          );
                        },
                      );
                    },
                    loading: () =>
                        const Center(child: CircularProgressIndicator()),
                    error: (e, s) =>
                        Center(child: Text(l10n.errorOccurred(e.toString()))),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final isExpense = _selectedType == 'EXPENSE';
    final currencySymbol = ref.watch(currencySymbolProvider);
    final decimalPlaces = ref.watch(currencyDecimalPlacesProvider);
    final isPremium = ref.watch(premiumProvider).isPremium;
    final isAmountDisabled = isPremium && _isTabularMode;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.editTransaction),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: _EditFabChip(
          label: _isLoading ? l10n.updating : l10n.updateTransaction,
          icon: _isLoading ? null : Icons.check,
          isLoading: _isLoading,
          color: isExpense ? AppColors.expenseColor : AppColors.incomeColor,
          onPressed: _isLoading ? null : _updateTransaction,
        ),
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: isExpense
                ? [
                    AppColors.expenseColor.withValues(alpha: 0.05),
                    Colors.transparent
                  ]
                : [
                    AppColors.incomeColor.withValues(alpha: 0.05),
                    Colors.transparent
                  ],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: Form(
          key: _formKey,
          child: ListView(
            padding: EdgeInsets.only(
              left: 16,
              right: 16,
              top: 16,
              bottom: MediaQuery.of(context).padding.bottom + 16,
            ),
            children: [
              // Amount Input
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: theme.cardColor,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: (isExpense
                              ? AppColors.expenseColor
                              : AppColors.incomeColor)
                          .withValues(alpha: 0.1),
                      blurRadius: 20,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Stack(
                  children: [
                    Column(
                      children: [
                        Text(
                          l10n.howMuch,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _amountController,
                          enabled: !isAmountDisabled,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.displayLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: isAmountDisabled
                                ? theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.5)
                                : isExpense
                                    ? AppColors.expenseColor
                                    : AppColors.incomeColor,
                          ),
                          decoration: InputDecoration(
                            prefixText:
                                Directionality.of(context) == TextDirection.rtl
                                    ? null
                                    : '$currencySymbol ',
                            suffixText:
                                Directionality.of(context) == TextDirection.rtl
                                    ? ' $currencySymbol'
                                    : null,
                            prefixStyle:
                                theme.textTheme.displayMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                            suffixStyle:
                                theme.textTheme.displayMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                            border: InputBorder.none,
                            hintText: '0.00',
                            hintStyle: theme.textTheme.displayLarge?.copyWith(
                              color: Colors.grey.withValues(alpha: 0.3),
                            ),
                          ),
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          inputFormatters: [
                            FilteringTextInputFormatter.allow(
                                RegExp(r'^\d+\.?\d{0,2}')),
                          ],
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return l10n.pleaseEnterValidAmount;
                            }
                            if (double.tryParse(value) == null) {
                              return l10n.pleaseEnterValidAmount;
                            }
                            if (double.parse(value) <= 0) {
                              return l10n.amountGreaterThanZero;
                            }
                            return null;
                          },
                        ),
                        if (!isAmountDisabled)
                          AmountSnapBar(
                            controller: _amountController,
                            currencySymbol: currencySymbol,
                          ),
                      ],
                    ),
                    if (!isAmountDisabled && (double.tryParse(_amountController.text) ?? 0) > 0)
                      Positioned(
                        top: -8,
                        right: 0,
                        child: IconButton(
                          padding: EdgeInsets.zero,
                          constraints:
                              const BoxConstraints(minWidth: 28, minHeight: 28),
                          onPressed: () async {
                            final amount =
                                double.tryParse(_amountController.text) ?? 0.0;
                            await AmountCalculatorSheet.show(
                              context,
                              initialAmount: amount,
                              currencySymbol: currencySymbol,
                              decimalPlaces: decimalPlaces,
                              onDone: (result) {
                                setState(() {
                                  _amountController.text =
                                      result.toStringAsFixed(decimalPlaces);
                                });
                              },
                            );
                          },
                          icon: Icon(
                            Symbols.calculate,
                            size: 20,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                          tooltip: l10n.amountCalculatorButtonTooltip,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Type Selection
              Row(
                children: [
                  Expanded(
                    child: _TypeButton(
                      label: l10n.expense,
                      icon: Icons.arrow_upward_rounded,
                      isSelected: isExpense,
                      gradient: AppColors.expenseGradient,
                      onTap: () {
                              setState(() {
                                _selectedType = 'EXPENSE';
                              });
                            },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _TypeButton(
                      label: l10n.income,
                      icon: Icons.arrow_downward_rounded,
                      isSelected: !isExpense,
                      gradient: AppColors.incomeGradient,
                      onTap: () {
                              setState(() {
                                _selectedType = 'INCOME';
                              });
                            },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Category Selector
              InkWell(
                onTap: _showCategoryPicker,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: _selectedCategory != null
                          ? (isExpense
                              ? AppColors.expenseColor
                              : AppColors.incomeColor)
                          : theme.dividerColor,
                      width: _selectedCategory != null ? 1.5 : 1,
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: _selectedCategory?.color != null
                                  ? Color(int.parse(_selectedCategory!.color!
                                          .replaceAll('#', '0xFF')))
                                      .withValues(alpha: 0.1)
                                  : theme.colorScheme.surfaceContainerHighest,
                              borderRadius: BorderRadius.circular(10),
                              border: _selectedCategory?.color != null
                                  ? Border.all(
                                      color: Color(int.parse(_selectedCategory!
                                              .color!
                                              .replaceAll('#', '0xFF')))
                                          .withValues(alpha: 0.3),
                                    )
                                  : null,
                            ),
                            alignment: Alignment.center,
                            child: Icon(
                              _selectedCategory?.icon != null
                                  ? IconHelper.getIconData(
                                      _selectedCategory!.icon)
                                  : Symbols.category,
                              color: _selectedCategory?.color != null
                                  ? Color(int.parse(_selectedCategory!.color!
                                      .replaceAll('#', '0xFF')))
                                  : null,
                              size: 24,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  l10n.category,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  _selectedCategory != null
                                      ? CategoryHelper.getCategoryName(
                                          _selectedCategory!, l10n)
                                      : l10n.selectCategory,
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: _selectedCategory != null
                                        ? FontWeight.bold
                                        : FontWeight.normal,
                                    color: _selectedCategory != null
                                        ? theme.colorScheme.onSurface
                                        : theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (_selectedCategory != null)
                            IconButton(
                              icon: Icon(Icons.close,
                                  size: 20,
                                  color: _selectedCategory?.color != null
                                      ? Color(int.parse(_selectedCategory!
                                          .color!
                                          .replaceAll('#', '0xFF')))
                                      : theme.colorScheme.primary),
                              onPressed: () {
                                setState(() {
                                  _selectedCategory = null;
                                });
                              },
                            )
                          else
                            const Icon(Icons.arrow_forward_ios, size: 16),
                        ],
                      ),
                      Consumer(
                        builder: (context, ref, _) {
                          final hintAsync = ref.watch(
                            categoryMonthlyBudgetHintProvider(
                              CategoryMonthlyHintKey(
                                _selectedCategory?.uuid,
                                _selectedDate,
                              ),
                            ),
                          );
                          final sym = ref.watch(currencySymbolProvider);
                          final dec = ref.watch(currencyDecimalPlacesProvider);

                          return hintAsync.when(
                            data: (snap) {
                              if (snap == null) {
                                return const SizedBox.shrink();
                              }

                              final isPremium =
                                  ref.watch(premiumProvider).isPremium;
                              final isBudgetLocked = !isPremium &&
                                  (_selectedCategory?.budgetSeq ?? 0) >
                                      PremiumGate.categoryBudgetTotalLimit;

                              if (isBudgetLocked) {
                                return const SizedBox.shrink();
                              }

                              // If no budget is set, only show for premium users
                              if (!snap.hasBudget && !isPremium) {
                                return const SizedBox.shrink();
                              }

                              // If no budget and no consumption, hide even for premium
                              if (!snap.hasBudget && snap.netAmount <= 0) {
                                return const SizedBox.shrink();
                              }

                              final catColor = _selectedCategory?.color != null
                                  ? Color(int.parse(_selectedCategory!.color!
                                      .replaceAll('#', '0xFF')))
                                  : (isExpense
                                      ? AppColors.expenseColor
                                      : AppColors.incomeColor);

                              final monthStr = AppDateFormatter.formatMonth(
                                  snap.period.startDate,
                                  context: context);

                              final currencyAsync = ref.watch(currentCurrencyProvider);
                              final currency = currencyAsync.value;

                              if (currency == null) {
                                return const SizedBox.shrink();
                              }

                              if (!snap.hasBudget) {
                                // Premium feature: show consumption even without budget
                                final consumedStr =
                                    AmountFormatter.formatWithCurrency(
                                  snap.netAmount,
                                  currency,
                                );
                                return Padding(
                                  padding: const EdgeInsets.only(top: 12),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Icon(
                                            isExpense
                                                ? Icons.shopping_cart_outlined
                                                : Icons.account_balance_wallet_outlined,
                                            size: 14,
                                            color: catColor,
                                          ),
                                          const SizedBox(width: 6),
                                          Expanded(
                                            child: Text(
                                              isExpense
                                                  ? '$consumedStr ${l10n.budgetBarUsed.toLowerCase()} ($monthStr)'
                                                  : '$consumedStr ${l10n.budgetBarProgress.toLowerCase()} ($monthStr)',
                                              style: theme.textTheme.bodySmall
                                                  ?.copyWith(
                                                color: theme.colorScheme
                                                    .onSurfaceVariant,
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                );
                              }

                              final rem = snap.remainingOrGap;
                              final remStr = AmountFormatter.formatWithCurrency(
                                rem.abs(),
                                currency,
                              );
                              final budStr = AmountFormatter.formatWithCurrency(
                                snap.budgetAmount!,
                                currency,
                              );
                              final sub = rem >= 0
                                  ? l10n.budgetRemainingOf(remStr, budStr)
                                  : l10n.budgetOverBy(remStr);

                              return Padding(
                                padding: const EdgeInsets.only(top: 12),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    DualAmountProgressBar(
                                      leftLabel: isExpense
                                          ? '${l10n.budgetBarUsed} ($monthStr)'
                                          : '${l10n.budgetBarProgress} ($monthStr)',
                                      leftAmount: snap.netAmount > 0
                                          ? snap.netAmount
                                          : 0.0,
                                      rightLabel: '${l10n.remaining} ($monthStr)',
                                      rightAmount: snap.remainingOrGap > 0
                                          ? snap.remainingOrGap
                                          : 0.0,
                                      currency: currency,
                                      filledColor: snap.progressRatio > 1
                                          ? AppColors.expenseColor
                                          : catColor,
                                      compact: true,
                                    ),
                                  ],
                                ),
                              );
                            },
                            loading: () => const SizedBox.shrink(),
                            error: (_, __) => const SizedBox.shrink(),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Contact Selector
              InkWell(
                onTap: () => _showContactPicker(),
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: _selectedContact != null
                          ? theme.colorScheme.primary
                          : theme.dividerColor,
                      width: _selectedContact != null ? 1.5 : 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          gradient: _selectedContact != null
                              ? AppColors.getContactGradient(
                                  _selectedContact!.name)
                              : null,
                          color: _selectedContact == null
                              ? theme.colorScheme.surfaceContainerHighest
                              : null,
                          shape: BoxShape.circle,
                        ),
                        alignment: Alignment.center,
                        child: _selectedContact != null
                            ? Text(
                                _selectedContact!.name[0].toUpperCase(),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              )
                            : Icon(
                                Icons.person_outline,
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                      ),
                      const SizedBox(width: 16),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.contactOptional,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _selectedContact?.name ?? l10n.selectContact,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: _selectedContact != null
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                              color: _selectedContact != null
                                  ? theme.colorScheme.onSurface
                                  : theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          if (_selectedContact != null &&
                              ref.watch(premiumProvider).isPremium)
                            Consumer(
                              builder: (context, ref, _) {
                                final statsAsync = ref.watch(
                                    contactStatisticsProvider(
                                        _selectedContact!.uuid));
                                return statsAsync.when(
                                  data: (stats) {
                                    final balance = stats.netBalance;
                                    if (balance == 0)
                                      return const SizedBox.shrink();
                                    final isReceivable = balance > 0;
                                    final color = isReceivable
                                        ? AppColors.receivableColor
                                        : AppColors.payableColor;
                                    final currencyAsync = ref.watch(currentCurrencyProvider);
                                    final currency = currencyAsync.value;

                                    if (currency == null) {
                                      return const SizedBox.shrink();
                                    }

                                    return Padding(
                                      padding: const EdgeInsets.only(top: 4),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            isReceivable
                                                ? Icons.call_received
                                                : Icons.call_made,
                                            size: 12,
                                            color: color,
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            '${isReceivable ? l10n.receivable : l10n.payable}: ${AmountFormatter.formatWithCurrency(balance.abs(), currency, Directionality.of(context) == TextDirection.rtl)}',
                                            style: theme.textTheme.bodySmall
                                                ?.copyWith(
                                              color: color,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                  },
                                  loading: () => const SizedBox.shrink(),
                                  error: (_, __) => const SizedBox.shrink(),
                                );
                              },
                            ),
                        ],
                      ),
                      if (_selectedContact != null) ...[
                        const Spacer(),
                        IconButton(
                          icon: const Icon(Icons.close, size: 20),
                          onPressed: () {
                            setState(() {
                              _selectedContact = null;
                              _selectedContactUuid = null;
                            });
                          },
                        ),
                      ] else ...[
                        const Spacer(),
                        const Icon(Icons.arrow_forward_ios, size: 16),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Account picker (create account from sheet when none exist)
              AccountPickerField(
                selectedAccount: _selectedAccount,
                excludeCreditCard: _selectedType == 'INCOME' &&
                    _selectedCategory?.uuid != 'default_cat_refund',
                onChanged: (acc) => setState(() => _selectedAccount = acc),
              ),
              const SizedBox(height: 16),

              // Description
              TextFormField(
                controller: _descriptionController,
                focusNode: _descriptionFocusNode,
                decoration: InputDecoration(
                  labelText: l10n.description,
                  hintText: l10n.descriptionHint,
                  prefixIcon: const Icon(Icons.notes_outlined),
                  suffixIcon: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (ref.watch(premiumProvider).isPremium)
                        IconButton(
                          icon: Icon(
                            _isTabularMode
                                ? Icons.table_chart
                                : Icons.table_chart_outlined,
                            color: _isTabularMode
                                ? theme.colorScheme.primary
                                : null,
                          ),
                          onPressed: () {
                            final currentAmount = double.tryParse(_amountController.text) ?? 0.0;
                            TabularEditorSheet.show(
                              context,
                              initialRows: _tabularRows.isEmpty && currentAmount > 0
                                  ? [
                                      TabularRow(
                                        date: _selectedDate,
                                        quantity: 1.0,
                                        unitAmount: currentAmount,
                                        description: '',
                                      )
                                    ]
                                  : _tabularRows,
                              currencySymbol: currencySymbol,
                              decimalPlaces: decimalPlaces,
                              currentTransactionAmount:
                                  double.tryParse(_amountController.text) ??
                                      0.0,
                              onSave: (rows, updateAmount) {
                                setState(() {
                                  _tabularRows = rows;
                                  _isTabularMode = rows.isNotEmpty;
                                  if (updateAmount) {
                                    final total = rows.fold(0.0,
                                        (sum, row) => sum + row.totalAmount);
                                    _amountController.text =
                                        total.toStringAsFixed(decimalPlaces);
                                  }
                                });
                              },
                            );
                          },
                          tooltip: _isTabularMode
                              ? 'Edit Itemized Details'
                              : 'Add Itemized Details',
                        ),
                      VoiceInputButton(
                        controller: _descriptionController,
                        focusNode: _descriptionFocusNode,
                      ),
                    ],
                  ),
                ),
                maxLines: 2,
                textCapitalization: TextCapitalization.sentences,
              ),
              if (_isTabularMode)
                Padding(
                  padding: const EdgeInsets.only(top: 8, left: 12),
                  child: Row(
                    children: [
                      Icon(Icons.check_circle,
                          size: 14, color: theme.colorScheme.primary),
                      const SizedBox(width: 6),
                      Text(
                        '${_tabularRows.length} item(s) added',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 16),

              // Tags Selector (first-class citizen)
              TransactionTagsSelector(
                selectedTagUuids: _selectedTagUuids,
                onChanged: (tags) => setState(() => _selectedTagUuids = tags),
              ),
              const SizedBox(height: 16),

              // Date Selector
              InkWell(
                onTap: _selectDate,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: theme.dividerColor),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          gradient: AppColors.getSecondaryGradient(
                              theme.colorScheme.primary),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.calendar_today,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.date,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${_selectedDate.day}/${_selectedDate.month}/${_selectedDate.year}',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      const Spacer(),
                      const Icon(Icons.arrow_forward_ios, size: 16),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Advanced: immediate vs deferred payment
              TxMoreOptionsSection(
                isExpanded: _isMoreOptionsExpanded,
                onToggle: () => setState(
                    () => _isMoreOptionsExpanded = !_isMoreOptionsExpanded),
                selectedType: _selectedType,
                isProcessed: _isProcessed,
                onProcessedChange: (processed) {
                  setState(() => _isProcessed = processed);
                },
              ),

              const SizedBox(height: 16),
              TransactionAttachmentSection(
                attachments: _attachments,
                showEditWarning: true,
                onAddMultiple: (items) {
                  setState(() {
                    _attachments.addAll(items);
                  });
                },
                onDelete: (index) {
                  setState(() {
                    final item = _attachments[index];
                    if (item.uuid != null) {
                      _pendingDeletions.add(item.uuid!);
                    }
                    _attachments.removeAt(index);
                  });
                },
              ),

              const SizedBox(height: 100),
            ],
          ),
        ),
      ),
    );
  }
}

/// Type Selection Button
class _TypeButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isSelected;
  final Gradient gradient;
  final VoidCallback onTap;

  const _TypeButton({
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.gradient,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
        decoration: BoxDecoration(
          gradient: isSelected ? gradient : null,
          color: isSelected ? null : theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? Colors.transparent : theme.dividerColor,
            width: 1.5,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: gradient.colors.first.withValues(alpha: 0.3),
                    blurRadius: 12,
                    offset: const Offset(0, 6),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              color: isSelected
                  ? Colors.white
                  : theme.colorScheme.onSurfaceVariant,
              size: 20,
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: theme.textTheme.titleSmall?.copyWith(
                color: isSelected ? Colors.white : theme.colorScheme.onSurface,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EditFabChip extends StatelessWidget {
  final String label;
  final IconData? icon;
  final Color color;
  final VoidCallback? onPressed;
  final bool isLoading;

  const _EditFabChip({
    required this.label,
    required this.color,
    required this.onPressed,
    this.icon,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    final disabled = onPressed == null && !isLoading;
    final effectiveColor = disabled ? color.withValues(alpha: 0.5) : color;

    return Material(
      elevation: disabled ? 0 : 4,
      borderRadius: BorderRadius.circular(24),
      color: effectiveColor,
      shadowColor: color.withValues(alpha: 0.4),
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onPressed,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isLoading)
                const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                      color: Colors.white, strokeWidth: 2),
                )
              else if (icon != null)
                Icon(icon, color: Colors.white, size: 18),
              if (isLoading || icon != null) const SizedBox(width: 8),
              Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
