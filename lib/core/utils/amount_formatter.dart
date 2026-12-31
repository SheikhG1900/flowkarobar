import 'package:flowkarobar/core/database/database.dart';

/// Utility class for formatting amounts with dynamic font sizes
class AmountFormatter {
  /// Get the appropriate font size based on the amount's digit count
  /// Scales down for larger amounts to prevent layout overflow
  static double getFontSize(double amount,
      {double baseSize = 18.0, int decimalPlaces = 2}) {
    final amountString = amount.toStringAsFixed(decimalPlaces);
    // Count digits before decimal point
    final digitCount = amountString.split('.')[0].length;

    if (digitCount <= 3) {
      return baseSize; // 1-3 digits: normal size
    } else if (digitCount <= 5) {
      return baseSize * 0.89; // 4-5 digits: slightly smaller
    } else {
      return baseSize * 0.78; // 6+ digits: smallest
    }
  }

  /// Round [amount] to [decimalPlaces] (half away from zero via [toStringAsFixed]).
  static double roundToDecimals(double amount, int decimalPlaces) {
    if (!amount.isFinite) return 0;
    final places = decimalPlaces < 0 ? 0 : decimalPlaces;
    return double.parse(amount.toStringAsFixed(places));
  }

  /// When [amount] and [remaining] round to the same currency value, return the
  /// exact [remaining] so a full payment clears the balance without exceeding it.
  static double snapToRemainingIfRoundedEqual(
    double amount,
    double remaining, {
    required int decimalPlaces,
  }) {
    if (!amount.isFinite) return 0;
    final rem =
        remaining.isFinite ? remaining.clamp(0, double.infinity).toDouble() : 0.0;
    final roundedAmount = roundToDecimals(amount, decimalPlaces);
    final roundedRemaining = roundToDecimals(rem, decimalPlaces);
    if ((roundedAmount - roundedRemaining).abs() < 1e-9) {
      return rem;
    }
    return roundToDecimals(amount, decimalPlaces)
        .clamp(0, rem)
        .toDouble();
  }

  /// Format amount with proper comma separation and specified decimal places
  static String formatAmount(double amount, int decimalPlaces, {double scaleFactor = 1.0}) {
    final isNegative = amount < 0;
    final absAmount = amount.abs() / scaleFactor;
    final formatter = absAmount.toStringAsFixed(decimalPlaces);
    final parts = formatter.split('.');
    final intPart = parts[0];
    final decimalPart = parts.length > 1 ? parts[1] : '';

    // Add commas to integer part
    String result = '';
    int count = 0;
    for (int i = intPart.length - 1; i >= 0; i--) {
      if (count > 0 && count % 3 == 0) {
        result = ',$result';
      }
      result = intPart[i] + result;
      count++;
    }

    // Add decimal part if needed
    final formatted = decimalPlaces > 0 ? '$result.$decimalPart' : result;
    return isNegative ? '-$formatted' : formatted;
  }

  /// Format amount in compact form (e.g., 1K, 2M, 1.5B)
  static String formatCompactAmount(double amount) {
    final isNegative = amount < 0;
    final absAmount = amount.abs();

    if (absAmount >= 1000000000) {
      final value = absAmount / 1000000000;
      return '${isNegative ? '-' : ''}${_formatCompactValue(value)}B';
    } else if (absAmount >= 1000000) {
      final value = absAmount / 1000000;
      return '${isNegative ? '-' : ''}${_formatCompactValue(value)}M';
    } else if (absAmount >= 1000) {
      final value = absAmount / 1000;
      return '${isNegative ? '-' : ''}${_formatCompactValue(value)}K';
    } else {
      return formatAmount(amount, 0);
    }
  }

  static String _formatCompactValue(double value) {
    if (value >= 10) {
      return value.toStringAsFixed(0);
    } else {
      final s = value.toStringAsFixed(1);
      if (s.endsWith('.0')) {
        return s.substring(0, s.length - 2);
      }
      return s;
    }
  }

