import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:flowkarobar/core/services/in_app_review_service.dart';
import 'package:flowkarobar/core/utils/category_helper.dart';
import 'package:flowkarobar/core/utils/localization_helper.dart';
import 'package:flowkarobar/features/settings/presentation/providers/settings_provider.dart';
import 'package:flutter/material.dart' hide Category;
import 'package:flutter/services.dart';
import 'package:flowkarobar/features/transactions/presentation/widgets/tag_selection_sheet.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drift/drift.dart' as drift;
import 'package:flowkarobar/core/database/database.dart';
import 'package:flowkarobar/core/theme/app_colors.dart';
import 'package:flowkarobar/core/utils/toast_utils.dart';
import 'package:flowkarobar/features/businesses/presentation/providers/business_provider.dart';
import 'package:flowkarobar/core/utils/amount_formatter.dart';
import 'package:flowkarobar/core/utils/date_formatter.dart';
import 'package:flowkarobar/core/utils/tabular_parser.dart';
import 'package:flowkarobar/features/transactions/presentation/widgets/tabular_editor_sheet.dart';
import 'package:flowkarobar/features/transactions/presentation/providers/transaction_service_provider.dart';
import 'package:flowkarobar/features/transactions/presentation/providers/transactions_provider.dart';
import 'package:flowkarobar/features/transactions/presentation/widgets/transaction_details_dialog.dart';
import 'package:flowkarobar/features/categories/presentation/providers/categories_provider.dart';
import 'package:flowkarobar/features/categories/domain/category_monthly_hint_key.dart';
import 'package:flowkarobar/features/contacts/presentation/providers/contacts_provider.dart';
import 'package:flowkarobar/features/categories/presentation/screens/add_category_screen.dart';
import 'package:flowkarobar/features/contacts/presentation/screens/add_contact_screen.dart';
import 'package:flowkarobar/shared/widgets/gradient_button.dart';
import 'package:flowkarobar/shared/widgets/amount_snap_bar.dart';
import 'package:flowkarobar/l10n/app_localizations.dart';
import 'package:flowkarobar/features/premium/domain/premium_provider.dart';
import 'package:flowkarobar/features/premium/domain/premium_gate.dart';
import 'package:flowkarobar/shared/widgets/limit_countdown_badge.dart';
import 'package:flowkarobar/shared/providers/currency_provider.dart';
import 'package:flowkarobar/core/utils/icon_helper.dart';
import 'package:flowkarobar/shared/widgets/dual_amount_progress_bar.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:flowkarobar/features/transactions/presentation/widgets/transaction_scenario_picker.dart';
import 'package:flowkarobar/features/transactions/presentation/widgets/transaction_attachment_section.dart';
import 'package:flowkarobar/shared/widgets/amount_calculator_sheet.dart';
import 'package:flowkarobar/features/accounts/presentation/providers/accounts_provider.dart';
import 'package:flowkarobar/features/accounts/presentation/widgets/account_picker.dart';
import 'package:flowkarobar/shared/widgets/voice_input_button.dart';

class AddTransactionScreen extends ConsumerStatefulWidget {
  final double? initialAmount;
  final DateTime? initialDate;
  final String? initialDescription;
  final String? initialType;
  final String? initialRelationship;
  final String? initialCategoryName;
  final String? initialCategoryColor;
  final String? initialCategoryIcon;
  final String? initialCategoryUuid;
  final String? initialContactName;
  final String? initialContactPhone;
  final String? initialContactUuid;
  final String? initialExternalLinkId;
  final String? initialAccountUuid;
  final DateTime? initialDueDate;
  final String? initialImagePath;
  final bool startTour;

  const AddTransactionScreen({
    super.key,
    this.initialAmount,
    this.initialDate,
    this.initialDescription,
    this.initialType,
    this.initialRelationship,
    this.initialCategoryName,
    this.initialCategoryColor,
    this.initialCategoryIcon,
    this.initialCategoryUuid,
    this.initialContactName,
    this.initialContactPhone,
    this.initialContactUuid,
    this.initialExternalLinkId,
    this.initialAccountUuid,
    this.initialDueDate,
    this.initialImagePath,
    this.startTour = false,
  });

  @override
  ConsumerState<AddTransactionScreen> createState() =>
      _AddTransactionScreenState();
}

class _AddTransactionScreenState extends ConsumerState<AddTransactionScreen> {
  AppLocalizations get l10n => AppLocalizations.of(context)!;
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _amountFocusNode = FocusNode();
  final _descriptionFocusNode = FocusNode();

  String _selectedType = 'EXPENSE';
  DateTime _selectedDate = DateTime.now();
  bool _isLoading = false;
  bool _isDuplicate = false;

