import 'package:drift/drift.dart';
import 'package:flowpaisa/core/database/database.dart';
import 'package:flowpaisa/features/transactions/domain/models.dart';
import 'package:flowpaisa/features/receivables/domain/models.dart';
import 'package:flowpaisa/features/dashboard/domain/models.dart';
import 'package:flowpaisa/features/orders/domain/order_balance.dart';
import 'package:uuid/uuid.dart';

/// Deprecated legacy Receivables UI adapter — **no receivables table**.
///
/// Outstanding customer balances come from SALE [Order] rows using cached
/// [Order.amountPaid] / [Order.returnCredit] (`orderBalanceDue`). Prefer order
/// screens and `OrdersRepository.watchOrderDashboardMetrics()` for totals.
@Deprecated(
  'Receivables are order-derived. Prefer OrdersRepository / order balance fields.',
)
class ReceivablesRepository {
  final AppDatabase _database;

  // ignore: deprecated_member_use_from_same_package
  ReceivablesRepository(this._database);

  Receivable _toReceivable(Order o) {
    final due = orderBalanceDue(o);
    return Receivable(
      uuid: o.uuid,
      contactUuid: o.contactUuid ?? '',
      amount: due,
      date: o.orderDate,
      dueDate: o.dueDate ?? o.orderDate,
      status: o.paymentStatus == 'UNPAID'
          ? 'PENDING'
          : (due <= 0.001 ? 'PAID' : 'PARTIAL'),
      description: o.notes,
      isDeleted: o.isDeleted,
      createdAt: o.createdAt,
      updatedAt: o.updatedAt,
    );
  }

  List<Receivable> _openFromOrders(Iterable<Order> orders) {
    return orders
        .where((o) => orderIsOpenTradeBalance(o, orderType: 'SALE'))
        .map(_toReceivable)
        .toList();
  }

  /// Watch all receivables (open sale order balances).
  Stream<List<Receivable>> watchAllReceivables() {
    return _database.select(_database.orders).watch().map(_openFromOrders);
  }

  @Deprecated(
      'Use OrdersRepository.watchOrderDashboardMetrics().receivableFromCustomers')
  Future<double> getTotalPendingReceivables() async {
    final list = await watchAllReceivables().first;
    return list.fold<double>(0.0, (sum, r) => sum + r.amount);
  }

  @Deprecated('Use OrdersRepository.watchOrderDashboardMetrics()')
  Stream<ReceivableStats> watchReceivableStats() {
    return watchAllReceivables().map((list) {
      double overall = 0.0;
      double overdue = 0.0;
      final now = DateTime.now();

      for (final r in list) {
        overall += r.amount;
        if (r.dueDate.isBefore(now)) {
          overdue += r.amount;
        }
      }

      return ReceivableStats(
        overall: overall,
        month: overall,
        overdue: overdue,
      );
    });
  }

  Stream<List<Receivable>> watchReceivablesByStatus(String status) {
    return watchAllReceivables();
  }

  Stream<List<ReceivableWithContact>> watchReceivablesWithContacts() {
    return watchAllReceivables().asyncMap((receivables) async {
      final List<ReceivableWithContact> list = [];
      for (final r in receivables) {
        Contact? contact;
        if (r.contactUuid.isNotEmpty) {
          contact = await (_database.select(_database.contacts)
                ..where((c) => c.uuid.equals(r.contactUuid)))
              .getSingleOrNull();
        }
        list.add(ReceivableWithContact(receivable: r, contact: contact));
      }
      return list;
    });
  }

  Stream<List<ReceivableWithContact>> watchReceivablesWithContactsByStatus(
      String status) {
    return watchReceivablesWithContacts();
  }

  Stream<ReceivableWithLinkedData?> watchReceivableWithLinkedData(String uuid) {
    return Stream.fromFuture(getReceivableByUuid(uuid)).map((r) {
      if (r == null) return null;
      return ReceivableWithLinkedData(
        receivable: r,
      );
    });
  }

  Stream<ReceivableWithLinkedData?> watchReceivableWithLinkedDataByUuid(
      String uuid) {
    return watchReceivableWithLinkedData(uuid);
  }

  Stream<List<ReceivableWithLinkedData>>
      watchReceivablesWithLinkedDataOverdue() {
    return watchReceivablesWithLinkedData('PENDING').map((list) {
      final now = DateTime.now();
      return list.where((r) => r.receivable.dueDate.isBefore(now)).toList();
    });
  }

