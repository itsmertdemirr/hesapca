import 'package:hesapca/src/app/app_config.dart';
import 'package:hesapca/src/core/accounting_calculator.dart';
import 'package:hesapca/src/data/app_database.dart';
import 'package:hesapca/src/export/accounting_export_data.dart';
import 'package:drift/drift.dart';

class InvoiceDraftItem {
  const InvoiceDraftItem({
    required this.product,
    required this.quantity,
    required this.unitPriceCents,
    required this.vatRateBps,
    this.discountBps = 0,
  });

  final Product product;
  final double quantity;
  final int unitPriceCents;
  final int vatRateBps;
  final int discountBps;
}

class AccountingRepository {
  AccountingRepository(this._db);

  final AppDatabase _db;

  Stream<List<Account>> watchAccounts() {
    return (_db.select(
      _db.accounts,
    )..orderBy([(t) => OrderingTerm.asc(t.name)])).watch();
  }

  Stream<List<LedgerTransaction>> watchTransactions() {
    return (_db.select(
      _db.ledgerTransactions,
    )..orderBy([(t) => OrderingTerm.desc(t.date)])).watch();
  }

  Stream<List<Product>> watchProducts() {
    return (_db.select(
      _db.products,
    )..orderBy([(t) => OrderingTerm.asc(t.name)])).watch();
  }

  Stream<List<Invoice>> watchInvoices() {
    return (_db.select(
      _db.invoices,
    )..orderBy([(t) => OrderingTerm.desc(t.date)])).watch();
  }

  Future<AccountingExportData> loadExportData() async {
    final accountsFuture = (_db.select(_db.accounts)
          ..orderBy([(table) => OrderingTerm.asc(table.name)]))
        .get();
    final transactionsFuture = (_db.select(_db.ledgerTransactions)
          ..orderBy([(table) => OrderingTerm.desc(table.date)]))
        .get();
    final productsFuture = (_db.select(_db.products)
          ..orderBy([(table) => OrderingTerm.asc(table.name)]))
        .get();
    final invoicesFuture = (_db.select(_db.invoices)
          ..orderBy([(table) => OrderingTerm.desc(table.date)]))
        .get();
    final invoiceItemsFuture = (_db.select(_db.invoiceItems)
          ..orderBy([(table) => OrderingTerm.asc(table.invoiceId)]))
        .get();

    return AccountingExportData(
      accounts: await accountsFuture,
      transactions: await transactionsFuture,
      products: await productsFuture,
      invoices: await invoicesFuture,
      invoiceItems: await invoiceItemsFuture,
    );
  }

  Future<void> ensureSeedData() async {
    final existing = await _db.select(_db.accounts).get();
    if (existing.isNotEmpty || !AppConfig.demoMode) {
      return;
    }

    await _db.batch((batch) {
      batch.insertAll(_db.accounts, [
        AccountsCompanion.insert(
          name: 'Mavi Ajans Ltd.',
          type: 'customer',
          phone: const Value('+90 212 555 10 10'),
          taxNumber: const Value('3490011223'),
          balanceCents: const Value(1845000),
        ),
        AccountsCompanion.insert(
          name: 'Nehir Tedarik',
          type: 'supplier',
          phone: const Value('+90 216 555 42 42'),
          taxNumber: const Value('5821134901'),
          balanceCents: const Value(-725000),
        ),
        AccountsCompanion.insert(
          name: 'Yıldız Market',
          type: 'customer',
          balanceCents: const Value(535000),
        ),
      ]);
      batch.insertAll(_db.products, [
        ProductsCompanion.insert(
          name: 'Danışmanlık Paketi',
          sku: const Value('SRV-001'),
          stockQuantity: const Value(99),
          unit: const Value('saat'),
          purchasePriceCents: const Value(0),
          salePriceCents: const Value(250000),
          lowStockLimit: const Value(10),
        ),
        ProductsCompanion.insert(
          name: 'Termal Yazıcı Rulosu',
          sku: const Value('STK-144'),
          stockQuantity: const Value(18),
          unit: const Value('koli'),
          purchasePriceCents: const Value(78000),
          salePriceCents: const Value(112500),
          lowStockLimit: const Value(12),
        ),
        ProductsCompanion.insert(
          name: 'POS Kurulum Hizmeti',
          sku: const Value('SRV-009'),
          stockQuantity: const Value(12),
          unit: const Value('adet'),
          purchasePriceCents: const Value(0),
          salePriceCents: const Value(180000),
          lowStockLimit: const Value(3),
        ),
      ]);
    });

    final accounts = await _db.select(_db.accounts).get();
    final products = await _db.select(_db.products).get();
    await upsertTransaction(
      type: 'income',
      account: accounts.first,
      category: 'Satış',
      amountCents: 845000,
      date: DateTime.now().subtract(const Duration(days: 2)),
      note: 'Kısmi tahsilat',
      status: 'paid',
    );
    await upsertTransaction(
      type: 'expense',
      account: accounts[1],
      category: 'Stok Alımı',
      amountCents: 312000,
      date: DateTime.now().subtract(const Duration(days: 5)),
      note: 'Rulo tedariki',
      status: 'paid',
    );
    await createInvoice(
      type: 'sale',
      account: accounts.first,
      date: DateTime.now().subtract(const Duration(days: 1)),
      dueDate: DateTime.now().add(const Duration(days: 14)),
      status: 'open',
      items: [
        InvoiceDraftItem(
          product: products.first,
          quantity: 6,
          unitPriceCents: products.first.salePriceCents,
          vatRateBps: 2000,
        ),
      ],
    );
  }

