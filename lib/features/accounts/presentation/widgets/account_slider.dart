import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flowkarobar/core/database/database.dart';
import 'package:flowkarobar/core/theme/app_colors.dart';
import 'package:flowkarobar/core/utils/amount_formatter.dart';
import 'package:flowkarobar/core/utils/icon_helper.dart';
import 'package:flowkarobar/features/accounts/domain/models/account_models.dart';
import 'package:flowkarobar/features/accounts/presentation/providers/accounts_provider.dart';
import 'package:flowkarobar/features/premium/domain/premium_gate.dart';
import 'package:flowkarobar/features/premium/domain/premium_provider.dart';
import 'package:flowkarobar/features/accounts/presentation/screens/account_detail_screen.dart';
import 'package:flowkarobar/features/accounts/presentation/widgets/account_card_background_patterns.dart';
import 'package:flowkarobar/l10n/app_localizations.dart';
import 'package:flowkarobar/shared/providers/currency_provider.dart';
import 'package:material_symbols_icons/symbols.dart';

/// A reusable horizontal slider for accounts, matching the accounts screen layout and premium locks.
class AccountSlider extends ConsumerWidget {
  final bool showHeader;
  const AccountSlider({super.key, this.showHeader = false});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final accountsAsync = ref.watch(accountsWithBalanceProvider);
    final isPremium = ref.watch(premiumProvider).isPremium;

    return SizedBox(
      width: double.infinity,
      child: accountsAsync.when(
        data: (accounts) {
          if (accounts.isEmpty) return const SizedBox.shrink();

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                height: 242, // Increased height to accommodate bottom padding for shadows
                width: double.infinity,
                child: accounts.length == 1
                    ? Padding(
                        // Match accounts_screen single row: symmetric inset, top aligned with multi slider.
                        padding: const EdgeInsets.only(
                          left: 0,
                          right: 0,
                          top: 0,
                          bottom: 0,
                        ),
                        child: _buildSingleAccountCard(
                          context,
                          accounts.single,
                          isPremium,
                        ),
                      )
                    : ListView.builder(
                        scrollDirection: Axis.horizontal,
                        clipBehavior: Clip.none,
                        padding: const EdgeInsets.only(
                          left: 12,
                          right: 20,
                          top: 0,
                          bottom: 12, // Extra bottom padding so shadows don't get cropped
                        ),
                        itemCount: accounts.length,
                        itemBuilder: (context, index) {
                          final awb = accounts[index];
                          final isLocked = !isPremium &&
                              (awb.account.addSeq ?? 0) >
                                  PremiumGate.accountTotalLimit;
                          return _AccountCard(
                            awb: awb,
                            isLocked: isLocked,
                            onTap: isLocked
                                ? () => PremiumGate.showPremiumDialog(context)
                                : () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) =>
                                            AccountDetailScreen(
                                                accountUuid:
                                                    awb.account.uuid),
                                      ),
                                    );
                                  },
                          );
                        },
                      ),
              ),
            ],
          );
        },
        loading: () => const SizedBox(
          height: 242,
          child: Center(child: CircularProgressIndicator()),
        ),
        error: (_, __) => const SizedBox.shrink(),
      ),
    );
  }

  static Widget _buildSingleAccountCard(
    BuildContext context,
    AccountWithBalance awb,
    bool isPremium,
  ) {
    final isLocked =
        !isPremium && (awb.account.addSeq ?? 0) > PremiumGate.accountTotalLimit;
    return _AccountCard(
      expandHorizontally: true,
      awb: awb,
      isLocked: isLocked,
      onTap: isLocked
          ? () => PremiumGate.showPremiumDialog(context)
          : () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => AccountDetailScreen(
                    accountUuid: awb.account.uuid,
                  ),
                ),
              );
            },
    );
  }
}

class _AccountCard extends ConsumerStatefulWidget {
  final AccountWithBalance awb;
  final VoidCallback onTap;
  final bool isLocked;

  /// Single card in slider: grow to full row width (parent must be width-bounded).
  final bool expandHorizontally;

  const _AccountCard({
    required this.awb,
    required this.onTap,
    this.isLocked = false,
    this.expandHorizontally = false,
  });

  @override
  ConsumerState<_AccountCard> createState() => _AccountCardState();
}

