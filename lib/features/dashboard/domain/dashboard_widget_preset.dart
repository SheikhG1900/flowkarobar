import 'dart:convert';

import 'package:flowkarobar/features/dashboard/domain/dashboard_widget_models.dart';

/// Default quick-action codes for a seller (purchase → stock → sell) dashboard.
const List<String> kDefaultSellerQuickActionCodes = [
  'new_sale',
  'new_purchase',
  'products',
  'accounts',
];

/// Default widget layout when none is saved. Classic cashbook-only widgets
/// (available cash, cash flow, contacts, categories, …) stay available via
/// "Show more" in the customize sheet.
List<DashboardWidgetConfig> get defaultDashboardWidgetLayout => [
      const DashboardWidgetConfig(kind: DashboardWidgetKind.incomeSummary),
      const DashboardWidgetConfig(kind: DashboardWidgetKind.expenseSummary),
      const DashboardWidgetConfig(kind: DashboardWidgetKind.netWorth),
      const DashboardWidgetConfig(kind: DashboardWidgetKind.netWorthOverview),
      const DashboardWidgetConfig(kind: DashboardWidgetKind.financialSummary),
      const DashboardWidgetConfig(
        kind: DashboardWidgetKind.quickActions,
        quickActionCodes: kDefaultSellerQuickActionCodes,
      ),
      const DashboardWidgetConfig(kind: DashboardWidgetKind.accountsSlider),
      const DashboardWidgetConfig(kind: DashboardWidgetKind.cashbooksSlider),
      const DashboardWidgetConfig(kind: DashboardWidgetKind.todaySales),
      const DashboardWidgetConfig(kind: DashboardWidgetKind.todayPurchases),
      const DashboardWidgetConfig(kind: DashboardWidgetKind.lowStockAlert),
      const DashboardWidgetConfig(kind: DashboardWidgetKind.refundDue),
      const DashboardWidgetConfig(kind: DashboardWidgetKind.fulfillmentSales),
      const DashboardWidgetConfig(
          kind: DashboardWidgetKind.fulfillmentPurchases),
      const DashboardWidgetConfig(kind: DashboardWidgetKind.expiringLots),
      const DashboardWidgetConfig(kind: DashboardWidgetKind.stockValue),
      const DashboardWidgetConfig(kind: DashboardWidgetKind.recentOrders),
      const DashboardWidgetConfig(kind: DashboardWidgetKind.salesSummary),
      const DashboardWidgetConfig(kind: DashboardWidgetKind.purchasesSummary),
      const DashboardWidgetConfig(kind: DashboardWidgetKind.salesTrend),
      const DashboardWidgetConfig(kind: DashboardWidgetKind.purchasesTrend),
      const DashboardWidgetConfig(kind: DashboardWidgetKind.stockSummary),
      const DashboardWidgetConfig(kind: DashboardWidgetKind.receivableAging),
      const DashboardWidgetConfig(kind: DashboardWidgetKind.payableAging),
      const DashboardWidgetConfig(kind: DashboardWidgetKind.periodFilter),
      const DashboardWidgetConfig(kind: DashboardWidgetKind.pinnedItems),
    ];

/// Kinds shown in the customize-sheet when collapsed ("Show more" reveals the
/// rest). Always unioned with whatever is already on the dashboard so users can
/// toggle active widgets without expanding.
Set<DashboardWidgetKind> get defaultDashboardWidgetKinds => {
      ...defaultDashboardWidgetLayout.map((c) => c.kind),
      DashboardWidgetKind.pnlSummary,
      DashboardWidgetKind.pnlCollections,
      DashboardWidgetKind.profitTrend,
    };

/// Named dashboard arrangement. Built-ins ship in code; user presets and the
/// selected id live in SharedPreferences so every cashbook on this device
/// shares the same widget layout. Pinned entities stay per cashbook.
class DashboardWidgetPreset {
  final String id;
  final String name;
  final bool isBuiltIn;
  final List<DashboardWidgetConfig> widgets;
  final DateTime? createdAt;

  const DashboardWidgetPreset({
    required this.id,
    required this.name,
    required this.widgets,
    this.isBuiltIn = false,
    this.createdAt,
  });