  // Selected entities
  Category? _selectedCategory;
  Contact? _selectedContact;
  String? _selectedCategoryUuid;
  List<String> _selectedTagUuids = [];

  // Linked transaction fields
  String? _selectedContactUuid;

  /// Immediate settlement: `processedDate` is set on save.
  bool _isProcessed = true;

  // Account & processing state
  Account? _selectedAccount;
  final List<AttachmentItem> _attachments = [];

  /// `true` → `processedDate` stays null on save.
  bool get _saveIsPending => !_isProcessed;

  // More Options section
  bool _isMoreOptionsExpanded = false;

  // Tabular Description fields
  bool _isTabularMode = false;
  List<TabularRow> _tabularRows = [];
  String _tabularSummary = '';

  void _onAmountChanged() => setState(() {});

  /// True when user opened Add Transaction without any initial data (no import, voice, receipt, etc.).
  bool get _isManualEntry =>
      widget.initialAmount == null &&
      widget.initialDate == null &&
      widget.initialDescription == null &&
      widget.initialType == null &&
      widget.initialRelationship == null &&
      widget.initialCategoryName == null &&
      widget.initialCategoryColor == null &&
      widget.initialCategoryIcon == null &&
      widget.initialCategoryUuid == null &&
      widget.initialContactName == null &&
      widget.initialContactPhone == null &&
      widget.initialContactUuid == null &&
      widget.initialExternalLinkId == null &&
      widget.initialDueDate == null &&
      widget.initialImagePath == null;

