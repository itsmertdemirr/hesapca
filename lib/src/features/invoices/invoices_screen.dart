import 'package:hesapca/src/app/app_theme.dart';
import 'package:hesapca/src/app/design_tokens.dart';
import 'package:hesapca/src/core/accounting_calculator.dart';
import 'package:hesapca/src/core/money.dart';
import 'package:hesapca/src/data/app_database.dart';
import 'package:hesapca/src/data/providers.dart';
import 'package:hesapca/src/data/repositories/accounting_repository.dart';
import 'package:hesapca/src/shared/app_scaffold.dart';
import 'package:hesapca/src/shared/async_value_ext.dart';
import 'package:hesapca/src/shared/cards.dart';
import 'package:hesapca/src/shared/forms.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class InvoicesScreen extends ConsumerWidget {
  const InvoicesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final invoices = ref.watch(invoicesProvider);
    final accounts = ref.watch(accountsProvider).dataOr([]);
    final products = ref.watch(productsProvider).dataOr([]);
    return AppScaffold(
      title: 'Faturalar',
      subtitle: 'Alış, satış, KDV ve vade takibi',
      action: FilledButton.icon(
        onPressed: accounts.isEmpty || products.isEmpty
            ? null
            : () => _showInvoiceDialog(context, ref, accounts, products),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Fatura'),
      ),
      child: invoices.when(
        data: (items) => items.isEmpty
            ? EmptyState(
                title: 'Fatura bulunmuyor',
                icon: Icons.receipt_long_rounded,
                description:
                    'Satış veya alış faturası ekleyerek cari ve stok bakiyelerini güncelleyebilirsin.',
                action: accounts.isEmpty || products.isEmpty
                    ? null
                    : FilledButton.icon(
                        onPressed: () => _showInvoiceDialog(
                          context,
                          ref,
                          accounts,
                          products,
                        ),
                        icon: const Icon(Icons.add_rounded),
                        label: const Text('Fatura ekle'),
                      ),
              )
            : Column(
                children: [
                  for (final invoice in items)
                    Card(
                      child: ListTile(
                        minTileHeight: AppSizing.touchTarget,
                        leading: CircleAvatar(
                          backgroundColor:
                              (invoice.type == 'sale'
                                      ? AppTheme.green
                                      : AppTheme.amber)
                                  .withValues(alpha: .14),
                          child: Icon(
                            invoice.type == 'sale'
                                ? Icons.outbox_rounded
                                : Icons.move_to_inbox_rounded,
                            color: invoice.type == 'sale'
                                ? AppTheme.green
                                : AppTheme.amber,
                          ),
                        ),
                        title: Text(
                          '${invoice.type == 'sale' ? 'Satış' : 'Alış'} #${invoice.id}',
                        ),
                        subtitle: Text(
                          'Tarih ${_formatDate(invoice.date)} • Vade ${_formatDate(invoice.dueDate)} • KDV ${formatMoney(invoice.vatCents)}',
                        ),
                        trailing: Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: AppSpacing.xs,
                          children: [
                            StatusPill(
                              label: invoice.status == 'open'
                                  ? 'Açık'
                                  : 'Kapalı',
                              color: invoice.status == 'open'
                                  ? AppTheme.amber
                                  : AppTheme.green,
                            ),
                            Text(
                              formatMoney(invoice.totalCents),
                              style: const TextStyle(
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            IconButton(
                              tooltip: 'Sil',
                              icon: const Icon(Icons.delete_outline_rounded),
                              onPressed: () =>
                                  _confirmDelete(context, ref, invoice),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => Text('Hata: $error'),
      ),
    );
  }
}

Future<void> _confirmDelete(
  BuildContext context,
  WidgetRef ref,
  Invoice invoice,
) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Fatura silinsin mi?'),
      content: Text('#${invoice.id} numaralı fatura silinecek.'),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Vazgeç'),
        ),
        FilledButton.icon(
          onPressed: () => Navigator.of(context).pop(true),
          icon: const Icon(Icons.delete_rounded),
          label: const Text('Sil'),
        ),
      ],
    ),
  );
  if (confirmed != true) return;
  try {
    await ref.read(accountingRepositoryProvider).deleteInvoice(invoice);
    if (context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Fatura #${invoice.id} silindi')));
    }
  } catch (error) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Fatura silinemedi: $error')),
      );
    }
  }
}