class _AccountCardState extends ConsumerState<_AccountCard> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final awb = widget.awb;
    final isLocked = widget.isLocked;
    final expandHorizontally = widget.expandHorizontally;
    final onTap = widget.onTap;

    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final currencyAsync = ref.watch(currentCurrencyProvider);
    final currency = currencyAsync.value;

    if (currency == null) {
      return const SizedBox.shrink();
    }

    final symbol = currency.symbol;
    final decimals = currency.decimalPlaces;
    final acc = awb.account;
    final type = awb.type;

    final accountColor = acc.color != null
        ? Color(int.parse(acc.color!.replaceAll('#', '0xFF')))
        : theme.colorScheme.primary;
    final iconData = IconHelper.getIconData(acc.icon) ?? _defaultIcon(type);
    final isDark = theme.brightness == Brightness.dark;

    final balanceText = type.isCreditCard
        ? (awb.creditBalance > 0
            ? AmountFormatter.formatWithCurrency(
                awb.creditBalance, currency)
            : '($symbol${AmountFormatter.formatAmount(awb.balance.abs(), decimals, scaleFactor: currency.scaleFactor)})')
        : AmountFormatter.formatWithCurrency(awb.balance, currency);

    return Container(
      margin: EdgeInsets.symmetric(
        horizontal: expandHorizontally ? 0 : 4,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: accountColor.withValues(alpha: isDark ? 0.5 : 0.7),
            blurRadius: 8,
            spreadRadius: 2,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: SizedBox(
          width: expandHorizontally ? double.infinity : 280,
          height: 185,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onTap,
              onHover: (hovering) {
                setState(() {
                  _isHovered = hovering;
                });
              },
              hoverColor: Colors.transparent,
              borderRadius: BorderRadius.circular(24),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Opacity(
                    opacity: isLocked ? 0.5 : 1.0,
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: _accountCardGradient(accountColor, theme),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: _isHovered
                              ? Colors.white
                              : Colors.white.withValues(alpha: 0.15),
                          width: 1,
                        ),
                      ),
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Positioned.fill(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(24),
                              child: CustomPaint(
                                painter: accountCardBackgroundPainter(type),
                              ),
                            ),
                          ),
                          accountCardDecorativeBackgroundIcon(iconData),
                          Padding(
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      width: 44,
                                      height: 44,
                                      decoration: BoxDecoration(
                                        color: Colors.white
                                            .withValues(alpha: 0.2),
                                        borderRadius:
                                            BorderRadius.circular(12),
                                      ),
                                      alignment: Alignment.center,
                                      child: Icon(iconData,
                                          color: Colors.white, size: 24),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            acc.name,
                                            style: theme.textTheme.titleMedium
                                                ?.copyWith(
                                              fontWeight: FontWeight.bold,
                                              color: Colors.white,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          Text(
                                            _typeLabel(l10n, type),
                                            style: theme.textTheme.bodySmall
                                                ?.copyWith(
                                              color: Colors.white
                                                  .withValues(alpha: 0.8),
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ],
                                      ),
                                    ),
                                    if (type.isCreditCard)
                                      Container(
                                        width: 35,
                                        height: 25,
                                        decoration: BoxDecoration(
                                          gradient: LinearGradient(
                                            colors: [
                                              Colors.yellow.shade700,
                                              Colors.yellow.shade200,
                                              Colors.yellow.shade700,
                                            ],
                                          ),
                                          borderRadius:
                                              BorderRadius.circular(4),
                                          boxShadow: [
                                            BoxShadow(
                                              color: Colors.black
                                                  .withValues(alpha: 0.2),
                                              blurRadius: 2,
                                            ),
                                          ],
                                        ),
                                      ),
                                  ],
                                ),
                                const Spacer(),
                                Text(
                                  type.isCreditCard
                                      ? (awb.creditBalance > 0
                                          ? l10n.creditBalance
                                          : l10n.outstandingBalance)
                                      : l10n.currentBalance,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color:
                                        Colors.white.withValues(alpha: 0.7),
                                    letterSpacing: 0.5,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 4),
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    balanceText,
                                    style: theme.textTheme.headlineSmall
                                        ?.copyWith(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                if (type.isCreditCard &&
                                    (awb.dueAmount ?? 0.0) > 0) ...[
                                  const SizedBox(height: 8),
                                  _DueBadge(
                                    dueAmount: awb.dueAmount ?? 0.0,
                                    currency: currency,
                                    isDark: true,
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (isLocked)
                    Positioned(
                      top: 12,
                      right: 12,
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: const BoxDecoration(
                          color: Colors.white24,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.lock,
                          size: 16,
                          color: Colors.white,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  LinearGradient _accountCardGradient(Color accountColor, ThemeData theme) {
    final isDark = theme.brightness == Brightness.dark;
    if (isDark) {
      return LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          accountColor,
          Color.lerp(accountColor, theme.colorScheme.surface, 0.3)!,
        ],
      );
    }
    return LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        accountColor,
        Color.lerp(accountColor, Colors.black, 0.1)!,
      ],
    );
  }

  IconData _defaultIcon(AccountType type) {
    switch (type) {
      case AccountType.cash:
        return Symbols.payments;
      case AccountType.bank:
        return Symbols.account_balance;
      case AccountType.savings:
        return Symbols.savings;
      case AccountType.creditCard:
        return Symbols.credit_card;
    }
  }

  String _typeLabel(AppLocalizations l10n, AccountType type) {
    switch (type) {
      case AccountType.cash:
        return l10n.cash;
      case AccountType.bank:
        return l10n.bank;
      case AccountType.savings:
        return l10n.savings;
      case AccountType.creditCard:
        return l10n.creditCard;
    }
  }
}

class _DueBadge extends StatelessWidget {
  final double dueAmount;
  final AppCurrency currency;
  final bool isDark;

  const _DueBadge({
    required this.dueAmount,
    required this.currency,
    this.isDark = false,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withValues(alpha: 0.2)
            : AppColors.expenseColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        '${l10n.due}: ${AmountFormatter.formatWithCurrency(dueAmount, currency)}',
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: isDark ? Colors.white : AppColors.expenseColor,
              fontWeight: FontWeight.w600,
            ),
      ),
    );
  }
}
