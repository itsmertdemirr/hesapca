import 'package:hesapca/src/app/app_theme.dart';
import 'package:hesapca/src/app/design_tokens.dart';
import 'package:hesapca/src/core/money.dart';
import 'package:hesapca/src/data/app_database.dart';
import 'package:hesapca/src/data/providers.dart';
import 'package:hesapca/src/shared/app_scaffold.dart';
import 'package:hesapca/src/shared/async_value_ext.dart';
import 'package:hesapca/src/shared/cards.dart';
import 'package:hesapca/src/shared/forms.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class TransactionsScreen extends ConsumerStatefulWidget {
  const TransactionsScreen({super.key});

  @override
  ConsumerState<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends ConsumerState<TransactionsScreen> {
  String _typeFilter = 'all';
  bool _newestFirst = true;

  @override
  Widget build(BuildContext context) {
    final transactions = ref.watch(transactionsProvider);
    final accounts = ref.watch(accountsProvider).dataOr([]);
    final accountMap = {for (final account in accounts) account.id: account};
    return AppScaffold(
      title: 'Gelir / Gider',
      subtitle: 'Tahsilat, ödeme ve günlük hareketler',
      action: FilledButton.icon(
        onPressed: () => _showTransactionDialog(context, ref, accounts),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Hareket'),
      ),
      child: transactions.when(
        data: (items) {
          final filtered =
              items
                  .where(
                    (item) => _typeFilter == 'all' || item.type == _typeFilter,
                  )
                  .toList()
                ..sort(
                  (a, b) => _newestFirst
                      ? b.date.compareTo(a.date)
                      : a.date.compareTo(b.date),
                );
          return Column(
            children: [
              SectionCard(
                child: Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  children: [
                    FilterChip(
                      label: const Text('Tümü'),
                      selected: _typeFilter == 'all',
                      onSelected: (_) => setState(() => _typeFilter = 'all'),
                    ),
                    FilterChip(
                      label: const Text('Gelir'),
                      selected: _typeFilter == 'income',
                      onSelected: (_) => setState(() => _typeFilter = 'income'),
                    ),
                    FilterChip(
                      label: const Text('Gider'),
                      selected: _typeFilter == 'expense',
                      onSelected: (_) =>
                          setState(() => _typeFilter = 'expense'),
                    ),
                    ActionChip(
                      avatar: Icon(
                        _newestFirst
                            ? Icons.south_rounded
                            : Icons.north_rounded,
                        size: 18,
                      ),
                      label: const Text('Tarihe göre sırala'),
                      onPressed: () =>
                          setState(() => _newestFirst = !_newestFirst),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              if (filtered.isEmpty)
                EmptyState(
                  title: 'Hareket bulunmuyor',
                  icon: Icons.swap_vert_rounded,
                  description:
                      'Gelir veya gider eklediğinde nakit akışı burada görünür.',
                  action: FilledButton.icon(
                    onPressed: () =>
                        _showTransactionDialog(context, ref, accounts),
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('Hareket ekle'),
                  ),
                )
              else
                for (final transaction in filtered)
                  Card(
                    child: ListTile(
                      minTileHeight: AppSizing.touchTarget,
                      leading: CircleAvatar(
                        backgroundColor:
                            (transaction.type == 'income'
                                    ? AppTheme.green
                                    : AppTheme.red)
                                .withValues(alpha: .14),
                        child: Icon(
                          transaction.type == 'income'
                              ? Icons.add_rounded
                              : Icons.remove_rounded,
                          color: transaction.type == 'income'
                              ? AppTheme.green
                              : AppTheme.red,
                        ),
                      ),
                      title: Text(transaction.category),
                      subtitle: Text(
                        '${_formatDate(transaction.date)} • ${accountMap[transaction.accountId]?.name ?? 'Cari yok'} • ${transaction.status == 'paid' ? 'Ödendi' : 'Açık'}',
                      ),
                      trailing: Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            formatMoney(
                              transaction.type == 'expense'
                                  ? -transaction.amountCents
                                  : transaction.amountCents,
                            ),
                            style: TextStyle(
                              color: transaction.type == 'income'
                                  ? AppTheme.green
                                  : AppTheme.red,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          IconButton(
                            tooltip: 'Düzenle',
                            icon: const Icon(Icons.edit_rounded),
                            onPressed: () => _showTransactionDialog(
                              context,
                              ref,
                              accounts,
                              transaction,
                            ),
                          ),
                          IconButton(
                            tooltip: 'Sil',
                            icon: const Icon(Icons.delete_outline_rounded),
                            onPressed: () => _confirmDeleteTransaction(
                              context,
                              ref,
                              transaction,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => Text('Hata: $error'),
      ),
    );
  }
}

Future<void> _confirmDeleteTransaction(
  BuildContext context,
  WidgetRef ref,
  LedgerTransaction transaction,
) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Hareket silinsin mi?'),
      content: Text(
        '${transaction.category} kaydı ve bağlı cari bakiye etkisi geri alınacak.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: const Text('Vazgeç'),
        ),
        FilledButton.icon(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          icon: const Icon(Icons.delete_rounded),
          label: const Text('Sil'),
        ),
      ],
    ),
  );
  if (confirmed != true) return;

  try {
    await ref
        .read(accountingRepositoryProvider)
        .deleteTransaction(transaction);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Hareket silindi')),
      );
    }
  } catch (error) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Hareket silinemedi: $error')),
      );
    }
  }
}

Future<void> _showTransactionDialog(
  BuildContext context,
  WidgetRef ref,
  List<Account> accounts, [
  LedgerTransaction? transaction,
]) async {
  final formKey = GlobalKey<FormState>();
  var type = transaction?.type ?? 'income';
  var status = transaction?.status ?? 'paid';
  var date = transaction?.date ?? DateTime.now();
  var account = transaction?.accountId == null
      ? null
      : accounts.where((a) => a.id == transaction!.accountId).firstOrNull;
  var saving = false;
  final category = TextEditingController(
    text: transaction?.category ?? 'Satış',
  );
  final amount = TextEditingController(
    text: transaction == null ? '' : centsToInput(transaction.amountCents),
  );
  final note = TextEditingController(text: transaction?.note);

  try {
    await showAppFormDialog<void>(
      context: context,
      title: transaction == null ? 'Hareket ekle' : 'Hareket düzenle',
      barrierDismissible: false,
      child: StatefulBuilder(
        builder: (dialogContext, setDialogState) => Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: double.infinity,
                child: SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(
                      value: 'income',
                      label: Text('Gelir'),
                      icon: Icon(Icons.add_rounded),
                    ),
                    ButtonSegment(
                      value: 'expense',
                      label: Text('Gider'),
                      icon: Icon(Icons.remove_rounded),
                    ),
                  ],
                  selected: {type},
                  onSelectionChanged: saving
                      ? null
                      : (value) => setDialogState(() {
                          type = value.first;
                          if (transaction == null &&
                              (category.text == 'Satış' ||
                                  category.text == 'Gider')) {
                            category.text = type == 'income' ? 'Satış' : 'Gider';
                          }
                        }),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              DropdownButtonFormField<Account?>(
                initialValue: account,
                isExpanded: true,
                decoration: fieldDecoration('Cari hesap'),
                items: [
                  const DropdownMenuItem<Account?>(
                    value: null,
                    child: Text('Cari yok'),
                  ),
                  for (final item in accounts)
                    DropdownMenuItem(
                      value: item,
                      child: Text(item.name, overflow: TextOverflow.ellipsis),
                    ),
                ],
                onChanged: saving
                    ? null
                    : (value) => setDialogState(() => account = value),
              ),
              const SizedBox(height: AppSpacing.sm),
              AppTextFormField(
                controller: category,
                label: 'Kategori *',
                autofocus: transaction == null,
                enabled: !saving,
                textInputAction: TextInputAction.next,
                textCapitalization: TextCapitalization.words,
                validator: (value) =>
                    validateRequiredText(value, 'Kategori', min: 2),
              ),
              const SizedBox(height: AppSpacing.sm),
              AppTextFormField(
                controller: amount,
                label: 'Tutar *',
                enabled: !saving,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: positiveMoneyFormatters,
                textInputAction: TextInputAction.next,
                validator: (value) => validateMoney(
                  value,
                  fieldName: 'Tutar',
                  required: true,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              AppTextFormField(
                controller: note,
                label: 'Not',
                enabled: !saving,
                keyboardType: TextInputType.multiline,
                textInputAction: TextInputAction.newline,
                textCapitalization: TextCapitalization.sentences,
                minLines: 2,
                maxLines: 3,
              ),
              const SizedBox(height: AppSpacing.sm),
              ListTile(
                minTileHeight: AppSizing.touchTarget,
                contentPadding: EdgeInsets.zero,
                enabled: !saving,
                leading: const Icon(Icons.event_rounded),
                title: const Text('İşlem tarihi'),
                subtitle: Text(_formatDate(date)),
                trailing: const Icon(Icons.edit_calendar_rounded),
                onTap: saving
                    ? null
                    : () async {
                        final picked = await showDatePicker(
                          context: dialogContext,
                          firstDate: DateTime(2000),
                          lastDate: DateTime.now().add(
                            const Duration(days: 365 * 3),
                          ),
                          initialDate: date,
                        );
                        if (picked != null && dialogContext.mounted) {
                          setDialogState(() => date = picked);
                        }
                      },
              ),
              const SizedBox(height: AppSpacing.sm),
              DropdownButtonFormField<String>(
                initialValue: status,
                decoration: fieldDecoration('Durum'),
                items: const [
                  DropdownMenuItem(value: 'paid', child: Text('Ödendi')),
                  DropdownMenuItem(value: 'open', child: Text('Açık')),
                ],
                onChanged: saving
                    ? null
                    : (value) =>
                          setDialogState(() => status = value ?? 'paid'),
              ),
              const SizedBox(height: AppSpacing.md),
              DialogActions(
                saving: saving,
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
                        .upsertTransaction(
                          existing: transaction,
                          type: type,
                          account: account,
                          category: category.text.trim(),
                          amountCents: parseMoneyToCents(amount.text),
                          date: date,
                          note: note.text.trim().isEmpty
                              ? null
                              : note.text.trim(),
                          status: status,
                        );
                    if (!dialogContext.mounted) return;
                    Navigator.of(dialogContext).pop();
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            transaction == null
                                ? 'Hareket eklendi'
                                : 'Hareket güncellendi',
                          ),
                        ),
                      );
                    }
                  } catch (error) {
                    if (!dialogContext.mounted) return;
                    setDialogState(() => saving = false);
                    ScaffoldMessenger.of(dialogContext).showSnackBar(
                      SnackBar(content: Text('Hareket kaydedilemedi: $error')),
                    );
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  } finally {
    category.dispose();
    amount.dispose();
    note.dispose();
  }
}

extension _FirstOrNull<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}

String _formatDate(DateTime date) {
  return '${date.day.toString().padLeft(2, '0')}.${date.month.toString().padLeft(2, '0')}.${date.year}';
}
