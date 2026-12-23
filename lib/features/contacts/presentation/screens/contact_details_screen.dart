import 'package:flowpaisa/core/database/database.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flowpaisa/core/theme/app_colors.dart';
import 'package:flowpaisa/core/utils/amount_formatter.dart';
import 'package:flowpaisa/core/utils/toast_utils.dart';
import 'package:flowpaisa/features/contacts/data/contact_bulk_settlement_service.dart';
import 'package:flowpaisa/features/contacts/presentation/providers/contacts_provider.dart';
import 'package:flowpaisa/features/contacts/presentation/screens/add_contact_screen.dart';
import 'package:flowpaisa/l10n/app_localizations.dart';
import 'package:flowpaisa/shared/providers/currency_provider.dart';
import 'package:flowpaisa/features/premium/domain/premium_gate.dart';
import 'package:flowpaisa/features/premium/presentation/screens/premium_screen.dart';
import 'package:flutter/services.dart';
import 'package:flowpaisa/features/whatsapp/domain/deep_link_service.dart';
import 'package:flowpaisa/features/dashboard/domain/dashboard_widget_models.dart';
import 'package:flowpaisa/features/dashboard/presentation/providers/dashboard_widget_provider.dart';
import 'package:flowpaisa/features/transactions/domain/models.dart';
import 'package:flowpaisa/features/transactions/presentation/providers/transactions_provider.dart';
import 'package:flowpaisa/features/accounts/presentation/widgets/account_picker.dart';
import 'package:flowpaisa/features/transactions/presentation/screens/transactions_list_screen.dart';
import 'package:flowpaisa/features/orders/domain/order_balance.dart';
import 'package:flowpaisa/features/orders/presentation/providers/orders_provider.dart';
import 'package:flowpaisa/features/orders/presentation/screens/order_detail_screen.dart';
import 'package:flowpaisa/features/orders/presentation/screens/add_order_screen.dart';
import 'package:flowpaisa/features/orders/presentation/widgets/order_widgets.dart';
import 'package:flowpaisa/core/utils/date_formatter.dart';
import 'package:flowpaisa/features/settings/presentation/providers/settings_provider.dart';
import 'package:flowpaisa/shared/widgets/aging_breakdown_card.dart';
import 'package:flowpaisa/shared/widgets/form_section_card.dart';
import 'package:flowpaisa/shared/widgets/hover_border_card.dart';
import 'package:flowpaisa/shared/widgets/ltr_number_field.dart';
import 'package:flowpaisa/shared/models/date_range_state.dart';
import 'package:flowpaisa/shared/widgets/pending_sync_badge.dart';

class ContactDetailsScreen extends ConsumerWidget {
  final String contactUuid;
  final DateRangeState? dateRange;

