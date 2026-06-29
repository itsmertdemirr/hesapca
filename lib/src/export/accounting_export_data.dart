import 'package:hesapca/src/data/app_database.dart';

class AccountingExportData {
  const AccountingExportData({
    required this.accounts,
    required this.transactions,
    required this.products,
    required this.invoices,
    required this.invoiceItems,
  });

  final List<Account> accounts;
  final List<LedgerTransaction> transactions;
  final List<Product> products;
  final List<Invoice> invoices;
  final List<InvoiceItem> invoiceItems;
}

class AccountingExportPeriod {
  const AccountingExportPeriod({
    required this.label,
    this.start,
    this.end,
  });

  const AccountingExportPeriod.all()
    : label = 'Tüm zamanlar',
      start = null,
      end = null;

  final String label;
  final DateTime? start;
  final DateTime? end;

  bool includes(DateTime date) {
    final afterStart = start == null || !date.isBefore(start!);
    final beforeEnd = end == null || date.isBefore(end!);
    return afterStart && beforeEnd;
  }
}
