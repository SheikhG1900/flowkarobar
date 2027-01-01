import 'package:flutter/material.dart';
import 'package:flowkarobar/core/theme/app_colors.dart';
import 'package:flowkarobar/core/theme/app_theme.dart';

/// Customizable appearance tokens.
/// v1: money colors. v2: surfaces. v3 Modules: section chrome
/// (shell: dashboard/orders/stock/more; features: transactions/contacts/
/// accounts/analytics/catalogs/categories/production).
/// v4 Advanced: ColorScheme primary/secondary roles.
/// Business accent drives ThemeData primary / ColorScheme defaults and is NOT
/// editable here. Module defaults are fixed section colors, never the accent.
/// Light and dark profiles are stored separately.
class AppearanceColors {
  final Color? incomeLight;
  final Color? incomeDark;
  final Color? expenseLight;
  final Color? expenseDark;
  final Color? receivableLight;
  final Color? receivableDark;
  final Color? payableLight;
  final Color? payableDark;
  final Color? backgroundLight;
  final Color? backgroundDark;
  final Color? cardLight;
  final Color? cardDark;
  final Color? textLight;
  final Color? textDark;
  final Color? textSecondaryLight;
  final Color? textSecondaryDark;
  final Color? dashboardLight;
  final Color? dashboardDark;
  final Color? ordersLight;
  final Color? ordersDark;
  final Color? stockLight;
  final Color? stockDark;
  final Color? moreLight;
  final Color? moreDark;
  final Color? transactionsLight;
  final Color? transactionsDark;
  final Color? contactsLight;
  final Color? contactsDark;
  final Color? accountsLight;
  final Color? accountsDark;
  final Color? analyticsLight;
  final Color? analyticsDark;
  final Color? catalogsLight;
  final Color? catalogsDark;
  final Color? categoriesLight;
  final Color? categoriesDark;
  final Color? productionLight;
  final Color? productionDark;
  final Color? schemePrimaryLight;
  final Color? schemePrimaryDark;
  final Color? schemeOnPrimaryLight;
  final Color? schemeOnPrimaryDark;
  final Color? schemePrimaryContainerLight;
  final Color? schemePrimaryContainerDark;
  final Color? schemeOnPrimaryContainerLight;
  final Color? schemeOnPrimaryContainerDark;
  final Color? schemeSecondaryLight;
  final Color? schemeSecondaryDark;
  final Color? schemeOnSecondaryLight;
  final Color? schemeOnSecondaryDark;
  final Color? schemeSecondaryContainerLight;
  final Color? schemeSecondaryContainerDark;
  final Color? schemeOnSecondaryContainerLight;
  final Color? schemeOnSecondaryContainerDark;
  final Color? schemeSurfaceLight;
  final Color? schemeSurfaceDark;
  final Color? schemeOnSurfaceLight;
  final Color? schemeOnSurfaceDark;
  final Color? schemeSurfaceContainerHighestLight;
  final Color? schemeSurfaceContainerHighestDark;
  final Color? schemeOnSurfaceVariantLight;
  final Color? schemeOnSurfaceVariantDark;
  final Color? schemeOutlineLight;
  final Color? schemeOutlineDark;
  final Color? schemeOutlineVariantLight;
  final Color? schemeOutlineVariantDark;

  const AppearanceColors({
    this.incomeLight,
    this.incomeDark,
    this.expenseLight,
    this.expenseDark,
    this.receivableLight,
    this.receivableDark,
    this.payableLight,
    this.payableDark,
    this.backgroundLight,
    this.backgroundDark,
    this.cardLight,
    this.cardDark,
    this.textLight,
    this.textDark,
    this.textSecondaryLight,
    this.textSecondaryDark,
    this.dashboardLight,
    this.dashboardDark,
    this.ordersLight,
    this.ordersDark,
    this.stockLight,
    this.stockDark,
    this.moreLight,
    this.moreDark,
    this.transactionsLight,
    this.transactionsDark,
    this.contactsLight,
    this.contactsDark,
    this.accountsLight,
    this.accountsDark,
    this.analyticsLight,
    this.analyticsDark,
    this.catalogsLight,
    this.catalogsDark,
    this.categoriesLight,
    this.categoriesDark,
    this.productionLight,
    this.productionDark,
    this.schemePrimaryLight,
    this.schemePrimaryDark,
    this.schemeOnPrimaryLight,
    this.schemeOnPrimaryDark,
    this.schemePrimaryContainerLight,
    this.schemePrimaryContainerDark,
    this.schemeOnPrimaryContainerLight,
    this.schemeOnPrimaryContainerDark,
    this.schemeSecondaryLight,
    this.schemeSecondaryDark,
    this.schemeOnSecondaryLight,
    this.schemeOnSecondaryDark,
    this.schemeSecondaryContainerLight,
    this.schemeSecondaryContainerDark,
    this.schemeOnSecondaryContainerLight,
    this.schemeOnSecondaryContainerDark,
    this.schemeSurfaceLight,
    this.schemeSurfaceDark,
    this.schemeOnSurfaceLight,
    this.schemeOnSurfaceDark,
    this.schemeSurfaceContainerHighestLight,
    this.schemeSurfaceContainerHighestDark,
    this.schemeOnSurfaceVariantLight,
    this.schemeOnSurfaceVariantDark,
    this.schemeOutlineLight,
    this.schemeOutlineDark,
    this.schemeOutlineVariantLight,
    this.schemeOutlineVariantDark,
  });

  static const empty = AppearanceColors();

  bool get isEmpty =>
      incomeLight == null &&
      incomeDark == null &&
      expenseLight == null &&
      expenseDark == null &&
      receivableLight == null &&
      receivableDark == null &&
      payableLight == null &&
      payableDark == null &&
      backgroundLight == null &&
      backgroundDark == null &&
      cardLight == null &&
      cardDark == null &&
      textLight == null &&
      textDark == null &&
      textSecondaryLight == null &&
      textSecondaryDark == null &&
      dashboardLight == null &&
      dashboardDark == null &&
      ordersLight == null &&
      ordersDark == null &&
      stockLight == null &&
      stockDark == null &&
      moreLight == null &&
      moreDark == null &&
      transactionsLight == null &&
      transactionsDark == null &&
      contactsLight == null &&
      contactsDark == null &&
      accountsLight == null &&
      accountsDark == null &&
      analyticsLight == null &&
      analyticsDark == null &&
      catalogsLight == null &&
      catalogsDark == null &&
      categoriesLight == null &&
      categoriesDark == null &&
      productionLight == null &&
      productionDark == null &&
      schemePrimaryLight == null &&
      schemePrimaryDark == null &&
      schemeOnPrimaryLight == null &&
      schemeOnPrimaryDark == null &&
      schemePrimaryContainerLight == null &&
      schemePrimaryContainerDark == null &&
      schemeOnPrimaryContainerLight == null &&
      schemeOnPrimaryContainerDark == null &&
      schemeSecondaryLight == null &&
      schemeSecondaryDark == null &&
      schemeOnSecondaryLight == null &&
      schemeOnSecondaryDark == null &&
      schemeSecondaryContainerLight == null &&
      schemeSecondaryContainerDark == null &&
      schemeOnSecondaryContainerLight == null &&
      schemeOnSecondaryContainerDark == null &&
      schemeSurfaceLight == null &&
      schemeSurfaceDark == null &&
      schemeOnSurfaceLight == null &&
      schemeOnSurfaceDark == null &&
      schemeSurfaceContainerHighestLight == null &&
      schemeSurfaceContainerHighestDark == null &&
      schemeOnSurfaceVariantLight == null &&
      schemeOnSurfaceVariantDark == null &&
      schemeOutlineLight == null &&
      schemeOutlineDark == null &&
      schemeOutlineVariantLight == null &&
      schemeOutlineVariantDark == null;