  const ContactDetailsScreen({
    super.key,
    required this.contactUuid,
    this.dateRange,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final statsAsync = ref.watch(contactStatisticsProvider(contactUuid));
    final currencyAsync = ref.watch(currentCurrencyProvider);
    final currency = currencyAsync.value;
    final contactOrders =
        ref.watch(ordersForContactStreamProvider(contactUuid)).value ??
            const <Order>[];
    final dateFormat = ref.watch(userProfileProvider).dateFormat;

    if (currency == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      body: statsAsync.when(
        data: (stats) {
          final contact = stats.contact;
          final netBalance = stats.netBalance;
          final isPositive = netBalance >= 0;

          return CustomScrollView(
            slivers: [
              // Sliver App Bar with Avatar
              SliverAppBar(
                expandedHeight: 280,
                pinned: true,
                stretch: true,
                backgroundColor: theme.scaffoldBackgroundColor,
                flexibleSpace: FlexibleSpaceBar(
                  background: Stack(
                    fit: StackFit.expand,
                    children: [
                      // Gradient Background
                      Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              AppColors.getContactColor(contact.name)
                                  .withValues(alpha: 0.2),
                              theme.scaffoldBackgroundColor,
                            ],
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                          ),
                        ),
                      ),
                      // Content
                      Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const SizedBox(height: 40),
                            Hero(
                              tag: 'contact_avatar_${contact.uuid}',
                              child: Container(
                                width: 100,
                                height: 100,
                                decoration: BoxDecoration(
                                  gradient: AppColors.getContactGradient(
                                      contact.name),
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: AppColors.getContactColor(
                                              contact.name)
                                          .withValues(alpha: 0.4),
                                      blurRadius: 20,
                                      offset: const Offset(0, 8),
                                    ),
                                  ],
                                  border:
                                      Border.all(color: Colors.white, width: 4),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  contact.name.isNotEmpty
                                      ? contact.name[0].toUpperCase()
                                      : '?',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 40,
                                    decoration: TextDecoration.none,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              contact.name,
                              style: theme.textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            if (contact.isCustomer || contact.isSupplier) ...[
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 8,
                                runSpacing: 4,
                                alignment: WrapAlignment.center,
                                children: [
                                  if (contact.isCustomer)
                                    _ContactRoleChip(
                                      label: l10n.customer,
                                      icon: Icons.person_outline,
                                      color: AppColors.receivableColor,
                                    ),
                                  if (contact.isSupplier)
                                    _ContactRoleChip(
                                      label: l10n.supplier,
                                      icon: Icons.storefront_outlined,
                                      color: AppColors.payableColor,
                                    ),
                                ],
                              ),
                            ],
                            if (contact.phone != null &&
                                contact.phone!.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.phone_iphone,
                                    size: 16,
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    contact.phone!,
                                    textDirection: TextDirection.ltr,
                                    style: theme.textTheme.bodyLarge?.copyWith(
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                actions: [
                  IconButton(
                    icon: const Icon(Icons.link),
                    tooltip: l10n.copyLink,
                    onPressed: () {
                      final link = DeepLinkService()
                          .generateEntityOpenLinkHttps('contact', contact.uuid);
                      Clipboard.setData(ClipboardData(text: link));
                      ToastUtils.showSuccessToast(context, ref, l10n.linkCopied);
                    },
                  ),
                  Builder(
                    builder: (context) {
                      ref.watch(dashboardWidgetLayoutProvider);
                      final notifier =
                          ref.read(dashboardWidgetLayoutProvider.notifier);
                      final isPinned = notifier.isPinned(
                          DashboardWidgetKind.contact, contact.uuid);
                      return IconButton(
                        icon: Icon(
                          isPinned ? Icons.push_pin : Icons.push_pin_outlined,
                          color: isPinned
                              ? Theme.of(context).colorScheme.primary
                              : null,
                        ),
                        tooltip: isPinned
                            ? l10n.unpinFromDashboard
                            : l10n.pinToDashboard,
                        onPressed: () async {
                          if (isPinned) {
                            final layout = ref
                                    .read(dashboardWidgetLayoutProvider)
                                    .value ??
                                [];
                            final idx = layout.indexWhere((c) =>
                                c.kind == DashboardWidgetKind.contact &&
                                c.contactUuid == contact.uuid);
                            if (idx >= 0) {
                              await ref
                                  .read(dashboardWidgetLayoutProvider.notifier)
                                  .removeAt(idx);
                              if (context.mounted) {
                                ToastUtils.showSuccessToast(context, ref,
                                    l10n.unpinnedFromDashboard);
                              }
                            }
                          } else {
                            await ref
                                .read(dashboardWidgetLayoutProvider.notifier)
                                .addWidget(DashboardWidgetConfig(
                                    kind: DashboardWidgetKind.contact,
                                    contactUuid: contact.uuid));
                            if (context.mounted) {
                              ToastUtils.showSuccessToast(
                                  context, ref, l10n.pinnedToDashboard);
                            }
                          }
                        },
                      );
                    },
                  ),
                  IconButton(
                    icon: const Icon(Icons.edit),
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) =>
                              AddContactScreen(contactToEdit: contact),
                        ),
                      );
                    },
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline),
                    color: AppColors.error,
                    onPressed: () => _showDeleteDialog(context, ref),
                  ),
                ],
              ),

              // Content Body
              SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 16),
                    // Net Balance Card: full width, amount and badge centered
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: InkWell(
                        onTap: () {
                          ref
                              .read(transactionsPaginatedProvider.notifier)
                              .applyFilters(
                                TransactionFilters(
                                  contactUuids: [contactUuid],
                                  startDate: dateRange?.startDate,
                                  endDate: dateRange?.endDate,
                                ),
                              );
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) =>
                                  const TransactionsListScreen(),
                            ),
                          );
                        },
                        borderRadius: BorderRadius.circular(24),
                        child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          gradient: isPositive
                              ? AppColors.receivableGradient
                              : AppColors.payableGradient,
                          borderRadius: BorderRadius.circular(24),
                          boxShadow: [
                            BoxShadow(
                              color: (isPositive
                                      ? AppColors.receivableColor
                                      : AppColors.payableColor)
                                  .withValues(alpha: 0.3),
                              blurRadius: 16,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: Column(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Text(
                            l10n.netBalance,
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            AmountFormatter.formatWithCurrency(
                              netBalance.abs(),
                              currency,
                            ),
                            textDirection: TextDirection.ltr,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 32,
                              fontWeight: FontWeight.bold,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 12),
                          Builder(
                            builder: (context) {
                              final pendingCount = stats.receivablesCount +
                                  stats.payablesCount;
                              if (pendingCount <= 0) {
                                return Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 6),
                                  decoration: BoxDecoration(
                                    color:
                                        Colors.white.withValues(alpha: 0.2),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    l10n.settled,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                );
                              }

                              final String label;
                              final IconData icon;
                              if (netBalance > 0) {
                                label =
                                    '${l10n.bulkReceiveInBulk} ($pendingCount)';
                                icon = Icons.download_done;
                              } else if (netBalance < 0) {
                                label =
                                    '${l10n.bulkPayInBulk} ($pendingCount)';
                                icon = Icons.upload;
                              } else {
                                label =
                                    '${l10n.bulkProcessInBulk} ($pendingCount)';
                                icon = Icons.swap_horizontal_circle;
                              }

                              return Material(
                                color: Colors.white.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(12),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(12),
                                  onTap: () {
                                    if (!PremiumGate.isPremium(ref)) {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (context) =>
                                              const PremiumScreen(),
                                        ),
                                      );
                                      return;
                                    }
                                    _showBulkSettleSheet(
                                      context,
                                      ref,
                                      netBalance,
                                      totalReceivable: stats.totalReceivable,
                                      totalPayable: stats.totalPayable,
                                    );
                                  },
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 14, vertical: 8),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(icon,
                                            size: 16, color: Colors.white),
                                        const SizedBox(width: 6),
                                        Text(
                                          label,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                      ),
                    ),
                    ),
                    const SizedBox(height: 16),

