/// One line shown in an order delivery / receipt history tile.
class OrderShipmentLineView {
  final String productName;
  final double quantity;
  final String unit;

  /// Set when this line came from a whole-package dispatch.
  final double? packageQty;

  const OrderShipmentLineView({
    required this.productName,
    required this.quantity,
    required this.unit,
    this.packageQty,
  });

  bool get isFromPackage =>
      packageQty != null && packageQty! > 1e-9;
}

/// One outbound delivery or inbound receipt against an order.
class OrderShipmentView {
  final String uuid;
  final DateTime at;
  final String? notes;
  final List<OrderShipmentLineView> lines;
  final double freightAmount;
  final double dutyAmount;
  final bool isNotSynced;

  /// Per-order delivery sequence (#1, #2, …). Null for purchase receipts.
  final int? deliverySeq;

  const OrderShipmentView({
    required this.uuid,
    required this.at,
    required this.lines,
    this.notes,
    this.freightAmount = 0,
    this.dutyAmount = 0,
    this.isNotSynced = false,
    this.deliverySeq,
  });

  double get totalQuantity =>
      lines.fold<double>(0, (sum, l) => sum + l.quantity);

  int get packageLineCount => lines.where((l) => l.isFromPackage).length;

  int get standaloneLineCount => lines.length - packageLineCount;

  bool get hasPackageLines => packageLineCount > 0;

  bool get hasStandaloneLines => standaloneLineCount > 0;
}

/// One line shown in an order return history tile.
class OrderReturnLineView {
  final String productName;
  final double quantity;
  final String unit;

  /// Set when this line came from a whole-package return.
  final double? packageQty;

  const OrderReturnLineView({
    required this.productName,
    required this.quantity,
    required this.unit,
    this.packageQty,
  });

  bool get isFromPackage =>
      packageQty != null && packageQty! > 1e-9;

  OrderShipmentLineView toShipmentLine() => OrderShipmentLineView(
        productName: productName,
        quantity: quantity,
        unit: unit,
        packageQty: packageQty,
      );
}

/// One goods return against an order.
class OrderReturnView {
  final String uuid;
  final String returnNumber;
  final String orderUuid;
  final String orderNumber;
  final DateTime at;
  final double creditAmount;
  final String disposition;
  final String? notes;
  final List<OrderReturnLineView> lines;
  final bool isNotSynced;

  /// Per-order return sequence (#1, #2, …).
  final int? returnSeq;

  const OrderReturnView({
    required this.uuid,
    required this.returnNumber,
    required this.orderUuid,
    required this.orderNumber,
    required this.at,
    required this.creditAmount,
    required this.disposition,
    required this.lines,
    this.notes,
    this.isNotSynced = false,
    this.returnSeq,
  });

  /// e.g. `SO-12 · #1` (order number + per-order return seq).
  String labeledSequence(String sequenceLabel) {
    final order = orderNumber.trim();
    if (order.isEmpty) return sequenceLabel;
    return '$order · $sequenceLabel';
  }

  bool get isClaimed => disposition == 'CLAIMED';

  double get totalQuantity =>
      lines.fold<double>(0, (sum, l) => sum + l.quantity);

  int get packageLineCount => lines.where((l) => l.isFromPackage).length;

  int get standaloneLineCount => lines.length - packageLineCount;

  bool get hasPackageLines => packageLineCount > 0;

  bool get hasStandaloneLines => standaloneLineCount > 0;
}
