import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flowkarobar/core/theme/app_colors.dart';
import 'package:flowkarobar/features/inventory/presentation/screens/add_product_screen.dart';
import 'package:flowkarobar/features/orders/presentation/screens/add_order_screen.dart';
import 'package:flowkarobar/features/orders/presentation/screens/orders_list_screen.dart';
import 'package:flowkarobar/features/orders/presentation/widgets/order_widgets.dart';
import 'package:flowkarobar/features/premium/domain/premium_gate.dart';
import 'package:flowkarobar/features/production/presentation/screens/add_production_order_screen.dart';
import 'package:flowkarobar/features/transactions/presentation/screens/add_transaction_screen.dart';
import 'package:flowkarobar/l10n/app_localizations.dart';

/// Finflow center-button create hub: sale / purchase / payment first,
/// then secondary creates (stock, production, cash entry).
Future<void> showOrderActionSheet(BuildContext context, WidgetRef ref) {
  final l10n = AppLocalizations.of(context)!;
  final theme = Theme.of(context);

  void push(BuildContext sheetContext, Widget screen) {
    Navigator.pop(sheetContext);
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
  }

  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (sheetContext) => SafeArea(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.createHubTitle,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    l10n.createHubDesc,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 4),
            _ActionTile(
              icon: Icons.point_of_sale_rounded,
              color: AppColors.incomeColor,
              title: l10n.newSale,
              onTap: () {
                if (!PremiumGate.ensurePremium(context, ref)) return;
                push(
                  sheetContext,
                  const AddOrderScreen(orderType: orderTypeSale),
                );
              },
            ),
            _ActionTile(
              icon: Icons.shopping_cart_outlined,
              color: AppColors.expenseColor,
              title: l10n.newPurchase,
              onTap: () => push(
                sheetContext,
                const AddOrderScreen(orderType: orderTypePurchase),
              ),
            ),
            _ActionTile(
              icon: Icons.payments_outlined,
              color: theme.colorScheme.primary,
              title: l10n.recordPayment,
              onTap: () {
                Navigator.pop(sheetContext);
                _showPaymentSheet(context);
              },
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
              child: Text(
                l10n.createHubOther,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            _ActionTile(
              icon: Icons.inventory_2_outlined,
              color: AppColors.stockSectionColor,
              title: l10n.addProduct,
              onTap: () => push(sheetContext, const AddProductScreen()),
            ),
            _ActionTile(
              icon: Icons.precision_manufacturing_outlined,
              color: AppColors.productionSectionColor,
              title: l10n.newProductionOrder,
              onTap: () {
                if (!PremiumGate.ensurePremium(context, ref)) return;
                push(sheetContext, const AddProductionOrderScreen());
              },
            ),
            _ActionTile(
              icon: Icons.swap_vert_rounded,
              color: theme.colorScheme.secondary,
              title: l10n.addTransaction,
              subtitle: l10n.createHubCashEntryHint,
              onTap: () =>
                  push(sheetContext, const AddTransactionScreen()),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    ),
  );
}

Future<void> _showPaymentSheet(BuildContext context) {
  final l10n = AppLocalizations.of(context)!;

  void open(BuildContext sheetContext, int tab) {
    Navigator.pop(sheetContext);
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => OrdersListScreen(initialTab: tab)),
    );
  }

  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (sheetContext) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _ActionTile(
            icon: Icons.south_west_rounded,
            color: AppColors.receivableColor,
            title: l10n.collectPayment,
            onTap: () => open(sheetContext, 0),
          ),
          _ActionTile(
            icon: Icons.north_east_rounded,
            color: AppColors.payableColor,
            title: l10n.payToSupplier,
            onTap: () => open(sheetContext, 1),
          ),
          const SizedBox(height: 8),
        ],
      ),
    ),
  );
}

class _ActionTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;

  const _ActionTile({
    required this.icon,
    required this.color,
    required this.title,
    required this.onTap,
    this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: color.withValues(alpha: 0.15),
        child: Icon(icon, color: color),
      ),
      title: Text(title),
      subtitle: subtitle != null
          ? Text(
              subtitle!,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            )
          : null,
      onTap: onTap,
    );
  }
}