                    // Rest of content with padding
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (!stats.receivableAging.isEmpty ||
                              !stats.payableAging.isEmpty) ...[
                            LayoutBuilder(
                              builder: (context, constraints) {
                                final receivableCard =
                                    !stats.receivableAging.isEmpty
                                        ? AgingBreakdownCard(
                                            title: l10n.receivableTag,
                                            breakdown: stats.receivableAging,
                                            accent: AppColors.receivableColor,
                                            currency: currency,
                                            icon: Icons.timelapse_outlined,
                                            orders: contactOrders,
                                            orderType: orderTypeSale,
                                            dateFormat: dateFormat,
                                            heroHeader: true,
                                            heroGradient:
                                                AppColors.receivableGradient,
                                          )
                                        : null;
                                final payableCard = !stats.payableAging.isEmpty
                                    ? AgingBreakdownCard(
                                        title: l10n.payableTag,
                                        breakdown: stats.payableAging,
                                        accent: AppColors.payableColor,
                                        currency: currency,
                                        icon: Icons.hourglass_bottom_outlined,
                                        orders: contactOrders,
                                        orderType: orderTypePurchase,
                                        dateFormat: dateFormat,
                                        heroHeader: true,
                                        heroGradient:
                                            AppColors.payableGradient,
                                      )
                                    : null;

                                final sideBySide = constraints.maxWidth >= 640 &&
                                    receivableCard != null &&
                                    payableCard != null;

                                if (sideBySide) {
                                  return Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Expanded(child: receivableCard),
                                      const SizedBox(width: 12),
                                      Expanded(child: payableCard),
                                    ],
                                  );
                                }

                                return Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    if (receivableCard != null) ...[
                                      receivableCard,
                                      if (payableCard != null)
                                        const SizedBox(height: 8),
                                    ],
                                    if (payableCard != null) payableCard,
                                  ],
                                );
                              },
                            ),
                            const SizedBox(height: 8),
                          ],

                          if (stats.totalReceivable + stats.totalReceived > 0 ||
                              stats.totalPayable + stats.totalPaid > 0)
                            FormSectionCard(
                              title: l10n.settlementProgress,
                              icon: Icons.pie_chart_outline,
                              accentColor: theme.colorScheme.primary,
                              children: [
                                if (stats.totalReceivable +
                                        stats.totalReceived >
                                    0) ...[
                                  _buildProgressBar(
                                    context,
                                    title: l10n.receivedTag,
                                    completedAmount: stats.totalReceived,
                                    totalAmount: stats.totalReceivable +
                                        stats.totalReceived,
                                    color: AppColors.receivableColor,
                                    currency: currency,
                                  ),
                                  if (stats.totalPayable + stats.totalPaid > 0)
                                    const SizedBox(height: 12),
                                ],
                                if (stats.totalPayable + stats.totalPaid > 0)
                                  _buildProgressBar(
                                    context,
                                    title: l10n.paidTag,
                                    completedAmount: stats.totalPaid,
                                    totalAmount:
                                        stats.totalPayable + stats.totalPaid,
                                    color: AppColors.payableColor,
                                    currency: currency,
                                  ),
                              ],
                            ),

                          _ContactOrdersSection(contactUuid: contactUuid),

                          if ((contact.email != null &&
                                  contact.email!.isNotEmpty) ||
                              (contact.notes != null &&
                                  contact.notes!.isNotEmpty))
                            FormSectionCard(
                              title: l10n.information,
                              icon: Icons.info_outline,
                              children: [
                                if (contact.email != null &&
                                    contact.email!.isNotEmpty)
                                  ListTile(
                                    contentPadding: EdgeInsets.zero,
                                    leading: Container(
                                      padding: const EdgeInsets.all(8),
                                      decoration: BoxDecoration(
                                        color: theme.colorScheme
                                            .surfaceContainerHighest,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: const Icon(Icons.email_outlined,
                                          size: 20),
                                    ),
                                    title: Text(contact.email!),
                                    subtitle: Text(l10n.emailLabel),
                                  ),
                                if (contact.notes != null &&
                                    contact.notes!.isNotEmpty)
                                  ListTile(
                                    contentPadding: EdgeInsets.zero,
                                    leading: Container(
                                      padding: const EdgeInsets.all(8),
                                      decoration: BoxDecoration(
                                        color: theme.colorScheme
                                            .surfaceContainerHighest,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: const Icon(Icons.note_alt_outlined,
                                          size: 20),
                                    ),
                                    title: Text(contact.notes!),
                                    subtitle: Text(l10n.notesLabel),
                                  ),
                              ],
                            ),
                          const SizedBox(height: 80),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => Center(
            child: Text(AppLocalizations.of(context)!.errorOccurred('$error'))),
      ),
    );
  }

  Future<void> _showBulkSettleSheet(
    BuildContext context,
    WidgetRef ref,
    double netBalance, {
    required double totalReceivable,
    required double totalPayable,
  }) async {
    final l10n = AppLocalizations.of(context)!;
    final isNetReceivable = netBalance >= 0;
    final absNet = netBalance.abs();
    final canOffset = totalReceivable > 0.001 && totalPayable > 0.001;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        final keyboardInset = MediaQuery.viewInsetsOf(ctx).bottom;
        return AnimatedPadding(
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOut,
          padding: EdgeInsets.only(bottom: keyboardInset),
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            child: _BulkSettleSheetContent(
              contactUuid: contactUuid,
              absNet: absNet,
              isNetReceivable: isNetReceivable,
              canOffset: canOffset,
              l10n: l10n,
              ref: ref,
            ),
          ),
        );
      },
    );
  }

  Widget _buildProgressBar(
    BuildContext context, {
    required String title,
    required double completedAmount,
    required double totalAmount,
    required Color color,
    required AppCurrency currency,
  }) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final percent = totalAmount > 0 ? (completedAmount / totalAmount) : 0.0;
    final safePercent = percent.clamp(0.0, 1.0);

    final formattedCompleted = AmountFormatter.formatWithCurrency(
      completedAmount,
      currency,
    );
    final formattedTotal = AmountFormatter.formatWithCurrency(
      totalAmount,
      currency,
    );

    // Create the text row that will be used for both the background and foreground
    Widget buildTextRow(
        Color completedColor, Color percentageColor, Color totalColor) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Title and Completed amount (left)
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: completedColor.withValues(alpha: 0.8),
                      fontWeight: FontWeight.w600,
                      fontSize: 11,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    formattedCompleted,
                    style: TextStyle(
                      color: completedColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 48), // Space for the center badge
            // Total amount (right)
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    l10n.totalAmount,
                    style: TextStyle(
                      color: totalColor.withValues(alpha: 0.8),
                      fontWeight: FontWeight.w500,
                      fontSize: 11,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    formattedTotal,
                    style: TextStyle(
                      color: totalColor,
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      height: 64, // Expanded vertically to accommodate title and amounts
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Stack(
        children: [
          // Base text (visible on the un-filled portion)
          Align(
            alignment: Alignment.center,
            child: buildTextRow(
              color, // Completed amount color
              theme.colorScheme.onSurfaceVariant, // Percentage color
              theme.colorScheme.onSurfaceVariant, // Total amount color
            ),
          ),
          // The progress fill with clipping for the text inside it
          ClipRect(
            child: Align(
              alignment: Directionality.of(context) == TextDirection.rtl
                  ? Alignment.centerRight
                  : Alignment.centerLeft,
              widthFactor: safePercent,
              child: Container(
                width: double
                    .infinity, // Ensure the container takes full width before clipping
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.75),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Align(
                  alignment: Alignment.center,
                  // The text inside the filled portion (always white)
                  child: buildTextRow(
                    Colors.white,
                    Colors.white,
                    Colors.white,
                  ),
                ),
              ),
            ),
          ),
          // Percentage badge floating in the middle
          Align(
            alignment: Alignment.center,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: theme.cardColor.withValues(alpha: 0.9),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: color.withValues(alpha: 0.3),
                  width: 1,
                ),
              ),
              child: Text(
                '${(safePercent * 100).toStringAsFixed(1)}%',
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showDeleteDialog(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.deleteContactTitle),
        content: Text(l10n.deleteContactConfirmation),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              try {
                final repository = ref.read(contactsRepositoryProvider);
                await repository.deleteContact(contactUuid);
                if (context.mounted) {
                  Navigator.pop(dialogContext); // Close dialog
                  Navigator.pop(context); // Close details screen
                  ToastUtils.showSuccessToast(
                      context, ref, l10n.contactDeletedSuccessfully);
                }
              } catch (e) {
                if (context.mounted) {
                  Navigator.pop(dialogContext);
                  ToastUtils.showErrorToast(
                      context, ref, l10n.errorOccurred(e.toString()));
                }
              }
            },
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
  }
}