  AppearanceColors copyWith({
    Color? incomeLight,
    Color? incomeDark,
    Color? expenseLight,
    Color? expenseDark,
    Color? receivableLight,
    Color? receivableDark,
    Color? payableLight,
    Color? payableDark,
    Color? backgroundLight,
    Color? backgroundDark,
    Color? cardLight,
    Color? cardDark,
    Color? textLight,
    Color? textDark,
    Color? textSecondaryLight,
    Color? textSecondaryDark,
    Color? dashboardLight,
    Color? dashboardDark,
    Color? ordersLight,
    Color? ordersDark,
    Color? stockLight,
    Color? stockDark,
    Color? moreLight,
    Color? moreDark,
    Color? transactionsLight,
    Color? transactionsDark,
    Color? contactsLight,
    Color? contactsDark,
    Color? accountsLight,
    Color? accountsDark,
    Color? analyticsLight,
    Color? analyticsDark,
    Color? catalogsLight,
    Color? catalogsDark,
    Color? categoriesLight,
    Color? categoriesDark,
    Color? productionLight,
    Color? productionDark,
    Color? schemePrimaryLight,
    Color? schemePrimaryDark,
    Color? schemeOnPrimaryLight,
    Color? schemeOnPrimaryDark,
    Color? schemePrimaryContainerLight,
    Color? schemePrimaryContainerDark,
    Color? schemeOnPrimaryContainerLight,
    Color? schemeOnPrimaryContainerDark,
    Color? schemeSecondaryLight,
    Color? schemeSecondaryDark,
    Color? schemeOnSecondaryLight,
    Color? schemeOnSecondaryDark,
    Color? schemeSecondaryContainerLight,
    Color? schemeSecondaryContainerDark,
    Color? schemeOnSecondaryContainerLight,
    Color? schemeOnSecondaryContainerDark,
    Color? schemeSurfaceLight,
    Color? schemeSurfaceDark,
    Color? schemeOnSurfaceLight,
    Color? schemeOnSurfaceDark,
    Color? schemeSurfaceContainerHighestLight,
    Color? schemeSurfaceContainerHighestDark,
    Color? schemeOnSurfaceVariantLight,
    Color? schemeOnSurfaceVariantDark,
    Color? schemeOutlineLight,
    Color? schemeOutlineDark,
    Color? schemeOutlineVariantLight,
    Color? schemeOutlineVariantDark,
    bool clearIncomeLight = false,
    bool clearIncomeDark = false,
    bool clearExpenseLight = false,
    bool clearExpenseDark = false,
    bool clearReceivableLight = false,
    bool clearReceivableDark = false,
    bool clearPayableLight = false,
    bool clearPayableDark = false,
    bool clearBackgroundLight = false,
    bool clearBackgroundDark = false,
    bool clearCardLight = false,
    bool clearCardDark = false,
    bool clearTextLight = false,
    bool clearTextDark = false,
    bool clearTextSecondaryLight = false,
    bool clearTextSecondaryDark = false,
    bool clearDashboardLight = false,
    bool clearDashboardDark = false,
    bool clearOrdersLight = false,
    bool clearOrdersDark = false,
    bool clearStockLight = false,
    bool clearStockDark = false,
    bool clearMoreLight = false,
    bool clearMoreDark = false,
    bool clearTransactionsLight = false,
    bool clearTransactionsDark = false,
    bool clearContactsLight = false,
    bool clearContactsDark = false,
    bool clearAccountsLight = false,
    bool clearAccountsDark = false,
    bool clearAnalyticsLight = false,
    bool clearAnalyticsDark = false,
    bool clearCatalogsLight = false,
    bool clearCatalogsDark = false,
    bool clearCategoriesLight = false,
    bool clearCategoriesDark = false,
    bool clearProductionLight = false,
    bool clearProductionDark = false,
    bool clearSchemePrimaryLight = false,
    bool clearSchemePrimaryDark = false,
    bool clearSchemeOnPrimaryLight = false,
    bool clearSchemeOnPrimaryDark = false,
    bool clearSchemePrimaryContainerLight = false,
    bool clearSchemePrimaryContainerDark = false,
    bool clearSchemeOnPrimaryContainerLight = false,
    bool clearSchemeOnPrimaryContainerDark = false,
    bool clearSchemeSecondaryLight = false,
    bool clearSchemeSecondaryDark = false,
    bool clearSchemeOnSecondaryLight = false,
    bool clearSchemeOnSecondaryDark = false,
    bool clearSchemeSecondaryContainerLight = false,
    bool clearSchemeSecondaryContainerDark = false,
    bool clearSchemeOnSecondaryContainerLight = false,
    bool clearSchemeOnSecondaryContainerDark = false,
    bool clearSchemeSurfaceLight = false,
    bool clearSchemeSurfaceDark = false,
    bool clearSchemeOnSurfaceLight = false,
    bool clearSchemeOnSurfaceDark = false,
    bool clearSchemeSurfaceContainerHighestLight = false,
    bool clearSchemeSurfaceContainerHighestDark = false,
    bool clearSchemeOnSurfaceVariantLight = false,
    bool clearSchemeOnSurfaceVariantDark = false,
    bool clearSchemeOutlineLight = false,
    bool clearSchemeOutlineDark = false,
    bool clearSchemeOutlineVariantLight = false,
    bool clearSchemeOutlineVariantDark = false,
  }) {
    return AppearanceColors(
      incomeLight: clearIncomeLight ? null : (incomeLight ?? this.incomeLight),
      incomeDark: clearIncomeDark ? null : (incomeDark ?? this.incomeDark),
      expenseLight:
          clearExpenseLight ? null : (expenseLight ?? this.expenseLight),
      expenseDark: clearExpenseDark ? null : (expenseDark ?? this.expenseDark),
      receivableLight: clearReceivableLight
          ? null
          : (receivableLight ?? this.receivableLight),
      receivableDark:
          clearReceivableDark ? null : (receivableDark ?? this.receivableDark),
      payableLight:
          clearPayableLight ? null : (payableLight ?? this.payableLight),
      payableDark: clearPayableDark ? null : (payableDark ?? this.payableDark),
      backgroundLight: clearBackgroundLight
          ? null
          : (backgroundLight ?? this.backgroundLight),
      backgroundDark:
          clearBackgroundDark ? null : (backgroundDark ?? this.backgroundDark),
      cardLight: clearCardLight ? null : (cardLight ?? this.cardLight),
      cardDark: clearCardDark ? null : (cardDark ?? this.cardDark),
      textLight: clearTextLight ? null : (textLight ?? this.textLight),
      textDark: clearTextDark ? null : (textDark ?? this.textDark),
      textSecondaryLight: clearTextSecondaryLight
          ? null
          : (textSecondaryLight ?? this.textSecondaryLight),
      textSecondaryDark: clearTextSecondaryDark
          ? null
          : (textSecondaryDark ?? this.textSecondaryDark),
      dashboardLight:
          clearDashboardLight ? null : (dashboardLight ?? this.dashboardLight),
      dashboardDark:
          clearDashboardDark ? null : (dashboardDark ?? this.dashboardDark),
      ordersLight: clearOrdersLight ? null : (ordersLight ?? this.ordersLight),
      ordersDark: clearOrdersDark ? null : (ordersDark ?? this.ordersDark),
      stockLight: clearStockLight ? null : (stockLight ?? this.stockLight),
      stockDark: clearStockDark ? null : (stockDark ?? this.stockDark),
      moreLight: clearMoreLight ? null : (moreLight ?? this.moreLight),
      moreDark: clearMoreDark ? null : (moreDark ?? this.moreDark),
      transactionsLight: clearTransactionsLight
          ? null
          : (transactionsLight ?? this.transactionsLight),
      transactionsDark: clearTransactionsDark
          ? null
          : (transactionsDark ?? this.transactionsDark),
      contactsLight:
          clearContactsLight ? null : (contactsLight ?? this.contactsLight),
      contactsDark:
          clearContactsDark ? null : (contactsDark ?? this.contactsDark),
      accountsLight:
          clearAccountsLight ? null : (accountsLight ?? this.accountsLight),
      accountsDark:
          clearAccountsDark ? null : (accountsDark ?? this.accountsDark),
      analyticsLight:
          clearAnalyticsLight ? null : (analyticsLight ?? this.analyticsLight),
      analyticsDark:
          clearAnalyticsDark ? null : (analyticsDark ?? this.analyticsDark),
      catalogsLight:
          clearCatalogsLight ? null : (catalogsLight ?? this.catalogsLight),
      catalogsDark:
          clearCatalogsDark ? null : (catalogsDark ?? this.catalogsDark),
      categoriesLight: clearCategoriesLight
          ? null
          : (categoriesLight ?? this.categoriesLight),
      categoriesDark:
          clearCategoriesDark ? null : (categoriesDark ?? this.categoriesDark),
      productionLight: clearProductionLight
          ? null
          : (productionLight ?? this.productionLight),
      productionDark:
          clearProductionDark ? null : (productionDark ?? this.productionDark),
      schemePrimaryLight: clearSchemePrimaryLight
          ? null
          : (schemePrimaryLight ?? this.schemePrimaryLight),
      schemePrimaryDark: clearSchemePrimaryDark
          ? null
          : (schemePrimaryDark ?? this.schemePrimaryDark),
      schemeOnPrimaryLight: clearSchemeOnPrimaryLight
          ? null
          : (schemeOnPrimaryLight ?? this.schemeOnPrimaryLight),
      schemeOnPrimaryDark: clearSchemeOnPrimaryDark
          ? null
          : (schemeOnPrimaryDark ?? this.schemeOnPrimaryDark),
      schemePrimaryContainerLight: clearSchemePrimaryContainerLight
          ? null
          : (schemePrimaryContainerLight ?? this.schemePrimaryContainerLight),
      schemePrimaryContainerDark: clearSchemePrimaryContainerDark
          ? null
          : (schemePrimaryContainerDark ?? this.schemePrimaryContainerDark),
      schemeOnPrimaryContainerLight: clearSchemeOnPrimaryContainerLight
          ? null
          : (schemeOnPrimaryContainerLight ??
              this.schemeOnPrimaryContainerLight),
      schemeOnPrimaryContainerDark: clearSchemeOnPrimaryContainerDark
          ? null
          : (schemeOnPrimaryContainerDark ?? this.schemeOnPrimaryContainerDark),
      schemeSecondaryLight: clearSchemeSecondaryLight
          ? null
          : (schemeSecondaryLight ?? this.schemeSecondaryLight),
      schemeSecondaryDark: clearSchemeSecondaryDark
          ? null
          : (schemeSecondaryDark ?? this.schemeSecondaryDark),
      schemeOnSecondaryLight: clearSchemeOnSecondaryLight
          ? null
          : (schemeOnSecondaryLight ?? this.schemeOnSecondaryLight),
      schemeOnSecondaryDark: clearSchemeOnSecondaryDark
          ? null
          : (schemeOnSecondaryDark ?? this.schemeOnSecondaryDark),
      schemeSecondaryContainerLight: clearSchemeSecondaryContainerLight
          ? null
          : (schemeSecondaryContainerLight ??
              this.schemeSecondaryContainerLight),
      schemeSecondaryContainerDark: clearSchemeSecondaryContainerDark
          ? null
          : (schemeSecondaryContainerDark ?? this.schemeSecondaryContainerDark),
      schemeOnSecondaryContainerLight: clearSchemeOnSecondaryContainerLight
          ? null
          : (schemeOnSecondaryContainerLight ??
              this.schemeOnSecondaryContainerLight),
      schemeOnSecondaryContainerDark: clearSchemeOnSecondaryContainerDark
          ? null
          : (schemeOnSecondaryContainerDark ??
              this.schemeOnSecondaryContainerDark),
      schemeSurfaceLight: clearSchemeSurfaceLight
          ? null
          : (schemeSurfaceLight ?? this.schemeSurfaceLight),
      schemeSurfaceDark: clearSchemeSurfaceDark
          ? null
          : (schemeSurfaceDark ?? this.schemeSurfaceDark),
      schemeOnSurfaceLight: clearSchemeOnSurfaceLight
          ? null
          : (schemeOnSurfaceLight ?? this.schemeOnSurfaceLight),
      schemeOnSurfaceDark: clearSchemeOnSurfaceDark
          ? null
          : (schemeOnSurfaceDark ?? this.schemeOnSurfaceDark),
      schemeSurfaceContainerHighestLight:
          clearSchemeSurfaceContainerHighestLight
              ? null
              : (schemeSurfaceContainerHighestLight ??
                  this.schemeSurfaceContainerHighestLight),
      schemeSurfaceContainerHighestDark: clearSchemeSurfaceContainerHighestDark
          ? null
          : (schemeSurfaceContainerHighestDark ??
              this.schemeSurfaceContainerHighestDark),
      schemeOnSurfaceVariantLight: clearSchemeOnSurfaceVariantLight
          ? null
          : (schemeOnSurfaceVariantLight ?? this.schemeOnSurfaceVariantLight),
      schemeOnSurfaceVariantDark: clearSchemeOnSurfaceVariantDark
          ? null
          : (schemeOnSurfaceVariantDark ?? this.schemeOnSurfaceVariantDark),
      schemeOutlineLight: clearSchemeOutlineLight
          ? null
          : (schemeOutlineLight ?? this.schemeOutlineLight),
      schemeOutlineDark: clearSchemeOutlineDark
          ? null
          : (schemeOutlineDark ?? this.schemeOutlineDark),
      schemeOutlineVariantLight: clearSchemeOutlineVariantLight
          ? null
          : (schemeOutlineVariantLight ?? this.schemeOutlineVariantLight),
      schemeOutlineVariantDark: clearSchemeOutlineVariantDark
          ? null
          : (schemeOutlineVariantDark ?? this.schemeOutlineVariantDark),
    );
  }

