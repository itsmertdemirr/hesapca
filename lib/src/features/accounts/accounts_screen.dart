import 'package:hesapca/src/app/app_theme.dart';
import 'package:hesapca/src/app/design_tokens.dart';
import 'package:hesapca/src/core/money.dart';
import 'package:hesapca/src/data/app_database.dart';
import 'package:hesapca/src/data/providers.dart';
import 'package:hesapca/src/shared/app_scaffold.dart';
import 'package:hesapca/src/shared/cards.dart';
import 'package:hesapca/src/shared/forms.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class AccountsScreen extends ConsumerStatefulWidget {
  const AccountsScreen({super.key});

  @override
  ConsumerState<AccountsScreen> createState() => _AccountsScreenState();
}

class _AccountsScreenState extends ConsumerState<AccountsScreen> {
  final _search = TextEditingController();
  String _typeFilter = 'all';
  String _balanceFilter = 'all';
  bool _descending = true;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final accounts = ref.watch(accountsProvider);
    return AppScaffold(
      title: 'Cari hesaplar',
      subtitle: 'Müşteri ve tedarikçi bakiyeleri',
      action: FilledButton.icon(
        onPressed: () => _showAccountDialog(context, ref),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Cari'),
      ),
      child: accounts.when(
        data: (items) {
          final filtered = _filter(items);
          return Column(
            children: [
              _AccountFilters(
                search: _search,
                typeFilter: _typeFilter,
                balanceFilter: _balanceFilter,
                descending: _descending,
                onChanged: () => setState(() {}),
                onTypeChanged: (value) => setState(() => _typeFilter = value),
                onBalanceChanged: (value) =>
                    setState(() => _balanceFilter = value),
                onSortChanged: () => setState(() => _descending = !_descending),
              ),
              const SizedBox(height: AppSpacing.sm),
              if (filtered.isEmpty)
                EmptyState(
                  title: 'Cari hesap bulunmuyor',
                  icon: Icons.people_alt_rounded,
                  description:
                      'Müşteri veya tedarikçi ekleyerek bakiye takibine başlayabilirsin.',
                  action: FilledButton.icon(
                    onPressed: () => _showAccountDialog(context, ref),
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('Cari ekle'),
                  ),
                )
              else
                for (final account in filtered)
                  Card(
                    child: ListTile(
                      minTileHeight: AppSizing.touchTarget,
                      onTap: () => _showAccountDialog(context, ref, account),
                      leading: CircleAvatar(
                        backgroundColor:
                            (account.type == 'customer'
                                    ? AppTheme.blue
                                    : AppTheme.amber)
                                .withValues(alpha: .14),
                        child: Icon(
                          account.type == 'customer'
                              ? Icons.person_rounded
                              : Icons.local_shipping_rounded,
                          color: account.type == 'customer'
                              ? AppTheme.blue
                              : AppTheme.amber,
                        ),
                      ),
                      title: Text(account.name),
                      subtitle: Text(
                        account.type == 'customer' ? 'Müşteri' : 'Tedarikçi',
                      ),
                      trailing: Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            formatMoney(account.balanceCents),
                            style: TextStyle(
                              color: account.balanceCents >= 0
                                  ? AppTheme.green
                                  : AppTheme.red,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          IconButton(
                            tooltip: 'Düzenle',
                            icon: const Icon(Icons.edit_rounded),
                            onPressed: () =>
                                _showAccountDialog(context, ref, account),
                          ),
                          IconButton(
                            tooltip: 'Sil',
                            icon: const Icon(Icons.delete_outline_rounded),
                            onPressed: () =>
                                _confirmDelete(context, ref, account),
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

  List<Account> _filter(List<Account> items) {
    final query = _search.text.trim().toLowerCase();
    final filtered = items.where((account) {
      final matchesSearch =
          query.isEmpty || account.name.toLowerCase().contains(query);
      final matchesType = _typeFilter == 'all' || account.type == _typeFilter;
      final matchesBalance = switch (_balanceFilter) {
        'receivable' => account.balanceCents > 0,
        'payable' => account.balanceCents < 0,
        _ => true,
      };
      return matchesSearch && matchesType && matchesBalance;
    }).toList();
    filtered.sort(
      (a, b) => _descending
          ? b.balanceCents.compareTo(a.balanceCents)
          : a.balanceCents.compareTo(b.balanceCents),
    );
    return filtered;
  }
}

class _AccountFilters extends StatelessWidget {
  const _AccountFilters({
    required this.search,
    required this.typeFilter,
    required this.balanceFilter,
    required this.descending,
    required this.onChanged,
    required this.onTypeChanged,
    required this.onBalanceChanged,
    required this.onSortChanged,
  });

  final TextEditingController search;
  final String typeFilter;
  final String balanceFilter;
  final bool descending;
  final VoidCallback onChanged;
  final ValueChanged<String> onTypeChanged;
  final ValueChanged<String> onBalanceChanged;
  final VoidCallback onSortChanged;

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: search,
            onChanged: (_) => onChanged(),
            decoration: const InputDecoration(
              labelText: 'Cari ara',
              prefixIcon: Icon(Icons.search_rounded),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              FilterChip(
                label: const Text('Tümü'),
                selected: typeFilter == 'all',
                onSelected: (_) => onTypeChanged('all'),
              ),
              FilterChip(
                label: const Text('Müşteri'),
                selected: typeFilter == 'customer',
                onSelected: (_) => onTypeChanged('customer'),
              ),
              FilterChip(
                label: const Text('Tedarikçi'),
                selected: typeFilter == 'supplier',
                onSelected: (_) => onTypeChanged('supplier'),
              ),
              FilterChip(
                label: const Text('Alacak'),
                selected: balanceFilter == 'receivable',
                onSelected: (_) => onBalanceChanged('receivable'),
              ),
              FilterChip(
                label: const Text('Borç'),
                selected: balanceFilter == 'payable',
                onSelected: (_) => onBalanceChanged('payable'),
              ),
              ActionChip(
                avatar: Icon(
                  descending ? Icons.south_rounded : Icons.north_rounded,
                  size: 18,
                ),
                label: const Text('Bakiye sırala'),
                onPressed: onSortChanged,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

Future<void> _confirmDelete(
  BuildContext context,
  WidgetRef ref,
  Account account,
) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Cari silinsin mi?'),
      content: Text('${account.name} kaydı silinecek.'),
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
    await ref.read(accountingRepositoryProvider).deleteAccount(account);
    if (context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('${account.name} silindi')));
    }
  } catch (error) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error.toString().replaceFirst('Bad state: ', ''),
          ),
        ),
      );
    }
  }
}

Future<void> _showAccountDialog(
  BuildContext context,
  WidgetRef ref, [
  Account? account,
]) async {
  final formKey = GlobalKey<FormState>();
  final name = TextEditingController(text: account?.name);
  final phone = TextEditingController(text: account?.phone);
  final email = TextEditingController(text: account?.email);
  final tax = TextEditingController(text: account?.taxNumber);
  final address = TextEditingController(text: account?.address);
  final balance = TextEditingController(
    text: account == null ? '' : centsToInput(account.balanceCents),
  );
  var type = account?.type ?? 'customer';
  var saving = false;

  try {
    await showAppFormDialog<void>(
      context: context,
      title: account == null ? 'Cari ekle' : 'Cari düzenle',
      barrierDismissible: false,
      child: StatefulBuilder(
        builder: (dialogContext, setDialogState) => AutofillGroup(
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                LayoutBuilder(
                  builder: (context, constraints) {
                    if (constraints.maxWidth < 340) {
                      return DropdownButtonFormField<String>(
                        initialValue: type,
                        isExpanded: true,
                        decoration: fieldDecoration('Cari türü *'),
                        items: const [
                          DropdownMenuItem(
                            value: 'customer',
                            child: Text('Müşteri'),
                          ),
                          DropdownMenuItem(
                            value: 'supplier',
                            child: Text('Tedarikçi'),
                          ),
                        ],
                        onChanged: saving
                            ? null
                            : (value) => setDialogState(
                                () => type = value ?? 'customer',
                              ),
                      );
                    }
                    return SizedBox(
                      width: double.infinity,
                      child: SegmentedButton<String>(
                        segments: const [
                          ButtonSegment(
                            value: 'customer',
                            label: Text('Müşteri'),
                            icon: Icon(Icons.person_rounded),
                          ),
                          ButtonSegment(
                            value: 'supplier',
                            label: Text('Tedarikçi'),
                            icon: Icon(Icons.local_shipping_rounded),
                          ),
                        ],
                        selected: {type},
                        onSelectionChanged: saving
                            ? null
                            : (value) => setDialogState(
                                () => type = value.first,
                              ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: AppSpacing.sm),
                AppTextFormField(
                  controller: name,
                  label: 'Ünvan *',
                  autofocus: account == null,
                  enabled: !saving,
                  textInputAction: TextInputAction.next,
                  textCapitalization: TextCapitalization.words,
                  autofillHints: const [AutofillHints.organizationName],
                  validator: (value) =>
                      validateRequiredText(value, 'Ünvan', min: 2),
                ),
                const SizedBox(height: AppSpacing.sm),
                AppTextFormField(
                  controller: phone,
                  label: 'Telefon',
                  enabled: !saving,
                  keyboardType: TextInputType.phone,
                  inputFormatters: phoneFormatters,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.telephoneNumber],
                  validator: validateOptionalPhone,
                ),
                const SizedBox(height: AppSpacing.sm),
                AppTextFormField(
                  controller: email,
                  label: 'E-posta',
                  enabled: !saving,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.email],
                  autocorrect: false,
                  textCapitalization: TextCapitalization.none,
                  validator: validateOptionalEmail,
                ),
                const SizedBox(height: AppSpacing.sm),
                AppTextFormField(
                  controller: tax,
                  label: 'Vergi / T.C. no',
                  enabled: !saving,
                  keyboardType: TextInputType.number,
                  inputFormatters: taxNumberFormatters,
                  textInputAction: TextInputAction.next,
                  validator: validateOptionalTaxNumber,
                ),
                const SizedBox(height: AppSpacing.sm),
                AppTextFormField(
                  controller: address,
                  label: 'Adres',
                  enabled: !saving,
                  keyboardType: TextInputType.streetAddress,
                  textInputAction: TextInputAction.newline,
                  textCapitalization: TextCapitalization.sentences,
                  autofillHints: const [AutofillHints.fullStreetAddress],
                  minLines: 2,
                  maxLines: 3,
                ),
                const SizedBox(height: AppSpacing.sm),
                AppTextFormField(
                  controller: balance,
                  label: 'Açılış bakiyesi',
                  helperText: 'Alacak için pozitif, borç için negatif girin.',
                  enabled: !saving,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                    signed: true,
                  ),
                  inputFormatters: moneyFormatters,
                  textInputAction: TextInputAction.done,
                  validator: (value) => validateMoney(
                    value,
                    fieldName: 'Açılış bakiyesi',
                    allowNegative: true,
                  ),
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
                          .upsertAccount(
                            existing: account,
                            name: name.text.trim(),
                            type: type,
                            phone: phone.text.trim().isEmpty
                                ? null
                                : phone.text.trim(),
                            email: email.text.trim().isEmpty
                                ? null
                                : email.text.trim().toLowerCase(),
                            taxNumber: tax.text.trim().isEmpty
                                ? null
                                : tax.text.trim(),
                            address: address.text.trim().isEmpty
                                ? null
                                : address.text.trim(),
                            balanceCents: parseMoneyToCents(balance.text),
                          );
                      if (!dialogContext.mounted) return;
                      Navigator.of(dialogContext).pop();
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              account == null
                                  ? 'Cari eklendi'
                                  : 'Cari güncellendi',
                            ),
                          ),
                        );
                      }
                    } catch (error) {
                      if (!dialogContext.mounted) return;
                      setDialogState(() => saving = false);
                      ScaffoldMessenger.of(dialogContext).showSnackBar(
                        SnackBar(content: Text('Cari kaydedilemedi: $error')),
                      );
                    }
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  } finally {
    name.dispose();
    phone.dispose();
    email.dispose();
    tax.dispose();
    address.dispose();
    balance.dispose();
  }
}
