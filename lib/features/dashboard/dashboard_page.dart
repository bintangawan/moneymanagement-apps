import 'package:flutter/material.dart';

import 'package:kelola_uang/core/dates.dart';
import 'package:kelola_uang/core/formatting.dart';
import 'package:kelola_uang/data/ledger.dart';
import 'package:kelola_uang/features/transactions/transactions.dart';
import 'package:kelola_uang/shared/finance_widgets.dart';
import 'package:kelola_uang/shared/ui_actions.dart';

typedef DashboardData = ({
  int balance,
  int activeWallets,
  List<RowData> daily,
  List<RowData> categories,
});

class DashboardPage extends StatefulWidget {
  const DashboardPage(this.ledger, this.revision, this.changed, {super.key});
  final Ledger ledger;
  final int revision;
  final VoidCallback changed;
  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  int days = 7;
  late DateTimeRange range = makeRange();
  late Future<DashboardData> data = load();
  DateTimeRange makeRange() {
    final today = localDay(DateTime.now());
    return DateTimeRange(start: localDay(today, 1 - days), end: today);
  }

  Future<DashboardData> load() async {
    final start = range.start;
    final end = range.end;
    final result = await Future.wait([
      widget.ledger.wallets(),
      widget.ledger.totals(
        EntryFilter(start: start, end: end),
        group: TotalsGroup.day,
      ),
      widget.ledger.totals(
        EntryFilter(start: start, end: end, kind: 'expense'),
        group: TotalsGroup.category,
      ),
    ]);
    return (
      balance: balanceOf(result[0]),
      activeWallets: result[0].where(active).length,
      daily: result[1],
      categories: result[2],
    );
  }

  void refresh() => setState(() {
    range = makeRange();
    data = load();
  });

  @override
  void didUpdateWidget(covariant DashboardPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.revision != widget.revision) {
      range = makeRange();
      data = load();
    }
  }

  @override
  Widget build(BuildContext context) => QueryView(
    future: data,
    retry: refresh,
    content: (result) {
      final theme = Theme.of(context);
      final expense = result.categories.fold(
        0,
        (sum, row) => sum + (row['total'] as int),
      );
      return RefreshIndicator(
        onRefresh: () async {
          refresh();
          await data;
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            FinanceCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Total saldo saat ini',
                    style: theme.textTheme.titleSmall,
                  ),
                  const SizedBox(height: 8),
                  Money(
                    result.balance,
                    style: theme.textTheme.headlineLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Icon(
                        Icons.account_balance_wallet_outlined,
                        size: 18,
                        color: theme.colorScheme.primary,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text('${result.activeWallets} dompet aktif'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () async {
                if (await openPage<bool>(
                          context,
                          EntryForm(
                            widget.ledger,
                            onCategoriesChanged: widget.changed,
                          ),
                        ) ==
                        true &&
                    mounted) {
                  widget.changed();
                }
              },
              icon: const Icon(Icons.add),
              label: const Text('Catat transaksi'),
            ),
            const SizedBox(height: 24),
            SegmentedButton<int>(
              segments: const [
                ButtonSegment(value: 7, label: Text('7 hari')),
                ButtonSegment(value: 30, label: Text('30 hari')),
              ],
              selected: {days},
              onSelectionChanged: (value) {
                days = value.single;
                refresh();
              },
            ),
            const SizedBox(height: 8),
            Text(rangeLabel(context, range), style: theme.textTheme.bodySmall),
            const SizedBox(height: 12),
            TotalsPanel(result.daily, compact: true),
            const SizedBox(height: 12),
            FinanceCard(
              child: CashTrend(
                key: ValueKey((days, dateKey(range.end))),
                range: range,
                count: days,
                daily: result.daily,
              ),
            ),
            const SizedBox(height: 12),
            FinanceCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Pengeluaran per kategori',
                    style: theme.textTheme.titleMedium,
                  ),
                  if (result.categories.isEmpty)
                    const EmptyMessage(
                      'Belum ada pengeluaran pada periode ini',
                    ),
                  for (final row in result.categories) ...[
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(child: Text(row['name'] as String)),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Money(
                            row['total'] as int,
                            style: theme.textTheme.titleSmall,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    LinearProgressIndicator(
                      value: (row['total'] as int) / expense,
                      color: theme.colorScheme.tertiary,
                      semanticsLabel: row['name'] as String,
                    ),
                    Text(
                      '${((row['total'] as int) * 100 / expense).toStringAsFixed(1).replaceAll('.', ',')}%',
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      );
    },
  );
}

class CashTrend extends StatefulWidget {
  const CashTrend({
    super.key,
    required this.range,
    required this.count,
    required this.daily,
  });
  final DateTimeRange range;
  final int count;
  final List<RowData> daily;
  @override
  State<CashTrend> createState() => _CashTrendState();
}

class _CashTrendState extends State<CashTrend> {
  late int selected = widget.count - 1;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final sums = {
      for (final row in widget.daily)
        (row['bucket'], row['kind']): row['total'] as int,
    };
    final peak = sums.values.fold(1, (max, value) => value > max ? value : max);
    String day(int index) => dateKey(localDay(widget.range.start, index));
    (int, int) values(int index) =>
        (sums[(day(index), 'income')] ?? 0, sums[(day(index), 'expense')] ?? 0);
    final date = readableDate(context, day(selected));
    final (income, expense) = values(selected);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Tren arus kas harian',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 16,
          children: [
            Text('■ Pemasukan', style: TextStyle(color: colors.primary)),
            Text('■ Pengeluaran', style: TextStyle(color: colors.tertiary)),
          ],
        ),
        const SizedBox(height: 12),
        ExcludeSemantics(
          child: LayoutBuilder(
            builder: (context, constraints) {
              void select(double x) {
                final index = (x * widget.count / constraints.maxWidth)
                    .floor()
                    .clamp(0, widget.count - 1);
                setState(() => selected = index);
              }

              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapDown: (event) => select(event.localPosition.dx),
                onHorizontalDragUpdate: (event) =>
                    select(event.localPosition.dx),
                child: SizedBox(
                  height: 112,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      for (var index = 0; index < widget.count; index++)
                        Expanded(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: index == selected
                                  ? colors.surfaceContainerHighest
                                  : null,
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Expanded(
                                  child: Container(
                                    height: 104 * values(index).$1 / peak,
                                    color: colors.primary,
                                  ),
                                ),
                                Expanded(
                                  child: Container(
                                    height: 104 * values(index).$2 / peak,
                                    color: colors.tertiary,
                                  ),
                                ),
                                const SizedBox(width: 2),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final (index, alignment) in [
              (0, TextAlign.start),
              (widget.count ~/ 2, TextAlign.center),
              (widget.count - 1, TextAlign.end),
            ])
              Expanded(
                child: Text(
                  MaterialLocalizations.of(
                    context,
                  ).formatShortMonthDay(localDay(widget.range.start, index)),
                  style: Theme.of(context).textTheme.bodySmall,
                  textAlign: alignment,
                ),
              ),
          ],
        ),
        Slider(
          value: selected.toDouble(),
          max: (widget.count - 1).toDouble(),
          divisions: widget.count - 1,
          label: date,
          semanticFormatterCallback: (value) =>
              readableDate(context, day(value.round())),
          onChanged: (value) => setState(() => selected = value.round()),
        ),
        Semantics(
          liveRegion: true,
          child: Text(
            '$date · Pemasukan ${rupiah(income)} · Pengeluaran ${rupiah(expense)}',
          ),
        ),
      ],
    );
  }
}