  Future<void> upsertAccount({
    Account? existing,
    required String name,
    required String type,
    String? phone,
    String? email,
    String? taxNumber,
    String? address,
    required int balanceCents,
  }) async {
    final companion = AccountsCompanion(
      id: existing == null ? const Value.absent() : Value(existing.id),
      name: Value(name),
      type: Value(type),
      phone: Value(phone),
      email: Value(email),
      taxNumber: Value(taxNumber),
      address: Value(address),
      balanceCents: Value(balanceCents),
    );
    await _db.into(_db.accounts).insertOnConflictUpdate(companion);
  }

  Future<void> deleteAccount(Account account) async {
    final transactionCountColumn = _db.ledgerTransactions.id.count();
    final transactionCount = await (_db.selectOnly(_db.ledgerTransactions)
          ..addColumns([transactionCountColumn])
          ..where(_db.ledgerTransactions.accountId.equals(account.id)))
        .map((row) => row.read(transactionCountColumn) ?? 0)
        .getSingle();
    final invoiceCountColumn = _db.invoices.id.count();
    final invoiceCount = await (_db.selectOnly(_db.invoices)
          ..addColumns([invoiceCountColumn])
          ..where(_db.invoices.accountId.equals(account.id)))
        .map((row) => row.read(invoiceCountColumn) ?? 0)
        .getSingle();
    if (transactionCount > 0 || invoiceCount > 0) {
      throw StateError(
        'Bu cariye bağlı hareket veya fatura bulunduğu için silinemez.',
      );
    }
    await (_db.delete(
      _db.accounts,
    )..where((t) => t.id.equals(account.id))).go();
  }

  Future<void> upsertProduct({
    Product? existing,
    required String name,
    String? sku,
    required double stockQuantity,
    required String unit,
    required int purchasePriceCents,
    required int salePriceCents,
    required double lowStockLimit,
  }) async {
    final companion = ProductsCompanion(
      id: existing == null ? const Value.absent() : Value(existing.id),
      name: Value(name),
      sku: Value(sku),
      stockQuantity: Value(stockQuantity),
      unit: Value(unit),
      purchasePriceCents: Value(purchasePriceCents),
      salePriceCents: Value(salePriceCents),
      lowStockLimit: Value(lowStockLimit),
    );
    await _db.into(_db.products).insertOnConflictUpdate(companion);
  }

  Future<void> deleteProduct(Product product) async {
    final itemCountColumn = _db.invoiceItems.id.count();
    final itemCount = await (_db.selectOnly(_db.invoiceItems)
          ..addColumns([itemCountColumn])
          ..where(_db.invoiceItems.productId.equals(product.id)))
        .map((row) => row.read(itemCountColumn) ?? 0)
        .getSingle();
    if (itemCount > 0) {
      throw StateError(
        'Bu ürün fatura kalemlerinde kullanıldığı için silinemez.',
      );
    }
    await (_db.delete(
      _db.products,
    )..where((t) => t.id.equals(product.id))).go();
  }

  Future<void> upsertTransaction({
    LedgerTransaction? existing,
    required String type,
    Account? account,
    required String category,
    required int amountCents,
    required DateTime date,
    String? note,
    required String status,
  }) async {
    await _db.transaction(() async {
      final old = existing;
      if (old != null && old.accountId != null) {
        final oldAccount = await (_db.select(
          _db.accounts,
        )..where((t) => t.id.equals(old.accountId!))).getSingleOrNull();
        if (oldAccount != null) {
          await _setAccountBalance(
            oldAccount,
            applyTransactionToBalance(
              currentBalanceCents: oldAccount.balanceCents,
              accountType: oldAccount.type,
              transactionType: old.type == 'income' ? 'expense' : 'income',
              amountCents: old.amountCents,
            ),
          );
        }
      }

      final companion = LedgerTransactionsCompanion(
        id: old == null ? const Value.absent() : Value(old.id),
        type: Value(type),
        accountId: Value(account?.id),
        category: Value(category),
        amountCents: Value(amountCents),
        date: Value(date),
        note: Value(note),
        status: Value(status),
      );
      await _db.into(_db.ledgerTransactions).insertOnConflictUpdate(companion);

      if (account != null) {
        // Düzenlenen hareket aynı cariye ait olduğunda, eski hareketi geri
        // aldıktan sonraki güncel bakiyeyi kullan. Formdan gelen Account
        // nesnesi bu noktada eski bakiyeyi taşıyor olabilir.
        final currentAccount = await (_db.select(
          _db.accounts,
        )..where((t) => t.id.equals(account.id))).getSingle();
        await _setAccountBalance(
          currentAccount,
          applyTransactionToBalance(
            currentBalanceCents: currentAccount.balanceCents,
            accountType: currentAccount.type,
            transactionType: type,
            amountCents: amountCents,
          ),
        );
      }
    });
  }

