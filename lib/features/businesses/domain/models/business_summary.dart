import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flowkarobar/core/database/database.dart';
import 'package:flowkarobar/features/accounts/data/accounts_repository.dart';
import 'package:flowkarobar/features/transactions/data/transactions_repository.dart';
import 'package:flowkarobar/features/businesses/domain/models/business.dart';
import 'package:flowkarobar/features/currencies/data/currencies_repository.dart';
import 'package:flowkarobar/features/dashboard/presentation/providers/dashboard_provider.dart';
import 'package:flowkarobar/features/orders/data/orders_repository.dart';
import 'package:flowkarobar/features/settings/data/user_preferences_repository.dart';
import 'package:flowkarobar/shared/models/date_range_state.dart';

class BusinessSummary {
  final String uuid;
  final double availableCash;
  final double netWorth;
  /// Last-saved billed sales for the dashboard period used when this summary
  /// was written. Live queries of other cashbooks prefer the active period.
  final double salesTotal;
  final DateTime lastUpdated;

  /// [AppCurrency.uuid] for this business when the summary was saved (per-business DB).
  final String? currencyUuid;

  BusinessSummary({
    required this.uuid,
    required this.availableCash,
    required this.netWorth,
    this.salesTotal = 0.0,
    required this.lastUpdated,
    this.currencyUuid,
  });

  Map<String, dynamic> toMap() {
    return {
      'uuid': uuid,
      'availableCash': availableCash,
      'netWorth': netWorth,
      'salesTotal': salesTotal,
      'lastUpdated': lastUpdated.toIso8601String(),
      if (currencyUuid != null) 'currencyUuid': currencyUuid,
    };
  }

  factory BusinessSummary.fromMap(Map<String, dynamic> map) {
    return BusinessSummary(
      uuid: map['uuid'] as String,
      availableCash: (map['availableCash'] as num?)?.toDouble() ?? 0.0,
      netWorth: (map['netWorth'] as num?)?.toDouble() ?? 0.0,
      salesTotal: (map['salesTotal'] as num?)?.toDouble() ?? 0.0,
      lastUpdated: DateTime.parse(map['lastUpdated'] as String),
      currencyUuid: map['currencyUuid'] as String?,
    );
  }

  String toJson() => json.encode(toMap());

  factory BusinessSummary.fromJson(String source) =>
      BusinessSummary.fromMap(json.decode(source) as Map<String, dynamic>);
}

class BusinessSummaryService {
  static const String _kStorageKey = 'business_summaries_v1';

  static Future<void> updateSummary(SharedPreferences prefs, BusinessSummary summary) async {
    final summaries = await _loadAll(prefs);
    summaries[summary.uuid] = summary;
    await _saveAll(prefs, summaries);
  }

  static Future<void> calculateAndUpdate(SharedPreferences prefs, AppDatabase db, Business business) async {
    try {
      final accountsRepo = AccountsRepository(db);
      final accounts = await accountsRepo.getAllAccountsWithBalance();
      
      // 1. Available Cash (same as dashboard header): accounts-based (non–credit-card
      // balances) when accounts are set up, otherwise classic cashbook cashIncome -
      // cashExpense. Must match `_DashboardHeroContent` in main.dart.
      double availableCash;
      if (accounts.isNotEmpty) {
        availableCash = dashboardAvailableCashFromAccounts(accounts);
      } else {
        final txRepo = TransactionsRepository(db);
        // We need to get the stats stream first to get the cashIncome and cashExpense
        // Since we are in a Future context, we take the first value from the stream
        final txStats = await txRepo.watchTransactionStats().first;
        availableCash = txStats.cashIncome - txStats.cashExpense;
      }

      // 2. Net Worth (same as dashboard header: assets − liabilities from accounts)
      final netWorth = dashboardNetWorthFromAccounts(accounts);

      final userPrefsRepo = UserPreferencesRepository(db);
      final period = await _dashboardPeriodFromDb(userPrefsRepo);
      final salesTotal = await loadSalesTotalForRange(
        db,
        dashboardGrossProfitRange(period),
      );
      String? currencyUuid =
          await userPrefsRepo.getPreference(UserPreferencesRepository.keySelectedCurrencyId);
      if (currencyUuid == null || currencyUuid.isEmpty) {
        final code = await userPrefsRepo.getCurrency();
        final currenciesRepo = CurrenciesRepository(db);
        final c = await currenciesRepo.getCurrencyByCode(code);
        currencyUuid = c?.uuid;
      }

      final summary = BusinessSummary(
        uuid: business.id,
        availableCash: availableCash,
        netWorth: netWorth,
        salesTotal: salesTotal,
        lastUpdated: DateTime.now(),
        currencyUuid: currencyUuid,
      );

      await updateSummary(prefs, summary);
      
      if (kDebugMode) {
        print('BusinessSummaryService: Summary updated for ${business.name}');
        print('  - availableCash: $availableCash (${accounts.isNotEmpty ? "from accounts" : "from transactions"})');
        print('  - netWorth: $netWorth (from accounts)');
        print('  - salesTotal: $salesTotal');
      }
    } catch (e) {
      if (kDebugMode) {
        print('BusinessSummaryService: Error calculating summary for ${business.name}: $e');
      }
      rethrow;
    }
  }

