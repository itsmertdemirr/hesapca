import 'package:hesapca/src/app/app_theme.dart';
import 'package:hesapca/src/app/design_tokens.dart';
import 'package:hesapca/src/core/money.dart';
import 'package:hesapca/src/data/app_database.dart';
import 'package:hesapca/src/shared/cards.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

enum ReportPeriod {
  thisMonth('Bu ay', 30),
  lastMonth('Geçen ay', 30),
  lastThreeMonths('Son 3 ay', 90);

  const ReportPeriod(this.label, this.days);

  final String label;
  final int days;
}


class ReportPeriodBounds {
  const ReportPeriodBounds({required this.start, required this.end});

  final DateTime start;
  final DateTime end;
}

ReportPeriodBounds reportPeriodBounds(
  ReportPeriod period, {
  DateTime? referenceDate,
}) {
  final now = referenceDate ?? DateTime.now();
  final start = switch (period) {
    ReportPeriod.thisMonth => DateTime(now.year, now.month),
    ReportPeriod.lastMonth => DateTime(now.year, now.month - 1),
    ReportPeriod.lastThreeMonths => now.subtract(const Duration(days: 90)),
  };
  final end = switch (period) {
    ReportPeriod.thisMonth => DateTime(now.year, now.month + 1),
    ReportPeriod.lastMonth => DateTime(now.year, now.month),
    ReportPeriod.lastThreeMonths => now.add(const Duration(days: 1)),
  };
  return ReportPeriodBounds(start: start, end: end);
}

class PeriodSummary {
  const PeriodSummary({
    required this.incomeCents,
    required this.expenseCents,
    required this.previousIncomeCents,
    required this.previousExpenseCents,
  });

  final int incomeCents;
  final int expenseCents;
  final int previousIncomeCents;
  final int previousExpenseCents;

  int get netCents => incomeCents - expenseCents;

  int get previousNetCents => previousIncomeCents - previousExpenseCents;
}

PeriodSummary summarizePeriod(
  List<LedgerTransaction> transactions,
  ReportPeriod period,
) {
  final bounds = reportPeriodBounds(period);
  final currentStart = bounds.start;
  final currentEnd = bounds.end;
  final previousStart = currentStart.subtract(
    Duration(days: currentEnd.difference(currentStart).inDays),
  );
  final previousEnd = currentStart;

  int sum(String type, DateTime start, DateTime end) => transactions
      .where(
        (t) =>
            t.type == type && !t.date.isBefore(start) && t.date.isBefore(end),
      )
      .fold(0, (sum, t) => sum + t.amountCents);

  return PeriodSummary(
    incomeCents: sum('income', currentStart, currentEnd),
    expenseCents: sum('expense', currentStart, currentEnd),
    previousIncomeCents: sum('income', previousStart, previousEnd),
    previousExpenseCents: sum('expense', previousStart, previousEnd),
  );
}

String changeLabel(int current, int previous) {
  if (previous == 0 && current == 0) return '%0';
  if (previous == 0) return '+%100';
  final change = ((current - previous) / previous.abs() * 100).round();
  return '${change >= 0 ? '+' : '−'}%${change.abs()}';
}

class CashFlowTrendChart extends StatelessWidget {
  const CashFlowTrendChart({
    super.key,
    required this.transactions,
    required this.period,
    this.title = 'Gelir / gider trendi',
  });

  final List<LedgerTransaction> transactions;
  final ReportPeriod period;
  final String title;