  /// Clears only the given mode; the other mode is preserved.
  AppearanceColors resetMode(Brightness brightness) {
    if (brightness == Brightness.light) {
      return AppearanceColors(
        incomeDark: incomeDark,
        expenseDark: expenseDark,
        receivableDark: receivableDark,
        payableDark: payableDark,
        backgroundDark: backgroundDark,
        cardDark: cardDark,
        textDark: textDark,
        textSecondaryDark: textSecondaryDark,
        dashboardDark: dashboardDark,
        ordersDark: ordersDark,
        stockDark: stockDark,
        moreDark: moreDark,
        transactionsDark: transactionsDark,
        contactsDark: contactsDark,
        accountsDark: accountsDark,
        analyticsDark: analyticsDark,
        catalogsDark: catalogsDark,
        categoriesDark: categoriesDark,
        productionDark: productionDark,
        schemePrimaryDark: schemePrimaryDark,
        schemeOnPrimaryDark: schemeOnPrimaryDark,
        schemePrimaryContainerDark: schemePrimaryContainerDark,
        schemeOnPrimaryContainerDark: schemeOnPrimaryContainerDark,
        schemeSecondaryDark: schemeSecondaryDark,
        schemeOnSecondaryDark: schemeOnSecondaryDark,
        schemeSecondaryContainerDark: schemeSecondaryContainerDark,
        schemeOnSecondaryContainerDark: schemeOnSecondaryContainerDark,
        schemeSurfaceDark: schemeSurfaceDark,
        schemeOnSurfaceDark: schemeOnSurfaceDark,
        schemeSurfaceContainerHighestDark: schemeSurfaceContainerHighestDark,
        schemeOnSurfaceVariantDark: schemeOnSurfaceVariantDark,
        schemeOutlineDark: schemeOutlineDark,
        schemeOutlineVariantDark: schemeOutlineVariantDark,
      );
    }
    return AppearanceColors(
      incomeLight: incomeLight,
      expenseLight: expenseLight,
      receivableLight: receivableLight,
      payableLight: payableLight,
      backgroundLight: backgroundLight,
      cardLight: cardLight,
      textLight: textLight,
      textSecondaryLight: textSecondaryLight,
      dashboardLight: dashboardLight,
      ordersLight: ordersLight,
      stockLight: stockLight,
      moreLight: moreLight,
      transactionsLight: transactionsLight,
      contactsLight: contactsLight,
      accountsLight: accountsLight,
      analyticsLight: analyticsLight,
      catalogsLight: catalogsLight,
      categoriesLight: categoriesLight,
      productionLight: productionLight,
      schemePrimaryLight: schemePrimaryLight,
      schemeOnPrimaryLight: schemeOnPrimaryLight,
      schemePrimaryContainerLight: schemePrimaryContainerLight,
      schemeOnPrimaryContainerLight: schemeOnPrimaryContainerLight,
      schemeSecondaryLight: schemeSecondaryLight,
      schemeOnSecondaryLight: schemeOnSecondaryLight,
      schemeSecondaryContainerLight: schemeSecondaryContainerLight,
      schemeOnSecondaryContainerLight: schemeOnSecondaryContainerLight,
      schemeSurfaceLight: schemeSurfaceLight,
      schemeOnSurfaceLight: schemeOnSurfaceLight,
      schemeSurfaceContainerHighestLight: schemeSurfaceContainerHighestLight,
      schemeOnSurfaceVariantLight: schemeOnSurfaceVariantLight,
      schemeOutlineLight: schemeOutlineLight,
      schemeOutlineVariantLight: schemeOutlineVariantLight,
    );
  }

