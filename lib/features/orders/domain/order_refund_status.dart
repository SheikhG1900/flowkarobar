/// Cash settlement after overpay / claimed return credit.
///
/// Orthogonal to [paymentStatus]: Paid means the net invoice is covered;
/// this tracks whether reverse cash (customer refund / supplier refund) is open.
abstract final class OrderRefundStatus {
  /// No reverse-cash obligation.
  static const none = 'NONE';

  /// Payable to customer (sale) or receivable from supplier (purchase) is open.
  static const due = 'DUE';

  /// Reverse cash was owed and has been fully settled.
  static const settled = 'SETTLED';

  static bool isDue(String? value) => value == due;

  static bool isSettled(String? value) => value == settled;

  static bool isNone(String? value) =>
      value == null || value.isEmpty || value == none;
}
