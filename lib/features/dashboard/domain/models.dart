import 'package:flowkarobar/core/database/database.dart';
import 'package:collection/collection.dart';

/// Dashboard statistics model (Agregated)
class DashboardStats {
  final double totalBalance;
  final double incomeOverall;
  final double incomeMonth;
  final double expenseOverall;
  final double expenseMonth;
  final double payableOverall;
  final double payableMonth;
  final double receivableOverall;
  final double receivableMonth;
  final double overduePayable;
  final double overdueReceivable;
  final List<Transaction> recentTransactions;

  DashboardStats({
    required this.totalBalance,
    required this.incomeOverall,
    required this.incomeMonth,
    required this.expenseOverall,
    required this.expenseMonth,
    required this.payableOverall,
    required this.payableMonth,
    required this.receivableOverall,
    required this.receivableMonth,
    required this.overduePayable,
    required this.overdueReceivable,
    required this.recentTransactions,
  });

  factory DashboardStats.empty() {
    return DashboardStats(
      totalBalance: 0.0,
      incomeOverall: 0.0,
      incomeMonth: 0.0,
      expenseOverall: 0.0,
      expenseMonth: 0.0,
      payableOverall: 0.0,
      payableMonth: 0.0,
      receivableOverall: 0.0,
      receivableMonth: 0.0,
      overduePayable: 0.0,
      overdueReceivable: 0.0,
      recentTransactions: [],
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DashboardStats &&
          runtimeType == other.runtimeType &&
          totalBalance == other.totalBalance &&
          incomeOverall == other.incomeOverall &&
          incomeMonth == other.incomeMonth &&
          expenseOverall == other.expenseOverall &&
          expenseMonth == other.expenseMonth &&
          payableOverall == other.payableOverall &&
          payableMonth == other.payableMonth &&
          receivableOverall == other.receivableOverall &&
          receivableMonth == other.receivableMonth &&
          overduePayable == other.overduePayable &&
          overdueReceivable == other.overdueReceivable &&
          const ListEquality().equals(recentTransactions, other.recentTransactions);

  @override
  int get hashCode =>
      totalBalance.hashCode ^
      incomeOverall.hashCode ^
      incomeMonth.hashCode ^
      expenseOverall.hashCode ^
      expenseMonth.hashCode ^
      payableOverall.hashCode ^
      payableMonth.hashCode ^
      receivableOverall.hashCode ^
      receivableMonth.hashCode ^
      overduePayable.hashCode ^
      overdueReceivable.hashCode ^
      const ListEquality().hash(recentTransactions);
}

/// Period trade P&L from deliveries and sale returns (not cash income/expense).
class DashboardGrossProfitTotals {
  final double revenue;
  final double cogs;

  const DashboardGrossProfitTotals({
    this.revenue = 0,
    this.cogs = 0,
  });

  double get grossProfit => revenue - cogs;

  static const empty = DashboardGrossProfitTotals();

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DashboardGrossProfitTotals &&
          runtimeType == other.runtimeType &&
          revenue == other.revenue &&
          cogs == other.cogs;

  @override
  int get hashCode => revenue.hashCode ^ cogs.hashCode;
}

class TransactionStats {
  final double incomeOverall;
  final double incomeMonth;
  final double expenseOverall;
  final double expenseMonth;
  final double cashIncome;
  final double cashExpense;

  TransactionStats({
    required this.incomeOverall,
    required this.incomeMonth,
    required this.expenseOverall,
    required this.expenseMonth,
    required this.cashIncome,
    required this.cashExpense,
  });
}

class ReceivableStats {
  final double overall;
  final double month;
  final double overdue;

  ReceivableStats({
    required this.overall,
    required this.month,
    required this.overdue,
  });
}

class PayableStats {
  final double overall;
  final double month;
  final double overdue;

  PayableStats({
    required this.overall,
    required this.month,
    required this.overdue,
  });
}