  @override
  void initState() {
    super.initState();
    _amountController.addListener(_onAmountChanged);
    // Initialize fields with scanned data if available
    if (widget.initialAmount != null) {
      _amountController.text = widget.initialAmount!.toStringAsFixed(2);
    }
    if (widget.initialDate != null) {
      _selectedDate = widget.initialDate!;
    }
    if (widget.initialDescription != null) {
      if (TabularParser.isTabular(widget.initialDescription)) {
        final (summary, rows) = TabularParser.parse(widget.initialDescription);
        _isTabularMode = true;
        _tabularSummary = summary;
        _tabularRows = rows;
        _descriptionController.text = summary;
      } else {
        _descriptionController.text = widget.initialDescription!;
      }
    }
    if (widget.initialType != null) {
      _selectedType = widget.initialType!;
    }
    if (widget.initialRelationship == 'PAID_BY' ||
        widget.initialRelationship == 'WILL_RECEIVE') {
      _isProcessed = false;
    }

    if (widget.initialImagePath != null) {
      final file = File(widget.initialImagePath!);
      final name = p.basename(widget.initialImagePath!);
      final ext = p.extension(widget.initialImagePath!).toLowerCase();
      String mimeType = 'application/octet-stream';
      if (ext == '.jpg' || ext == '.jpeg') {
        mimeType = 'image/jpeg';
      } else if (ext == '.png') {
        mimeType = 'image/png';
      } else if (ext == '.webp') {
        mimeType = 'image/webp';
      } else if (ext == '.pdf') {
        mimeType = 'application/pdf';
      }
      _attachments.add(AttachmentItem(
        uuid: '', // Temporary uuid, will be populated on save
        file: file,
        originalName: name,
        mimeType: mimeType,
        fileSize: file.lengthSync(),
      ));
    }

    if (widget.initialAccountUuid != null) {
      // Handled in _initializeEntities
    }

    // Handle initial contact and category in post-frame
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeEntities();
    });

    // Auto-show scenario picker when user opens Add Transaction manually and preference is on
    if (_isManualEntry) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (!mounted) return;
        final repo = ref.read(userPreferencesRepositoryProvider);
        final autoSuggest = await repo.getAutoSuggestTransactionScenario();
        if (!mounted) return;
        if (!autoSuggest) {
          // Wait for the route push animation to complete before requesting
          // focus, mirroring Flutter's own autofocus behaviour which also
          // defers until the route has settled.
          final animation = ModalRoute.of(context)?.animation;
          if (animation == null ||
              animation.status == AnimationStatus.completed) {
            _amountFocusNode.requestFocus();
          } else {
            late AnimationStatusListener onStatus;
            onStatus = (status) {
              if (status == AnimationStatus.completed) {
                animation.removeStatusListener(onStatus);
                if (mounted) _amountFocusNode.requestFocus();
              }
            };
            animation.addStatusListener(onStatus);
          }
          return;
        }
        await showTransactionScenarioPicker(context,
            onScenarioSelected: (type, relationship) {
          setState(() {
            _selectedType = type;
            _isProcessed = relationship != 'PAID_BY' &&
                relationship != 'WILL_RECEIVE';
          });
        });
        if (!mounted) return;
        _amountFocusNode.requestFocus();
      });
    }
  }

  Future<void> _initializeEntities() async {
    // 0. Handle duplicate check
    if (widget.initialExternalLinkId != null) {
      final repository = ref.read(transactionsRepositoryProvider);
      final exists = await repository
          .checkIfExternalLinkExists(widget.initialExternalLinkId!);
      if (exists) {
        if (mounted) {
          setState(() {
            _isDuplicate = true;
          });
          ToastUtils.showWarningToast(
            context,
            ref,
            l10n.transactionAlreadyImported,
          );
        }
      }
    }

    // 1. Handle Contact
    if (widget.initialContactUuid != null ||
        widget.initialContactPhone != null ||
        widget.initialContactName != null) {
      final contactsRepo = ref.read(contactsRepositoryProvider);

      Contact? contact;
      if (widget.initialContactUuid != null) {
        final allContacts = await contactsRepo.watchAllContacts().first;
        try {
          contact = allContacts.firstWhere((c) => c.uuid == widget.initialContactUuid);
        } catch (_) {}
      }

      if (contact == null &&
          widget.initialContactPhone != null &&
          widget.initialContactPhone!.isNotEmpty) {
        contact =
            await contactsRepo.getContactByPhone(widget.initialContactPhone!);
      }

      if (contact == null && widget.initialContactName != null) {
        // Option to create contact will be handled by the UI or we can auto-create
        // For now, we'll try to find by name if phone failed
        final allContacts = await contactsRepo.watchAllContacts().first;
        try {
          contact = allContacts.firstWhere((c) =>
              c.name.toLowerCase() == widget.initialContactName!.toLowerCase());
        } catch (_) {}
      }

      if (contact != null) {
        if (mounted) {
          setState(() {
            _selectedContact = contact;
            _selectedContactUuid = contact!.uuid;
          });
        }
      } else if (widget.initialContactName != null) {
        // We have a name but no contact found - the UI already has a "Suggest" or "Add New" flow
        // We'll keep the info available for the user to create
      }
    }

    // 2. Handle Category
    if (widget.initialCategoryUuid != null || widget.initialCategoryName != null) {
      final categoriesRepo = ref.read(categoriesRepositoryProvider);
      final allCategories = await categoriesRepo.watchAllCategories().first;

      Category? category;
      if (widget.initialCategoryUuid != null) {
        try {
          category = allCategories.firstWhere((c) => c.uuid == widget.initialCategoryUuid);
        } catch (_) {}
      }

      if (category == null && widget.initialCategoryName != null) {
        try {
          category = allCategories.firstWhere((c) =>
              c.name.toLowerCase() == widget.initialCategoryName!.toLowerCase());
        } catch (_) {}
      }

      if (category != null) {
        if (mounted) {
          setState(() {
            _selectedCategory = category;
            _selectedCategoryUuid = category!.uuid;
          });
        }
      }
    }

    // 3. Handle Account
    if (widget.initialAccountUuid != null) {
      final accountsRepo = ref.read(accountsRepositoryProvider);
      final account =
          await accountsRepo.getAccountByUuid(widget.initialAccountUuid!);
      if (account != null && mounted) {
        setState(() {
          _selectedAccount = account;
        });
      }
    }
  }

  @override
  void dispose() {
    _amountController.removeListener(_onAmountChanged);
    _amountController.dispose();
    _descriptionController.dispose();
    _amountFocusNode.dispose();
    _descriptionFocusNode.dispose();
    super.dispose();
  }

  Future<void> _saveTransaction() async {
    // Check limits first - prevent saving if limit reached, regardless of form validity
    final isPremium = PremiumGate.isPremium(ref);
    if (!isPremium) {
      final limits = await PremiumGate.getTransactionLimits(ref);
      if (!limits.canAdd) {
        if (mounted) {
          PremiumGate.showPremiumDialog(context);
        }
        return;
      }
    }

    if (!_formKey.currentState!.validate()) {
      return;
    }

    // Show negative balance warning for CASH accounts (non-blocking)
    if (_selectedAccount != null &&
        _selectedType == 'EXPENSE' &&
        !_saveIsPending) {
      final accountsRepo = ref.read(accountsRepositoryProvider);
      final amount = double.tryParse(_amountController.text) ?? 0.0;
      final wouldBeNegative = await accountsRepo.wouldCauseNegativeBalance(
          _selectedAccount!, amount);
      if (wouldBeNegative && mounted) {
        ToastUtils.showWarningToast(context, ref, l10n.negativeBalanceWarning);
      }
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final transactionService = ref.read(transactionServiceProvider);

      final amount = double.parse(_amountController.text);
      String? description = _descriptionController.text.isEmpty
          ? null
          : _descriptionController.text;

      if (_isTabularMode && _tabularRows.isNotEmpty) {
        description = TabularParser.serialize(
            _descriptionController.text, _tabularRows);
      }

      final transactionUuid = await transactionService.createTransaction(
          amount: amount,
          type: _selectedType,
          date: _selectedDate,
          description: description,
          contactUuid: _selectedContactUuid,
          categoryUuid: _selectedCategory?.uuid,
          externalLinkId: widget.initialExternalLinkId,
          isImport: widget.initialExternalLinkId != null,
          l10n: l10n,
          accountUuid: _selectedAccount?.uuid,
          isPending: _saveIsPending,
        );

        // Save tags
        if (_selectedTagUuids.isNotEmpty) {
          final txRepo = ref.read(transactionsRepositoryProvider);
          await txRepo.setTransactionTags(transactionUuid, _selectedTagUuids);
        }

        // Save attachments
        if (_attachments.isNotEmpty) {
          final docRepo = ref.read(transactionDocumentsRepositoryProvider);
          for (final att in _attachments) {
            if (att.uuid != null && att.uuid!.isNotEmpty) {
              // It's an existing orphan document, link it
              await docRepo.linkExistingDocument(
                documentUuid: att.uuid!,
                transactionUuid: transactionUuid,
                customName: att.originalName,
              );
            } else {
              // It's a new document, add it
              await docRepo.addDocument(
                transactionUuid: transactionUuid,
                file: att.file,
                originalName: att.originalName,
                mimeType: att.mimeType,
              );
            }
          }
        }

        if (mounted) {
          final activeColor = ref.read(activeBusinessProvider).color;
          ToastUtils.showSuccessToast(
            context,
            ref,
            l10n.transactionAdded,
            actionLabel: l10n.open,
            onActionPressed: (snackContext) {
              showDialog(
                context: snackContext,
                builder: (dialogContext) => TransactionDetailsDialog(
                  transactionUuid: transactionUuid,
                ),
              );
            },
            color: activeColor,
          );
          ref.read(inAppReviewServiceProvider).maybeRequestReview();
        }

      // Increment usage count for free users
      if (!PremiumGate.isPremium(ref)) {
        await ref
            .read(usageTrackerRepositoryProvider)
            .incrementTransactionCount();
      }

      // Invalidate limits to refresh usage count
      ref.invalidate(transactionLimitsProvider);

      if (mounted) {
        Navigator.pop(context);
      }
    } catch (e, stackTrace) {
      debugPrint('Error saving transaction: $e');
      debugPrint('Stack trace: $stackTrace');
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
            // Use Smart Provider (Sorted by Usage)
            final categoriesAsync =
                ref.watch(smartCategoriesProvider(_selectedType));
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
                        l10n.selectCategory,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                      TextButton.icon(
                        onPressed: () async {
                          // Navigate to Add Category Screen
                          // If coming from Scan, pass the initial name
                          final newCategory = await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => AddCategoryScreen(
                                initialName: widget.initialCategoryName,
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
                      // Check if suggested category exists in list
                      bool suggestedExists = false;
                      if (widget.initialCategoryName != null) {
                        try {
                          categoriesWithUsage.firstWhere(
                            (c) =>
                                c.category.name.toUpperCase() ==
                                widget.initialCategoryName!.toUpperCase(),
                          );
                          suggestedExists = true;
                        } catch (_) {}
                      }

                      if (categoriesWithUsage.isEmpty) {
                        return Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(l10n.noCategoriesFound),
                              const SizedBox(height: 16),
                              if (widget.initialCategoryName != null)
                                FilledButton.icon(
                                  style: FilledButton.styleFrom(
                                      foregroundColor: Colors.white),
                                  onPressed: () async {
                                    final newCategory = await Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) => AddCategoryScreen(
                                          initialName:
                                              widget.initialCategoryName,
                                          initialType: _selectedType,
                                        ),
                                      ),
                                    );
                                    if (newCategory != null &&
                                        newCategory is Category) {
                                      setState(() {
                                        _selectedCategory = newCategory;
                                      });
                                      Navigator.pop(context);
                                    }
                                  },
                                  icon: const Icon(Icons.add),
                                  label: Text(l10n.createCategoryNamed(
                                      LocalizationHelper.localizeCategory(
                                          context,
                                          widget.initialCategoryName!))),
                                ),
                            ],
                          ),
                        );
                      }

                      return ListView.builder(
                        controller: scrollController,
                        itemCount: categoriesWithUsage.length +
                            (widget.initialCategoryName != null &&
                                    !suggestedExists
                                ? 1
                                : 0),
                        itemBuilder: (context, index) {
                          // Show "Create Suggested" button as first item if it doesn't exist
                          if (widget.initialCategoryName != null &&
                              !suggestedExists &&
                              index == 0) {
                            return ListTile(
                              leading: Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.primary
                                      .withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                      color: theme.colorScheme.primary),
                                ),
                                alignment: Alignment.center,
                                child: Icon(Icons.add,
                                    color: theme.colorScheme.primary),
                              ),
                              title: Text(l10n.createCategoryNamed(
                                  LocalizationHelper.localizeCategory(
                                      context, widget.initialCategoryName!))),
                              subtitle: Text(l10n.tapToAddCategory),
                              onTap: () async {
                                final newCategory = await Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => AddCategoryScreen(
                                      initialName: widget.initialCategoryName,
                                      initialType: _selectedType,
                                    ),
                                  ),
                                );
                                if (newCategory != null &&
                                    newCategory is Category) {
                                  setState(() {
                                    _selectedCategory = newCategory;
                                  });
                                  Navigator.pop(context);
                                }
                              },
                            );
                          }

                          final actualIndex =
                              (widget.initialCategoryName != null &&
                                      !suggestedExists)
                                  ? index - 1
                                  : index;
                          final item = categoriesWithUsage[actualIndex];
                          final category = item.category;
                          final usage = item.usageCount;

                          final isPremium =
                              ref.watch(premiumProvider).isPremium;
                          final isLocked = !isPremium &&
                              !category.isDefault &&
                              (category.addSeq ?? 0) >
                                  PremiumGate.categoryTotalLimit;

                          final color = category.color != null
                              ? Color(int.parse(
                                  category.color!.replaceAll('#', '0xFF')))
                              : (_selectedType == 'EXPENSE'
                                  ? AppColors.expenseColor
                                  : AppColors.incomeColor);

                          return Opacity(
                            opacity: isLocked ? 0.5 : 1.0,
                            child: ListTile(
                              leading: Stack(
                                children: [
                                  Container(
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
                                      IconHelper.getIconData(category.icon) ??
                                          Symbols.category,
                                      color: color,
                                      size: 24,
                                    ),
                                  ),
                                  if (isLocked)
                                    Positioned(
                                      right: -2,
                                      bottom: -2,
                                      child: Container(
                                        padding: const EdgeInsets.all(2),
                                        decoration: BoxDecoration(
                                          color: theme.scaffoldBackgroundColor,
                                          shape: BoxShape.circle,
                                          boxShadow: [
                                            BoxShadow(
                                              color: Colors.black
                                                  .withValues(alpha: 0.08),
                                              blurRadius: 2,
                                            ),
                                          ],
                                        ),
                                        child: Icon(
                                          Icons.lock,
                                          size: 10,
                                          color: theme.colorScheme.primary,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                              title: Text(CategoryHelper.getCategoryName(
                                  category, l10n)),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  // Show "Frequent" tag for top used categories if usage > 0
                                  if (actualIndex < 3 && usage > 0)
                                    Container(
                                      margin: const EdgeInsets.only(right: 8),
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 6, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: color.withValues(alpha: 0.1),
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: Text(
                                        l10n.frequent,
                                        style: TextStyle(
                                          fontSize: 10,
                                          color: color,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  if (_selectedCategory?.uuid == category.uuid)
                                    Icon(Icons.check_circle, color: color),
                                ],
                              ),
                              onTap: isLocked
                                  ? () => PremiumGate.showPremiumDialog(context)
                                  : () {
                                      setState(() {
                                        _selectedCategory = category;
                                      });
                                      Navigator.pop(context);
                                    },
                              selected:
                                  _selectedCategory?.uuid == category.uuid,
                            ),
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

  Future<Contact?> _showContactPicker(
      {Set<String>? excludeContactUuids}) async {
    return await showModalBottomSheet<Contact>(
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
            // Use Smart Provider (Sorted by Usage)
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
                            Navigator.pop(context, newContact);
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
                      final filtered = excludeContactUuids != null
                          ? contactsWithUsage
                              .where((item) => !excludeContactUuids
                                  .contains(item.contact.uuid))
                              .toList()
                          : contactsWithUsage;
                      if (filtered.isEmpty) {
                        return Center(
                            child: Text(contactsWithUsage.isEmpty
                                ? l10n.noContactsFound
                                : l10n.allContactsAddedToSplit));
                      }
                      return ListView.builder(
                        controller: scrollController,
                        itemCount: filtered.length,
                        itemBuilder: (context, index) {
                          final item = filtered[index];
                          final contact = item.contact;
                          final usage = item.usageCount;

                          final isPremium =
                              ref.watch(premiumProvider).isPremium;
                          final isLocked = !isPremium &&
                              (contact.addSeq ?? 0) >
                                  PremiumGate.contactTotalLimit;

                          return Opacity(
                            opacity: isLocked ? 0.5 : 1.0,
                            child: ListTile(
                              leading: Stack(
                                children: [
                                  Container(
                                    width: 40,
                                    height: 40,
                                    decoration: BoxDecoration(
                                      gradient: AppColors.getContactGradient(
                                          contact.name),
                                      shape: BoxShape.circle,
                                    ),
                                    alignment: Alignment.center,
                                    child: Text(
                                      contact.name.isNotEmpty
                                          ? contact.name[0].toUpperCase()
                                          : '?',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  if (isLocked)
                                    Positioned(
                                      right: 0,
                                      bottom: 0,
                                      child: Container(
                                        padding: const EdgeInsets.all(2),
                                        decoration: BoxDecoration(
                                          color: theme.scaffoldBackgroundColor,
                                          shape: BoxShape.circle,
                                          boxShadow: [
                                            BoxShadow(
                                              color: Colors.black
                                                  .withValues(alpha: 0.08),
                                              blurRadius: 2,
                                            ),
                                          ],
                                        ),
                                        child: Icon(
                                          Icons.lock,
                                          size: 10,
                                          color: theme.colorScheme.primary,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                              title: Text(contact.name),
                              subtitle: contact.phone != null
                                  ? Text(contact.phone!)
                                  : null,
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  // Show "Frequent" tag for top used contacts if usage > 0
                                  if (index < 3 && usage > 0)
                                    Container(
                                      margin: const EdgeInsets.only(right: 8),
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 6, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: theme.colorScheme.primary
                                            .withValues(alpha: 0.1),
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: Text(
                                        l10n.frequent,
                                        style: TextStyle(
                                          fontSize: 10,
                                          color: theme.colorScheme.primary,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  if (_selectedContactUuid == contact.uuid)
                                    Icon(Icons.check_circle,
                                        color: theme.colorScheme.primary),
                                ],
                              ),
                              onTap: isLocked
                                  ? () => PremiumGate.showPremiumDialog(context)
                                  : () {
                                      Navigator.pop(context, contact);
                                    },
                              selected: _selectedContactUuid == contact.uuid,
                            ),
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
    final isRtl = Directionality.of(context) == TextDirection.rtl;

    // Watch limits
    final limitsAsync = ref.watch(transactionLimitsProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.addTransaction),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: _FabChip(
          label: _isLoading ? l10n.saving : l10n.save,
          icon: _isLoading
              ? null
              : (_isDuplicate ||
                      (limitsAsync.asData?.value != null &&
                          !limitsAsync.asData!.value.canAdd))
                  ? Icons.lock
                  : Icons.check,
          isLoading: _isLoading,
          color: isExpense ? AppColors.expenseColor : AppColors.incomeColor,
          onPressed: (_isLoading || _isDuplicate) ? null : _saveTransaction,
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
            key: const Key('add_transaction_list_view'),
            padding: EdgeInsets.only(
              left: 16,
              right: 16,
              top: 16,
              bottom: MediaQuery.of(context).padding.bottom + 16,
            ),
            children: [
              // Amount Input (Large & Prominent)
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
                    // Amount field + label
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
                          focusNode: _amountFocusNode,
                          autofocus: false,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.displayLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: isExpense
                                ? AppColors.expenseColor
                                : AppColors.incomeColor,
                          ),
                          decoration: InputDecoration(
                            prefixText: isRtl ? null : '$currencySymbol ',
                            suffixText: isRtl ? ' $currencySymbol' : null,
                            prefixStyle:
                                theme.textTheme.displayMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                            suffixStyle:
                                theme.textTheme.displayMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                            border: InputBorder.none,
                            hintText: l10n.amountHint,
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
                              return l10n.pleaseEnterAmount;
                            }
                            if (double.tryParse(value) == null) {
                              return l10n.pleaseEnterValidNumber;
                            }
                            if (double.parse(value) <= 0) {
                              return l10n.amountGreaterThanZero;
                            }
                            return null;
                          },
                        ),
                        AmountSnapBar(
                          controller: _amountController,
                          currencySymbol: currencySymbol,
                        ),
                      ],
                    ),
                    // Calculator icon stacked at top-right corner
                    if ((double.tryParse(_amountController.text) ?? 0) > 0)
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

              // Type Selection (Gradient Buttons)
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
                  return InkWell(
                    onTap: _showCategoryPicker,
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: _selectedCategory != null
                              ? (_selectedType == 'EXPENSE'
                                  ? AppColors.expenseColor
                                  : AppColors.incomeColor)
                              : theme.dividerColor,
                          width: _selectedCategory != null ? 1.5 : 1,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: _selectedCategory?.color != null
                                      ? Color(int.parse(_selectedCategory!
                                              .color!
                                              .replaceAll('#', '0xFF')))
                                          .withValues(alpha: 0.1)
                                      : theme
                                          .colorScheme.surfaceContainerHighest,
                                  borderRadius: BorderRadius.circular(10),
                                  border: _selectedCategory?.color != null
                                      ? Border.all(
                                          color: Color(int.parse(
                                                  _selectedCategory!.color!
                                                      .replaceAll('#', '0xFF')))
                                              .withValues(alpha: 0.3),
                                        )
                                      : null,
                                ),
                                alignment: Alignment.center,
                                child: Icon(
                                  IconHelper.getIconData(
                                          _selectedCategory?.icon) ??
                                      Symbols.category,
                                  color: _selectedCategory?.color != null
                                      ? Color(int.parse(_selectedCategory!
                                          .color!
                                          .replaceAll('#', '0xFF')))
                                      : Theme.of(context)
                                          .colorScheme
                                          .onSurfaceVariant,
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
                                      style:
                                          theme.textTheme.bodySmall?.copyWith(
                                        color:
                                            theme.colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      _selectedCategory != null
                                          ? CategoryHelper.getCategoryName(
                                              _selectedCategory!, l10n)
                                          : l10n.selectCategory,
                                      style:
                                          theme.textTheme.titleMedium?.copyWith(
                                        fontWeight: _selectedCategory != null
                                            ? FontWeight.bold
                                            : FontWeight.normal,
                                        color: _selectedCategory != null
                                            ? theme.colorScheme.onSurface
                                            : theme
                                                .colorScheme.onSurfaceVariant,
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
                          hintAsync.when(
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
                                  : (_selectedType == 'EXPENSE'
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
                                  padding: const EdgeInsets.only(top: 10),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Icon(
                                            _selectedType == 'EXPENSE'
                                                ? Icons.shopping_cart_outlined
                                                : Icons.account_balance_wallet_outlined,
                                            size: 14,
                                            color: catColor,
                                          ),
                                          const SizedBox(width: 6),
                                          Expanded(
                                            child: Text(
                                              _selectedType == 'EXPENSE'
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
                                padding: const EdgeInsets.only(top: 10),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    DualAmountProgressBar(
                                      leftLabel: _selectedType == 'EXPENSE'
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
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
              if (widget.initialCategoryName != null &&
                  _selectedCategory == null)
                Padding(
                  padding: const EdgeInsets.only(left: 16, top: 4),
                  child: Text(
                    l10n.suggestedLabel(LocalizationHelper.localizeCategory(
                        context, widget.initialCategoryName!)),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.primary,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ),
              const SizedBox(height: 16),

              // Contact Selector (Optional)
              InkWell(
                onTap: () async {
                  final contact = await _showContactPicker();
                  if (contact != null) {
                    setState(() {
                      _selectedContact = contact;
                      _selectedContactUuid = contact.uuid;
                    });
                  }
                },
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
                      ] else if (widget.initialContactName != null) ...[
                        const Spacer(),
                        const Icon(Icons.arrow_forward_ios, size: 16),
                      ] else ...[
                        const Spacer(),
                        const Icon(Icons.arrow_forward_ios, size: 16),
                      ],
                    ],
                  ),
                ),
              ),
              if (widget.initialContactName != null && _selectedContact == null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        final contactsRepo =
                            ref.read(contactsRepositoryProvider);
                        final String uuid = await contactsRepo.createContact(
                          ContactsCompanion(
                            name: drift.Value(widget.initialContactName!),
                            phone: drift.Value(widget.initialContactPhone),
                            createdAt: drift.Value(DateTime.now()),
                            updatedAt: drift.Value(DateTime.now()),
                          ),
                        );
                        final newContact =
                            (await contactsRepo.watchAllContacts().first)
                                .firstWhere((c) => c.uuid == uuid);
                        setState(() {
                          _selectedContact = newContact;
                          _selectedContactUuid = uuid;
                        });
                      },
                      icon: const Icon(Icons.add, size: 18),
                      label: Text(
                        l10n.addContactWithName(widget.initialContactName!),
                        textAlign: TextAlign.center,
                      ),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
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
                onProcessedChange: (processed) =>
                    setState(() => _isProcessed = processed),
              ),

              // Countdown badge
              if (limitsAsync.asData?.value != null &&
                  !limitsAsync.asData!.value.isUnlimited &&
                  limitsAsync.asData!.value.canAdd)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Center(
                    child: LimitCountdownBadge(
                      dailyUsed: limitsAsync.asData!.value.dailyTotal -
                          limitsAsync.asData!.value.dailyRemaining,
                      dailyTotal: limitsAsync.asData!.value.dailyTotal,
                      monthlyUsed: limitsAsync.asData!.value.monthlyTotal -
                          limitsAsync.asData!.value.monthlyRemaining,
                      monthlyTotal: limitsAsync.asData!.value.monthlyTotal,
                    ),
                  ),
                ),

              const SizedBox(height: 16),
              TransactionAttachmentSection(
                attachments: _attachments,
                onAddMultiple: (items) {
                  setState(() {
                    _attachments.addAll(items);
                  });
                },
                onDelete: (index) {
                  setState(() {
                    _attachments.removeAt(index);
                  });
                },
              ),

              // Bottom padding for FABs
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

/// Compact chip-style floating action button showing icon + label.
class _FabChip extends StatelessWidget {
  final String label;
  final IconData? icon;
  final Color color;
  final VoidCallback? onPressed;
  final bool isLoading;

  const _FabChip({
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

/// Collapsible advanced section: immediate vs deferred payment.
class TxMoreOptionsSection extends StatelessWidget {
  final bool isExpanded;
  final VoidCallback onToggle;
  final String selectedType;
  final bool isProcessed;
  final ValueChanged<bool> onProcessedChange;

  const TxMoreOptionsSection({
    required this.isExpanded,
    required this.onToggle,
    required this.selectedType,
    required this.isProcessed,
    required this.onProcessedChange,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final isExpense = selectedType == 'EXPENSE';

    return Column(
      children: [
        // Header toggle row
        InkWell(
          onTap: onToggle,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: isExpanded
                  ? (isExpense
                      ? AppColors.expenseColor.withValues(alpha: 0.08)
                      : AppColors.incomeColor.withValues(alpha: 0.08))
                  : theme.colorScheme.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isExpanded
                    ? (isExpense
                            ? AppColors.expenseColor
                            : AppColors.incomeColor)
                        .withValues(alpha: 0.4)
                    : theme.dividerColor,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.tune,
                  size: 20,
                  color: isExpanded
                      ? (isExpense
                          ? AppColors.expenseColor
                          : AppColors.incomeColor)
                      : theme.colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.moreOptions,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: isExpanded
                              ? (isExpense
                                  ? AppColors.expenseColor
                                  : AppColors.incomeColor)
                              : theme.colorScheme.onSurface,
                        ),
                      ),
                      if (!isExpanded)
                        Text(
                          l10n.moreOptionsHint,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: (isExpense
                            ? AppColors.expenseColor
                            : AppColors.incomeColor)
                        .withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    isProcessed
                        ? (isExpense ? l10n.markAsPaid : l10n.markAsReceived)
                        : l10n.deferredPayment,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: isExpense
                          ? AppColors.expenseColor
                          : AppColors.incomeColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                AnimatedRotation(
                  duration: const Duration(milliseconds: 200),
                  turns: isExpanded ? 0.5 : 0,
                  child: Icon(
                    Icons.keyboard_arrow_down,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),

        // Expanded content
        AnimatedCrossFade(
          duration: const Duration(milliseconds: 250),
          crossFadeState:
              isExpanded ? CrossFadeState.showSecond : CrossFadeState.showFirst,
          firstChild: const SizedBox.shrink(),
          secondChild: Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _PaymentTimingCard(
                  label: isExpense ? l10n.markAsPaid : l10n.markAsReceived,
                  subtitle: isExpense
                      ? l10n.processedImmediately
                      : l10n.receivedImmediately,
                  icon: Icons.check_circle_outline,
                  selected: isProcessed,
                  onTap: () => onProcessedChange(true),
                ),
                const SizedBox(height: 8),
                _PaymentTimingCard(
                  label: l10n.deferredPayment,
                  subtitle: isExpense
                      ? l10n.deferredPaymentExpenseSubtitle
                      : l10n.deferredPaymentIncomeSubtitle,
                  icon: Icons.schedule,
                  selected: !isProcessed,
                  onTap: () => onProcessedChange(false),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _PaymentTimingCard extends StatelessWidget {
  final String label;
  final String subtitle;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _PaymentTimingCard({
    required this.label,
    required this.subtitle,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.colorScheme.primary;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: selected ? color.withValues(alpha: 0.1) : theme.cardColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? color : theme.dividerColor,
          ),
        ),
        child: Row(
          children: [
            Icon(icon, color: selected ? color : theme.hintColor),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            if (selected)
              Icon(Icons.check_circle, color: color, size: 20),
          ],
        ),
      ),
    );
  }
}

