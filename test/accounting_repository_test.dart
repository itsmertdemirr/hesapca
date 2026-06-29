import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hesapca/src/data/app_database.dart';
import 'package:hesapca/src/data/repositories/accounting_repository.dart';

void main() {
  late AppDatabase database;
  late AccountingRepository repository;

  setUp(() {
    database = AppDatabase(NativeDatabase.memory());
    repository = AccountingRepository(database);
  });

  tearDown(() async {
    await database.close();
  });

  test('hareket düzenleme aynı caride bakiyeyi iki kez uygulamaz', () async {
    final accountId = await database.into(database.accounts).insert(
          AccountsCompanion.insert(name: 'Test Cari', type: 'customer'),
        );
    var account = await (database.select(database.accounts)
          ..where((row) => row.id.equals(accountId)))
        .getSingle();

    await repository.upsertTransaction(
      type: 'income',
      account: account,
      category: 'Tahsilat',
      amountCents: 10_000,
      date: DateTime(2026, 1, 1),
      status: 'paid',
    );

    final transaction = await database.select(database.ledgerTransactions).getSingle();
    account = await (database.select(database.accounts)
          ..where((row) => row.id.equals(accountId)))
        .getSingle();

    await repository.upsertTransaction(
      existing: transaction,
      type: 'income',
      account: account,
      category: 'Tahsilat',
      amountCents: 15_000,
      date: DateTime(2026, 1, 1),
      status: 'paid',
    );

    final updated = await (database.select(database.accounts)
          ..where((row) => row.id.equals(accountId)))
        .getSingle();
    expect(updated.balanceCents, 15_000);
  });

  test('fatura silme cari bakiyesini ve stoku geri yükler', () async {
    final accountId = await database.into(database.accounts).insert(
          AccountsCompanion.insert(name: 'Test Cari', type: 'customer'),
        );
    final productId = await database.into(database.products).insert(
          ProductsCompanion.insert(
            name: 'Test Ürün',
            stockQuantity: const Value(10.0),
            salePriceCents: const Value(1_000),
          ),
        );
    final account = await (database.select(database.accounts)
          ..where((row) => row.id.equals(accountId)))
        .getSingle();
    final product = await (database.select(database.products)
          ..where((row) => row.id.equals(productId)))
        .getSingle();

    final invoiceId = await repository.createInvoice(
      type: 'sale',
      account: account,
      date: DateTime(2026, 1, 1),
      dueDate: DateTime(2026, 1, 15),
      status: 'open',
      items: [
        InvoiceDraftItem(
          product: product,
          quantity: 2,
          unitPriceCents: 1_000,
          vatRateBps: 0,
        ),
      ],
    );

    final invoice = await (database.select(database.invoices)
          ..where((row) => row.id.equals(invoiceId)))
        .getSingle();
    await repository.deleteInvoice(invoice);

    final restoredAccount = await (database.select(database.accounts)
          ..where((row) => row.id.equals(accountId)))
        .getSingle();
    final restoredProduct = await (database.select(database.products)
          ..where((row) => row.id.equals(productId)))
        .getSingle();
    expect(restoredAccount.balanceCents, 0);
    expect(restoredProduct.stockQuantity, 10);
  });

  test('yetersiz stok satış faturası oluşturmaz', () async {
    final accountId = await database.into(database.accounts).insert(
          AccountsCompanion.insert(name: 'Test Cari', type: 'customer'),
        );
    final productId = await database.into(database.products).insert(
          ProductsCompanion.insert(
            name: 'Sınırlı Ürün',
            stockQuantity: const Value(1.0),
            salePriceCents: const Value(1_000),
          ),
        );
    final account = await (database.select(database.accounts)
          ..where((row) => row.id.equals(accountId)))
        .getSingle();
    final product = await (database.select(database.products)
          ..where((row) => row.id.equals(productId)))
        .getSingle();

    await expectLater(
      repository.createInvoice(
        type: 'sale',
        account: account,
        date: DateTime(2026, 1, 1),
        dueDate: DateTime(2026, 1, 15),
        status: 'open',
        items: [
          InvoiceDraftItem(
            product: product,
            quantity: 2,
            unitPriceCents: 1_000,
            vatRateBps: 0,
          ),
        ],
      ),
      throwsA(isA<StateError>()),
    );

    expect(await database.select(database.invoices).get(), isEmpty);
    final unchangedProduct = await (database.select(database.products)
          ..where((row) => row.id.equals(productId)))
        .getSingle();
    expect(unchangedProduct.stockQuantity, 1);
  });

  test('bağlı kaydı bulunan cari silinmez', () async {
    final accountId = await database.into(database.accounts).insert(
          AccountsCompanion.insert(name: 'Bağlı Cari', type: 'customer'),
        );
    var account = await (database.select(database.accounts)
          ..where((row) => row.id.equals(accountId)))
        .getSingle();
    await repository.upsertTransaction(
      type: 'income',
      account: account,
      category: 'Tahsilat',
      amountCents: 1_000,
      date: DateTime(2026, 1, 1),
      status: 'paid',
    );
    account = await (database.select(database.accounts)
          ..where((row) => row.id.equals(accountId)))
        .getSingle();

    await expectLater(
      repository.deleteAccount(account),
      throwsA(isA<StateError>()),
    );
  });

}
