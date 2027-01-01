import 'package:flutter/material.dart';

/// Compact amount hint formatting used under amount fields.
///
/// Scaled values are always formatted to 2 decimal places, then trailing
/// zeros (and a leftover decimal point) are stripped. Locale units stay
/// K/M/B for English and K/L/Cr for Hindi and Urdu.
class CompactAmountHint {
  CompactAmountHint._();

  static const double minAmount = 1000;

  /// Parse an amount field value, stripping thousands separators.
  static double parseAmount(String text) {
    final cleaned = text.replaceAll(',', '').trim();
    return double.tryParse(cleaned) ?? 0.0;
  }

  /// Compact scaled number: up to 2 decimals, shown only when required.
  ///
  /// Examples: `17` → `17`, `17.5` → `17.5`, `17.25` → `17.25`,
  /// `17.10` → `17.1`.
  static String formatScaledValue(double value) {
    if (!value.isFinite) return '0';
    var s = value.abs().toStringAsFixed(2);
    if (s.contains('.')) {
      s = s.replaceFirst(RegExp(r'0+$'), '');
      s = s.replaceFirst(RegExp(r'\.$'), '');
    }
    return s;
  }

  /// Locale-aware compact label, or `null` when the hint should stay hidden.
  static String? label(double amount, String languageCode) {
    final absAmount = amount.abs();
    if (absAmount < minAmount) return null;

    final unit = _unitFor(absAmount, languageCode);
    final formattedVal = formatScaledValue(absAmount / unit.divisor);
    return '$formattedVal ${unit.symbol} ($formattedVal ${unit.word})';
  }

  /// Split a compact hint so decimal portions render smaller.
  static List<InlineSpan> spans(String text, TextStyle baseStyle) {
    final baseSize = baseStyle.fontSize ?? 12;
    final decimalStyle = baseStyle.copyWith(fontSize: baseSize * 0.75);
    final spans = <InlineSpan>[];
    final decimal = RegExp(r'\.\d+');
    var start = 0;
    for (final match in decimal.allMatches(text)) {
      if (match.start > start) {
        spans.add(TextSpan(
          text: text.substring(start, match.start),
          style: baseStyle,
        ));
      }
      spans.add(TextSpan(text: match.group(0), style: decimalStyle));
      start = match.end;
    }
    if (start < text.length) {
      spans.add(TextSpan(text: text.substring(start), style: baseStyle));
    }
    return spans;
  }

  static ({double divisor, String symbol, String word}) _unitFor(
    double absAmount,
    String languageCode,
  ) {
    if (languageCode == 'hi') {
      if (absAmount >= 10000000) {
        return (divisor: 10000000, symbol: 'Cr', word: 'करोड़');
      }
      if (absAmount >= 100000) {
        return (divisor: 100000, symbol: 'L', word: 'लाख');
      }
      return (divisor: 1000, symbol: 'K', word: 'हज़ार');
    }
    if (languageCode == 'ur') {
      if (absAmount >= 10000000) {
        return (divisor: 10000000, symbol: 'Cr', word: 'کروڑ');
      }
      if (absAmount >= 100000) {
        return (divisor: 100000, symbol: 'L', word: 'لاکھ');
      }
      return (divisor: 1000, symbol: 'K', word: 'ہزار');
    }
    if (absAmount >= 1000000000) {
      return (divisor: 1000000000, symbol: 'B', word: 'Billion');
    }
    if (absAmount >= 1000000) {
      return (divisor: 1000000, symbol: 'M', word: 'Million');
    }
    return (divisor: 1000, symbol: 'K', word: 'Thousand');
  }
}
