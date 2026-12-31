import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flowkarobar/core/database/database.dart';
import 'package:flowkarobar/features/contacts/data/contact_bulk_settlement_service.dart';
import 'package:flowkarobar/features/contacts/data/contacts_repository.dart';
import 'package:flowkarobar/features/orders/data/orders_repository.dart';
import 'package:flowkarobar/shared/providers/database_provider.dart';

// Repository provider
final contactsRepositoryProvider = Provider<ContactsRepository>((ref) {
  final database = ref.watch(databaseProvider);
  return ContactsRepository(database);
});

// Bulk settlement against open order balances for a contact.
// Builds OrdersRepository from [databaseProvider] (not ordersRepositoryProvider)
// to avoid provider import cycles with orders → contacts screens.
final contactBulkSettlementServiceProvider =
    Provider<ContactBulkSettlementService>((ref) {
  final database = ref.watch(databaseProvider);
  return ContactBulkSettlementService(
    ordersRepository: OrdersRepository(database),
  );
});

// Stream providers
final contactsListProvider = StreamProvider<List<Contact>>((ref) {
  final repository = ref.watch(contactsRepositoryProvider);
  return repository.watchAllContacts();
});

final contactsWithUsageProvider = StreamProvider<List<ContactWithUsage>>((ref) {
  final repository = ref.watch(contactsRepositoryProvider);
  return repository.watchContactsWithUsage();
});

// Smart contacts provider (alias for contactsWithUsageProvider for clarity)
final smartContactsProvider = StreamProvider<List<ContactWithUsage>>((ref) {
  final repository = ref.watch(contactsRepositoryProvider);
  return repository.watchContactsWithUsage();
});

// Search provider
final contactsSearchProvider = StreamProvider.family<List<Contact>, String>((ref, query) {
  final repository = ref.watch(contactsRepositoryProvider);
  if (query.isEmpty) {
    return repository.watchAllContacts();
  }
  return repository.searchContactsByName(query);
});

// Stats provider (reactive)
final contactStatisticsProvider = StreamProvider.family<ContactStatistics, String>((ref, contactUuid) {
  final repository = ref.watch(contactsRepositoryProvider);
  return repository.watchContactStatistics(contactUuid);
});