Future<void> _showInvoiceDialog(
  BuildContext context,
  WidgetRef ref,
  List<Account> accounts,
  List<Product> products,
) async {
  if (accounts.isEmpty || products.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Fatura için önce en az bir cari ve ürün ekleyin.'),
      ),
    );
    return;
  }

  final formKey = GlobalKey<FormState>();
  var type = 'sale';
  var status = 'open';
  var account = accounts.first;
  var product = products.first;
  final invoiceDate = DateTime.now();
  var dueDate = invoiceDate.add(const Duration(days: 14));
  var saving = false;
  final quantity = TextEditingController(text: '1');
  final price = TextEditingController(
    text: centsToInput(products.first.salePriceCents),
  );
  final discount = TextEditingController(text: '0');
  final vat = TextEditingController(text: '20');

  try {
    await showAppFormDialog<void>(
      context: context,
      title: 'Fatura oluştur',
      barrierDismissible: false,
      child: StatefulBuilder(
        builder: (dialogContext, setDialogState) {
          final qty =
              double.tryParse(quantity.text.replaceAll(',', '.')) ?? 0;
          final vatBps =
              ((double.tryParse(vat.text.replaceAll(',', '.')) ?? 0) * 100)
                  .round();
          final discountBps =
              ((double.tryParse(discount.text.replaceAll(',', '.')) ?? 0) *
                      100)
                  .round();
          final totals = calculateInvoiceTotals([
            InvoiceLineInput(
              quantity: qty,
              unitPriceCents: parseMoneyToCents(price.text),
              vatRateBps: vatBps,
              discountBps: discountBps,
            ),
          ]);

          Widget quantityAndUnitFields(
            BuildContext _,
            BoxConstraints constraints,
          ) {
            final quantityField = AppTextFormField(
              controller: quantity,
              label: 'Miktar *',
              enabled: !saving,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: decimalFormatters,
              textInputAction: TextInputAction.next,
              onChanged: (_) => setDialogState(() {}),
              validator: (value) {
                final validation = validateDecimal(
                  value,
                  fieldName: 'Miktar',
                  required: true,
                  min: 0.001,
                );
                if (validation != null) return validation;
                final entered = double.parse(
                  value!.replaceAll(',', '.'),
                );
                if (type == 'sale' && entered > product.stockQuantity) {
                  return 'Yetersiz stok: ${product.stockQuantity.toStringAsFixed(3)} ${product.unit}';
                }
                return null;
              },
            );
            final unitField = InputDecorator(
              decoration: fieldDecoration('Birim'),
              child: Text(
                product.unit,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            );
            if (constraints.maxWidth < 360) {
              return Column(
                children: [
                  quantityField,
                  const SizedBox(height: AppSpacing.sm),
                  unitField,
                ],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: quantityField),
                const SizedBox(width: AppSpacing.sm),
                Expanded(child: unitField),
              ],
            );
          }

          Widget percentageFields(
            BuildContext _,
            BoxConstraints constraints,
          ) {
            final discountField = AppTextFormField(
              controller: discount,
              label: 'İskonto (%)',
              enabled: !saving,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: percentageFormatters,
              textInputAction: TextInputAction.next,
              onChanged: (_) => setDialogState(() {}),
              validator: (value) => validatePercentage(
                value,
                fieldName: 'İskonto',
                max: 100,
              ),
            );
            final vatField = AppTextFormField(
              controller: vat,
              label: 'KDV oranı (%)',
              enabled: !saving,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: percentageFormatters,
              textInputAction: TextInputAction.done,
              onChanged: (_) => setDialogState(() {}),
              validator: (value) => validatePercentage(
                value,
                fieldName: 'KDV oranı',
                max: 100,
              ),
            );
            if (constraints.maxWidth < 360) {
              return Column(
                children: [
                  discountField,
                  const SizedBox(height: AppSpacing.sm),
                  vatField,
                ],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: discountField),
                const SizedBox(width: AppSpacing.sm),
                Expanded(child: vatField),
              ],
            );
          }

          return Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(
                        value: 'sale',
                        label: Text('Satış'),
                        icon: Icon(Icons.outbox_rounded),
                      ),
                      ButtonSegment(
                        value: 'purchase',
                        label: Text('Alış'),
                        icon: Icon(Icons.move_to_inbox_rounded),
                      ),
                    ],
                    selected: {type},
                    onSelectionChanged: saving
                        ? null
                        : (value) => setDialogState(() {
                            type = value.first;
                            price.text = centsToInput(
                              type == 'sale'
                                  ? product.salePriceCents
                                  : product.purchasePriceCents,
                            );
                            formKey.currentState?.validate();
                          }),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                DropdownButtonFormField<Account>(
                  initialValue: account,
                  isExpanded: true,
                  decoration: fieldDecoration('Cari *'),
                  items: [
                    for (final item in accounts)
                      DropdownMenuItem(
                        value: item,
                        child: Text(item.name, overflow: TextOverflow.ellipsis),
                      ),
                  ],
                  onChanged: saving
                      ? null
                      : (value) => setDialogState(() {
                          if (value != null) account = value;
                        }),
                  validator: (value) => value == null ? 'Cari gerekli.' : null,
                ),
                const SizedBox(height: AppSpacing.sm),
                DropdownButtonFormField<Product>(
                  initialValue: product,
                  isExpanded: true,
                  decoration: fieldDecoration('Ürün / hizmet *'),
                  items: [
                    for (final item in products)
                      DropdownMenuItem(
                        value: item,
                        child: Text(item.name, overflow: TextOverflow.ellipsis),
                      ),
                  ],
                  onChanged: saving
                      ? null
                      : (value) => setDialogState(() {
                          if (value == null) return;
                          product = value;
                          price.text = centsToInput(
                            type == 'sale'
                                ? product.salePriceCents
                                : product.purchasePriceCents,
                          );
                          formKey.currentState?.validate();
                        }),
                  validator: (value) =>
                      value == null ? 'Ürün / hizmet gerekli.' : null,
                ),
                const SizedBox(height: AppSpacing.sm),
                LayoutBuilder(builder: quantityAndUnitFields),
                const SizedBox(height: AppSpacing.sm),
                AppTextFormField(
                  controller: price,
                  label: 'Birim fiyat *',
                  enabled: !saving,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: positiveMoneyFormatters,
                  textInputAction: TextInputAction.next,
                  onChanged: (_) => setDialogState(() {}),
                  validator: (value) => validateMoney(
                    value,
                    fieldName: 'Birim fiyat',
                    required: true,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                LayoutBuilder(builder: percentageFields),
                const SizedBox(height: AppSpacing.sm),
                ListTile(
                  minTileHeight: AppSizing.touchTarget,
                  contentPadding: EdgeInsets.zero,
                  enabled: !saving,
                  leading: const Icon(Icons.event_rounded),
                  title: const Text('Vade tarihi'),
                  subtitle: Text(_formatDate(dueDate)),
                  trailing: const Icon(Icons.edit_calendar_rounded),
                  onTap: saving
                      ? null
                      : () async {
                          final picked = await showDatePicker(
                            context: dialogContext,
                            firstDate: invoiceDate,
                            lastDate: invoiceDate.add(
                              const Duration(days: 365 * 3),
                            ),
                            initialDate: dueDate,
                          );
                          if (picked != null && dialogContext.mounted) {
                            setDialogState(() => dueDate = picked);
                          }
                        },
                ),
                const SizedBox(height: AppSpacing.sm),
                SectionCard(
                  padding: AppSpacing.sm,
                  child: Column(
                    children: [
                      _totalRow('Ara toplam', totals.subtotalCents),
                      _totalRow('KDV', totals.vatCents),
                      const Divider(),
                      _totalRow('Genel toplam', totals.totalCents, bold: true),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                DropdownButtonFormField<String>(
                  initialValue: status,
                  decoration: fieldDecoration('Durum'),
                  items: const [
                    DropdownMenuItem(value: 'open', child: Text('Açık')),
                    DropdownMenuItem(value: 'closed', child: Text('Kapalı')),
                  ],
                  onChanged: saving
                      ? null
                      : (value) => setDialogState(
                          () => status = value ?? 'open',
                        ),
                ),
                const SizedBox(height: AppSpacing.md),
                DialogActions(
                  saving: saving,
                  saveLabel: 'Fatura oluştur',
                  onSave: () async {
                    if (saving ||
                        !(formKey.currentState?.validate() ?? false)) {
                      return;
                    }
                    FocusManager.instance.primaryFocus?.unfocus();
                    setDialogState(() => saving = true);
                    try {
                      await ref
                          .read(accountingRepositoryProvider)
                          .createInvoice(
                            type: type,
                            account: account,
                            date: invoiceDate,
                            dueDate: dueDate,
                            status: status,
                            items: [
                              InvoiceDraftItem(
                                product: product,
                                quantity: double.parse(
                                  quantity.text.replaceAll(',', '.'),
                                ),
                                unitPriceCents: parseMoneyToCents(price.text),
                                vatRateBps:
                                    ((double.tryParse(
                                                  vat.text.replaceAll(',', '.'),
                                                ) ??
                                                0) *
                                            100)
                                        .round(),
                                discountBps:
                                    ((double.tryParse(
                                                  discount.text.replaceAll(
                                                    ',',
                                                    '.',
                                                  ),
                                                ) ??
                                                0) *
                                            100)
                                        .round(),
                              ),
                            ],
                          );
                      if (!dialogContext.mounted) return;
                      Navigator.of(dialogContext).pop();
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Fatura oluşturuldu')),
                        );
                      }
                    } catch (error) {
                      if (!dialogContext.mounted) return;
                      setDialogState(() => saving = false);
                      ScaffoldMessenger.of(dialogContext).showSnackBar(
                        SnackBar(
                          content: Text('Fatura oluşturulamadı: $error'),
                        ),
                      );
                    }
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  } finally {
    quantity.dispose();
    price.dispose();
    discount.dispose();
    vat.dispose();
  }
}

Widget _totalRow(String label, int cents, {bool bold = false}) {
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxs),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label),
        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerRight,
            child: Text(
              formatMoney(cents),
              style: TextStyle(
                fontWeight: bold ? FontWeight.w900 : FontWeight.w700,
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

String _formatDate(DateTime date) {
  return '${date.day.toString().padLeft(2, '0')}.${date.month.toString().padLeft(2, '0')}.${date.year}';
}
