import 'package:hesapca/src/data/app_database.dart';
import 'package:hesapca/src/data/repositories/accounting_repository.dart';
import 'package:hesapca/src/export/accounting_export_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final databaseProvider = Provider<AppDatabase>((ref) {
  final database = AppDatabase();
  ref.onDispose(database.close);
  return database;
});

final accountingRepositoryProvider = Provider<AccountingRepository>((ref) {
  return AccountingRepository(ref.watch(databaseProvider));
});

final accountingExportServiceProvider = Provider<AccountingExportService>((ref) {
  return AccountingExportService(ref.watch(accountingRepositoryProvider));
});

final accountsProvider = StreamProvider<List<Account>>((ref) {
  return ref.watch(accountingRepositoryProvider).watchAccounts();
});

final transactionsProvider = StreamProvider<List<LedgerTransaction>>((ref) {
  return ref.watch(accountingRepositoryProvider).watchTransactions();
});

final productsProvider = StreamProvider<List<Product>>((ref) {
  return ref.watch(accountingRepositoryProvider).watchProducts();
});

final invoicesProvider = StreamProvider<List<Invoice>>((ref) {
  return ref.watch(accountingRepositoryProvider).watchInvoices();
});
