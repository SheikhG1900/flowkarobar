import 'package:flowkarobar/features/transactions/domain/models/parsed_transaction_input.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

class ReceiptData {
  final String? merchantName;
  final double? amount;
  final DateTime? date;
  final String? categoryName;
  
  // Candidates for ambiguity handling
  final List<AmountCandidate> amountCandidates;
  final List<DateTime> dateCandidates;
  final List<String> descriptionCandidates;

  ReceiptData({
    this.merchantName,
    this.amount,
    this.date,
    this.categoryName,
    this.amountCandidates = const [],
    this.dateCandidates = const [],
    this.descriptionCandidates = const [],
  });
}

class ReceiptParser {
  /// Parse recognized text to extract receipt details
  ReceiptData parse(RecognizedText recognizedText) {
    final merchant = _extractMerchant(recognizedText);
    final amounts = _extractAmounts(recognizedText);
    final dates = _extractDates(recognizedText);
    final category = _predictCategory(recognizedText);
    final descriptionCandidates = _extractDescriptionCandidates(recognizedText, merchant);

    // Sort amounts: usually the Total is the largest number
    amounts.sort((a, b) => b.value.compareTo(a.value));

    // Sort dates: usually the receipt date is recent
    dates.sort((a, b) => b.compareTo(a));

    return ReceiptData(
      merchantName: merchant,
      amount: amounts.isNotEmpty ? amounts.first.value : null,
      date: dates.isNotEmpty ? dates.first : null,
      categoryName: category,
      amountCandidates: amounts,
      dateCandidates: dates,
      descriptionCandidates: descriptionCandidates,
    );
  }

  static const int _maxDescriptionLength = 60;
  static const int _maxDescriptionCandidates = 8;

  /// Build description suggestions from receipt lines (skip headers/total/tax, take meaningful lines).
  List<String> _extractDescriptionCandidates(RecognizedText text, String? merchant) {
    final List<String> candidates = [];
    final seen = <String>{};
    void add(String s) {
      final t = s.trim();
      if (t.isEmpty || t.length > _maxDescriptionLength) return;
      final key = t.toLowerCase();
      if (seen.contains(key)) return;
      seen.add(key);
      candidates.add(t);
    }

    if (merchant != null && merchant.trim().isNotEmpty) {
      add(merchant.trim().length > _maxDescriptionLength
          ? '${merchant.trim().substring(0, _maxDescriptionLength)}...'
          : merchant.trim());
    }

    final noise = RegExp(r'^(RECEIPT|INVOICE|TAX|TOTAL|SUBTOTAL|DATE|TIME|QTY|ITEM|AMOUNT|CASH|CARD|THANK|VISIT|#|\d+\s*[xX]\s*|\d+\.\d{2})\s*$', caseSensitive: false);
    final mostlyNumber = RegExp(r'^[\d\s.,₹\$€£¥]+$');

    for (var block in text.blocks) {
      for (var line in block.lines) {
        final t = line.text.trim();
        if (t.length < 2) continue;
        if (noise.hasMatch(t) || mostlyNumber.hasMatch(t)) continue;
        add(t.length > _maxDescriptionLength ? '${t.substring(0, _maxDescriptionLength)}...' : t);
        if (candidates.length >= _maxDescriptionCandidates) break;
      }
      if (candidates.length >= _maxDescriptionCandidates) break;
    }

    return candidates;
  }

  /// Extract Merchant Name (Heuristic: Largest text in top 20%)
  String? _extractMerchant(RecognizedText text) {
    // Instead, we assume the receipt is vertical. We look at blocks with low Y coordinates.
    
    // Filter blocks that are likely headers
    final validBlocks = text.blocks.where((block) {
      final text = block.text.toUpperCase();
      return !text.contains('RECEIPT') && 
             !text.contains('INVOICE') && 
             !text.contains('TOTAL') &&
             !text.contains('TAX') &&
             block.text.length > 3; // Skip noise
    }).toList();

    if (validBlocks.isEmpty) return null;

    // Sort by vertical position (Y) first to find top items
    validBlocks.sort((a, b) => a.boundingBox.top.compareTo(b.boundingBox.top));

    // Take top 3 blocks and find the one with largest font height
    final topBlocks = validBlocks.take(3).toList();
    if (topBlocks.isEmpty) return null;

    topBlocks.sort((a, b) => b.boundingBox.height.compareTo(a.boundingBox.height));

    // Return the largest one
    return topBlocks.first.text.split('\n').first.trim(); // Take first line of block
  }

