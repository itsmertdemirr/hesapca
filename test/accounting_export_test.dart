import 'dart:convert';

import 'package:excel/excel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hesapca/src/data/app_database.dart';
import 'package:hesapca/src/export/accounting_export_data.dart';
import 'package:hesapca/src/export/accounting_export_service.dart';

void main() {
  final createdAt = DateTime(2026, 6, 29, 12);
  final data = AccountingExportData(
    accounts: [
      Account(
        id: 1,
        name: 'Örnek Müşteri',
        type: 'customer',
        phone: '+90 555 000 00 00',
        email: 'ornek@example.com',
        taxNumber: '1234567890',
        address: 'İstanbul',
        balanceCents: 125000,
        createdAt: createdAt,
      ),
    ],
    transactions: [
      LedgerTransaction(
        id: 1,
        type: 'income',
        accountId: 1,
        category: 'Tahsilat',
        amountCents: 125000,
        date: createdAt,
        note: 'Örnek işlem',
        status: 'paid',
        createdAt: createdAt,
      ),
    ],
    products: [
      Product(
        id: 1,
        name: 'Örnek Ürün',
        sku: 'URN-001',
        stockQuantity: 5,
        unit: 'adet',
        purchasePriceCents: 10000,
        salePriceCents: 15000,
        lowStockLimit: 2,
        createdAt: createdAt,
      ),
    ],
    invoices: [
      Invoice(
        id: 1,
        type: 'sale',
        accountId: 1,
        date: createdAt,
        dueDate: createdAt.add(const Duration(days: 14)),
        subtotalCents: 125000,
        vatCents: 25000,
        totalCents: 150000,
        status: 'open',
        createdAt: createdAt,
      ),
    ],
    invoiceItems: [
      const InvoiceItem(
        id: 1,
        invoiceId: 1,
        productId: 1,
        quantity: 5,
        unitPriceCents: 25000,
        vatRateBps: 2000,
        lineTotalCents: 150000,
      ),
    ],
  );

  test('Excel dışa aktarımı geçerli XLSX imzası üretir', () {
    final bytes = AccountingExportBuilder.buildExcel(data);

    expect(bytes.length, greaterThan(100));
    expect(bytes.take(2), orderedEquals([0x50, 0x4B]));

    final workbook = Excel.decodeBytes(bytes);
    expect(
      workbook.tables.keys,
      containsAll([
        'Özet',
        'Cariler',
        'Hareketler',
        'Faturalar',
        'Fatura Kalemleri',
        'Stok',
      ]),
    );
  });

  test('PDF dışa aktarımı geçerli PDF imzası üretir', () async {
    final bytes = await AccountingExportBuilder.buildPdf(data: data);

    expect(bytes.length, greaterThan(100));
    expect(ascii.decode(bytes.take(4).toList()), '%PDF');
  });
}
