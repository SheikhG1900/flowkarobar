class AppConstants {
  // App Info
  static const String appName = 'FlowKarobar';
  /// Text shown next to the "F" logo mark (F + this = [appName]).
  static const String appWordmarkTail = 'lowKarobar';
  static const String packageName = 'com.flowkarobar.app';
  static const String deepLinkScheme = 'flowkarobar';

  // URLs
  static const String appWebsite = 'https://tamatasoft.github.io/flowkarobar';
  static const String privacyPolicy =
      'https://tamatasoft.github.io/flowkarobar/privacy';
  static const String termsOfService =
      'https://tamatasoft.github.io/flowkarobar/terms';

  // Firebase Collections
  static const String languageRequestsCollection = 'language_requests';

  // Shared Preferences Keys
  static const String keyLanguage = 'app_language';
  static const String keyThemeMode = 'theme_mode';
  static const String keyFirstLaunch = 'first_launch';
  static const String keyLastBackup = 'last_backup';
  static const String keyIsPremium = 'is_premium';

  // Transaction Types
  static const String transactionTypeExpense = 'EXPENSE';
  static const String transactionTypeIncome = 'INCOME';

  // Status
  static const String statusPending = 'PENDING';
  static const String statusSettled = 'SETTLED';
  static const String statusCancelled = 'CANCELLED';
  static const String statusReceived = 'RECEIVED';
  static const String statusPaid = 'PAID';

  // Paid Relationship
  static const String paidFor = 'PAID_FOR';
  static const String paidBy = 'PAID_BY';

  // Category Types
  static const String categoryTypeExpense = 'EXPENSE';
  static const String categoryTypeIncome = 'INCOME';

  // Default/system category UUIDs (seeded in database.dart, auto-assigned to
  // transactions created by order payments / inventory write-offs so they
  // always carry a category — including in PDF reports via IconHelper icons).
  static const String defaultCategoryGeneral = 'default_cat_general';
  static const String defaultCategorySale = 'default_cat_sale';
  static const String defaultCategoryPurchase = 'default_cat_purchase';
  static const String defaultCategoryDamaged = 'default_cat_damaged';
  static const String defaultCategoryOrderExpense = 'default_cat_order_expense';

  /// Cash-posting labels auto-assigned to generated transactions.
  /// Hidden from product/catalog pickers and the stock Categories list.
  static const Set<String> systemCashCategoryUuids = {
    defaultCategorySale,
    defaultCategoryPurchase,
    defaultCategoryDamaged,
    defaultCategoryOrderExpense,
  };

  static bool isSystemCashCategory(String? uuid) =>
      uuid != null && systemCashCategoryUuids.contains(uuid);

  // WhatsApp
  static const String whatsappBaseUrl = 'https://wa.me/';
  static const String whatsappMessageTemplate = '''
{message}

📱 Track with FlowKarobar
👉 {deepLink}''';

  // Premium Features
  static const String premiumProductId = 'flowkarobar_premium_monthly';

  // Google Drive
  static const String driveBackupFolder = 'appDataFolder';
  static const String driveBackupFilename = 'flowkarobar_backup';

  // Limits
  static const int maxCategoryNameLength = 100;
  static const int maxContactNameLength = 200;
  static const int maxDescriptionLength = 500;

  // Pagination
  static const int transactionsPerPage = 50;

  // Analytics
  static const int dashboardTopContactsLimit = 5;
  static const int recentSuggestionsLimit = 10;
}
