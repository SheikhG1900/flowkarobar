/// Default batch labels for sale-return restock / damaged pools.
abstract final class ReturnBatchLabels {
  /// Sellable return restock when the order line has no batch scope.
  static const returns = 'RETURNS';

  /// Unsellable damaged pool (always exclusive from AUTO FEFO).
  static const damaged = 'DAMAGED';

  /// Case-insensitive match for the system damaged pool label.
  static bool isDamagedLabel(String? label) {
    final n = label?.trim().toLowerCase() ?? '';
    return n == damaged.toLowerCase();
  }
}
