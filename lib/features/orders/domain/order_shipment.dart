/// One line shown in an order delivery / receipt history tile.
class OrderShipmentLineView {
  final String productName;
  final double quantity;
  final String unit;

  /// Set when this line came from a whole-package dispatch.
  final double? packageQty;

  /// Purchase receipt lot pool label (empty/null when unset).
  final String? batchLabel;

  const OrderShipmentLineView({
    required this.productName,
    required this.quantity,
    required this.unit,
    this.packageQty,
    this.batchLabel,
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

  /// Per-order shipment sequence (#1, #2, …) for deliveries or receipts.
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
  final String uuid;
  final String productName;
  final double quantity;
  final String unit;

  /// Sellable restock lot (or sole lot when fully damaged without split).
  final String? batchUuid;

  /// Separate damaged lot when split; null if unsplit / no damage.
  final String? damagedBatchUuid;

  /// Qty moved into the damaged pool from this return line.
  final double damagedQuantity;

  /// Set when this line came from a whole-package return.
  final double? packageQty;

  /// Purchase return FEFO pool label (null = any open non-exclusive stock).
  final String? batchLabel;

  const OrderReturnLineView({
    required this.uuid,
    required this.productName,
    required this.quantity,
    required this.unit,
    this.batchUuid,
    this.damagedBatchUuid,
    this.damagedQuantity = 0,
    this.packageQty,
    this.batchLabel,
  });

  bool get isFromPackage =>
      packageQty != null && packageQty! > 1e-9;

  bool get hasDamaged => damagedQuantity > 1e-9;

  /// Sellable remainder still attributed to this return line.
  double get sellableQuantity =>
      (quantity - damagedQuantity).clamp(0, double.infinity).toDouble();

  OrderShipmentLineView toShipmentLine() => OrderShipmentLineView(
        productName: productName,
        quantity: quantity,
        unit: unit,
        packageQty: packageQty,
        batchLabel: batchLabel,
      );
}

/// One goods return against an order.
class OrderReturnView {
  final String uuid;
  final String returnNumber;
  final String orderUuid;
  final String orderNumber;
  final String orderType;
  final DateTime at;
  final double creditAmount;
  final String disposition;
  final String? notes;
  final List<OrderReturnLineView> lines;
  final bool isNotSynced;

  /// Per-order return sequence (#1, #2, …).
  final int? returnSeq;

  /// Parent-order context for list/detail chrome.
  final String? contactUuid;
  final double orderTotalAmount;
  final String paymentStatus;
  final String deliveryStatus;
  final String refundStatus;

  const OrderReturnView({
    required this.uuid,
    required this.returnNumber,
    required this.orderUuid,
    required this.orderNumber,
    required this.orderType,
    required this.at,
    required this.creditAmount,
    required this.disposition,
    required this.lines,
    this.notes,
    this.isNotSynced = false,
    this.returnSeq,
    this.contactUuid,
    this.orderTotalAmount = 0,
    this.paymentStatus = 'UNPAID',
    this.deliveryStatus = 'PENDING',
    this.refundStatus = 'NONE',
  });

  bool get isSale => orderType == 'SALE';

  bool get isClaimed => disposition == 'CLAIMED';

  double get totalQuantity =>
      lines.fold<double>(0, (sum, l) => sum + l.quantity);

  int get packageLineCount => lines.where((l) => l.isFromPackage).length;

  int get standaloneLineCount => lines.length - packageLineCount;

  bool get hasPackageLines => packageLineCount > 0;

  bool get hasStandaloneLines => standaloneLineCount > 0;
}
