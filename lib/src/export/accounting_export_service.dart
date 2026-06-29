import 'dart:io';
import 'dart:typed_data';
import 'dart:ui';

import 'package:excel/excel.dart';
import 'package:hesapca/src/core/money.dart';
import 'package:hesapca/src/data/app_database.dart';
import 'package:hesapca/src/data/repositories/accounting_repository.dart';
import 'package:hesapca/src/export/accounting_export_data.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

enum AccountingExportFormat { pdf, excel }

class AccountingExportService {
  AccountingExportService(this._repository);

  final AccountingRepository _repository;

  Future<ShareResultStatus> sharePdf({
    AccountingExportPeriod period = const AccountingExportPeriod.all(),
    Rect? sharePositionOrigin,
  }) async {
    final data = await _repository.loadExportData();
    final bytes = await AccountingExportBuilder.buildPdf(
      data: data,
      period: period,
    );
    return _share(
      bytes: bytes,
      fileName: _fileName('rapor', 'pdf'),
      mimeType: 'application/pdf',
      title: 'Hesapça PDF raporu',
      text: '${period.label} muhasebe raporu',
      sharePositionOrigin: sharePositionOrigin,
    );
  }

  Future<ShareResultStatus> shareExcel({Rect? sharePositionOrigin}) async {
    final data = await _repository.loadExportData();
    final bytes = AccountingExportBuilder.buildExcel(data);
    return _share(
      bytes: bytes,
      fileName: _fileName('veriler', 'xlsx'),
      mimeType:
          'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
      title: 'Hesapça Excel dışa aktarımı',
      text: 'Cari, hareket, fatura kalemi ve stok verileri',
      sharePositionOrigin: sharePositionOrigin,
    );
  }

  Future<ShareResultStatus> _share({
    required Uint8List bytes,
    required String fileName,
    required String mimeType,
    required String title,
    required String text,
    Rect? sharePositionOrigin,
  }) async {
    final result = await SharePlus.instance.share(
      ShareParams(
        title: title,
        subject: title,
        text: text,
        files: [XFile.fromData(bytes, mimeType: mimeType)],
        fileNameOverrides: [fileName],
        sharePositionOrigin: sharePositionOrigin,
      ),
    );
    return result.status;
  }

  String _fileName(String suffix, String extension) {
    final stamp = DateFormat('yyyy-MM-dd_HHmm').format(DateTime.now());
    return 'hesapca_${suffix}_$stamp.$extension';
  }
}

class AccountingExportBuilder {
  const AccountingExportBuilder._();

  static final DateFormat _date = DateFormat('dd.MM.yyyy');
  static final DateFormat _dateTime = DateFormat('dd.MM.yyyy HH:mm');

  static Uint8List buildExcel(AccountingExportData data) {
    final excel = Excel.createExcel();
    excel.rename('Sheet1', 'Özet');

    _buildSummarySheet(excel['Özet'], data);
    _buildAccountsSheet(excel['Cariler'], data.accounts);
    _buildTransactionsSheet(excel['Hareketler'], data);
    _buildInvoicesSheet(excel['Faturalar'], data);
    _buildInvoiceItemsSheet(excel['Fatura Kalemleri'], data);
    _buildProductsSheet(excel['Stok'], data.products);

    final bytes = excel.save();
    if (bytes == null) {
      throw StateError('Excel dosyası oluşturulamadı.');
    }
    return Uint8List.fromList(bytes);
  }

