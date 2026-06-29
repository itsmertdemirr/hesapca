import 'package:hesapca/src/app/app_theme.dart';
import 'package:hesapca/src/app/design_tokens.dart';
import 'package:hesapca/src/core/money.dart';
import 'package:hesapca/src/data/providers.dart';
import 'package:hesapca/src/shared/app_scaffold.dart';
import 'package:hesapca/src/shared/async_value_ext.dart';
import 'package:hesapca/src/shared/cards.dart';
import 'package:hesapca/src/shared/financial_charts.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  ReportPeriod _period = ReportPeriod.thisMonth;

  @override
  Widget build(BuildContext context) {
    final accounts = ref.watch(accountsProvider).dataOr([]);
    final transactions = ref.watch(transactionsProvider).dataOr([]);
    final products = ref.watch(productsProvider).dataOr([]);
    final invoices = ref.watch(invoicesProvider).dataOr([]);
    final summary = summarizePeriod(transactions, _period);
    final receivables = accounts
        .where((a) => a.balanceCents > 0)
        .fold(0, (sum, a) => sum + a.balanceCents);
    final payables = accounts
        .where((a) => a.balanceCents < 0)
        .fold(0, (sum, a) => sum + a.balanceCents.abs());
    final openInvoices = invoices
        .where((i) => i.status == 'open')
        .fold(0, (sum, i) => sum + i.totalCents);
    final lowStock = products
        .where((p) => p.stockQuantity <= p.lowStockLimit)
        .length;

    return AppScaffold(
      title: 'Hesapça',
      subtitle: 'Bugünün finans özeti',
      action: _PeriodSelector(
        period: _period,
        onChanged: (value) => setState(() => _period = value),
      ),
      child: Column(
        children: [
          ResponsiveStatGrid(
            children: [
              StatCard(
                title: 'Toplam gelir',
                value: formatMoney(summary.incomeCents),
                icon: Icons.add_card_rounded,
                color: AppTheme.green,
                caption: _period.label,
                changeText: changeLabel(
                  summary.incomeCents,
                  summary.previousIncomeCents,
                ),
              ),
              StatCard(
                title: 'Toplam gider',
                value: formatMoney(summary.expenseCents),
                icon: Icons.payments_rounded,
                color: AppTheme.red,
                caption: 'Önceki dönemle karşılaştırmalı',
                changeText: changeLabel(
                  summary.expenseCents,
                  summary.previousExpenseCents,
                ),
              ),
              StatCard(
                title: 'Alacak',
                value: formatMoney(receivables),
                icon: Icons.account_balance_wallet_rounded,
                color: AppTheme.blue,
                caption: 'Açık fatura ${formatMoney(openInvoices)}',
              ),
              StatCard(
                title: 'Borç',
                value: formatMoney(payables),
                icon: Icons.warning_amber_rounded,
                color: AppTheme.amber,
                caption: '$lowStock düşük stok uyarısı',
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          CashFlowTrendChart(transactions: transactions, period: _period),
          const SizedBox(height: AppSpacing.sm),
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Son hareketler',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                if (transactions.isEmpty)
                  const EmptyState(
                    title: 'Henüz hareket yok',
                    icon: Icons.swap_vert_rounded,
                    description:
                        'Gelir veya gider eklediğinde son işlemler burada listelenir.',
                  )
                else
                  for (final item in transactions.take(5))
                    ListTile(
                      minTileHeight: AppSizing.touchTarget,
                      contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(
                        backgroundColor:
                            (item.type == 'income'
                                    ? AppTheme.green
                                    : AppTheme.red)
                                .withValues(alpha: .14),
                        child: Icon(
                          item.type == 'income'
                              ? Icons.add_rounded
                              : Icons.remove_rounded,
                          color: item.type == 'income'
                              ? AppTheme.green
                              : AppTheme.red,
                        ),
                      ),
                      title: Text(item.category),
                      subtitle: Text(item.note ?? 'Açıklama yok'),
                      trailing: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          formatMoney(
                            item.type == 'expense'
                                ? -item.amountCents
                                : item.amountCents,
                          ),
                          style: TextStyle(
                            color: item.type == 'income'
                                ? AppTheme.green
                                : AppTheme.red,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PeriodSelector extends StatelessWidget {
  const _PeriodSelector({required this.period, required this.onChanged});

  final ReportPeriod period;
  final ValueChanged<ReportPeriod> onChanged;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<ReportPeriod>(
      tooltip: 'Dönem seç',
      onSelected: onChanged,
      itemBuilder: (context) => [
        for (final value in ReportPeriod.values)
          PopupMenuItem(value: value, child: Text(value.label)),
      ],
      child: Chip(
        avatar: const Icon(Icons.date_range_rounded, size: 18),
        label: Text(period.label),
      ),
    );
  }
}