  Map<String, String?> toJson() => {
        'incomeLight': _hex(incomeLight),
        'incomeDark': _hex(incomeDark),
        'expenseLight': _hex(expenseLight),
        'expenseDark': _hex(expenseDark),
        'receivableLight': _hex(receivableLight),
        'receivableDark': _hex(receivableDark),
        'payableLight': _hex(payableLight),
        'payableDark': _hex(payableDark),
        'backgroundLight': _hex(backgroundLight),
        'backgroundDark': _hex(backgroundDark),
        'cardLight': _hex(cardLight),
        'cardDark': _hex(cardDark),
        'textLight': _hex(textLight),
        'textDark': _hex(textDark),
        'textSecondaryLight': _hex(textSecondaryLight),
        'textSecondaryDark': _hex(textSecondaryDark),
        'dashboardLight': _hex(dashboardLight),
        'dashboardDark': _hex(dashboardDark),
        'ordersLight': _hex(ordersLight),
        'ordersDark': _hex(ordersDark),
        'stockLight': _hex(stockLight),
        'stockDark': _hex(stockDark),
        'moreLight': _hex(moreLight),
        'moreDark': _hex(moreDark),
        'transactionsLight': _hex(transactionsLight),
        'transactionsDark': _hex(transactionsDark),
        'contactsLight': _hex(contactsLight),
        'contactsDark': _hex(contactsDark),
        'accountsLight': _hex(accountsLight),
        'accountsDark': _hex(accountsDark),
        'analyticsLight': _hex(analyticsLight),
        'analyticsDark': _hex(analyticsDark),
        'catalogsLight': _hex(catalogsLight),
        'catalogsDark': _hex(catalogsDark),
        'categoriesLight': _hex(categoriesLight),
        'categoriesDark': _hex(categoriesDark),
        'productionLight': _hex(productionLight),
        'productionDark': _hex(productionDark),
        'schemePrimaryLight': _hex(schemePrimaryLight),
        'schemePrimaryDark': _hex(schemePrimaryDark),
        'schemeOnPrimaryLight': _hex(schemeOnPrimaryLight),
        'schemeOnPrimaryDark': _hex(schemeOnPrimaryDark),
        'schemePrimaryContainerLight': _hex(schemePrimaryContainerLight),
        'schemePrimaryContainerDark': _hex(schemePrimaryContainerDark),
        'schemeOnPrimaryContainerLight': _hex(schemeOnPrimaryContainerLight),
        'schemeOnPrimaryContainerDark': _hex(schemeOnPrimaryContainerDark),
        'schemeSecondaryLight': _hex(schemeSecondaryLight),
        'schemeSecondaryDark': _hex(schemeSecondaryDark),
        'schemeOnSecondaryLight': _hex(schemeOnSecondaryLight),
        'schemeOnSecondaryDark': _hex(schemeOnSecondaryDark),
        'schemeSecondaryContainerLight': _hex(schemeSecondaryContainerLight),
        'schemeSecondaryContainerDark': _hex(schemeSecondaryContainerDark),
        'schemeOnSecondaryContainerLight':
            _hex(schemeOnSecondaryContainerLight),
        'schemeOnSecondaryContainerDark': _hex(schemeOnSecondaryContainerDark),
        'schemeSurfaceLight': _hex(schemeSurfaceLight),
        'schemeSurfaceDark': _hex(schemeSurfaceDark),
        'schemeOnSurfaceLight': _hex(schemeOnSurfaceLight),
        'schemeOnSurfaceDark': _hex(schemeOnSurfaceDark),
        'schemeSurfaceContainerHighestLight':
            _hex(schemeSurfaceContainerHighestLight),
        'schemeSurfaceContainerHighestDark':
            _hex(schemeSurfaceContainerHighestDark),
        'schemeOnSurfaceVariantLight': _hex(schemeOnSurfaceVariantLight),
        'schemeOnSurfaceVariantDark': _hex(schemeOnSurfaceVariantDark),
        'schemeOutlineLight': _hex(schemeOutlineLight),
        'schemeOutlineDark': _hex(schemeOutlineDark),
        'schemeOutlineVariantLight': _hex(schemeOutlineVariantLight),
        'schemeOutlineVariantDark': _hex(schemeOutlineVariantDark),
      };

