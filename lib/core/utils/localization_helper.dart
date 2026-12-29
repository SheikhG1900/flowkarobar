import 'package:flutter/material.dart';
import '../../l10n/app_localizations.dart';

class LocalizationHelper {
  static String localizeCategory(BuildContext context, String categoryName) {
    final l10n = AppLocalizations.of(context)!;
    switch (categoryName.toLowerCase()) {
      case 'food':
        return l10n.categoryFood;
      case 'transport':
        return l10n.categoryTransport;
      case 'shopping':
        return l10n.categoryShopping;
      case 'bills':
        return l10n.categoryBills;
      case 'entertainment':
        return l10n.categoryEntertainment;
      case 'health':
        return l10n.categoryHealth;
      case 'education':
        return l10n.categoryEducation;
      case 'salary':
        return l10n.categorySalary;
      case 'business':
        return l10n.categoryBusiness;
      case 'investment':
        return l10n.categoryInvestment;
      case 'gift':
        return l10n.categoryGift;
      case 'rent':
        return l10n.categoryRent;
      case 'refund':
        return l10n.categoryRefund;
      case 'other':
        return l10n.categoryOther;
      case 'income':
        return l10n.income;
      case 'expense':
        return l10n.expense;
      case 'payable':
        return l10n.payableTag;
      case 'receivable':
        return l10n.receivableTag;
      case 'paid':
        return l10n.paidTag;
      case 'received':
        return l10n.receivedTag;
      case 'sale':
        return l10n.sale;
      case 'purchase':
        return l10n.purchase;
      case 'damaged goods':
        return l10n.categoryDamagedGoods;
      case 'order expenses':
        return l10n.categoryOrderExpenses;
      case 'uncategorized':
        return l10n.uncategorized;
      default:
        return categoryName;
    }
  }

  static String getLocalizedCategoryName(
      BuildContext context, String categoryName) {
    return localizeCategory(context, categoryName);
  }

  static String localizeCategoryName(
      BuildContext context, String categoryName) {
    return localizeCategory(context, categoryName);
  }

  static String localizeStatus(BuildContext context, String status) {
    final l10n = AppLocalizations.of(context)!;
    switch (status.toUpperCase()) {
      case 'PENDING':
        return l10n.statusPending;
      case 'PAID':
        return l10n.statusPaid;
      case 'RECEIVED':
        return l10n.statusReceived;
      case 'CANCELLED':
        return l10n.statusCancelled;
      case 'SETTLED':
        return l10n.statusSettled;
      case 'OVERDUE':
        return l10n.statusOverdue;
      case 'SENT':
        return l10n.statusSent;
      case 'FAILED':
        return l10n.statusFailed;
      default:
        return status;
    }
  }

  static String localizeCurrency(BuildContext context, String currencyName) {
    final l10n = AppLocalizations.of(context)!;
    switch (currencyName) {
      case 'US Dollar':
        return l10n.currencyUSD;
      case 'Indian Rupee':
        return l10n.currencyINR;
      case 'Pakistani Rupee':
        return l10n.currencyPKR;
      default:
        return currencyName;
    }
  }

  static String getSingleLineDisplayDescription({
    required String? description,
    required String? categoryName,
    required bool isExpense,
    required AppLocalizations l10n,
    required BuildContext context,
  }) {
    String cleanDesc = '';
    if (description != null && description.isNotEmpty) {
      final index = description.indexOf('\n[');
      if (index != -1) {
        cleanDesc = description.substring(0, index).trim();
      } else {
        cleanDesc = description.trim();
      }
    }

    if (cleanDesc.isNotEmpty) {
      return cleanDesc;
    }

    if (categoryName != null && categoryName.trim().isNotEmpty) {
      return getLocalizedCategoryName(context, categoryName);
    }

    return isExpense ? l10n.expense : l10n.income;
  }

  static String localizeRelationship(
    AppLocalizations l10n,
    String? relationship, {
    bool? isExpense,
  }) {
    if (relationship == null) return '';
    switch (relationship.toUpperCase()) {
      case 'PAID_FOR':
        return l10n.paidFor;
      case 'PAID_BY':
        return l10n.paidBy;
      case 'RECEIVED_FROM':
        return l10n.iOwe;
      case 'WILL_RECEIVE':
        return l10n.willReceive;
      case 'PROCESSED':
        return processedRelationshipLabel(l10n, isExpense);
      default:
        return relationship;
    }
  }

  /// Immediate-settlement relationship: expense → [markAsPaid] (Pay), income → [markAsReceived] (Receive).
  static String processedRelationshipLabel(
      AppLocalizations l10n, bool? isExpense) {
    if (isExpense == false) return l10n.markAsReceived;
    return l10n.markAsPaid;
  }

  /// Short form for schedule/transaction details: Receivable, Payable, or Pay/Receive when PROCESSED.
  /// PAID_FOR, WILL_RECEIVE → Receivable; PAID_BY, RECEIVED_FROM → Payable;
  /// PROCESSED → Pay (expense) or Receive (income).
  static String localizeRelationshipShort(
    AppLocalizations l10n,
    String? relationship, {
    bool? isExpense,
  }) {
    if (relationship == null) return '';
    switch (relationship.toUpperCase()) {
      case 'PAID_FOR':
      case 'WILL_RECEIVE':
        return l10n.receivable;
      case 'PAID_BY':
      case 'RECEIVED_FROM':
        return l10n.payable;
      case 'PROCESSED':
        return processedRelationshipLabel(l10n, isExpense);
      default:
        return relationship;
    }
  }

  /// Preset packing/delivery charge names are stored in the language used
  /// when they were added. Show them in the current UI language.
  static String localizeOrderChargeDescription(
    AppLocalizations l10n,
    String description,
  ) {
    final value = description.trim();
    if (value.isEmpty) return value;
    for (final code in const ['en', 'hi', 'ur']) {
      final other = lookupAppLocalizations(Locale(code));
      if (value == other.packingCharge) return l10n.packingCharge;
      if (value == other.deliveryCharge) return l10n.deliveryCharge;
    }
    return value;
  }
}

extension LocalizationExtension on String {
  String localizeCategory(BuildContext context) =>
      LocalizationHelper.localizeCategory(context, this);
  String localizeStatus(BuildContext context) =>
      LocalizationHelper.localizeStatus(context, this);
  String localizeCurrency(BuildContext context) =>
      LocalizationHelper.localizeCurrency(context, this);
}