  Future<void> deleteTransaction(LedgerTransaction transaction) async {
    await _db.transaction(() async {
      if (transaction.accountId != null) {
        final account = await (_db.select(
          _db.accounts,
        )..where((t) => t.id.equals(transaction.accountId!))).getSingleOrNull();
        if (account != null) {
          await _setAccountBalance(
            account,
            applyTransactionToBalance(
              currentBalanceCents: account.balanceCents,
              accountType: account.type,
              transactionType: transaction.type == 'income'
                  ? 'expense'
                  : 'income',
              amountCents: transaction.amountCents,
            ),
          );
        }
      }
      await (_db.delete(
        _db.ledgerTransactions,
      )..where((t) => t.id.equals(transaction.id))).go();
    });
  }

  Future<int> createInvoice({
    required String type,
    required Account account,
    required DateTime date,
    required DateTime dueDate,
    required String status,
    required List<InvoiceDraftItem> items,
  }) async {
    final totals = calculateInvoiceTotals(
      items
          .map(
            (item) => InvoiceLineInput(
              quantity: item.quantity,
              unitPriceCents: item.unitPriceCents,
              vatRateBps: item.vatRateBps,
              discountBps: item.discountBps,
            ),
          )
          .toList(),
    );

    return _db.transaction(() async {
      final invoiceId = await _db
          .into(_db.invoices)
          .insert(
            InvoicesCompanion.insert(
              type: type,
              accountId: account.id,
              date: date,
              dueDate: dueDate,
              subtotalCents: totals.subtotalCents,
              vatCents: totals.vatCents,
              totalCents: totals.totalCents,
              status: Value(status),
            ),
          );

      for (final item in items) {
        final grossLineTotal = (item.quantity * item.unitPriceCents).round();
        final lineTotal =
            grossLineTotal -
            (grossLineTotal * item.discountBps / 10000).round();
        await _db
            .into(_db.invoiceItems)
            .insert(
              InvoiceItemsCompanion.insert(
                invoiceId: invoiceId,
                productId: item.product.id,
                quantity: item.quantity,
                unitPriceCents: item.unitPriceCents,
                vatRateBps: Value(item.vatRateBps),
                lineTotalCents: lineTotal,
              ),
            );
        final currentProduct = await (_db.select(
          _db.products,
        )..where((t) => t.id.equals(item.product.id))).getSingle();
        if (type == 'sale' && currentProduct.stockQuantity < item.quantity) {
          throw StateError(
            '${currentProduct.name} için yetersiz stok. Mevcut: '
            '${currentProduct.stockQuantity} ${currentProduct.unit}',
          );
        }
        await (_db.update(
          _db.products,
        )..where((t) => t.id.equals(item.product.id))).write(
          ProductsCompanion(
            stockQuantity: Value(
              applyStockMovement(
                currentStock: currentProduct.stockQuantity,
                invoiceType: type == 'purchase' ? 'purchase' : 'sale',
                quantity: item.quantity,
              ),
            ),
          ),
        );
      }

      final currentAccount = await (_db.select(
        _db.accounts,
      )..where((t) => t.id.equals(account.id))).getSingle();
      await _setAccountBalance(
        currentAccount,
        currentAccount.balanceCents +
            (type == 'sale' ? totals.totalCents : -totals.totalCents),
      );
      return invoiceId;
    });
  }

  Future<void> deleteInvoice(Invoice invoice) async {
    await _db.transaction(() async {
      final items = await (_db.select(
        _db.invoiceItems,
      )..where((t) => t.invoiceId.equals(invoice.id))).get();

      for (final item in items) {
        final product = await (_db.select(
          _db.products,
        )..where((t) => t.id.equals(item.productId))).getSingleOrNull();
        if (product == null) continue;

        final restoredStock = applyStockMovement(
          currentStock: product.stockQuantity,
          invoiceType: invoice.type == 'purchase' ? 'sale' : 'purchase',
          quantity: item.quantity,
        );
        await (_db.update(
          _db.products,
        )..where((t) => t.id.equals(product.id))).write(
          ProductsCompanion(stockQuantity: Value(restoredStock)),
        );
      }

      final account = await (_db.select(
        _db.accounts,
      )..where((t) => t.id.equals(invoice.accountId))).getSingleOrNull();
      if (account != null) {
        await _setAccountBalance(
          account,
          account.balanceCents +
              (invoice.type == 'sale'
                  ? -invoice.totalCents
                  : invoice.totalCents),
        );
      }

      await (_db.delete(
        _db.invoiceItems,
      )..where((t) => t.invoiceId.equals(invoice.id))).go();
      await (_db.delete(
        _db.invoices,
      )..where((t) => t.id.equals(invoice.id))).go();
    });
  }

  Future<void> _setAccountBalance(Account account, int balanceCents) {
    return (_db.update(_db.accounts)..where((t) => t.id.equals(account.id)))
        .write(AccountsCompanion(balanceCents: Value(balanceCents)));
  }
}