  factory AppearanceColors.fromJson(Map<String, dynamic>? json) {
    if (json == null) return empty;
    // Ignore legacy accentLight/accentDark if present — accent is business-owned.
    // Legacy cashbook `settings*` keys map forward to `more*`.
    return AppearanceColors(
      incomeLight: _parse(json['incomeLight']),
      incomeDark: _parse(json['incomeDark']),
      expenseLight: _parse(json['expenseLight']),
      expenseDark: _parse(json['expenseDark']),
      receivableLight: _parse(json['receivableLight']),
      receivableDark: _parse(json['receivableDark']),
      payableLight: _parse(json['payableLight']),
      payableDark: _parse(json['payableDark']),
      backgroundLight: _parse(json['backgroundLight']),
      backgroundDark: _parse(json['backgroundDark']),
      cardLight: _parse(json['cardLight']),
      cardDark: _parse(json['cardDark']),
      textLight: _parse(json['textLight']),
      textDark: _parse(json['textDark']),
      textSecondaryLight: _parse(json['textSecondaryLight']),
      textSecondaryDark: _parse(json['textSecondaryDark']),
      dashboardLight: _parse(json['dashboardLight']),
      dashboardDark: _parse(json['dashboardDark']),
      ordersLight: _parse(json['ordersLight']),
      ordersDark: _parse(json['ordersDark']),
      stockLight: _parse(json['stockLight']),
      stockDark: _parse(json['stockDark']),
      moreLight: _parse(json['moreLight'] ?? json['settingsLight']),
      moreDark: _parse(json['moreDark'] ?? json['settingsDark']),
      transactionsLight: _parse(json['transactionsLight']),
      transactionsDark: _parse(json['transactionsDark']),
      contactsLight: _parse(json['contactsLight']),
      contactsDark: _parse(json['contactsDark']),
      accountsLight: _parse(json['accountsLight']),
      accountsDark: _parse(json['accountsDark']),
      analyticsLight: _parse(json['analyticsLight']),
      analyticsDark: _parse(json['analyticsDark']),
      catalogsLight: _parse(json['catalogsLight']),
      catalogsDark: _parse(json['catalogsDark']),
      categoriesLight: _parse(json['categoriesLight']),
      categoriesDark: _parse(json['categoriesDark']),
      productionLight: _parse(json['productionLight']),
      productionDark: _parse(json['productionDark']),
      schemePrimaryLight: _parse(json['schemePrimaryLight']),
      schemePrimaryDark: _parse(json['schemePrimaryDark']),
      schemeOnPrimaryLight: _parse(json['schemeOnPrimaryLight']),
      schemeOnPrimaryDark: _parse(json['schemeOnPrimaryDark']),
      schemePrimaryContainerLight: _parse(json['schemePrimaryContainerLight']),
      schemePrimaryContainerDark: _parse(json['schemePrimaryContainerDark']),
      schemeOnPrimaryContainerLight:
          _parse(json['schemeOnPrimaryContainerLight']),
      schemeOnPrimaryContainerDark:
          _parse(json['schemeOnPrimaryContainerDark']),
      schemeSecondaryLight: _parse(json['schemeSecondaryLight']),
      schemeSecondaryDark: _parse(json['schemeSecondaryDark']),
      schemeOnSecondaryLight: _parse(json['schemeOnSecondaryLight']),
      schemeOnSecondaryDark: _parse(json['schemeOnSecondaryDark']),
      schemeSecondaryContainerLight:
          _parse(json['schemeSecondaryContainerLight']),
      schemeSecondaryContainerDark:
          _parse(json['schemeSecondaryContainerDark']),
      schemeOnSecondaryContainerLight:
          _parse(json['schemeOnSecondaryContainerLight']),
      schemeOnSecondaryContainerDark:
          _parse(json['schemeOnSecondaryContainerDark']),
      schemeSurfaceLight: _parse(json['schemeSurfaceLight']),
      schemeSurfaceDark: _parse(json['schemeSurfaceDark']),
      schemeOnSurfaceLight: _parse(json['schemeOnSurfaceLight']),
      schemeOnSurfaceDark: _parse(json['schemeOnSurfaceDark']),
      schemeSurfaceContainerHighestLight:
          _parse(json['schemeSurfaceContainerHighestLight']),
      schemeSurfaceContainerHighestDark:
          _parse(json['schemeSurfaceContainerHighestDark']),
      schemeOnSurfaceVariantLight: _parse(json['schemeOnSurfaceVariantLight']),
      schemeOnSurfaceVariantDark: _parse(json['schemeOnSurfaceVariantDark']),
      schemeOutlineLight: _parse(json['schemeOutlineLight']),
      schemeOutlineDark: _parse(json['schemeOutlineDark']),
      schemeOutlineVariantLight: _parse(json['schemeOutlineVariantLight']),
      schemeOutlineVariantDark: _parse(json['schemeOutlineVariantDark']),
    );
  }

  static String? _hex(Color? c) {
    if (c == null) return null;
    final r = (c.r * 255).round().clamp(0, 255);
    final g = (c.g * 255).round().clamp(0, 255);
    final b = (c.b * 255).round().clamp(0, 255);
    return '#${r.toRadixString(16).padLeft(2, '0')}'
            '${g.toRadixString(16).padLeft(2, '0')}'
            '${b.toRadixString(16).padLeft(2, '0')}'
        .toUpperCase();
  }

  static Color? _parse(dynamic value) {
    if (value is! String || value.isEmpty) return null;
    var hex = value.replaceAll('#', '');
    if (hex.length == 6) hex = 'FF$hex';
    if (hex.length != 8) return null;
    final parsed = int.tryParse(hex, radix: 16);
    if (parsed == null) return null;
    return Color(parsed);
  }
}

/// Role of a customizable color spot on the appearance preview.
enum AppearanceColorRole {
  income,
  expense,
  receivable,
  payable,
  background,
  card,
  text,
  textSecondary,
  dashboard,
  orders,
  stock,
  more,
  transactions,
  contacts,
  accounts,
  analytics,
  catalogs,
  categories,
  production,
  schemePrimary,
  schemeOnPrimary,
  schemePrimaryContainer,
  schemeOnPrimaryContainer,
  schemeSecondary,
  schemeOnSecondary,
  schemeSecondaryContainer,
  schemeOnSecondaryContainer,
  schemeSurface,
  schemeOnSurface,
  schemeSurfaceContainerHighest,
  schemeOnSurfaceVariant,
  schemeOutline,
  schemeOutlineVariant,
}

/// Which swatch filter to use for a role.
enum AppearanceSwatchKind {
  /// Mid-tone accent colors (money types, modules, scheme).
  money,

  /// Background / card fills (very light in light mode, very dark in dark).
  surfaceFill,

  /// Primary / secondary text (dark in light mode, light in dark).
  surfaceText,
}

extension AppearanceColorRoleX on AppearanceColorRole {
  AppearanceSwatchKind get swatchKind {
    switch (this) {
      case AppearanceColorRole.background:
      case AppearanceColorRole.card:
      case AppearanceColorRole.schemeSurface:
      case AppearanceColorRole.schemeSurfaceContainerHighest:
        return AppearanceSwatchKind.surfaceFill;
      case AppearanceColorRole.text:
      case AppearanceColorRole.textSecondary:
      case AppearanceColorRole.schemeOnSurface:
      case AppearanceColorRole.schemeOnSurfaceVariant:
        return AppearanceSwatchKind.surfaceText;
      case AppearanceColorRole.income:
      case AppearanceColorRole.expense:
      case AppearanceColorRole.receivable:
      case AppearanceColorRole.payable:
      case AppearanceColorRole.dashboard:
      case AppearanceColorRole.orders:
      case AppearanceColorRole.stock:
      case AppearanceColorRole.more:
      case AppearanceColorRole.transactions:
      case AppearanceColorRole.contacts:
      case AppearanceColorRole.accounts:
      case AppearanceColorRole.analytics:
      case AppearanceColorRole.catalogs:
      case AppearanceColorRole.categories:
      case AppearanceColorRole.production:
      case AppearanceColorRole.schemePrimary:
      case AppearanceColorRole.schemeOnPrimary:
      case AppearanceColorRole.schemePrimaryContainer:
      case AppearanceColorRole.schemeOnPrimaryContainer:
      case AppearanceColorRole.schemeSecondary:
      case AppearanceColorRole.schemeOnSecondary:
      case AppearanceColorRole.schemeSecondaryContainer:
      case AppearanceColorRole.schemeOnSecondaryContainer:
      case AppearanceColorRole.schemeOutline:
      case AppearanceColorRole.schemeOutlineVariant:
        return AppearanceSwatchKind.money;
    }
  }

