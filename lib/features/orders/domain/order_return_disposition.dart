/// How a goods return affects the sale commercially and for re-delivery.
///
/// Claimed is final (cannot switch back to replacement). A replacement return
/// may later be upgraded to claimed when pending open qty still covers it.
abstract final class OrderReturnDisposition {
  /// Take goods back and re-ship later. No order credit / payable impact.
  static const replacement = 'REPLACEMENT';

  /// Settle this return on the order (credit). Qty is not re-deliverable.
  /// Does **not** mean cash was paid — cash refund is a separate action.
  static const claimed = 'CLAIMED';

  static bool isClaimed(String? value) =>
      value == null || value.isEmpty || value == claimed;

  static bool isReplacement(String? value) => value == replacement;
}

/// Thrown when a replacement return cannot be claimed (pending open qty too low).
class ClaimReturnBlockedException implements Exception {
  @override
  String toString() => 'ClaimReturnBlockedException';
}