class _BulkSettleSheetContent extends StatefulWidget {
  const _BulkSettleSheetContent({
    required this.contactUuid,
    required this.absNet,
    required this.isNetReceivable,
    required this.canOffset,
    required this.l10n,
    required this.ref,
  });

  final String contactUuid;
  final double absNet;
  final bool isNetReceivable;
  final bool canOffset;
  final AppLocalizations l10n;
  final WidgetRef ref;

  @override
  State<_BulkSettleSheetContent> createState() =>
      _BulkSettleSheetContentState();
}

class _BulkSettleSheetContentState extends State<_BulkSettleSheetContent> {
  late final TextEditingController _amountController;
  double _currentAmount = 0.0;
  Account? _selectedAccount;
  bool _offsetOpposite = false;
  bool _submitting = false;

  double get _remainingAmount {
    final remaining = widget.absNet - _currentAmount;
    return remaining < 0 ? 0 : remaining;
  }

  @override
  void initState() {
    super.initState();
    _amountController = TextEditingController();
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _confirm() async {
    final accountUuid = _selectedAccount?.uuid;
    if (accountUuid == null || accountUuid.isEmpty) {
      ToastUtils.showErrorToast(
        context,
        widget.ref,
        widget.l10n.selectAccount,
      );
      return;
    }

    setState(() => _submitting = true);
    try {
      final service =
          widget.ref.read(contactBulkSettlementServiceProvider);
      if (widget.absNet == 0) {
        await service.settleAll(
          widget.contactUuid,
          accountUuid: accountUuid,
        );
      } else {
        final raw = _amountController.text.trim();
        final parsed = double.tryParse(raw) ?? 0;
        if (parsed <= 0) {
          ToastUtils.showErrorToast(
            context,
            widget.ref,
            widget.l10n.errorOccurred('Invalid amount'),
          );
          return;
        }
        final cash = parsed > widget.absNet ? widget.absNet : parsed;
        await service.settleAmount(
          widget.contactUuid,
          cash,
          isNetReceivable: widget.isNetReceivable,
          offsetOpposite: widget.canOffset && _offsetOpposite,
          accountUuid: accountUuid,
        );
      }
      if (!mounted) return;
      ToastUtils.showSuccessToast(
        context,
        widget.ref,
        widget.l10n.bulkSettlementCompleted,
      );
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ToastUtils.showErrorToast(
        context,
        widget.ref,
        widget.l10n.errorOccurred(e.toString()),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final currencyAsync = widget.ref.watch(currentCurrencyProvider);
    final currency = currencyAsync.value;

    if (currency == null) {
      return const SizedBox.shrink();
    }

    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final affix = AmountFormatter.currencyAffix(
      currency.symbol,
      isRtl: isRtl,
    );

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    widget.absNet == 0
                        ? widget.l10n.bulkProcessInBulk
                        : widget.isNetReceivable
                            ? widget.l10n.receivable
                            : widget.l10n.payable,
                    style: theme.textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: _submitting ? null : () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: widget.isNetReceivable
                    ? AppColors.receivableGradient
                    : AppColors.payableGradient,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Text(
                    widget.l10n.remainingNetBalance,
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    AmountFormatter.formatWithCurrency(
                      _remainingAmount,
                      currency,
                    ),
                    textDirection: TextDirection.ltr,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  if (widget.absNet > 0) ...[
                    const SizedBox(height: 12),
                    OutlinedButton(
                      onPressed: _submitting
                          ? null
                          : () {
                              setState(() {
                                _currentAmount = widget.absNet;
                                _amountController.text = widget.absNet
                                    .toStringAsFixed(currency.decimalPlaces);
                              });
                            },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: Colors.white70),
                        visualDensity: VisualDensity.compact,
                      ),
                      child: Text(widget.l10n.settleAll),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (widget.absNet > 0) ...[
              LtrNumberField(
                controller: _amountController,
                decoration: InputDecoration(
                  labelText: widget.l10n.amount,
                  prefixText: affix.prefixText,
                  suffixText: affix.suffixText,
                  border: const OutlineInputBorder(),
                  filled: true,
                ),
                onChanged: (value) {
                  final parsed = double.tryParse(value.trim()) ?? 0;
                  setState(() => _currentAmount = parsed);
                },
              ),
              const SizedBox(height: 12),
            ],
            if (widget.canOffset && widget.absNet > 0) ...[
              DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: theme.colorScheme.outline,
                  ),
                ),
                child: SwitchListTile(
                  contentPadding: const EdgeInsetsDirectional.only(
                    start: 12,
                    end: 8,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  value: _offsetOpposite,
                  onChanged: _submitting
                      ? null
                      : (v) => setState(() => _offsetOpposite = v),
                  title: Text(
                    widget.isNetReceivable
                        ? widget.l10n.bulkOffsetOpenPurchases
                        : widget.l10n.bulkOffsetOpenSales,
                  ),
                  subtitle: Text(
                    widget.l10n.bulkOffsetOppositeHint,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 4),
            ],
            const SizedBox(height: 8),
            AccountPickerField(
              selectedAccount: _selectedAccount,
              excludeCreditCard: widget.isNetReceivable,
              onChanged: (acc) => setState(() => _selectedAccount = acc),
              label: widget.l10n.settlementAccount,
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(
                  Icons.info_outline,
                  size: 14,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    widget.l10n.bulkSettlementAccountHint,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _submitting ? null : _confirm,
                child: _submitting
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(widget.l10n.confirm),
              ),
            ),
          ],
        ),
      ),
    );
  }
}