  /// Bottom nav / rail shell tabs (Dashboard, Orders, Stock, More).
  bool get isShellModule {
    switch (this) {
      case AppearanceColorRole.dashboard:
      case AppearanceColorRole.orders:
      case AppearanceColorRole.stock:
      case AppearanceColorRole.more:
        return true;
      default:
        return false;
    }
  }

  /// Feature chrome (Transactions, Contacts, Accounts, ...).
  bool get isFeatureModule {
    switch (this) {
      case AppearanceColorRole.transactions:
      case AppearanceColorRole.contacts:
      case AppearanceColorRole.accounts:
      case AppearanceColorRole.analytics:
      case AppearanceColorRole.catalogs:
      case AppearanceColorRole.categories:
      case AppearanceColorRole.production:
        return true;
      default:
        return false;
    }
  }

  /// Any module chrome role (shell or feature).
  bool get isModuleSection => isShellModule || isFeatureModule;

  /// Material ColorScheme primary/secondary/surface/outline roles.
  bool get isAdvancedScheme {
    switch (this) {
      case AppearanceColorRole.schemePrimary:
      case AppearanceColorRole.schemeOnPrimary:
      case AppearanceColorRole.schemePrimaryContainer:
      case AppearanceColorRole.schemeOnPrimaryContainer:
      case AppearanceColorRole.schemeSecondary:
      case AppearanceColorRole.schemeOnSecondary:
      case AppearanceColorRole.schemeSecondaryContainer:
      case AppearanceColorRole.schemeOnSecondaryContainer:
      case AppearanceColorRole.schemeSurface:
      case AppearanceColorRole.schemeOnSurface:
      case AppearanceColorRole.schemeSurfaceContainerHighest:
      case AppearanceColorRole.schemeOnSurfaceVariant:
      case AppearanceColorRole.schemeOutline:
      case AppearanceColorRole.schemeOutlineVariant:
        return true;
      default:
        return false;
    }
  }

  @Deprecated('Use isModuleSection')
  bool get isAdvancedSection => isModuleSection;
}

/// Resolved colors for the current brightness (custom or defaults).
class ResolvedAppearanceColors {
  final Color income;
  final Color expense;
  final Color receivable;
  final Color payable;
  final Color background;
  final Color card;
  final Color text;
  final Color textSecondary;
  final Color dashboard;
  final Color orders;
  final Color stock;
  final Color more;
  final Color transactions;
  final Color contacts;
  final Color accounts;
  final Color analytics;
  final Color catalogs;
  final Color categories;
  final Color production;
  final Color schemePrimary;
  final Color schemeOnPrimary;
  final Color schemePrimaryContainer;
  final Color schemeOnPrimaryContainer;
  final Color schemeSecondary;
  final Color schemeOnSecondary;
  final Color schemeSecondaryContainer;
  final Color schemeOnSecondaryContainer;
  final Color schemeSurface;
  final Color schemeOnSurface;
  final Color schemeSurfaceContainerHighest;
  final Color schemeOnSurfaceVariant;
  final Color schemeOutline;
  final Color schemeOutlineVariant;

  const ResolvedAppearanceColors({
    required this.income,
    required this.expense,
    required this.receivable,
    required this.payable,
    required this.background,
    required this.card,
    required this.text,
    required this.textSecondary,
    required this.dashboard,
    required this.orders,
    required this.stock,
    required this.more,
    required this.transactions,
    required this.contacts,
    required this.accounts,
    required this.analytics,
    required this.catalogs,
    required this.categories,
    required this.production,
    required this.schemePrimary,
    required this.schemeOnPrimary,
    required this.schemePrimaryContainer,
    required this.schemeOnPrimaryContainer,
    required this.schemeSecondary,
    required this.schemeOnSecondary,
    required this.schemeSecondaryContainer,
    required this.schemeOnSecondaryContainer,
    required this.schemeSurface,
    required this.schemeOnSurface,
    required this.schemeSurfaceContainerHighest,
    required this.schemeOnSurfaceVariant,
    required this.schemeOutline,
    required this.schemeOutlineVariant,
  });

  factory ResolvedAppearanceColors.resolve({
    required AppearanceColors overrides,
    required Brightness brightness,
    required Color businessAccent,
  }) {
    final isLight = brightness == Brightness.light;
    final baseScheme = AppTheme.baseColorScheme(
      brightness: brightness,
      primaryColor: businessAccent,
    );
    final scheme = AppTheme.applySchemeOverrides(
      baseScheme,
      primary: (isLight
          ? overrides.schemePrimaryLight
          : overrides.schemePrimaryDark),
      onPrimary: (isLight
          ? overrides.schemeOnPrimaryLight
          : overrides.schemeOnPrimaryDark),
      primaryContainer: (isLight
          ? overrides.schemePrimaryContainerLight
          : overrides.schemePrimaryContainerDark),
      onPrimaryContainer: (isLight
          ? overrides.schemeOnPrimaryContainerLight
          : overrides.schemeOnPrimaryContainerDark),
      secondary: (isLight
          ? overrides.schemeSecondaryLight
          : overrides.schemeSecondaryDark),
      onSecondary: (isLight
          ? overrides.schemeOnSecondaryLight
          : overrides.schemeOnSecondaryDark),
      secondaryContainer: (isLight
          ? overrides.schemeSecondaryContainerLight
          : overrides.schemeSecondaryContainerDark),
      onSecondaryContainer: (isLight
          ? overrides.schemeOnSecondaryContainerLight
          : overrides.schemeOnSecondaryContainerDark),
      surface: (isLight
          ? overrides.schemeSurfaceLight
          : overrides.schemeSurfaceDark),
      onSurface: (isLight
          ? overrides.schemeOnSurfaceLight
          : overrides.schemeOnSurfaceDark),
      surfaceContainerHighest: (isLight
          ? overrides.schemeSurfaceContainerHighestLight
          : overrides.schemeSurfaceContainerHighestDark),
      onSurfaceVariant: (isLight
          ? overrides.schemeOnSurfaceVariantLight
          : overrides.schemeOnSurfaceVariantDark),
      outline: (isLight
          ? overrides.schemeOutlineLight
          : overrides.schemeOutlineDark),
      outlineVariant: (isLight
          ? overrides.schemeOutlineVariantLight
          : overrides.schemeOutlineVariantDark),
    );
    return ResolvedAppearanceColors(
      income: (isLight ? overrides.incomeLight : overrides.incomeDark) ??
          AppColors.defaultIncomeColor,
      expense: (isLight ? overrides.expenseLight : overrides.expenseDark) ??
          AppColors.defaultExpenseColor,
      receivable:
          (isLight ? overrides.receivableLight : overrides.receivableDark) ??
              AppColors.defaultReceivableColor,
      payable: (isLight ? overrides.payableLight : overrides.payableDark) ??
          AppColors.defaultPayableColor,
      background:
          (isLight ? overrides.backgroundLight : overrides.backgroundDark) ??
              (isLight
                  ? AppColors.defaultLightBackground
                  : AppColors.defaultDarkBackground),
      card: (isLight ? overrides.cardLight : overrides.cardDark) ??
          (isLight ? AppColors.defaultLightCard : AppColors.defaultDarkCard),
      text: (isLight ? overrides.textLight : overrides.textDark) ??
          (isLight ? AppColors.defaultLightText : AppColors.defaultDarkText),
      textSecondary: (isLight
              ? overrides.textSecondaryLight
              : overrides.textSecondaryDark) ??
          (isLight
              ? AppColors.defaultLightTextSecondary
              : AppColors.defaultDarkTextSecondary),
      // Modules use fixed section defaults — NEVER the business accent.
      dashboard:
          (isLight ? overrides.dashboardLight : overrides.dashboardDark) ??
              AppColors.defaultDashboardSectionColor,
      orders: (isLight ? overrides.ordersLight : overrides.ordersDark) ??
          AppColors.defaultOrdersSectionColor,
      stock: (isLight ? overrides.stockLight : overrides.stockDark) ??
          AppColors.defaultStockSectionColor,
      more: (isLight ? overrides.moreLight : overrides.moreDark) ??
          AppColors.defaultMoreSectionColor,
      transactions: (isLight
              ? overrides.transactionsLight
              : overrides.transactionsDark) ??
          AppColors.defaultTransactionsSectionColor,
      contacts: (isLight ? overrides.contactsLight : overrides.contactsDark) ??
          AppColors.defaultContactsSectionColor,
      accounts: (isLight ? overrides.accountsLight : overrides.accountsDark) ??
          AppColors.defaultAccountsSectionColor,
      analytics:
          (isLight ? overrides.analyticsLight : overrides.analyticsDark) ??
              AppColors.defaultAnalyticsSectionColor,
      catalogs: (isLight ? overrides.catalogsLight : overrides.catalogsDark) ??
          AppColors.defaultCatalogsSectionColor,
      categories:
          (isLight ? overrides.categoriesLight : overrides.categoriesDark) ??
              AppColors.defaultCategoriesSectionColor,
      production:
          (isLight ? overrides.productionLight : overrides.productionDark) ??
              AppColors.defaultProductionSectionColor,
      schemePrimary: scheme.primary,
      schemeOnPrimary: scheme.onPrimary,
      schemePrimaryContainer: scheme.primaryContainer,
      schemeOnPrimaryContainer: scheme.onPrimaryContainer,
      schemeSecondary: scheme.secondary,
      schemeOnSecondary: scheme.onSecondary,
      schemeSecondaryContainer: scheme.secondaryContainer,
      schemeOnSecondaryContainer: scheme.onSecondaryContainer,
      schemeSurface: scheme.surface,
      schemeOnSurface: scheme.onSurface,
      schemeSurfaceContainerHighest: scheme.surfaceContainerHighest,
      schemeOnSurfaceVariant: scheme.onSurfaceVariant,
      schemeOutline: scheme.outline,
      schemeOutlineVariant: scheme.outlineVariant,
    );
  }

