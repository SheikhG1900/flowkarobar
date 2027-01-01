import 'package:flutter/material.dart';

/// FlowKarobar Color System
/// Inspired by Wortek Agency branding - Vibrant gradients for modern finance
class AppColors {
  // Primary Brand Gradients (GermGuard-inspired - Professional Cyan/Blue)
  static const primaryGradient = LinearGradient(
    colors: [
      Color(0xFF00B8E6),
      Color(0xFF006699)
    ], // Darker Cyan to Darker Deep Blue
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const secondaryGradient = LinearGradient(
    colors: [
      Color(0xFF0099CC),
      Color(0xFF0044CC)
    ], // Darker Electric Blue gradient
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  // Transaction Type Gradients — derived from Appearance-aware solid colors
  // (used by Net Income / Net Expense rows, share cards, type toggles, etc.)
  static LinearGradient get incomeGradient => _moneyGradient(incomeColor);

  static LinearGradient get expenseGradient => _moneyGradient(expenseColor);

  static LinearGradient get receivableGradient =>
      _moneyGradient(receivableColor);

  static LinearGradient get payableGradient => _moneyGradient(payableColor);

  static LinearGradient _moneyGradient(Color color) {
    return LinearGradient(
      colors: [
        color,
        Color.lerp(color, Colors.black, 0.22) ?? color,
      ],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    );
  }

  // Transaction Type Gradients
  static const successGradient = LinearGradient(
    colors: [
      Color.fromARGB(255, 0, 123, 139),
      Color.fromARGB(255, 1, 65, 100)
    ], // Teal/Blue shades
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const errorGradient = LinearGradient(
    colors: [
      Color.fromARGB(255, 113, 0, 0),
      Color.fromARGB(255, 228, 66, 66)
    ], // Deep Red shades
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const errorGradientDark = LinearGradient(
    colors: [
      Color.fromARGB(255, 90, 0, 0),
      Color.fromARGB(255, 170, 40, 40)
    ], // Darker Red shades for better text readability
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  /// Card border + shadow matching [TransactionsListScreen] list rows.
  static BoxDecoration transactionListItemDecoration(
    ThemeData theme,
    Color accentColor, {
    bool hovered = false,
    double borderRadius = 20,
  }) {
    final isDark = theme.brightness == Brightness.dark;
    return BoxDecoration(
      color: theme.cardColor,
      borderRadius: BorderRadius.circular(borderRadius),
      border: Border.all(
        color: hovered
            ? accentColor
            : accentColor.withValues(alpha: isDark ? 0.2 : 0.1),
        width: 1,
      ),
      boxShadow: [
        BoxShadow(
          color: accentColor.withValues(alpha: isDark ? 0.05 : 0.08),
          blurRadius: 12,
          offset: const Offset(0, 4),
        ),
      ],
    );
  }

  // Solid Brand Colors (extracted from GermGuard palette)
  static const brightCyan = Color(0xFF00B8E6);
  static const deepBlue = Color(0xFF006699);

  /// FlowKarobar logo tint. Same mark as Flowpaisa, recolored to muted purple.
  static const brandLogo = Color(0xFF8068A8);

  /// First-run / factory business accent, aligned with [brandLogo].
  static const defaultBusinessColorCode = '#8068A8';

  /// Previous factory cyan accent, migrated to [brandLogo] on load.
  static const legacyDefaultBusinessColorCode = '#05DCF0';

  /// Previous vivid purple factory accent, migrated to the muted [brandLogo].
  static const previousPurpleBusinessColorCode = '#7C3AED';
  static const electricBlue = Color(0xFF0099CC);
  static const secondaryColor = Color(0xFF0099CC); // Secondary brand color
  static const teal = Color(0xFF00B8A3);
  static const successGreen = Color(0xFF10B981);
  static const warningOrange = Color(0xFFFF9A76);

  // Light Mode Colors — defaults (overridable via Appearance)
  static const defaultLightBackground = Color(0xFFF8FAFC);
  static const defaultLightCard = Colors.white;
  static const lightCardElevated = Color(0xFFFCFCFC); // Slightly elevated
  static const lightSurface = Color(0xFFF1F5F9); // Tinted surface
  static const defaultLightText = Color(0xFF1E293B);
  static const defaultLightTextSecondary = Color(0xFF64748B);
  static const lightBorder = Color(0xFFE2E8F0);
  static const lightDivider = Color(0xFFF1F5F9);

  static Color get lightBackground =>
      _appearanceLightBackground ?? defaultLightBackground;
  static Color get lightCard => _appearanceLightCard ?? defaultLightCard;
  static Color get lightText => _appearanceLightText ?? defaultLightText;
  static Color get lightTextSecondary =>
      _appearanceLightTextSecondary ?? defaultLightTextSecondary;

  // Dark Mode Colors (Navy-based from Wortek) — defaults (overridable)
  static const defaultDarkBackground = Color(0xFF0A0E27); // Deep navy
  static const defaultDarkCard = Color(0xFF1A1F3A); // Lighter navy
  static const darkCardElevated = Color(0xFF242B47); // More elevated
  static const darkSurface = Color(0xFF151933);
  static const defaultDarkText = Color(0xFFF1F5F9);
  static const defaultDarkTextSecondary = Color(0xFF94A3B8);
  static const darkBorder = Color(0xFF334155);
  static const darkDivider = Color(0xFF1E293B);

  static Color get darkBackground =>
      _appearanceDarkBackground ?? defaultDarkBackground;
  static Color get darkCard => _appearanceDarkCard ?? defaultDarkCard;
  static Color get darkText => _appearanceDarkText ?? defaultDarkText;
  static Color get darkTextSecondary =>
      _appearanceDarkTextSecondary ?? defaultDarkTextSecondary;

  // Semantic Colors
  static const success = Color(0xFF10B981);
  static const successLight = Color(0xFF6EE7B7);
  static const error = Color(0xFFFF6B6B);
  static const errorLight = Color(0xFFFCA5A5);
  static const warning = Color(0xFFFBBF24);
  static const warningLight = Color(0xFFFDE68A);
  static const info = Color(0xFF22D3EE);
  static const infoLight = Color(0xFF7DD3FC);

  // Transaction Type Colors — defaults (overridable via Appearance customization)
  static const defaultIncomeColor = Color(0xFF4A9A7C);
  static const defaultExpenseColor =
      Color(0xFFC97A62); // Muted coral instead of shocking pink
  static const defaultReceivableColor = Color(0xFF4A96A6); // Muted teal
  static const defaultPayableColor = Color(0xFFC4A04E); // Muted amber

  /// Effective income color (custom appearance or default).
  static Color get incomeColor => _appearanceIncome ?? defaultIncomeColor;

  /// Effective expense color (custom appearance or default).
  static Color get expenseColor => _appearanceExpense ?? defaultExpenseColor;

  /// Effective receivable color (custom appearance or default).
  static Color get receivableColor =>
      _appearanceReceivable ?? defaultReceivableColor;

  /// Effective payable color (custom appearance or default).
  static Color get payableColor => _appearancePayable ?? defaultPayableColor;

  // Bound from appearance prefs when resolved.
  static Color? _appearanceIncome;
  static Color? _appearanceExpense;
  static Color? _appearanceReceivable;
  static Color? _appearancePayable;
  static Color? _appearanceLightBackground;
  static Color? _appearanceDarkBackground;
  static Color? _appearanceLightCard;
  static Color? _appearanceDarkCard;
  static Color? _appearanceLightText;
  static Color? _appearanceDarkText;
  static Color? _appearanceLightTextSecondary;
  static Color? _appearanceDarkTextSecondary;
  static Color? _appearanceDashboard;
  static Color? _appearanceOrders;
  static Color? _appearanceStock;
  static Color? _appearanceMore;
  static Color? _appearanceTransactions;
  static Color? _appearanceContacts;
  static Color? _appearanceAccounts;
  static Color? _appearanceAnalytics;
  static Color? _appearanceCatalogs;
  static Color? _appearanceCategories;
  static Color? _appearanceProduction;

  /// Apply runtime appearance overrides (called from app root on rebuild).
  /// Surface light/dark are bound together so both themes stay correct.
  static void bindAppearanceOverrides({
    Color? income,
    Color? expense,
    Color? receivable,
    Color? payable,
    Color? lightBackground,
    Color? darkBackground,
    Color? lightCard,
    Color? darkCard,
    Color? lightText,
    Color? darkText,
    Color? lightTextSecondary,
    Color? darkTextSecondary,
    Color? dashboard,
    Color? orders,
    Color? stock,
    Color? more,
    Color? transactions,
    Color? contacts,
    Color? accounts,
    Color? analytics,
    Color? catalogs,
    Color? categories,
    Color? production,
  }) {
    _appearanceIncome = income;
    _appearanceExpense = expense;
    _appearanceReceivable = receivable;
    _appearancePayable = payable;
    _appearanceLightBackground = lightBackground;
    _appearanceDarkBackground = darkBackground;
    _appearanceLightCard = lightCard;
    _appearanceDarkCard = darkCard;
    _appearanceLightText = lightText;
    _appearanceDarkText = darkText;
    _appearanceLightTextSecondary = lightTextSecondary;
    _appearanceDarkTextSecondary = darkTextSecondary;
    _appearanceDashboard = dashboard;
    _appearanceOrders = orders;
    _appearanceStock = stock;
    _appearanceMore = more;
    _appearanceTransactions = transactions;
    _appearanceContacts = contacts;
    _appearanceAccounts = accounts;
    _appearanceAnalytics = analytics;
    _appearanceCatalogs = catalogs;
    _appearanceCategories = categories;
    _appearanceProduction = production;
  }

  /// [FilledButton] for marking a linked payable as paid (transaction details, split list, etc.).
  static ButtonStyle transactionMarkAsPaidFilledStyle() =>
      FilledButton.styleFrom(backgroundColor: payableColor);

  /// [FilledButton] for marking a linked receivable as received.
  static ButtonStyle transactionMarkAsReceivedFilledStyle() =>
      FilledButton.styleFrom(backgroundColor: receivableColor);

  // Section Colors — defaults (overridable via Appearance Modules)
  static const defaultDashboardSectionColor = brandLogo; // Muted purple brand
  static const defaultOrdersSectionColor = Color(0xFF4A9A7C); // Muted emerald
  static const defaultStockSectionColor = Color(0xFFC97A62); // Muted coral
  static const defaultMoreSectionColor = Color(0xFF64748B); // Slate Gray
  static const defaultTransactionsSectionColor =
      Color(0xFF6A5E84); // Dusty violet
  static const defaultContactsSectionColor = Color(0xFF6A6BA3); // Muted indigo
  static const defaultAccountsSectionColor = Color(0xFF4A8F86); // Muted teal
  static const defaultAnalyticsSectionColor = Color(0xFF7D6BA3); // Muted purple
  static const defaultCatalogsSectionColor = Color(0xFFC06B8C); // Muted pink
  static const defaultCategoriesSectionColor =
      Color(0xFFC9844E); // Muted orange
  static const defaultProductionSectionColor =
      Color(0xFF8C7548); // Muted amber brown

  /// Shell: Dashboard (nav, FABs, quick actions).
  static Color get dashboardSectionColor =>
      _appearanceDashboard ?? defaultDashboardSectionColor;

  /// Shell: Orders tab.
  static Color get ordersSectionColor =>
      _appearanceOrders ?? defaultOrdersSectionColor;

  /// Shell: Stock tab.
  static Color get stockSectionColor =>
      _appearanceStock ?? defaultStockSectionColor;

  /// Shell: More tab.
  static Color get moreSectionColor =>
      _appearanceMore ?? defaultMoreSectionColor;

  /// Alias for [moreSectionColor] (legacy name).
  static Color get settingsSectionColor => moreSectionColor;

  /// Feature: Transactions module.
  static Color get transactionsSectionColor =>
      _appearanceTransactions ?? defaultTransactionsSectionColor;

  /// Feature: Contacts module.
  static Color get contactsSectionColor =>
      _appearanceContacts ?? defaultContactsSectionColor;

  /// Feature: Accounts module.
  static Color get accountsSectionColor =>
      _appearanceAccounts ?? defaultAccountsSectionColor;

  /// Feature: Analytics module.
  static Color get analyticsSectionColor =>
      _appearanceAnalytics ?? defaultAnalyticsSectionColor;

  /// Feature: Catalogs (products/materials) module.
  static Color get catalogsSectionColor =>
      _appearanceCatalogs ?? defaultCatalogsSectionColor;

  /// Feature: Categories module.
  static Color get categoriesSectionColor =>
      _appearanceCategories ?? defaultCategoriesSectionColor;

  /// Feature: Production module.
  static Color get productionSectionColor =>
      _appearanceProduction ?? defaultProductionSectionColor;

  /// Section accent — follows Appearance receivable color.
  static Color get receivablesSectionColor => receivableColor;

  /// Section accent — follows Appearance payable color.
  static Color get payablesSectionColor => payableColor;

  // Section Gradients — derived from Appearance-aware section colors
  static LinearGradient get dashboardSectionGradient =>
      _moneyGradient(dashboardSectionColor);

  static LinearGradient get ordersSectionGradient =>
      _moneyGradient(ordersSectionColor);

  static LinearGradient get stockSectionGradient =>
      _moneyGradient(stockSectionColor);

  static LinearGradient get moreSectionGradient =>
      _moneyGradient(moreSectionColor);

  static LinearGradient get settingsSectionGradient => moreSectionGradient;

  static LinearGradient get transactionsSectionGradient =>
      _moneyGradient(transactionsSectionColor);

  static LinearGradient get contactsSectionGradient =>
      _moneyGradient(contactsSectionColor);

  static LinearGradient get accountsSectionGradient =>
      _moneyGradient(accountsSectionColor);

  static LinearGradient get analyticsSectionGradient =>
      _moneyGradient(analyticsSectionColor);

  static LinearGradient get catalogsSectionGradient =>
      _moneyGradient(catalogsSectionColor);

  static LinearGradient get categoriesSectionGradient =>
      _moneyGradient(categoriesSectionColor);

  static LinearGradient get productionSectionGradient =>
      _moneyGradient(productionSectionColor);

  static LinearGradient get receivablesSectionGradient => receivableGradient;

  static LinearGradient get payablesSectionGradient => payableGradient;

  // Gradient overlays for glassmorphism
  static LinearGradient glassGradient(bool isDark) {
    return LinearGradient(
      colors: isDark
          ? [
              Colors.white.withValues(alpha: 0.05 / 1.0),
              Colors.white.withValues(alpha: 0.02 / 1.0),
            ]
          : [
              Colors.white.withValues(alpha: 0.7 / 1.0),
              Colors.white.withValues(alpha: 0.3 / 1.0),
            ],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    );
  }

  // Shimmer gradient for loading states
  static const shimmerGradient = LinearGradient(
    colors: [
      Color(0xFFE2E8F0),
      Color(0xFFF1F5F9),
      Color(0xFFE2E8F0),
    ],
    stops: [0.0, 0.5, 1.0],
    begin: Alignment(-1.0, 0.0),
    end: Alignment(1.0, 0.0),
  );

  // Generate a gradient from a primary color
  static LinearGradient getPrimaryGradient(Color primaryColor) {
    return LinearGradient(
      colors: [
        primaryColor,
        primaryColor.withValues(alpha: 0.7),
      ],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    );
  }

  // Generate a secondary gradient from a primary color
  static LinearGradient getSecondaryGradient(Color primaryColor) {
    return LinearGradient(
      colors: [
        primaryColor.withValues(alpha: 0.9),
        primaryColor.withValues(alpha: 0.5),
      ],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    );
  }

  // Shadow Configuration
  static const double shadowBlurMultiplier = 1.0; // Adjustable multiplier

  // Text Shadow Colors (Theme-aware)
  static Color textShadowLight(double opacity) =>
      Colors.black.withValues(alpha: opacity / 1.0);
  static Color textShadowDark(double opacity) =>
      Colors.black.withValues(alpha: opacity / 1.0);

  // Default shadow configurations
  static Shadow textShadowSubtle(bool isDark) => Shadow(
        color: isDark ? textShadowDark(0.15) : textShadowLight(0.1),
        offset: const Offset(0, 1),
        blurRadius: 2 * shadowBlurMultiplier,
      );

  static Shadow textShadowMedium(bool isDark) => Shadow(
        color: isDark ? textShadowDark(0.25) : textShadowLight(0.2),
        offset: const Offset(0, 2),
        blurRadius: 4 * shadowBlurMultiplier,
      );

  static Shadow textShadowStrong(bool isDark) => Shadow(
        color: isDark ? textShadowDark(0.35) : textShadowLight(0.3),
        offset: const Offset(0, 3),
        blurRadius: 8 * shadowBlurMultiplier,
      );

  // Container/Box Shadow Colors
  static BoxShadow containerShadow(Color baseColor,
          {double opacity = 0.2, double blur = 8, double offsetY = 4}) =>
      BoxShadow(
        color: baseColor.withValues(alpha: opacity / 1.0),
        blurRadius: blur * shadowBlurMultiplier,
        offset: Offset(0, offsetY),
      );

  // Generate a consistent color from a seed string (e.g. contact name)
  static Color getContactColor(String seed) {
    if (seed.isEmpty) return brandLogo;

    final int hash = seed.hashCode;
    final List<Color> colors = [
      const Color(0xFFF44336), // Red
      const Color(0xFFE91E63), // Pink
      const Color(0xFF9C27B0), // Purple
      const Color(0xFF673AB7), // Deep Purple
      const Color(0xFF3F51B5), // Indigo
      const Color(0xFF2196F3), // Blue
      const Color(0xFF03A9F4), // Light Blue
      const Color(0xFF00BCD4), // Cyan
      const Color(0xFF009688), // Teal
      const Color(0xFF4CAF50), // Green
      const Color(0xFF8BC34A), // Light Green
      const Color(0xFFFFC107), // Amber
      const Color(0xFFFF9800), // Orange
      const Color(0xFFFF5722), // Deep Orange
      const Color(0xFF795548), // Brown
      const Color(0xFF607D8B), // Blue Grey
    ];

    return colors[hash.abs() % colors.length];
  }

  // Generate a consistent color for a tag from its name (using same logic as contacts)
  static Color getTagColor(String seed) {
    return getContactColor(seed);
  }

  // Generate a gradient for a tag from its name
  static LinearGradient getTagGradient(String seed) {
    return getContactGradient(seed);
  }

  // Generate a gradient from a seed string
  static LinearGradient getContactGradient(String seed) {
    final color = getContactColor(seed);
    return LinearGradient(
      colors: [
        color,
        color.withValues(alpha: 0.7), // Slightly lighter/transparent
      ],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    );
  }

  // Get color for a relationship
  static Color getRelationshipColor(String? relationship) {
    if (relationship == null) return Colors.grey;
    switch (relationship.toUpperCase()) {
      case 'PAID_FOR':
      case 'WILL_RECEIVE':
        return receivableColor;
      case 'PAID_BY':
      case 'RECEIVED_FROM':
        return payableColor;
      default:
        return Colors.grey;
    }
  }

  /// Calendar month (1–12) accent for transaction list date chips.
  static Color monthChipAccent(int month) {
    final m = month.clamp(1, 12);
    return _monthChipAccents[m - 1];
  }

  /// Twelve readable hues (distinct from each other; work when alpha-blended).
  static const List<Color> _monthChipAccents = [
    Color(0xFF0369A1), // Jan — sky
    Color(0xFFC026D3), // Feb — fuchsia
    Color(0xFF047857), // Mar — emerald
    Color(0xFFCA8A04), // Apr — gold
    Color(0xFF15803D), // May — green
    Color(0xFFA16207), // Jun — amber
    Color(0xFFC2410C), // Jul — orange
    Color(0xFF0F766E), // Aug — teal
    Color(0xFF6D28D9), // Sep — violet
    Color(0xFF9A3412), // Oct — rust
    Color(0xFF4338CA), // Nov — indigo
    Color(0xFF0E7490), // Dec — cyan
  ];

  /// Background for sticky date chip; [month] null uses [transactionsSectionColor].
  static Color transactionDateChipBackground(ThemeData theme, int? month) {
    final isDark = theme.brightness == Brightness.dark;
    final base = theme.colorScheme.surfaceContainerHighest;
    final accent =
        month != null ? monthChipAccent(month) : transactionsSectionColor;
    return Color.alphaBlend(
      accent.withValues(alpha: isDark ? 0.44 : 0.26),
      base,
    );
  }

  /// Label on date chip: high contrast on both themes.
  static Color transactionDateChipForeground(ThemeData theme, int? month) {
    final bg = transactionDateChipBackground(theme, month);
    final accent =
        month != null ? monthChipAccent(month) : transactionsSectionColor;
    final lum = bg.computeLuminance();
    if (lum > 0.55) {
      return Color.lerp(theme.colorScheme.onSurface, accent, 0.12)!;
    }
    return Color.lerp(theme.colorScheme.onSurface, accent, 0.18)!;
  }

  static Color transactionDateChipShadow(ThemeData theme, int? month) {
    final isDark = theme.brightness == Brightness.dark;
    final accent =
        month != null ? monthChipAccent(month) : transactionsSectionColor;
    return accent.withValues(alpha: isDark ? 0.35 : 0.22);
  }
}