class _ContactOrdersSection extends ConsumerWidget {
  final String contactUuid;

  const _ContactOrdersSection({required this.contactUuid});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final ordersAsync = ref.watch(ordersForContactStreamProvider(contactUuid));
    final currency = ref.watch(currentCurrencyProvider).value;
    final dateFormat = ref.watch(userProfileProvider).dateFormat;

    return FormSectionCard(
      title: l10n.recentOrders,
      icon: Icons.shopping_bag_outlined,
      accentColor: theme.colorScheme.primary,
      trailing: TextButton.icon(
        onPressed: () {
          showModalBottomSheet<void>(
            context: context,
            builder: (ctx) => SafeArea(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ListTile(
                    leading: Icon(Icons.point_of_sale_rounded,
                        color: AppColors.incomeColor),
                    title: Text(l10n.newSale),
                    onTap: () {
                      Navigator.pop(ctx);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => AddOrderScreen(
                            orderType: orderTypeSale,
                            initialContactUuid: contactUuid,
                          ),
                        ),
                      );
                    },
                  ),
                  ListTile(
                    leading: Icon(Icons.shopping_cart_outlined,
                        color: AppColors.expenseColor),
                    title: Text(l10n.newPurchase),
                    onTap: () {
                      Navigator.pop(ctx);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => AddOrderScreen(
                            orderType: orderTypePurchase,
                            initialContactUuid: contactUuid,
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          );
        },
        icon: const Icon(Icons.add, size: 18),
        label: Text(l10n.add),
      ),
      children: [
        ordersAsync.when(
          data: (orders) {
            if (orders.isEmpty) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  l10n.noOrdersFound,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              );
            }
            final visible = orders.take(8).toList();
            return Column(
              children: [
                for (final order in visible) ...[
                  _ContactOrderTile(
                    order: order,
                    currency: currency,
                    dateFormat: dateFormat,
                  ),
                  if (order != visible.last) const SizedBox(height: 8),
                ],
              ],
            );
          },
          loading: () => const Padding(
            padding: EdgeInsets.all(16),
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (_, __) => const SizedBox.shrink(),
        ),
      ],
    );
  }
}