  Color forRole(AppearanceColorRole role) {
    switch (role) {
      case AppearanceColorRole.income:
        return income;
      case AppearanceColorRole.expense:
        return expense;
      case AppearanceColorRole.receivable:
        return receivable;
      case AppearanceColorRole.payable:
        return payable;
      case AppearanceColorRole.background:
        return background;
      case AppearanceColorRole.card:
        return card;
      case AppearanceColorRole.text:
        return text;
      case AppearanceColorRole.textSecondary:
        return textSecondary;
      case AppearanceColorRole.dashboard:
        return dashboard;
      case AppearanceColorRole.orders:
        return orders;
      case AppearanceColorRole.stock:
        return stock;
      case AppearanceColorRole.more:
        return more;
      case AppearanceColorRole.transactions:
        return transactions;
      case AppearanceColorRole.contacts:
        return contacts;
      case AppearanceColorRole.accounts:
        return accounts;
      case AppearanceColorRole.analytics:
        return analytics;
      case AppearanceColorRole.catalogs:
        return catalogs;
      case AppearanceColorRole.categories:
        return categories;
      case AppearanceColorRole.production:
        return production;
      case AppearanceColorRole.schemePrimary:
        return schemePrimary;
      case AppearanceColorRole.schemeOnPrimary:
        return schemeOnPrimary;
      case AppearanceColorRole.schemePrimaryContainer:
        return schemePrimaryContainer;
      case AppearanceColorRole.schemeOnPrimaryContainer:
        return schemeOnPrimaryContainer;
      case AppearanceColorRole.schemeSecondary:
        return schemeSecondary;
      case AppearanceColorRole.schemeOnSecondary:
        return schemeOnSecondary;
      case AppearanceColorRole.schemeSecondaryContainer:
        return schemeSecondaryContainer;
      case AppearanceColorRole.schemeOnSecondaryContainer:
        return schemeOnSecondaryContainer;
      case AppearanceColorRole.schemeSurface:
        return schemeSurface;
      case AppearanceColorRole.schemeOnSurface:
        return schemeOnSurface;
      case AppearanceColorRole.schemeSurfaceContainerHighest:
        return schemeSurfaceContainerHighest;
      case AppearanceColorRole.schemeOnSurfaceVariant:
        return schemeOnSurfaceVariant;
      case AppearanceColorRole.schemeOutline:
        return schemeOutline;
      case AppearanceColorRole.schemeOutlineVariant:
        return schemeOutlineVariant;
    }
  }

  /// Factory default for a role (ignores user overrides).
  static Color defaultForRole(
    AppearanceColorRole role,
    Brightness brightness, {
    Color? businessAccent,
  }) {
    final isLight = brightness == Brightness.light;
    final accent = businessAccent ?? AppColors.brandLogo;
    final base = AppTheme.baseColorScheme(
      brightness: brightness,
      primaryColor: accent,
    );
    switch (role) {
      case AppearanceColorRole.income:
        return AppColors.defaultIncomeColor;
      case AppearanceColorRole.expense:
        return AppColors.defaultExpenseColor;
      case AppearanceColorRole.receivable:
        return AppColors.defaultReceivableColor;
      case AppearanceColorRole.payable:
        return AppColors.defaultPayableColor;
      case AppearanceColorRole.dashboard:
        return AppColors.defaultDashboardSectionColor;
      case AppearanceColorRole.orders:
        return AppColors.defaultOrdersSectionColor;
      case AppearanceColorRole.stock:
        return AppColors.defaultStockSectionColor;
      case AppearanceColorRole.more:
        return AppColors.defaultMoreSectionColor;
      case AppearanceColorRole.transactions:
        return AppColors.defaultTransactionsSectionColor;
      case AppearanceColorRole.contacts:
        return AppColors.defaultContactsSectionColor;
      case AppearanceColorRole.accounts:
        return AppColors.defaultAccountsSectionColor;
      case AppearanceColorRole.analytics:
        return AppColors.defaultAnalyticsSectionColor;
      case AppearanceColorRole.catalogs:
        return AppColors.defaultCatalogsSectionColor;
      case AppearanceColorRole.categories:
        return AppColors.defaultCategoriesSectionColor;
      case AppearanceColorRole.production:
        return AppColors.defaultProductionSectionColor;
      case AppearanceColorRole.background:
        return isLight
            ? AppColors.defaultLightBackground
            : AppColors.defaultDarkBackground;
      case AppearanceColorRole.card:
        return isLight ? AppColors.defaultLightCard : AppColors.defaultDarkCard;
      case AppearanceColorRole.text:
        return isLight ? AppColors.defaultLightText : AppColors.defaultDarkText;
      case AppearanceColorRole.textSecondary:
        return isLight
            ? AppColors.defaultLightTextSecondary
            : AppColors.defaultDarkTextSecondary;
      case AppearanceColorRole.schemePrimary:
        return base.primary;
      case AppearanceColorRole.schemeOnPrimary:
        return base.onPrimary;
      case AppearanceColorRole.schemePrimaryContainer:
        return base.primaryContainer;
      case AppearanceColorRole.schemeOnPrimaryContainer:
        return base.onPrimaryContainer;
      case AppearanceColorRole.schemeSecondary:
        return base.secondary;
      case AppearanceColorRole.schemeOnSecondary:
        return base.onSecondary;
      case AppearanceColorRole.schemeSecondaryContainer:
        return base.secondaryContainer;
      case AppearanceColorRole.schemeOnSecondaryContainer:
        return base.onSecondaryContainer;
      case AppearanceColorRole.schemeSurface:
        return base.surface;
      case AppearanceColorRole.schemeOnSurface:
        return base.onSurface;
      case AppearanceColorRole.schemeSurfaceContainerHighest:
        return base.surfaceContainerHighest;
      case AppearanceColorRole.schemeOnSurfaceVariant:
        return base.onSurfaceVariant;
      case AppearanceColorRole.schemeOutline:
        return base.outline;
      case AppearanceColorRole.schemeOutlineVariant:
        return base.outlineVariant;
    }
  }
}