  @override
  Widget build(BuildContext context) {
    final buckets = _buckets(transactions, period);
    final hasData = buckets.any((b) => b.incomeCents > 0 || b.expenseCents > 0);

    return SectionCard(
      child: Semantics(
        label:
            '$title. Yeşil seri gelirleri, kırmızı seri giderleri Türk lirası cinsinden gösterir.',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const _Legend(color: AppTheme.green, label: 'Gelir'),
                const _Legend(color: AppTheme.red, label: 'Gider'),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            if (!hasData)
              const EmptyState(
                title: 'Grafik için veri yok',
                icon: Icons.query_stats_rounded,
                description:
                    'Seçili döneme gelir veya gider ekleyince trend oluşur.',
              )
            else
              AspectRatio(
                aspectRatio: MediaQuery.sizeOf(context).width < 380
                    ? 1.25
                    : 1.7,
                child: BarChart(
                  BarChartData(
                    minY: 0,
                    gridData: FlGridData(
                      drawVerticalLine: false,
                      getDrawingHorizontalLine: (value) => FlLine(
                        color: AppTheme.line.withValues(alpha: .7),
                        strokeWidth: 1,
                      ),
                    ),
                    borderData: FlBorderData(show: false),
                    barTouchData: BarTouchData(
                      enabled: true,
                      touchTooltipData: BarTouchTooltipData(
                        getTooltipColor: (_) => AppTheme.panelSoft,
                        getTooltipItem: (group, groupIndex, rod, rodIndex) {
                          final bucket = buckets[group.x.toInt()];
                          final label = rodIndex == 0 ? 'Gelir' : 'Gider';
                          final value = rodIndex == 0
                              ? bucket.incomeCents
                              : bucket.expenseCents;
                          return BarTooltipItem(
                            '${bucket.label}\n$label: ${formatMoney(value)}',
                            const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                            ),
                          );
                        },
                      ),
                    ),
                    titlesData: FlTitlesData(
                      topTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      rightTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      leftTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 52,
                          getTitlesWidget: (value, meta) => Text(
                            formatCompactMoney((value * 100).round()),
                            style: const TextStyle(
                              color: AppTheme.textMuted,
                              fontSize: 11,
                            ),
                          ),
                        ),
                      ),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 30,
                          getTitlesWidget: (value, meta) {
                            final index = value.toInt();
                            if (index < 0 || index >= buckets.length) {
                              return const SizedBox.shrink();
                            }
                            return Padding(
                              padding: const EdgeInsets.only(
                                top: AppSpacing.xxs,
                              ),
                              child: Text(
                                buckets[index].label,
                                style: const TextStyle(
                                  color: AppTheme.textMuted,
                                  fontSize: 11,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    barGroups: [
                      for (var i = 0; i < buckets.length; i++)
                        BarChartGroupData(
                          x: i,
                          barsSpace: 4,
                          barRods: [
                            BarChartRodData(
                              toY: buckets[i].incomeCents / 100,
                              color: AppTheme.green,
                              width: 9,
                              borderRadius: BorderRadius.circular(3),
                            ),
                            BarChartRodData(
                              toY: buckets[i].expenseCents / 100,
                              color: AppTheme.red,
                              width: 9,
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class ReceivablePayableChart extends StatelessWidget {
  const ReceivablePayableChart({
    super.key,
    required this.receivablesCents,
    required this.payablesCents,
  });

  final int receivablesCents;
  final int payablesCents;

  @override
  Widget build(BuildContext context) {
    final maxValue = [
      receivablesCents,
      payablesCents,
      1,
    ].reduce((a, b) => a > b ? a : b);

    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Alacak / borç karşılaştırması',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: AppSpacing.md),
          _ComparisonBar(
            label: 'Alacak',
            value: receivablesCents,
            maxValue: maxValue,
            color: AppTheme.green,
            icon: Icons.add_rounded,
          ),
          const SizedBox(height: AppSpacing.sm),
          _ComparisonBar(
            label: 'Borç',
            value: payablesCents,
            maxValue: maxValue,
            color: AppTheme.red,
            icon: Icons.remove_rounded,
          ),
        ],
      ),
    );
  }
}

class AccountBalanceBars extends StatelessWidget {
  const AccountBalanceBars({super.key, required this.accounts});

  final List<Account> accounts;

  @override
  Widget build(BuildContext context) {
    final sorted = [...accounts]
      ..sort((a, b) => b.balanceCents.abs().compareTo(a.balanceCents.abs()));
    final top = sorted.take(5).toList();
    final maxValue = top.isEmpty
        ? 1
        : top.map((a) => a.balanceCents.abs()).reduce((a, b) => a > b ? a : b);

    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'En yüksek cari bakiyeler',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: AppSpacing.md),
          if (top.isEmpty)
            const EmptyState(
              title: 'Cari veri yok',
              icon: Icons.people_rounded,
              description:
                  'Cari eklediğinde alacak ve borç sıralaması burada görünür.',
            )
          else
            for (final account in top) ...[
              _ComparisonBar(
                label: account.name,
                value: account.balanceCents.abs(),
                maxValue: maxValue,
                color: account.balanceCents >= 0
                    ? AppTheme.green
                    : AppTheme.red,
                icon: account.balanceCents >= 0
                    ? Icons.add_rounded
                    : Icons.remove_rounded,
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
        ],
      ),
    );
  }
}

class _ComparisonBar extends StatelessWidget {
  const _ComparisonBar({
    required this.label,
    required this.value,
    required this.maxValue,
    required this.color,
    required this.icon,
  });

  final String label;
  final int value;
  final int maxValue;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final fraction = maxValue <= 0 ? 0.0 : value / maxValue;
    return Semantics(
      label: '$label ${formatMoney(value)}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: color),
              const SizedBox(width: AppSpacing.xxs),
              Expanded(child: Text(label, overflow: TextOverflow.ellipsis)),
              const SizedBox(width: AppSpacing.xs),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Text(
                    formatMoney(value),
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadii.sm),
            child: LinearProgressIndicator(
              value: fraction.clamp(0, 1),
              minHeight: 10,
              color: color,
              backgroundColor: AppTheme.line,
            ),
          ),
        ],
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: AppSpacing.xxs),
        Text(label, style: const TextStyle(color: AppTheme.textMuted)),
      ],
    );
  }
}

class _Bucket {
  const _Bucket({
    required this.label,
    required this.incomeCents,
    required this.expenseCents,
  });

  final String label;
  final int incomeCents;
  final int expenseCents;
}

List<_Bucket> _buckets(
  List<LedgerTransaction> transactions,
  ReportPeriod period,
) {
  final now = DateTime.now();
  final dayCount = period == ReportPeriod.lastThreeMonths ? 6 : 7;
  final bucketSize = period == ReportPeriod.lastThreeMonths ? 15 : 1;
  final start = now.subtract(Duration(days: (dayCount - 1) * bucketSize));

  return List.generate(dayCount, (index) {
    final bucketStart = DateTime(
      start.year,
      start.month,
      start.day + (index * bucketSize),
    );
    final bucketEnd = bucketStart.add(Duration(days: bucketSize));
    final items = transactions.where(
      (t) => !t.date.isBefore(bucketStart) && t.date.isBefore(bucketEnd),
    );
    final income = items
        .where((t) => t.type == 'income')
        .fold(0, (sum, t) => sum + t.amountCents);
    final expense = items
        .where((t) => t.type == 'expense')
        .fold(0, (sum, t) => sum + t.amountCents);
    return _Bucket(
      label: _formatBucketDate(bucketStart),
      incomeCents: income,
      expenseCents: expense,
    );
  });
}

String _formatBucketDate(DateTime date) {
  const months = [
    'Oca',
    'Şub',
    'Mar',
    'Nis',
    'May',
    'Haz',
    'Tem',
    'Ağu',
    'Eyl',
    'Eki',
    'Kas',
    'Ara',
  ];
  return '${date.day} ${months[date.month - 1]}';
}