  /// Opens [business]'s database and returns billed SALE totals for [period]
  /// (all-time when [period] is null). Caller must not pass the currently
  /// active cashbook — that database is already open.
  static Future<double> loadPeriodSales(
    Business business,
    DateRangeState? period,
  ) async {
    final db = AppDatabase(fileName: '${business.dbPath}.db');
    try {
      await db.customSelect('SELECT 1').getSingle();
      return await loadSalesTotalForRange(
        db,
        dashboardGrossProfitRange(period),
      );
    } finally {
      await db.close();
    }
  }

  static Future<double> loadSalesTotalForRange(
    AppDatabase db,
    DateRangeState range,
  ) async {
    final totals = await OrdersRepository(db)
        .watchOrderTotalsForRange('SALE', range.startDate, range.endDate)
        .first;
    return totals.total;
  }

  /// Same decode rules as [DashboardPeriodNotifier]: missing/empty keeps the
  /// live current month; `{"type":"all"}` is all-time (null).
  static Future<DateRangeState?> _dashboardPeriodFromDb(
    UserPreferencesRepository userPrefsRepo,
  ) async {
    final jsonStr = await userPrefsRepo.getDashboardPeriodFilter();
    if (jsonStr == null || jsonStr.isEmpty) {
      return DateRangeState.currentMonth();
    }
    try {
      final map = json.decode(jsonStr) as Map<String, dynamic>;
      if (map['type'] == 'all') return null;
      final start = DateTime.parse(map['start'] as String);
      final end = DateTime.parse(map['end'] as String);
      final type = DateRangeType.values.firstWhere(
        (t) => t.name == map['type'],
        orElse: () => DateRangeType.custom,
      );
      return DateRangeState(startDate: start, endDate: end, type: type);
    } catch (_) {
      return DateRangeState.currentMonth();
    }
  }

  static Future<List<BusinessSummary>> getOtherSummaries(SharedPreferences prefs, String currentUuid) async {
    final summaries = await _loadAll(prefs);
    return summaries.values.where((s) => s.uuid != currentUuid).toList()
      ..sort((a, b) => b.lastUpdated.compareTo(a.lastUpdated));
  }

  /// Sync read for dashboard combine totals (same JSON as [_loadAll]).
  static Map<String, BusinessSummary> readAllSummariesSync(
      SharedPreferences prefs) {
    final jsonString = prefs.getString(_kStorageKey);
    if (jsonString == null) return {};

    try {
      final List<dynamic> list = json.decode(jsonString);
      final Map<String, BusinessSummary> map = {};
      for (final item in list) {
        final summary = BusinessSummary.fromMap(item as Map<String, dynamic>);
        map[summary.uuid] = summary;
      }
      return map;
    } catch (e) {
      return {};
    }
  }

  static Future<Map<String, BusinessSummary>> _loadAll(
      SharedPreferences prefs) async {
    return readAllSummariesSync(prefs);
  }

  static Future<void> _saveAll(SharedPreferences prefs, Map<String, BusinessSummary> summaries) async {
    final list = summaries.values.map((s) => s.toMap()).toList();
    await prefs.setString(_kStorageKey, json.encode(list));
  }
}
