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

class InventoryScreen extends ConsumerStatefulWidget {
  const InventoryScreen({super.key});

  @override
  ConsumerState<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends ConsumerState<InventoryScreen> {
  final _search = TextEditingController();
  bool _lowOnly = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final products = ref.watch(productsProvider);
    return AppScaffold(
      title: 'Stok',
      subtitle: 'Ürünler, fiyatlar ve düşük stok uyarıları',
      action: FilledButton.icon(
        onPressed: () => _showProductDialog(context, ref),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Ürün'),
      ),
      child: products.when(
        data: (items) {
          final query = _search.text.trim().toLowerCase();
          final filtered = items.where((product) {
            final matchesSearch =
                query.isEmpty ||
                product.name.toLowerCase().contains(query) ||
                (product.sku ?? '').toLowerCase().contains(query);
            final matchesStock =
                !_lowOnly || product.stockQuantity <= product.lowStockLimit;
            return matchesSearch && matchesStock;
          }).toList();

          return Column(
            children: [
              SectionCard(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: _search,
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(
                        labelText: 'Ürün veya SKU ara',
                        prefixIcon: Icon(Icons.search_rounded),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: FilterChip(
                        avatar: const Icon(Icons.warning_amber_rounded),
                        label: const Text('Sadece düşük stok'),
                        selected: _lowOnly,
                        onSelected: (value) => setState(() => _lowOnly = value),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              if (filtered.isEmpty)
                EmptyState(
                  title: 'Ürün bulunmuyor',
                  icon: Icons.inventory_2_rounded,
                  description:
                      'Stok ve fiyat takibi için ürün veya hizmet ekleyebilirsin.',
                  action: FilledButton.icon(
                    onPressed: () => _showProductDialog(context, ref),
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('Ürün ekle'),
                  ),
                )
              else
                for (final product in filtered)
                  Card(
                    child: ListTile(
                      minTileHeight: AppSizing.touchTarget,
                      onTap: () => _showProductDialog(context, ref, product),
                      leading: CircleAvatar(
                        backgroundColor:
                            (product.stockQuantity <= product.lowStockLimit
                                    ? AppTheme.amber
                                    : AppTheme.blue)
                                .withValues(alpha: .14),
                        child: Icon(
                          Icons.inventory_2_rounded,
                          color: product.stockQuantity <= product.lowStockLimit
                              ? AppTheme.amber
                              : AppTheme.blue,
                        ),
                      ),
                      title: Text(product.name),
                      subtitle: Text(
                        '${product.sku ?? 'SKU yok'} • ${product.stockQuantity.toStringAsFixed(1)} ${product.unit} • Satış ${formatMoney(product.salePriceCents)}',
                      ),
                      trailing: Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          if (product.stockQuantity <= product.lowStockLimit)
                            const StatusPill(
                              label: 'Düşük',
                              color: AppTheme.amber,
                            ),
                          IconButton(
                            tooltip: 'Düzenle',
                            icon: const Icon(Icons.edit_rounded),
                            onPressed: () =>
                                _showProductDialog(context, ref, product),
                          ),
                          IconButton(
                            tooltip: 'Sil',
                            icon: const Icon(Icons.delete_outline_rounded),
                            onPressed: () =>
                                _confirmDeleteProduct(context, ref, product),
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

Future<void> _confirmDeleteProduct(
  BuildContext context,
  WidgetRef ref,
  Product product,
) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Ürün silinsin mi?'),
      content: Text('${product.name} kaydı silinecek.'),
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
    await ref.read(accountingRepositoryProvider).deleteProduct(product);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${product.name} silindi')),
      );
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

Future<void> _showProductDialog(
  BuildContext context,
  WidgetRef ref, [
  Product? product,
]) async {
  final formKey = GlobalKey<FormState>();
  final name = TextEditingController(text: product?.name);
  final sku = TextEditingController(text: product?.sku);
  final stock = TextEditingController(
    text: product?.stockQuantity.toString() ?? '0',
  );
  final unit = TextEditingController(text: product?.unit ?? 'adet');
  final purchase = TextEditingController(
    text: product == null ? '' : centsToInput(product.purchasePriceCents),
  );
  final sale = TextEditingController(
    text: product == null ? '' : centsToInput(product.salePriceCents),
  );
  final low = TextEditingController(
    text: product?.lowStockLimit.toString() ?? '5',
  );
  var saving = false;

  try {
    await showAppFormDialog<void>(
      context: context,
      title: product == null ? 'Ürün ekle' : 'Ürün düzenle',
      barrierDismissible: false,
      child: StatefulBuilder(
        builder: (dialogContext, setDialogState) => Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppTextFormField(
                controller: name,
                label: 'Ürün adı *',
                autofocus: product == null,
                enabled: !saving,
                textInputAction: TextInputAction.next,
                textCapitalization: TextCapitalization.words,
                validator: (value) =>
                    validateRequiredText(value, 'Ürün adı', min: 2),
              ),
              const SizedBox(height: AppSpacing.sm),
              AppTextFormField(
                controller: sku,
                label: 'SKU / Barkod',
                enabled: !saving,
                textInputAction: TextInputAction.next,
                textCapitalization: TextCapitalization.characters,
                maxLength: 40,
              ),
              const SizedBox(height: AppSpacing.sm),
              AppTextFormField(
                controller: stock,
                label: 'Stok miktarı *',
                enabled: !saving,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: decimalFormatters,
                textInputAction: TextInputAction.next,
                validator: (value) => validateDecimal(
                  value,
                  fieldName: 'Stok miktarı',
                  required: true,
                  min: 0,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              AppTextFormField(
                controller: unit,
                label: 'Birim *',
                enabled: !saving,
                textInputAction: TextInputAction.next,
                textCapitalization: TextCapitalization.words,
                validator: (value) => validateRequiredText(value, 'Birim'),
              ),
              const SizedBox(height: AppSpacing.sm),
              AppTextFormField(
                controller: purchase,
                label: 'Alış fiyatı',
                enabled: !saving,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: positiveMoneyFormatters,
                textInputAction: TextInputAction.next,
                validator: (value) => validateMoney(
                  value,
                  fieldName: 'Alış fiyatı',
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              AppTextFormField(
                controller: sale,
                label: 'Satış fiyatı',
                enabled: !saving,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: positiveMoneyFormatters,
                textInputAction: TextInputAction.next,
                validator: (value) => validateMoney(
                  value,
                  fieldName: 'Satış fiyatı',
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              AppTextFormField(
                controller: low,
                label: 'Düşük stok limiti *',
                enabled: !saving,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: decimalFormatters,
                textInputAction: TextInputAction.done,
                validator: (value) => validateDecimal(
                  value,
                  fieldName: 'Düşük stok limiti',
                  required: true,
                  min: 0,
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
                        .upsertProduct(
                          existing: product,
                          name: name.text.trim(),
                          sku: sku.text.trim().isEmpty ? null : sku.text.trim(),
                          stockQuantity:
                              double.parse(stock.text.replaceAll(',', '.')),
                          unit: unit.text.trim(),
                          purchasePriceCents: parseMoneyToCents(purchase.text),
                          salePriceCents: parseMoneyToCents(sale.text),
                          lowStockLimit:
                              double.parse(low.text.replaceAll(',', '.')),
                        );
                    if (!dialogContext.mounted) return;
                    Navigator.of(dialogContext).pop();
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            product == null
                                ? 'Ürün eklendi'
                                : 'Ürün güncellendi',
                          ),
                        ),
                      );
                    }
                  } catch (error) {
                    if (!dialogContext.mounted) return;
                    setDialogState(() => saving = false);
                    ScaffoldMessenger.of(dialogContext).showSnackBar(
                      SnackBar(content: Text('Ürün kaydedilemedi: $error')),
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
    name.dispose();
    sku.dispose();
    stock.dispose();
    unit.dispose();
    purchase.dispose();
    sale.dispose();
    low.dispose();
  }
}