/// A hue family with multiple shade variants of the same color.
class AppearanceHueFamily {
  final Color seed;
  final List<Color> shades;

  const AppearanceHueFamily({required this.seed, required this.shades});
}

/// One row in the shade ribbon (selected hue, neighbor, or blend between them).
class AppearanceShadeRow {
  final Color seed;
  final List<Color> shades;
  final bool isSelectedHue;
  final bool isBlend;

  const AppearanceShadeRow({
    required this.seed,
    required this.shades,
    this.isSelectedHue = false,
    this.isBlend = false,
  });
}

/// Curated hue families + shade variants for Appearance pickers.
class AppearanceSwatches {
  AppearanceSwatches._();

  /// Seed hues shown as the top-level color row (money + surfaces share this).
  static const List<Color> hueSeeds = [
    Color(0xFF8068A8), // Brand muted purple
    Color(0xFF0EA5E9), // Sky
    Color(0xFF0288D1), // Blue
    Color(0xFF6366F1), // Indigo
    Color(0xFF8B5CF6), // Violet
    Color(0xFFEC4899), // Pink
    Color(0xFFEF4444), // Red
    Color(0xFFFF7043), // Coral / expense
    Color(0xFFF59E0B), // Amber / payable
    Color(0xFFFBBF24), // Yellow
    Color(0xFF10B981), // Emerald / income
    Color(0xFF14B8A6), // Teal
    Color(0xFF00ACC1), // Cyan / receivable
    Color(0xFF64748B), // Slate
  ];

  /// Shade steps from near-white → near-black (HSL lightness).
  static const List<double> _shadeLightnesses = [
    0.97,
    0.90,
    0.82,
    0.74,
    0.66,
    0.58,
    0.50,
    0.42,
    0.34,
    0.26,
    0.18,
    0.10,
    0.04,
  ];

  static List<AppearanceHueFamily> familiesFor(
    Brightness brightness, {
    AppearanceSwatchKind kind = AppearanceSwatchKind.money,
  }) {
    // Same base colors for money and surfaces; shades always span white→black.
    return [
      for (final seed in hueSeeds)
        AppearanceHueFamily(
          seed: seed,
          shades: shadesFor(seed, kind: kind),
        ),
    ];
  }

  /// Build shade variants of [seed] from white → black (same hue).
  static List<Color> shadesFor(
    Color seed, {
    AppearanceSwatchKind kind = AppearanceSwatchKind.money,
  }) {
    final hsl = HSLColor.fromColor(seed);
    // Keep color identity; surfaces can still pick vivid bases.
    final sat = hsl.saturation.clamp(0.25, 0.92);
    final seen = <int>{};
    final out = <Color>[];

    void add(Color c) {
      if (seen.add(c.toARGB32())) out.add(c);
    }

    add(Colors.white);
    for (final lightness in _shadeLightnesses) {
      add(hsl
          .withSaturation(sat)
          .withLightness(lightness.clamp(0.02, 0.98))
          .toColor());
    }
    add(seed);
    add(Colors.black);

    out.sort((a, b) => b.computeLuminance().compareTo(a.computeLuminance()));
    return out;
  }

  /// Nearest hue family for an existing color (for initial picker selection).
  static AppearanceHueFamily nearestFamily(
    Color color,
    Brightness brightness, {
    AppearanceSwatchKind kind = AppearanceSwatchKind.money,
  }) {
    final families = familiesFor(brightness, kind: kind);
    if (families.isEmpty) {
      return AppearanceHueFamily(seed: color, shades: [color]);
    }
    AppearanceHueFamily best = families.first;
    var bestDist = double.infinity;
    final target = HSLColor.fromColor(color);
    for (final family in families) {
      final seedHsl = HSLColor.fromColor(family.seed);
      var hueDist = (seedHsl.hue - target.hue).abs();
      if (hueDist > 180) hueDist = 360 - hueDist;
      // Prefer closer luminance for neutrals.
      final lumDist =
          (family.seed.computeLuminance() - color.computeLuminance()).abs();
      final dist = hueDist + lumDist * 40;
      if (dist < bestDist) {
        bestDist = dist;
        best = family;
      }
    }
    return best;
  }

  /// Shade rows for the selected hue and its ribbon neighbors (before / after).
  static List<AppearanceShadeRow> ribbonShadeRows({
    required AppearanceHueFamily selected,
    required List<AppearanceHueFamily> families,
    required Brightness brightness,
    AppearanceSwatchKind kind = AppearanceSwatchKind.money,
  }) {
    if (families.isEmpty) {
      return [AppearanceShadeRow(seed: selected.seed, shades: selected.shades)];
    }
    final i = families.indexWhere(
      (f) => f.seed.toARGB32() == selected.seed.toARGB32(),
    );
    final center = i >= 0 ? i : 0;
    final prev = center > 0 ? families[center - 1] : null;
    final curr = families[center];
    final next = center < families.length - 1 ? families[center + 1] : null;

    List<Color> ladder(Color seed) => shadesFor(seed, kind: kind);

    Color blend(Color a, Color b, double t) => Color.lerp(a, b, t) ?? a;

    final rows = <AppearanceShadeRow>[];

    if (prev != null) {
      rows.add(AppearanceShadeRow(seed: prev.seed, shades: prev.shades));
      rows.add(AppearanceShadeRow(
        seed: blend(prev.seed, curr.seed, 0.33),
        shades: ladder(blend(prev.seed, curr.seed, 0.33)),
        isBlend: true,
      ));
      rows.add(AppearanceShadeRow(
        seed: blend(prev.seed, curr.seed, 0.66),
        shades: ladder(blend(prev.seed, curr.seed, 0.66)),
        isBlend: true,
      ));
    }

    rows.add(AppearanceShadeRow(
      seed: curr.seed,
      shades: curr.shades,
      isSelectedHue: true,
    ));

    if (next != null) {
      rows.add(AppearanceShadeRow(
        seed: blend(curr.seed, next.seed, 0.33),
        shades: ladder(blend(curr.seed, next.seed, 0.33)),
        isBlend: true,
      ));
      rows.add(AppearanceShadeRow(
        seed: blend(curr.seed, next.seed, 0.66),
        shades: ladder(blend(curr.seed, next.seed, 0.66)),
        isBlend: true,
      ));
      rows.add(AppearanceShadeRow(seed: next.seed, shades: next.shades));
    }

    return rows.where((r) => r.shades.isNotEmpty).toList();
  }
}