  static Future<Uint8List> buildPdf({
    required AccountingExportData data,
    AccountingExportPeriod period = const AccountingExportPeriod.all(),
  }) async {
    final fonts = await _loadPdfFonts();
    final pdf = pw.Document(
      title: 'Hesapça Ön Muhasebe Raporu',
      author: 'Hesapça',
      creator: 'Hesapça',
    );
    final filteredTransactions = data.transactions
        .where((transaction) => period.includes(transaction.date))
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    final filteredInvoices = data.invoices
        .where((invoice) => period.includes(invoice.date))
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    final accountById = {
      for (final account in data.accounts) account.id: account,
    };
    final income = filteredTransactions
        .where((transaction) => transaction.type == 'income')
        .fold<int>(0, (sum, transaction) => sum + transaction.amountCents);
    final expense = filteredTransactions
        .where((transaction) => transaction.type == 'expense')
        .fold<int>(0, (sum, transaction) => sum + transaction.amountCents);
    final receivables = data.accounts
        .where((account) => account.balanceCents > 0)
        .fold<int>(0, (sum, account) => sum + account.balanceCents);
    final payables = data.accounts
        .where((account) => account.balanceCents < 0)
        .fold<int>(0, (sum, account) => sum + account.balanceCents.abs());
    final stockValue = data.products.fold<int>(
      0,
      (sum, product) =>
          sum + (product.stockQuantity * product.salePriceCents).round(),
    );

    final theme = pw.ThemeData.withFont(base: fonts.regular, bold: fonts.bold);
    pdf.addPage(
      pw.MultiPage(
        pageTheme: pw.PageTheme(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.fromLTRB(28, 30, 28, 30),
          theme: theme,
        ),
        header: (context) => pw.Container(
          padding: const pw.EdgeInsets.only(bottom: 10),
          decoration: const pw.BoxDecoration(
            border: pw.Border(
              bottom: pw.BorderSide(color: PdfColor.fromInt(0xffd9e2ef)),
            ),
          ),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                fonts.text('Hesapça'),
                style: pw.TextStyle(
                  font: fonts.bold,
                  fontSize: 17,
                  color: const PdfColor.fromInt(0xff0b1220),
                ),
              ),
              pw.Text(
                fonts.text(period.label),
                style: const pw.TextStyle(
                  fontSize: 9,
                  color: PdfColor.fromInt(0xff52637a),
                ),
              ),
            ],
          ),
        ),
        footer: (context) => pw.Container(
          padding: const pw.EdgeInsets.only(top: 8),
          decoration: const pw.BoxDecoration(
            border: pw.Border(
              top: pw.BorderSide(color: PdfColor.fromInt(0xffd9e2ef)),
            ),
          ),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                fonts.text('Hesapça - Ön muhasebe, cebinde.'),
                style: const pw.TextStyle(
                  fontSize: 8,
                  color: PdfColor.fromInt(0xff52637a),
                ),
              ),
              pw.Text(
                '${context.pageNumber} / ${context.pagesCount}',
                style: const pw.TextStyle(
                  fontSize: 8,
                  color: PdfColor.fromInt(0xff52637a),
                ),
              ),
            ],
          ),
        ),
        build: (context) => [
          pw.SizedBox(height: 16),
          pw.Text(
            fonts.text('Ön Muhasebe Raporu'),
            style: pw.TextStyle(
              font: fonts.bold,
              fontSize: 24,
              color: const PdfColor.fromInt(0xff0b1220),
            ),
          ),
          pw.SizedBox(height: 5),
          pw.Text(
            fonts.text('Oluşturma zamanı: ${_dateTime.format(DateTime.now())}'),
            style: const pw.TextStyle(
              fontSize: 9,
              color: PdfColor.fromInt(0xff52637a),
            ),
          ),
          pw.SizedBox(height: 18),
          _pdfMetricRow(
            fonts,
            leftTitle: 'Toplam gelir',
            leftValue: formatMoney(income),
            rightTitle: 'Toplam gider',
            rightValue: formatMoney(expense),
          ),
          pw.SizedBox(height: 8),
          _pdfMetricRow(
            fonts,
            leftTitle: 'Net nakit',
            leftValue: formatMoney(income - expense),
            rightTitle: 'Güncel stok değeri',
            rightValue: formatMoney(stockValue),
          ),
          pw.SizedBox(height: 8),
          _pdfMetricRow(
            fonts,
            leftTitle: 'Güncel alacak',
            leftValue: formatMoney(receivables),
            rightTitle: 'Güncel borç',
            rightValue: formatMoney(payables),
          ),
          pw.SizedBox(height: 20),
          _pdfSectionTitle(fonts, 'Son hareketler'),
          _pdfTable(
            fonts,
            headers: const ['Tarih', 'Tür', 'Cari', 'Kategori', 'Tutar'],
            rows: [
              for (final transaction in filteredTransactions.take(30))
                [
                  _date.format(transaction.date),
                  _transactionType(transaction.type),
                  accountById[transaction.accountId]?.name ?? '-',
                  transaction.category,
                  formatMoney(transaction.amountCents),
                ],
            ],
            columnWidths: const [60, 48, 115, 115, 78],
          ),
          pw.SizedBox(height: 18),
          _pdfSectionTitle(fonts, 'Güncel cari bakiyeler'),
          _pdfTable(
            fonts,
            headers: const ['Cari', 'Tür', 'Telefon', 'Bakiye'],
            rows: [
              for (final account in ([...data.accounts]
                    ..sort(
                      (a, b) => b.balanceCents.abs().compareTo(
                            a.balanceCents.abs(),
                          ),
                    ))
                  .take(20))
                [
                  account.name,
                  _accountType(account.type),
                  account.phone ?? '-',
                  formatMoney(account.balanceCents),
                ],
            ],
            columnWidths: const [160, 70, 105, 85],
          ),
          pw.SizedBox(height: 18),
          _pdfSectionTitle(fonts, 'Faturalar'),
          _pdfTable(
            fonts,
            headers: const ['No', 'Tarih', 'Tür', 'Cari', 'Toplam', 'Durum'],
            rows: [
              for (final invoice in filteredInvoices.take(25))
                [
                  _invoiceNumber(invoice.id),
                  _date.format(invoice.date),
                  _invoiceType(invoice.type),
                  accountById[invoice.accountId]?.name ?? '-',
                  formatMoney(invoice.totalCents),
                  _invoiceStatus(invoice.status),
                ],
            ],
            columnWidths: const [65, 58, 45, 115, 78, 55],
          ),
          pw.SizedBox(height: 18),
          _pdfSectionTitle(fonts, 'Güncel stok özeti'),
          _pdfTable(
            fonts,
            headers: const ['Ürün / Hizmet', 'SKU', 'Stok', 'Birim', 'Satış', 'Değer'],
            rows: [
              for (final product in ([...data.products]
                    ..sort(
                      (a, b) => (b.stockQuantity * b.salePriceCents).compareTo(
                        a.stockQuantity * a.salePriceCents,
                      ),
                    ))
                  .take(25))
                [
                  product.name,
                  product.sku ?? '-',
                  _quantity(product.stockQuantity),
                  product.unit,
                  formatMoney(product.salePriceCents),
                  formatMoney(
                    (product.stockQuantity * product.salePriceCents).round(),
                  ),
                ],
            ],
            columnWidths: const [135, 65, 45, 50, 72, 78],
          ),
        ],
      ),
    );

    return pdf.save();
  }

  static void _buildSummarySheet(Sheet sheet, AccountingExportData data) {
    final income = data.transactions
        .where((transaction) => transaction.type == 'income')
        .fold<int>(0, (sum, transaction) => sum + transaction.amountCents);
    final expense = data.transactions
        .where((transaction) => transaction.type == 'expense')
        .fold<int>(0, (sum, transaction) => sum + transaction.amountCents);
    final receivables = data.accounts
        .where((account) => account.balanceCents > 0)
        .fold<int>(0, (sum, account) => sum + account.balanceCents);
    final payables = data.accounts
        .where((account) => account.balanceCents < 0)
        .fold<int>(0, (sum, account) => sum + account.balanceCents.abs());
    final stockValue = data.products.fold<int>(
      0,
      (sum, product) =>
          sum + (product.stockQuantity * product.salePriceCents).round(),
    );

    sheet.appendRow([TextCellValue('Hesapça Veri Dışa Aktarımı')]);
    sheet.appendRow([
      TextCellValue('Oluşturma zamanı'),
      DateTimeCellValue.fromDateTime(DateTime.now()),
    ]);
    sheet.appendRow([]);
    sheet.appendRow([
      TextCellValue('Gösterge'),
      TextCellValue('Değer'),
    ]);
    final metrics = <(String, num)>[
      ('Toplam gelir', income / 100),
      ('Toplam gider', expense / 100),
      ('Net nakit', (income - expense) / 100),
      ('Toplam alacak', receivables / 100),
      ('Toplam borç', payables / 100),
      ('Stok değeri', stockValue / 100),
      ('Cari sayısı', data.accounts.length),
      ('Hareket sayısı', data.transactions.length),
      ('Fatura sayısı', data.invoices.length),
      ('Fatura kalemi sayısı', data.invoiceItems.length),
      ('Ürün / hizmet sayısı', data.products.length),
    ];
    for (final metric in metrics) {
      sheet.appendRow([
        TextCellValue(metric.$1),
        metric.$2 is int
            ? IntCellValue(metric.$2.toInt())
            : DoubleCellValue(metric.$2.toDouble()),
      ]);
    }
    _styleTitle(sheet, 0, 2);
    _styleHeader(sheet, 3, 2);
    _styleDateTimeColumn(sheet, 1, fromRow: 1, toRow: 1);
    _styleMoneyColumn(sheet, 1, fromRow: 4, toRow: 9);
    sheet.setColumnWidth(0, 28);
    sheet.setColumnWidth(1, 22);
  }

  static void _buildAccountsSheet(Sheet sheet, List<Account> accounts) {
    sheet.appendRow([
      TextCellValue('ID'),
      TextCellValue('Cari Adı'),
      TextCellValue('Tür'),
      TextCellValue('Telefon'),
      TextCellValue('E-posta'),
      TextCellValue('Vergi No'),
      TextCellValue('Adres'),
      TextCellValue('Bakiye'),
      TextCellValue('Oluşturma Tarihi'),
    ]);
    for (final account in accounts) {
      sheet.appendRow([
        IntCellValue(account.id),
        TextCellValue(account.name),
        TextCellValue(_accountType(account.type)),
        TextCellValue(account.phone ?? ''),
        TextCellValue(account.email ?? ''),
        TextCellValue(account.taxNumber ?? ''),
        TextCellValue(account.address ?? ''),
        DoubleCellValue(account.balanceCents / 100),
        DateTimeCellValue.fromDateTime(account.createdAt),
      ]);
    }
    _styleHeader(sheet, 0, 9);
    _styleMoneyColumn(sheet, 7, fromRow: 1, toRow: accounts.length);
    _styleDateTimeColumn(sheet, 8, fromRow: 1, toRow: accounts.length);
    _setWidths(sheet, [8, 28, 14, 18, 28, 16, 36, 18, 20]);
  }

  static void _buildTransactionsSheet(
    Sheet sheet,
    AccountingExportData data,
  ) {
    final accountById = {
      for (final account in data.accounts) account.id: account,
    };
    sheet.appendRow([
      TextCellValue('ID'),
      TextCellValue('Tarih'),
      TextCellValue('Tür'),
      TextCellValue('Cari'),
      TextCellValue('Kategori'),
      TextCellValue('Tutar'),
      TextCellValue('Durum'),
      TextCellValue('Not'),
      TextCellValue('Oluşturma Tarihi'),
    ]);
    for (final transaction in data.transactions) {
      sheet.appendRow([
        IntCellValue(transaction.id),
        DateTimeCellValue.fromDateTime(transaction.date),
        TextCellValue(_transactionType(transaction.type)),
        TextCellValue(accountById[transaction.accountId]?.name ?? ''),
        TextCellValue(transaction.category),
        DoubleCellValue(transaction.amountCents / 100),
        TextCellValue(_transactionStatus(transaction.status)),
        TextCellValue(transaction.note ?? ''),
        DateTimeCellValue.fromDateTime(transaction.createdAt),
      ]);
    }
    _styleHeader(sheet, 0, 9);
    _styleMoneyColumn(sheet, 5, fromRow: 1, toRow: data.transactions.length);
    _styleDateTimeColumn(
      sheet,
      1,
      fromRow: 1,
      toRow: data.transactions.length,
    );
    _styleDateTimeColumn(
      sheet,
      8,
      fromRow: 1,
      toRow: data.transactions.length,
    );
    _setWidths(sheet, [8, 20, 12, 28, 22, 18, 14, 36, 20]);
  }

  static void _buildInvoicesSheet(Sheet sheet, AccountingExportData data) {
    final accountById = {
      for (final account in data.accounts) account.id: account,
    };
    sheet.appendRow([
      TextCellValue('ID'),
      TextCellValue('Fatura No'),
      TextCellValue('Tarih'),
      TextCellValue('Vade Tarihi'),
      TextCellValue('Tür'),
      TextCellValue('Cari'),
      TextCellValue('Ara Toplam'),
      TextCellValue('KDV'),
      TextCellValue('Genel Toplam'),
      TextCellValue('Durum'),
      TextCellValue('Oluşturma Tarihi'),
    ]);
    for (final invoice in data.invoices) {
      sheet.appendRow([
        IntCellValue(invoice.id),
        TextCellValue(_invoiceNumber(invoice.id)),
        DateCellValue.fromDateTime(invoice.date),
        DateCellValue.fromDateTime(invoice.dueDate),
        TextCellValue(_invoiceType(invoice.type)),
        TextCellValue(accountById[invoice.accountId]?.name ?? ''),
        DoubleCellValue(invoice.subtotalCents / 100),
        DoubleCellValue(invoice.vatCents / 100),
        DoubleCellValue(invoice.totalCents / 100),
        TextCellValue(_invoiceStatus(invoice.status)),
        DateTimeCellValue.fromDateTime(invoice.createdAt),
      ]);
    }
    _styleHeader(sheet, 0, 11);
    for (final column in [6, 7, 8]) {
      _styleMoneyColumn(
        sheet,
        column,
        fromRow: 1,
        toRow: data.invoices.length,
      );
    }
    for (final column in [2, 3]) {
      _styleDateColumn(
        sheet,
        column,
        fromRow: 1,
        toRow: data.invoices.length,
      );
    }
    _styleDateTimeColumn(
      sheet,
      10,
      fromRow: 1,
      toRow: data.invoices.length,
    );
    _setWidths(sheet, [8, 16, 14, 14, 12, 28, 18, 18, 18, 14, 20]);
  }

  static void _buildInvoiceItemsSheet(
    Sheet sheet,
    AccountingExportData data,
  ) {
    final invoiceById = {
      for (final invoice in data.invoices) invoice.id: invoice,
    };
    final productById = {
      for (final product in data.products) product.id: product,
    };
    final accountById = {
      for (final account in data.accounts) account.id: account,
    };

    sheet.appendRow([
      TextCellValue('ID'),
      TextCellValue('Fatura No'),
      TextCellValue('Fatura Tarihi'),
      TextCellValue('Cari'),
      TextCellValue('Ürün / Hizmet'),
      TextCellValue('SKU'),
      TextCellValue('Miktar'),
      TextCellValue('Birim'),
      TextCellValue('Birim Fiyat'),
      TextCellValue('KDV Oranı'),
      TextCellValue('Satır Toplamı'),
    ]);

    for (final item in data.invoiceItems) {
      final invoice = invoiceById[item.invoiceId];
      final product = productById[item.productId];
      final account = invoice == null ? null : accountById[invoice.accountId];
      sheet.appendRow([
        IntCellValue(item.id),
        TextCellValue(_invoiceNumber(item.invoiceId)),
        TextCellValue(invoice == null ? '' : _date.format(invoice.date)),
        TextCellValue(account?.name ?? ''),
        TextCellValue(product?.name ?? ''),
        TextCellValue(product?.sku ?? ''),
        DoubleCellValue(item.quantity),
        TextCellValue(product?.unit ?? ''),
        DoubleCellValue(item.unitPriceCents / 100),
        DoubleCellValue(item.vatRateBps / 100),
        DoubleCellValue(item.lineTotalCents / 100),
      ]);
    }

    _styleHeader(sheet, 0, 11);
    for (final column in [8, 10]) {
      _styleMoneyColumn(
        sheet,
        column,
        fromRow: 1,
        toRow: data.invoiceItems.length,
      );
    }
    _stylePercentColumn(
      sheet,
      9,
      fromRow: 1,
      toRow: data.invoiceItems.length,
    );
    _setWidths(sheet, [8, 16, 16, 28, 30, 16, 12, 12, 18, 14, 18]);
  }

  static void _buildProductsSheet(Sheet sheet, List<Product> products) {
    sheet.appendRow([
      TextCellValue('ID'),
      TextCellValue('Ürün / Hizmet'),
      TextCellValue('SKU'),
      TextCellValue('Stok'),
      TextCellValue('Birim'),
      TextCellValue('Alış Fiyatı'),
      TextCellValue('Satış Fiyatı'),
      TextCellValue('Stok Değeri'),
      TextCellValue('Düşük Stok Limiti'),
      TextCellValue('Stok Durumu'),
      TextCellValue('Oluşturma Tarihi'),
    ]);
    for (final product in products) {
      sheet.appendRow([
        IntCellValue(product.id),
        TextCellValue(product.name),
        TextCellValue(product.sku ?? ''),
        DoubleCellValue(product.stockQuantity),
        TextCellValue(product.unit),
        DoubleCellValue(product.purchasePriceCents / 100),
        DoubleCellValue(product.salePriceCents / 100),
        DoubleCellValue(
          product.stockQuantity * product.salePriceCents / 100,
        ),
        DoubleCellValue(product.lowStockLimit),
        TextCellValue(
          product.stockQuantity <= product.lowStockLimit ? 'Düşük' : 'Normal',
        ),
        DateTimeCellValue.fromDateTime(product.createdAt),
      ]);
    }
    _styleHeader(sheet, 0, 11);
    for (final column in [5, 6, 7]) {
      _styleMoneyColumn(sheet, column, fromRow: 1, toRow: products.length);
    }
    _styleDateTimeColumn(sheet, 10, fromRow: 1, toRow: products.length);
    _setWidths(sheet, [8, 30, 16, 12, 12, 18, 18, 18, 16, 14, 20]);
  }

  static void _styleTitle(Sheet sheet, int row, int columnCount) {
    for (var column = 0; column < columnCount; column++) {
      sheet
          .cell(CellIndex.indexByColumnRow(columnIndex: column, rowIndex: row))
          .cellStyle = CellStyle(
        bold: true,
        fontSize: 16,
        fontColorHex: ExcelColor.white,
        backgroundColorHex: ExcelColor.fromHexString('#0B1220'),
        verticalAlign: VerticalAlign.Center,
      );
    }
  }

  static void _styleHeader(Sheet sheet, int row, int columnCount) {
    final border = Border(
      borderStyle: BorderStyle.Thin,
      borderColorHex: ExcelColor.fromHexString('#2A3A55'),
    );
    for (var column = 0; column < columnCount; column++) {
      sheet
          .cell(CellIndex.indexByColumnRow(columnIndex: column, rowIndex: row))
          .cellStyle = CellStyle(
        bold: true,
        fontColorHex: ExcelColor.white,
        backgroundColorHex: ExcelColor.fromHexString('#17243B'),
        horizontalAlign: HorizontalAlign.Center,
        verticalAlign: VerticalAlign.Center,
        textWrapping: TextWrapping.WrapText,
        leftBorder: border,
        rightBorder: border,
        topBorder: border,
        bottomBorder: border,
      );
    }
  }

  static void _styleMoneyColumn(
    Sheet sheet,
    int column, {
    required int fromRow,
    required int toRow,
  }) {
    if (toRow < fromRow) return;
    for (var row = fromRow; row <= toRow; row++) {
      final cell = sheet.cell(
        CellIndex.indexByColumnRow(columnIndex: column, rowIndex: row),
      );
      cell.cellStyle = CellStyle(
        numberFormat: const CustomNumericNumFormat(
          formatCode: '"₺" #,##0.00;[Red]-"₺" #,##0.00',
        ),
        horizontalAlign: HorizontalAlign.Right,
      );
    }
  }

  static void _styleDateColumn(
    Sheet sheet,
    int column, {
    required int fromRow,
    required int toRow,
  }) {
    if (toRow < fromRow) return;
    for (var row = fromRow; row <= toRow; row++) {
      final cell = sheet.cell(
        CellIndex.indexByColumnRow(columnIndex: column, rowIndex: row),
      );
      cell.cellStyle = CellStyle(
        numberFormat: const CustomDateTimeNumFormat(
          formatCode: 'dd.mm.yyyy',
        ),
        horizontalAlign: HorizontalAlign.Center,
      );
    }
  }

  static void _styleDateTimeColumn(
    Sheet sheet,
    int column, {
    required int fromRow,
    required int toRow,
  }) {
    if (toRow < fromRow) return;
    for (var row = fromRow; row <= toRow; row++) {
      final cell = sheet.cell(
        CellIndex.indexByColumnRow(columnIndex: column, rowIndex: row),
      );
      cell.cellStyle = CellStyle(
        numberFormat: const CustomDateTimeNumFormat(
          formatCode: 'dd.mm.yyyy hh:mm',
        ),
        horizontalAlign: HorizontalAlign.Center,
      );
    }
  }

  static void _stylePercentColumn(
    Sheet sheet,
    int column, {
    required int fromRow,
    required int toRow,
  }) {
    if (toRow < fromRow) return;
    for (var row = fromRow; row <= toRow; row++) {
      final cell = sheet.cell(
        CellIndex.indexByColumnRow(columnIndex: column, rowIndex: row),
      );
      cell.cellStyle = CellStyle(
        numberFormat: const CustomNumericNumFormat(formatCode: '0.00"%"'),
        horizontalAlign: HorizontalAlign.Right,
      );
    }
  }

  static void _setWidths(Sheet sheet, List<double> widths) {
    for (var index = 0; index < widths.length; index++) {
      sheet.setColumnWidth(index, widths[index]);
    }
  }

  static pw.Widget _pdfMetricRow(
    _PdfFonts fonts, {
    required String leftTitle,
    required String leftValue,
    required String rightTitle,
    required String rightValue,
  }) {
    return pw.Row(
      children: [
        pw.Expanded(child: _pdfMetric(fonts, leftTitle, leftValue)),
        pw.SizedBox(width: 8),
        pw.Expanded(child: _pdfMetric(fonts, rightTitle, rightValue)),
      ],
    );
  }

  static pw.Widget _pdfMetric(
    _PdfFonts fonts,
    String title,
    String value,
  ) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        color: const PdfColor.fromInt(0xfff3f6fa),
        borderRadius: pw.BorderRadius.circular(6),
        border: pw.Border.all(color: const PdfColor.fromInt(0xffd9e2ef)),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            fonts.text(title),
            style: const pw.TextStyle(
              fontSize: 9,
              color: PdfColor.fromInt(0xff52637a),
            ),
          ),
          pw.SizedBox(height: 5),
          pw.Text(
            fonts.text(value),
            style: pw.TextStyle(
              font: fonts.bold,
              fontSize: 15,
              color: const PdfColor.fromInt(0xff0b1220),
            ),
          ),
        ],
      ),
    );
  }

  static pw.Widget _pdfSectionTitle(_PdfFonts fonts, String title) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 7),
      child: pw.Text(
        fonts.text(title),
        style: pw.TextStyle(
          font: fonts.bold,
          fontSize: 14,
          color: const PdfColor.fromInt(0xff0b1220),
        ),
      ),
    );
  }

  static pw.Widget _pdfTable(
    _PdfFonts fonts, {
    required List<String> headers,
    required List<List<String>> rows,
    required List<double> columnWidths,
  }) {
    if (rows.isEmpty) {
      return pw.Container(
        width: double.infinity,
        padding: const pw.EdgeInsets.all(12),
        decoration: pw.BoxDecoration(
          color: const PdfColor.fromInt(0xfff7f9fc),
          borderRadius: pw.BorderRadius.circular(5),
          border: pw.Border.all(color: const PdfColor.fromInt(0xffd9e2ef)),
        ),
        child: pw.Text(
          fonts.text('Bu bölüm için kayıt bulunmuyor.'),
          style: const pw.TextStyle(
            fontSize: 9,
            color: PdfColor.fromInt(0xff52637a),
          ),
        ),
      );
    }
    final widths = <int, pw.TableColumnWidth>{
      for (var i = 0; i < columnWidths.length; i++)
        i: pw.FixedColumnWidth(columnWidths[i]),
    };
    return pw.Table(
      columnWidths: widths,
      border: pw.TableBorder.all(
        color: const PdfColor.fromInt(0xffd9e2ef),
        width: .6,
      ),
      children: [
        pw.TableRow(
          decoration: const pw.BoxDecoration(
            color: PdfColor.fromInt(0xff17243b),
          ),
          children: [
            for (final header in headers)
              _pdfCell(
                fonts,
                header,
                bold: true,
                textColor: const PdfColor.fromInt(0xffffffff),
              ),
          ],
        ),
        for (var rowIndex = 0; rowIndex < rows.length; rowIndex++)
          pw.TableRow(
            decoration: rowIndex.isOdd
                ? const pw.BoxDecoration(
                    color: PdfColor.fromInt(0xfff7f9fc),
                  )
                : null,
            children: [
              for (final value in rows[rowIndex]) _pdfCell(fonts, value),
            ],
          ),
      ],
    );
  }

  static pw.Widget _pdfCell(
    _PdfFonts fonts,
    String text, {
    bool bold = false,
    PdfColor textColor = const PdfColor.fromInt(0xff0b1220),
  }) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 5, vertical: 6),
      child: pw.Text(
        fonts.text(text),
        maxLines: 3,
        style: pw.TextStyle(
          font: bold ? fonts.bold : fonts.regular,
          fontSize: 7.8,
          color: textColor,
        ),
      ),
    );
  }

  static Future<_PdfFonts> _loadPdfFonts() async {
    final regular = await _firstAvailableFont(const [
      '/system/fonts/Roboto-Regular.ttf',
      '/system/fonts/NotoSans-Regular.ttf',
      '/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',
      '/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',
      'C:\\Windows\\Fonts\\arial.ttf',
      '/System/Library/Fonts/Supplemental/Arial.ttf',
      '/Library/Fonts/Arial.ttf',
    ]);
    if (regular == null) {
      return _PdfFonts(
        regular: pw.Font.helvetica(),
        bold: pw.Font.helveticaBold(),
        asciiFallback: true,
      );
    }
    final bold = await _firstAvailableFont(const [
      '/system/fonts/Roboto-Bold.ttf',
      '/system/fonts/NotoSans-Bold.ttf',
      '/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',
      '/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',
      'C:\\Windows\\Fonts\\arialbd.ttf',
      '/System/Library/Fonts/Supplemental/Arial Bold.ttf',
      '/Library/Fonts/Arial Bold.ttf',
    ]);
    return _PdfFonts(
      regular: regular,
      bold: bold ?? regular,
      asciiFallback: false,
    );
  }

  static Future<pw.Font?> _firstAvailableFont(List<String> paths) async {
    for (final path in paths) {
      try {
        final file = File(path);
        if (!await file.exists()) continue;
        final bytes = await file.readAsBytes();
        return pw.Font.ttf(ByteData.sublistView(bytes));
      } catch (_) {
        // Bir font okunamazsa sonraki sistem fontuna geç.
      }
    }
    return null;
  }

  static String _accountType(String type) => switch (type) {
    'customer' => 'Müşteri',
    'supplier' => 'Tedarikçi',
    _ => type,
  };

  static String _transactionType(String type) => switch (type) {
    'income' => 'Gelir',
    'expense' => 'Gider',
    _ => type,
  };

  static String _transactionStatus(String status) => switch (status) {
    'paid' => 'Ödendi',
    'pending' => 'Bekliyor',
    _ => status,
  };

  static String _invoiceType(String type) => switch (type) {
    'sale' => 'Satış',
    'purchase' => 'Alış',
    _ => type,
  };

  static String _invoiceStatus(String status) => switch (status) {
    'open' => 'Açık',
    'paid' => 'Ödendi',
    'overdue' => 'Gecikmiş',
    _ => status,
  };

  static String _invoiceNumber(int id) => 'HSP-${id.toString().padLeft(6, '0')}';

  static String _quantity(double value) {
    if (value == value.roundToDouble()) return value.toInt().toString();
    return value.toStringAsFixed(2).replaceAll('.', ',');
  }
}

class _PdfFonts {
  const _PdfFonts({
    required this.regular,
    required this.bold,
    required this.asciiFallback,
  });

  final pw.Font regular;
  final pw.Font bold;
  final bool asciiFallback;

  String text(String value) => asciiFallback ? _toAscii(value) : value;

  static String _toAscii(String value) {
    const replacements = <String, String>{
      'ç': 'c',
      'Ç': 'C',
      'ğ': 'g',
      'Ğ': 'G',
      'ı': 'i',
      'İ': 'I',
      'ö': 'o',
      'Ö': 'O',
      'ş': 's',
      'Ş': 'S',
      'ü': 'u',
      'Ü': 'U',
      '₺': 'TRY ',
      '−': '-',
      '–': '-',
      '—': '-',
      '’': "'",
    };
    var result = value;
    for (final entry in replacements.entries) {
      result = result.replaceAll(entry.key, entry.value);
    }
    return result.replaceAll(RegExp(r'[^\x20-\x7E]'), '?');
  }
}
