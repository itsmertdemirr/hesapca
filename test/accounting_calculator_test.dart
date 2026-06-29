import 'package:hesapca/src/core/accounting_calculator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('calculates invoice subtotal, vat and total', () {
    final totals = calculateInvoiceTotals([
      const InvoiceLineInput(
        quantity: 2,
        unitPriceCents: 10000,
        vatRateBps: 2000,
      ),
      const InvoiceLineInput(
        quantity: 1.5,
        unitPriceCents: 4000,
        vatRateBps: 1000,
      ),
    ]);

    expect(totals.subtotalCents, 26000);
    expect(totals.vatCents, 4600);
    expect(totals.totalCents, 30600);
  });

  test('calculates invoice discount before vat', () {
    final totals = calculateInvoiceTotals([
      const InvoiceLineInput(
        quantity: 2,
        unitPriceCents: 10000,
        vatRateBps: 2000,
        discountBps: 1000,
      ),
    ]);

    expect(totals.subtotalCents, 18000);
    expect(totals.vatCents, 3600);
    expect(totals.totalCents, 21600);
  });

  test('applies transaction direction to customer and supplier balances', () {
    expect(
      applyTransactionToBalance(
        currentBalanceCents: 10000,
        accountType: 'customer',
        transactionType: 'income',
        amountCents: 2500,
      ),
      12500,
    );

    expect(
      applyTransactionToBalance(
        currentBalanceCents: -10000,
        accountType: 'supplier',
        transactionType: 'expense',
        amountCents: 2500,
      ),
      -7500,
    );
  });

  test('applies stock movements for purchase and sale invoices', () {
    expect(
      applyStockMovement(
        currentStock: 10,
        invoiceType: 'purchase',
        quantity: 3,
      ),
      13,
    );
    expect(
      applyStockMovement(currentStock: 10, invoiceType: 'sale', quantity: 3),
      7,
    );
  });
}
