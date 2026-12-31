import 'package:flowkarobar/core/constants/app_constants.dart';

/// Catalog vs cash-posting categories, plus the uncategorized sentinel.
abstract final class CategoryCatalog {
  /// Route / list key for products with no category.
  static const String uncategorizedUuid = '__uncategorized__';

  static bool isUncategorized(String? uuid) =>
      uuid == null || uuid.isEmpty || uuid == uncategorizedUuid;

  static bool isSystemCashCategory(String? uuid) =>
      AppConstants.isSystemCashCategory(uuid);

  static bool isCatalogCategory(String? uuid) =>
      uuid != null &&
      uuid.isNotEmpty &&
      uuid != uncategorizedUuid &&
      !isSystemCashCategory(uuid);
}