  /// Get formatted text with currency symbol
  static String formatWithCurrency(
      dynamic amountOrCurrency, [dynamic symbolOrIsRtl, dynamic decimalPlaces, dynamic isRtl]) {
    if (amountOrCurrency is num && symbolOrIsRtl is AppCurrency) {
      final isRtlVal = decimalPlaces is bool ? decimalPlaces : false;
      final isNegative = amountOrCurrency < 0;
      final formattedAmount = formatAmount(amountOrCurrency.toDouble().abs(), symbolOrIsRtl.decimalPlaces, scaleFactor: symbolOrIsRtl.scaleFactor);
      if (isRtlVal) {
        return isNegative
            ? '($formattedAmount ${symbolOrIsRtl.symbol})'
            : '$formattedAmount ${symbolOrIsRtl.symbol}';
      }
      return isNegative
          ? '(${symbolOrIsRtl.symbol}$formattedAmount)'
          : '${symbolOrIsRtl.symbol}$formattedAmount';
    } else if (amountOrCurrency is num && symbolOrIsRtl is String && decimalPlaces is int) {
      final isRtlVal = isRtl is bool ? isRtl : false;
      return formatWithCurrencyRaw(amountOrCurrency.toDouble(), symbolOrIsRtl, decimalPlaces, isRtl: isRtlVal);
    }
    throw ArgumentError('Invalid arguments passed to formatWithCurrency: amountOrCurrency=$amountOrCurrency, symbolOrIsRtl=$symbolOrIsRtl');
  }

  /// Legacy helper to format with raw symbol and decimal places (for backwards compatibility)
  static String formatWithCurrencyRaw(
      double amount, String symbol, int decimalPlaces,
      {bool isRtl = false, double scaleFactor = 1.0}) {
    final isNegative = amount < 0;
    final formattedAmount = formatAmount(amount.abs(), decimalPlaces, scaleFactor: scaleFactor);
    if (isRtl) {
      return isNegative
          ? '($formattedAmount $symbol)'
          : '$formattedAmount $symbol';
    }
    return isNegative
        ? '($symbol$formattedAmount)'
        : '$symbol$formattedAmount';
  }

  /// Temporary fallback for existing codebase calls that pass (double, String, int)
  static String formatWithCurrencyLegacy(
      double amount, String symbol, int decimalPlaces,
      {bool isRtl = false, double scaleFactor = 1.0}) {
    return formatWithCurrencyRaw(amount, symbol, decimalPlaces, isRtl: isRtl, scaleFactor: scaleFactor);
  }

  /// Readonly currency chrome for amount text fields.
  ///
  /// LTR → [prefixText] (left); RTL → [suffixText] (right when the field is
  /// wrapped in LTR via [LtrNumberField] / [Directionality.ltr]).
  /// Pass the **app** locale direction, not the field's forced LTR direction.
  static ({String? prefixText, String? suffixText}) currencyAffix(
    String symbol, {
    required bool isRtl,
  }) {
    final s = symbol.trim();
    if (s.isEmpty) return (prefixText: null, suffixText: null);
    return isRtl
        ? (prefixText: null, suffixText: ' $s')
        : (prefixText: '$s ', suffixText: null);
  }

  /// Discount % for sale lines: 1 decimal max; drop trailing `.0` (`3%`, `3.5%`).
  static String formatDiscountPercent(double value) {
    if (!value.isFinite) return '0';
    final rounded = (value * 10).roundToDouble() / 10.0;
    return formatQuantity(rounded, maxDecimals: 1);
  }

  /// Unit cost / unit price precision: currency decimals plus 2 extra places
  /// so small per-unit amounts stay usable (0-decimal currency → 2 places).
  static int unitDecimalPlaces(int currencyDecimalPlaces) {
    final places = currencyDecimalPlaces < 0 ? 0 : currencyDecimalPlaces;
    return places + 2;
  }

  /// Unit amount for text fields. Rounded to [unitDecimalPlaces]; no thousands
  /// separators so the value stays parseable.
  static String formatUnitAmount(double amount, int currencyDecimalPlaces) {
    if (!amount.isFinite) return '0';
    final places = unitDecimalPlaces(currencyDecimalPlaces);
    return roundToDecimals(amount, places).toStringAsFixed(places);
  }

  /// Units / quantity: no decimals when the value is a whole number; otherwise
  /// minimal decimal digits (trailing zeros stripped).
  static String formatQuantity(double quantity, {int maxDecimals = 8}) {
    if (quantity.isNaN || quantity.isInfinite) return '0';
    final isNegative = quantity < 0;
    final q = quantity.abs();
    final String body;
    if ((q - q.roundToDouble()).abs() < 1e-9) {
      body = q.round().toString();
    } else {
      var s = q.toStringAsFixed(maxDecimals);
      if (s.contains('.')) {
        s = s.replaceFirst(RegExp(r'0+$'), '');
        s = s.replaceFirst(RegExp(r'\.$'), '');
      }
      body = s;
    }
    return isNegative ? '-$body' : body;
  }
}