  DashboardWidgetPreset copyWith({
    String? id,
    String? name,
    bool? isBuiltIn,
    List<DashboardWidgetConfig>? widgets,
    DateTime? createdAt,
  }) {
    return DashboardWidgetPreset(
      id: id ?? this.id,
      name: name ?? this.name,
      isBuiltIn: isBuiltIn ?? this.isBuiltIn,
      widgets: widgets ?? this.widgets,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'isBuiltIn': isBuiltIn,
        'widgets': widgets.map((w) => w.toJson()).toList(),
        if (createdAt != null) 'createdAt': createdAt!.toIso8601String(),
      };

  factory DashboardWidgetPreset.fromJson(Map<String, dynamic> json) {
    final rawWidgets = json['widgets'];
    final widgets = <DashboardWidgetConfig>[];
    if (rawWidgets is List) {
      for (final item in rawWidgets) {
        if (item is Map<String, dynamic>) {
          widgets.add(DashboardWidgetConfig.fromJson(item));
        } else if (item is Map) {
          widgets.add(
              DashboardWidgetConfig.fromJson(Map<String, dynamic>.from(item)));
        }
      }
    }
    return DashboardWidgetPreset(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? 'Preset',
      isBuiltIn: json['isBuiltIn'] as bool? ?? false,
      widgets: sanitizePresetWidgets(widgets),
      createdAt: json['createdAt'] is String
          ? DateTime.tryParse(json['createdAt'] as String)
          : null,
    );
  }

  static List<DashboardWidgetPreset> listFromJson(String? raw) {
    if (raw == null || raw.isEmpty) return const [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .whereType<Map>()
          .map((e) =>
              DashboardWidgetPreset.fromJson(Map<String, dynamic>.from(e)))
          .where((p) => p.id.isNotEmpty && !p.isBuiltIn)
          .toList();
    } catch (_) {
      return const [];
    }
  }

  static String listToJson(List<DashboardWidgetPreset> presets) {
    return jsonEncode(presets.map((p) => p.toJson()).toList());
  }
}

/// Drop entity pins, the always-on presets strip, and duplicate summary kinds.
List<DashboardWidgetConfig> sanitizePresetWidgets(
    List<DashboardWidgetConfig> widgets) {
  final seen = <DashboardWidgetKind>{};
  final next = <DashboardWidgetConfig>[];
  for (final config in widgets) {
    if (config.kind.isEntity) continue;
    if (config.kind == DashboardWidgetKind.presets) continue;
    if (!seen.add(config.kind)) continue;
    next.add(config);
  }
  return next;
}

class DashboardWidgetPresets {
  DashboardWidgetPresets._();

  static const salesId = 'builtin_sales';
  static const purchasesId = 'builtin_purchases';
  static const stockId = 'builtin_stock';
  static const creditsId = 'builtin_credits';
  static const assetsId = 'builtin_assets';
  static const profitId = 'builtin_profit';
  static const migratedCurrentId = 'user_migrated_current';

  /// Removed built-ins. Kept so stored selection/hidden ids can be remapped.
  static const legacyFullId = 'builtin_full';
  static const legacyCashId = 'builtin_cash';

  static const defaultId = salesId;

  static List<DashboardWidgetPreset> get builtIn => [
        sales,
        purchases,
        stock,
        credits,
        assets,
        profit,
      ];

  static String remapLegacyId(String id) {
    if (id == legacyFullId) return salesId;
    if (id == legacyCashId) return assetsId;
    return id;
  }

  static const sales = DashboardWidgetPreset(
    id: salesId,
    name: 'Sales',
    isBuiltIn: true,
    widgets: [
      DashboardWidgetConfig(
        kind: DashboardWidgetKind.quickActions,
        quickActionCodes: ['new_sale', 'products', 'receivables'],
      ),
      DashboardWidgetConfig(kind: DashboardWidgetKind.todaySales),
      DashboardWidgetConfig(kind: DashboardWidgetKind.fulfillmentSales),
      DashboardWidgetConfig(kind: DashboardWidgetKind.refundDue),
      DashboardWidgetConfig(kind: DashboardWidgetKind.periodFilter),
      DashboardWidgetConfig(kind: DashboardWidgetKind.salesSummary),
      DashboardWidgetConfig(kind: DashboardWidgetKind.salesTrend),
      DashboardWidgetConfig(kind: DashboardWidgetKind.recentOrders),
      DashboardWidgetConfig(kind: DashboardWidgetKind.receivableAging),
      DashboardWidgetConfig(kind: DashboardWidgetKind.pinnedItems),
    ],
  );