class _ContactOrderTile extends StatelessWidget {
  final Order order;
  final AppCurrency? currency;
  final String dateFormat;

  const _ContactOrderTile({
    required this.order,
    required this.currency,
    required this.dateFormat,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final isSale = order.orderType == orderTypeSale;
    final accent =
        isSale ? AppColors.receivableColor : AppColors.payableColor;
    final due = orderBalanceDue(order);
    final showDue = due > 0.001;

    return HoverBorderCard(
      accent: accent,
      borderRadius: 14,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => OrderDetailScreen(orderUuid: order.uuid),
        ),
      ),
      child: Row(
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: accent.withValues(alpha: 0.15),
                child: Icon(
                  isSale
                      ? Icons.point_of_sale_rounded
                      : Icons.shopping_cart_outlined,
                  color: accent,
                  size: 20,
                ),
              ),
              if (order.isNotSynced)
                const Positioned(
                  right: -2,
                  top: -2,
                  child: PendingSyncCornerBadge(iconSize: 10),
                ),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  order.orderNumber,
                  style: theme.textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Text(
                  '${isSale ? l10n.sale : l10n.purchase} · ${AppDateFormatter.formatDate(order.orderDate, pattern: dateFormat)}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                if (showDue) ...[
                  const SizedBox(height: 2),
                  Text(
                    '${l10n.balanceDue}: ${currency != null ? AmountFormatter.formatWithCurrency(due, currency!) : due.toStringAsFixed(2)}',
                    textDirection: TextDirection.ltr,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: accent,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                currency != null
                    ? AmountFormatter.formatWithCurrency(
                        order.totalAmount, currency!)
                    : order.totalAmount.toStringAsFixed(2),
                textDirection: TextDirection.ltr,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: accent,
                ),
              ),
              const SizedBox(height: 4),
              OrderStatusChip(
                label: paymentStatusLabel(l10n, order.paymentStatus),
                color: paymentStatusColor(order.orderType, order.paymentStatus),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Customer / supplier role tag with light-mode-friendly contrast.
class _ContactRoleChip extends StatelessWidget {
  const _ContactRoleChip({
    required this.label,
    required this.icon,
    required this.color,
  });

  final String label;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isLight = theme.brightness == Brightness.light;
    // Amber (payable) washes out on light surfaces — darken ink for labels.
    final ink = isLight
        ? Color.lerp(color, Colors.black, 0.28)!
        : color;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: ink.withValues(alpha: isLight ? 0.14 : 0.22),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: ink.withValues(alpha: isLight ? 0.55 : 0.45),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: ink),
          Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(
              color: ink,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

