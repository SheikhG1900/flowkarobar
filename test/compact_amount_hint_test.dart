import 'package:flutter_test/flutter_test.dart';
import 'package:flowkarobar/core/utils/compact_amount_hint.dart';

void main() {
  test('scaled values keep up to 2 decimals and strip trailing zeros', () {
    expect(CompactAmountHint.formatScaledValue(17), '17');
    expect(CompactAmountHint.formatScaledValue(17.5), '17.5');
    expect(CompactAmountHint.formatScaledValue(17.25), '17.25');
    expect(CompactAmountHint.formatScaledValue(17.10), '17.1');
    expect(CompactAmountHint.formatScaledValue(17.00), '17');
    expect(CompactAmountHint.formatScaledValue(17.50), '17.5');
  });

  test('compact hints do not round away useful precision', () {
    expect(CompactAmountHint.label(12000, 'en'), '12 K (12 Thousand)');
    expect(CompactAmountHint.label(17500, 'en'), '17.5 K (17.5 Thousand)');
    expect(CompactAmountHint.label(17000, 'en'), '17 K (17 Thousand)');
    expect(CompactAmountHint.label(17550, 'en'), '17.55 K (17.55 Thousand)');
    expect(CompactAmountHint.label(17100, 'en'), '17.1 K (17.1 Thousand)');
    expect(CompactAmountHint.label(999, 'en'), isNull);
  });

  test('Hindi and Urdu keep K / L / Cr units', () {
    expect(CompactAmountHint.label(17500, 'hi'), '17.5 K (17.5 हज़ार)');
    expect(CompactAmountHint.label(175000, 'hi'), '1.75 L (1.75 लाख)');
    expect(CompactAmountHint.label(17500000, 'hi'), '1.75 Cr (1.75 करोड़)');
    expect(CompactAmountHint.label(17500, 'ur'), '17.5 K (17.5 ہزار)');
    expect(CompactAmountHint.label(175000, 'ur'), '1.75 L (1.75 لاکھ)');
    expect(CompactAmountHint.label(17500000, 'ur'), '1.75 Cr (1.75 کروڑ)');
  });

  test('parseAmount strips commas', () {
    expect(CompactAmountHint.parseAmount('17,500'), 17500);
  });
}
