import 'package:drift/drift.dart';
import 'package:flowpaisa/core/database/database.dart';
import 'package:flowpaisa/features/transactions/domain/models.dart';
import 'package:flowpaisa/features/payables/domain/models.dart';
import 'package:flowpaisa/features/dashboard/domain/models.dart';
import 'package:flowpaisa/features/orders/domain/order_balance.dart';
import 'package:uuid/uuid.dart';

/// Deprecated legacy Payables UI adapter — **no payables table**.
///
/// Outstanding supplier balances come from PURCHASE [Order] rows using cached
/// [Order.amountPaid] / [Order.returnCredit] (`orderBalanceDue`). Prefer order
/// screens and `OrdersRepository.watchOrderDashboardMetrics()` for totals.
@Deprecated(
  'Payables are order-derived. Prefer OrdersRepository / order balance fields.',
)
class PayablesRepository {
  final AppDatabase _database;

  // ignore: deprecated_member_use_from_same_package
  PayablesRepository(this._database);

  Payable _toPayable(Order o) {
    final due = orderBalanceDue(o);
    return Payable(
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

  List<Payable> _openFromOrders(Iterable<Order> orders) {
    return orders
        .where((o) => orderIsOpenTradeBalance(o, orderType: 'PURCHASE'))
        .map(_toPayable)
        .toList();
  }

  /// Watch all payables (open purchase order balances).
  Stream<List<Payable>> watchAllPayables() {
    return _database.select(_database.orders).watch().map(_openFromOrders);
  }

  @Deprecated(
      'Use OrdersRepository.watchOrderDashboardMetrics().payableToSuppliers')
  Future<double> getTotalPendingPayables() async {
    final list = await watchAllPayables().first;
    return list.fold<double>(0.0, (sum, p) => sum + p.amount);
  }

  @Deprecated('Use OrdersRepository.watchOrderDashboardMetrics()')
  Stream<PayableStats> watchPayableStats() {
    return watchAllPayables().map((list) {
      double overall = 0.0;
      double overdue = 0.0;
      final now = DateTime.now();

      for (final p in list) {
        overall += p.amount;
        if (p.dueDate.isBefore(now)) {
          overdue += p.amount;
        }
      }

      return PayableStats(
        overall: overall,
        month: overall,
        overdue: overdue,
      );
    });
  }

  Stream<List<Payable>> watchPayablesByStatus(String status) {
    return watchAllPayables();
  }

  Stream<List<PayableWithContact>> watchPayablesWithContacts() {
    return watchAllPayables().asyncMap((payables) async {
      final List<PayableWithContact> list = [];
      for (final p in payables) {
        Contact? contact;
        if (p.contactUuid.isNotEmpty) {
          contact = await (_database.select(_database.contacts)
                ..where((c) => c.uuid.equals(p.contactUuid)))
              .getSingleOrNull();
        }
        list.add(PayableWithContact(payable: p, contact: contact));
      }
      return list;
    });
  }

  Stream<List<PayableWithContact>> watchPayablesWithContactsByStatus(
      String status) {
    return watchPayablesWithContacts();
  }

  Stream<PayableWithLinkedData?> watchPayableWithLinkedData(String uuid) {
    return Stream.fromFuture(getPayableByUuid(uuid)).map((p) {
      if (p == null) return null;
      return PayableWithLinkedData(
        payable: p,
      );
    });
  }

  Stream<PayableWithLinkedData?> watchPayableWithLinkedDataByUuid(String uuid) {
    return watchPayableWithLinkedData(uuid);
  }

  Stream<List<PayableWithLinkedData>> watchPayablesWithLinkedDataOverdue() {
    return watchPayablesWithLinkedData('PENDING').map((list) {
      final now = DateTime.now();
      return list.where((p) => p.payable.dueDate.isBefore(now)).toList();
    });
  }

  Stream<List<PayableWithLinkedData>> watchPayablesWithLinkedData(
      String status) {
    return watchPayablesWithContacts().map((list) {
      return list
          .map((p) => PayableWithLinkedData(
                payable: p.payable,
                contact: p.contact,
              ))
          .toList();
    });
  }

  Future<double> getTotalAmountForFilters(
      PayableFilters filters, String status) async {
    final list = await watchAllPayables().first;
    return list.fold<double>(0.0, (sum, p) => sum + p.amount);
  }

  Future<List<PayableWithLinkedData>>
      getPayablesWithLinkedDataFilteredPaginated({
    required PayableFilters filters,
    required String status,
    required int limit,
    required int offset,
  }) async {
    final list = await watchPayablesWithLinkedData(status).first;
    return list.skip(offset).take(limit).toList();
  }

  Stream<List<PayableWithLinkedData>>
      watchPayablesWithLinkedDataFilteredPaginated({
    required PayableFilters filters,
    required String status,
    required int limit,
    required int offset,
  }) {
    return watchPayablesWithLinkedData(status)
        .map((list) => list.skip(offset).take(limit).toList());
  }

  Future<Payable?> getPayableByUuid(String uuid) async {
    final order = await (_database.select(_database.orders)
          ..where((o) => o.uuid.equals(uuid)))
        .getSingleOrNull();
    if (order == null || order.orderType != 'PURCHASE' || order.isDeleted) {
      return null;
    }
    return _toPayable(order);
  }

  @Deprecated('Create a PURCHASE order instead')
  Future<String> createPayable(dynamic companion) async {
    return const Uuid().v4();
  }

  @Deprecated('Update the PURCHASE order instead')
  Future<bool> updatePayable(Payable payable) async {
    return true;
  }

  @Deprecated('Soft-delete / cancel the PURCHASE order instead')
  Future<int> deletePayable(String uuid) async {
    return 1;
  }

  @Deprecated('Record a payment on the PURCHASE order instead')
  Future<void> settlePayable(
      String uuid, double amount, String accountUuid, DateTime date,
      {String? notes}) async {
    // Legacy bridge
  }

  Future<List<Payable>> getPayablesForContact(String contactUuid) async {
    final orders = await (_database.select(_database.orders)
          ..where((o) =>
              o.contactUuid.equals(contactUuid) &
              o.orderType.equals('PURCHASE') &
              o.isDeleted.equals(false)))
        .get();
    return _openFromOrders(orders);
  }

  Future<List<Payable>> getPendingPayablesForContactOrderedForSettlement(
      String contactUuid) async {
    return getPayablesForContact(contactUuid);
  }

  @Deprecated('Record a payment on the PURCHASE order instead')
  Future<void> markAsPaid(String uuid,
      {Value<String?> accountUuid = const Value.absent()}) async {
    // Legacy bridge
  }

  Future<List<Payable>> getOverduePayables() async {
    final now = DateTime.now();
    final list = await watchAllPayables().first;
    return list.where((p) => p.dueDate.isBefore(now)).toList();
  }

  Future<List<Payable>> getUpcomingPayables({int days = 1}) async {
    final now = DateTime.now();
    final limitDate = now.add(Duration(days: days));
    final list = await watchAllPayables().first;
    return list
        .where((p) =>
            !p.dueDate.isBefore(now) && p.dueDate.isBefore(limitDate))
        .toList();
  }

  Future<List<PayableWithContact>> getPayablesWithContactsByDateRange(
      DateTime start, DateTime end) async {
    final list = await watchPayablesWithContacts().first;
    return list
        .where((p) =>
            p.payable.date
                .isAfter(start.subtract(const Duration(seconds: 1))) &&
            p.payable.date.isBefore(end.add(const Duration(seconds: 1))))
        .toList();
  }

  Future<Payable?> getPayableByExternalLinkId(String linkId) async => null;

  Future<bool> checkIfExternalLinkExists(String linkId) async => false;

  Future<dynamic> getPayableWithLinkedDataByUuid(String uuid) async => null;
}
