import 'package:flowkarobar/core/database/database.dart';

/// Days-ahead window for expiring-lot alerts on the dashboard and stock list.
const int productExpiringLotsDaysThreshold = 30;

/// Stock-status filter for the products listing.
enum ProductStockAlertFilter {
  all,
  lowStock,
  outOfStock,
  expiring,
  damaged,
}

/// Expiry alert shown on a product row.
enum ProductExpiryAlert {
  none,
  expiring,
  expired,
}

bool productIsLowStock(Product product) {
  if (product.isService) return false;
  final minAlert = product.minStockAlert;
  return minAlert != null && product.stockQuantity <= minAlert;
}

bool productIsOutOfStock(Product product) {
  return !product.isService && product.stockQuantity <= 0;
}

ProductExpiryAlert expiryAlertForDate(DateTime? expiry, {DateTime? now}) {
  if (expiry == null) return ProductExpiryAlert.none;
  final current = now ?? DateTime.now();
  final today = DateTime(current.year, current.month, current.day);
  final day = DateTime(expiry.year, expiry.month, expiry.day);
  if (day.isBefore(today)) return ProductExpiryAlert.expired;
  final threshold = today.add(
    const Duration(days: productExpiringLotsDaysThreshold),
  );
  if (!day.isAfter(threshold)) return ProductExpiryAlert.expiring;
  return ProductExpiryAlert.none;
}