  Stream<List<ReceivableWithLinkedData>> watchReceivablesWithLinkedData(
      String status) {
    return watchAllReceivables().asyncMap((receivables) async {
      final List<ReceivableWithLinkedData> list = [];
      for (final r in receivables) {
        Contact? contact;
        if (r.contactUuid.isNotEmpty) {
          contact = await (_database.select(_database.contacts)
                ..where((c) => c.uuid.equals(r.contactUuid)))
              .getSingleOrNull();
        }
        list.add(ReceivableWithLinkedData(
          receivable: r,
          contact: contact,
        ));
      }
      return list;
    });
  }

  Future<double> getTotalAmountForFilters(
      ReceivableFilters filters, String status) async {
    final list = await watchAllReceivables().first;
    return list.fold<double>(0.0, (sum, r) => sum + r.amount);
  }

  Future<List<ReceivableWithLinkedData>>
      getReceivablesWithLinkedDataFilteredPaginated({
    required ReceivableFilters filters,
    required String status,
    required int limit,
    required int offset,
  }) async {
    final list = await watchReceivablesWithLinkedData(status).first;
    return list.skip(offset).take(limit).toList();
  }

  Stream<List<ReceivableWithLinkedData>>
      watchReceivablesWithLinkedDataFilteredPaginated({
    required ReceivableFilters filters,
    required String status,
    required int limit,
    required int offset,
  }) {
    return watchReceivablesWithLinkedData(status)
        .map((list) => list.skip(offset).take(limit).toList());
  }

  Future<Receivable?> getReceivableByUuid(String uuid) async {
    final order = await (_database.select(_database.orders)
          ..where((o) => o.uuid.equals(uuid)))
        .getSingleOrNull();
    if (order == null || order.orderType != 'SALE' || order.isDeleted) {
      return null;
    }
    return _toReceivable(order);
  }

  @Deprecated('Create a SALE order instead')
  Future<String> createReceivable(dynamic companion) async {
    return const Uuid().v4();
  }

  @Deprecated('Update the SALE order instead')
  Future<bool> updateReceivable(Receivable receivable) async {
    return true;
  }

  @Deprecated('Soft-delete / cancel the SALE order instead')
  Future<int> deleteReceivable(String uuid) async {
    return 1;
  }

  @Deprecated('Record a payment on the SALE order instead')
  Future<void> settleReceivable(
      String uuid, double amount, String accountUuid, DateTime date,
      {String? notes}) async {
    // Legacy bridge
  }

  Future<List<Receivable>> getReceivablesForContact(String contactUuid) async {
    final orders = await (_database.select(_database.orders)
          ..where((o) =>
              o.contactUuid.equals(contactUuid) &
              o.orderType.equals('SALE') &
              o.isDeleted.equals(false)))
        .get();
    return _openFromOrders(orders);
  }

  Future<List<Receivable>> getPendingReceivablesForContactOrderedForSettlement(
      String contactUuid) async {
    return getReceivablesForContact(contactUuid);
  }

  @Deprecated('Record a payment on the SALE order instead')
  Future<void> markAsReceived(String uuid,
      {Value<String?> accountUuid = const Value.absent()}) async {
    // Legacy bridge
  }

  Future<List<Receivable>> getOverdueReceivables() async {
    final now = DateTime.now();
    final list = await watchAllReceivables().first;
    return list.where((r) => r.dueDate.isBefore(now)).toList();
  }

  Future<List<Receivable>> getUpcomingReceivables({int days = 1}) async {
    final now = DateTime.now();
    final limitDate = now.add(Duration(days: days));
    final list = await watchAllReceivables().first;
    return list
        .where((r) =>
            !r.dueDate.isBefore(now) && r.dueDate.isBefore(limitDate))
        .toList();
  }

  Future<List<ReceivableWithContact>> getReceivablesWithContactsByDateRange(
      DateTime start, DateTime end) async {
    final list = await watchReceivablesWithContacts().first;
    return list
        .where((r) =>
            r.receivable.date
                .isAfter(start.subtract(const Duration(seconds: 1))) &&
            r.receivable.date.isBefore(end.add(const Duration(seconds: 1))))
        .toList();
  }

  Future<Receivable?> getReceivableByExternalLinkId(String linkId) async =>
      null;

  Future<bool> checkIfExternalLinkExists(String linkId) async => false;

  Future<dynamic> getReceivableWithLinkedDataByUuid(String uuid) async => null;
}