  /// Extracts all possible amounts
  List<AmountCandidate> _extractAmounts(RecognizedText text) {
    final List<AmountCandidate> amounts = [];

    // Use a flexible regex to find amount-shaped segments: digits followed by [.,] and digits.
    // This prevents partial matches like "1,17" from "1,170".
    final regex = RegExp(r'\d+(?:[.,]\d+)*');

    for (var line in text.blocks.expand((b) => b.lines)) {
      final t = line.text.trim();
      // Skip lines that are only fraction/percentage (e.g. "3/100" or "2.5%"); 
      // keep lines that also have a clear amount (e.g. "3/100 Only. 2,239.63").
      if ((t.contains('/') || t.contains('%')) &&
          !RegExp(r'\d+[.,]\d{2}').hasMatch(t)) {
        continue;
      }

      final matches = regex.allMatches(t);
      for (final match in matches) {
        final val = _normalizeAndParseAmount(match.group(0)!);
        if (val != null && val > 0 && val < 1000000) {
          amounts.add(AmountCandidate(value: val));
        }
      }
    }
    return amounts.toSet().toList(); // Remove duplicates
  }

  /// Normalizes digits/commas/dots and parses to double.
  /// Uses the same logic as ReceiptAiParser for consistency.
  static double? _normalizeAndParseAmount(String text) {
    if (text.contains('%')) return null;

    final buffer = StringBuffer();
    for (int i = 0; i < text.length; i++) {
      final c = text[i];
      if (c == '.' ||
          c == ',' ||
          (c.codeUnitAt(0) >= 0x30 && c.codeUnitAt(0) <= 0x39)) {
        buffer.write(c);
      }
    }
    String clean = buffer.toString();
    if (clean.isEmpty) return null;

    final lastDot = clean.lastIndexOf('.');
    final lastComma = clean.lastIndexOf(',');
    final lastSeparatorIndex = (lastDot > lastComma) ? lastDot : lastComma;

    if (lastSeparatorIndex != -1) {
      final remainingAfterSeparator = clean.substring(lastSeparatorIndex + 1);
      if (remainingAfterSeparator.length == 2 &&
          RegExp(r'^\d{2}$').hasMatch(remainingAfterSeparator)) {
        final prefix = clean.substring(0, lastSeparatorIndex);
        final cleanPrefix = prefix.replaceAll('.', '').replaceAll(',', '');
        clean = '$cleanPrefix.$remainingAfterSeparator';
      } else {
        clean = clean.replaceAll('.', '').replaceAll(',', '');
      }
    } else {
      clean = clean.replaceAll('.', '').replaceAll(',', '');
    }

    final value = double.tryParse(clean);
    if (value == null || value <= 0 || value > 1000000) return null;
    return value;
  }

  /// Extract all possible dates
  List<DateTime> _extractDates(RecognizedText text) {
    final List<DateTime> dates = [];
    // Regex for dd/mm/yyyy, dd-mm-yyyy, yyyy-mm-dd
    // Simplified regex
    final regex = RegExp(r'\b(\d{1,2})[-/](\d{1,2})[-/](\d{2,4})\b');

    for (var line in text.blocks.expand((b) => b.lines)) {
      final match = regex.firstMatch(line.text);
      if (match != null) {
        try {
          int p1 = int.parse(match.group(1)!);
          int p2 = int.parse(match.group(2)!);
          int p3 = int.parse(match.group(3)!);
          
          // Heuristic to determine d/m/y order
          // Assume dd/mm/yyyy if p1 > 12
          int day, month, year;
          if (p3 > 100) { // Year is last
             year = p3;
             if (p1 > 12) { day = p1; month = p2; }
             else { day = p2; month = p1; } // Ambiguous, assume mm/dd defaults
          } else {
             // Year is first? Or 2 digit year
             year = 2000 + p3; // Assume 20xx
             if (p1 > 12) { day = p1; month = p2; }
             else { day = p2; month = p1; }
          }

          final date = DateTime(year, month, day);
          if (date.isBefore(DateTime.now().add(const Duration(days: 1))) && 
              date.isAfter(DateTime(2020))) {
            dates.add(date);
          }
        } catch (_) {}
      }
    }
    return dates;
  }

  /// Predict category based on keywords
  String? _predictCategory(RecognizedText text) {
    final fullText = text.text.toUpperCase();

    final Map<String, List<String>> keywords = {
      'Food': ['COFFEE', 'CAFE', 'BURGER', 'PIZZA', 'RESTAURANT', 'DINER', 'KITCHEN', 'FOOD'],
      'Transport': ['FUEL', 'PETROL', 'DIESEL', 'PUMP', 'PARKING', 'UBER', 'OLA', 'TAXI'],
      'Groceries': ['MARKET', 'MART', 'SUPERCENTER', 'GROCERY', 'MILK', 'BREAD', 'FRESH'],
      'Health': ['PHARMACY', 'MEDICINE', 'HOSPITAL', 'CLINIC', 'DR.'],
      'Bills': ['ELECTRICITY', 'POWER', 'WATER', 'BILL', 'TEL', 'PHONE', 'INTERNET'],
      'Shopping': ['CLOTH', 'FASHION', 'MALL', 'STORE'],
    };

    for (var entry in keywords.entries) {
      for (var word in entry.value) {
        if (fullText.contains(word)) {
          return entry.key;
        }
      }
    }
    return null;
  }
}

