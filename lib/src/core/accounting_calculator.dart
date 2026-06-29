class InvoiceLineInput {
  const InvoiceLineInput({
    required this.quantity,
    required this.unitPriceCents,
    required this.vatRateBps,
    this.discountBps = 0,
  });

  final double quantity;
  final int unitPriceCents;
  final int vatRateBps;
  final int discountBps;
}

class InvoiceTotals {
  const InvoiceTotals({
    required this.subtotalCents,
    required this.vatCents,
    required this.totalCents,
  });

  final int subtotalCents;
  final int vatCents;
  final int totalCents;
}

InvoiceTotals calculateInvoiceTotals(List<InvoiceLineInput> lines) {
  var subtotal = 0;
  var vat = 0;

  for (final line in lines) {
    final gross = (line.quantity * line.unitPriceCents).round();
    final discount = (gross * line.discountBps / 10000).round();
    final lineSubtotal = gross - discount;
    subtotal += lineSubtotal;
    vat += (lineSubtotal * line.vatRateBps / 10000).round();
  }

  return InvoiceTotals(
    subtotalCents: subtotal,
    vatCents: vat,
    totalCents: subtotal + vat,
  );
}

int applyTransactionToBalance({
  required int currentBalanceCents,
  required String accountType,
  required String transactionType,
  required int amountCents,
}) {
  final isCustomer = accountType == 'customer';
  final signedAmount = transactionType == 'income' ? amountCents : -amountCents;
  return currentBalanceCents + (isCustomer ? signedAmount : -signedAmount);
}

double applyStockMovement({
  required double currentStock,
  required String invoiceType,
  required double quantity,
}) {
  return invoiceType == 'purchase'
      ? currentStock + quantity
      : currentStock - quantity;
}