  static const purchases = DashboardWidgetPreset(
    id: purchasesId,
    name: 'Purchases',
    isBuiltIn: true,
    widgets: [
      DashboardWidgetConfig(
        kind: DashboardWidgetKind.quickActions,
        quickActionCodes: ['new_purchase', 'products', 'payables'],
      ),
      DashboardWidgetConfig(kind: DashboardWidgetKind.todayPurchases),
      DashboardWidgetConfig(kind: DashboardWidgetKind.fulfillmentPurchases),
      DashboardWidgetConfig(kind: DashboardWidgetKind.periodFilter),
      DashboardWidgetConfig(kind: DashboardWidgetKind.purchasesSummary),
      DashboardWidgetConfig(kind: DashboardWidgetKind.purchasesTrend),
      DashboardWidgetConfig(kind: DashboardWidgetKind.payableAging),
      DashboardWidgetConfig(kind: DashboardWidgetKind.pinnedItems),
    ],
  );

  static const stock = DashboardWidgetPreset(
    id: stockId,
    name: 'Stock',
    isBuiltIn: true,
    widgets: [
      DashboardWidgetConfig(
        kind: DashboardWidgetKind.quickActions,
        quickActionCodes: ['products', 'new_purchase', 'catalog'],
      ),
      DashboardWidgetConfig(kind: DashboardWidgetKind.stockSummary),
      DashboardWidgetConfig(kind: DashboardWidgetKind.stockValue),
      DashboardWidgetConfig(kind: DashboardWidgetKind.lowStockAlert),
      DashboardWidgetConfig(kind: DashboardWidgetKind.expiringLots),
      DashboardWidgetConfig(kind: DashboardWidgetKind.fulfillmentPurchases),
      DashboardWidgetConfig(kind: DashboardWidgetKind.pinnedItems),
    ],
  );

  static const credits = DashboardWidgetPreset(
    id: creditsId,
    name: 'Credits',
    isBuiltIn: true,
    widgets: [
      DashboardWidgetConfig(
        kind: DashboardWidgetKind.quickActions,
        quickActionCodes: ['receivables', 'payables', 'contacts'],
      ),
      DashboardWidgetConfig(kind: DashboardWidgetKind.netCredit),
      DashboardWidgetConfig(kind: DashboardWidgetKind.receivableAging),
      DashboardWidgetConfig(kind: DashboardWidgetKind.payableAging),
      DashboardWidgetConfig(kind: DashboardWidgetKind.refundDue),
      DashboardWidgetConfig(kind: DashboardWidgetKind.pinnedItems),
    ],
  );

  static const assets = DashboardWidgetPreset(
    id: assetsId,
    name: 'Assets',
    isBuiltIn: true,
    widgets: [
      DashboardWidgetConfig(
        kind: DashboardWidgetKind.quickActions,
        quickActionCodes: ['accounts', 'products'],
      ),
      DashboardWidgetConfig(kind: DashboardWidgetKind.netWorthOverview),
      DashboardWidgetConfig(kind: DashboardWidgetKind.accountsSlider),
      DashboardWidgetConfig(kind: DashboardWidgetKind.stockValue),
      DashboardWidgetConfig(kind: DashboardWidgetKind.netCredit),
      DashboardWidgetConfig(kind: DashboardWidgetKind.cashFlow),
      DashboardWidgetConfig(kind: DashboardWidgetKind.pinnedItems),
    ],
  );

  static const profit = DashboardWidgetPreset(
    id: profitId,
    name: 'Profit',
    isBuiltIn: true,
    widgets: [
      DashboardWidgetConfig(
        kind: DashboardWidgetKind.quickActions,
        quickActionCodes: ['analytics', 'new_sale', 'products'],
      ),
      DashboardWidgetConfig(kind: DashboardWidgetKind.periodFilter),
      DashboardWidgetConfig(kind: DashboardWidgetKind.pnlSummary),
      DashboardWidgetConfig(kind: DashboardWidgetKind.pnlCollections),
      DashboardWidgetConfig(kind: DashboardWidgetKind.profitTrend),
      DashboardWidgetConfig(kind: DashboardWidgetKind.pinnedItems),
    ],
  );
}
