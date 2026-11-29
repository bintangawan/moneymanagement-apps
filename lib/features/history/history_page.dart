import 'package:flutter/material.dart';

import 'package:kelola_uang/core/dates.dart';
import 'package:kelola_uang/core/formatting.dart';
import 'package:kelola_uang/data/ledger.dart';
import 'package:kelola_uang/features/history/history_range_sheet.dart';
import 'package:kelola_uang/features/transactions/transactions.dart';
import 'package:kelola_uang/shared/finance_widgets.dart';

typedef HistoryFilters = ({String? kind, int? wallet, int? category});

class HistoryPage extends StatefulWidget {
  const HistoryPage(this.ledger, this.revision, this.changed, {super.key});
  final Ledger ledger;
  final int revision;
  final VoidCallback changed;
  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  Period period = Period.month;
  DateTime anchor = DateTime.now();
  DateTimeRange? custom;
  HistoryFilters filters = (kind: null, wallet: null, category: null);
  int version = 0;
  late Future<List<RowData>> totals = load();
  DateTimeRange get range =>
      period == Period.custom ? custom! : reportRange(period, anchor);
  String get predicate => [
    'e.day BETWEEN ? AND ?',
    if (filters.kind != null) 'c.kind = ?',
    if (filters.wallet != null) 'e.wallet_id = ?',
    if (filters.category != null) 'e.category_id = ?',
  ].join(' AND ');
  List<Object?> get args => [
    dateKey(range.start),
    dateKey(range.end),
    ?filters.kind,
    ?filters.wallet,
    ?filters.category,
  ];

  Future<List<RowData>> load() => widget.ledger.totals(predicate, args);
  void changed(VoidCallback update) => setState(() {
    update();
    version++;
    totals = load();
  });

  @override
  void didUpdateWidget(covariant HistoryPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.revision != widget.revision) totals = load();
  }

  Future<void> choosePeriod(Period value) async {
    if (value == Period.custom) {
      final result = await showModalBottomSheet<DateTimeRange>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        builder: (_) => HistoryRangeSheet(custom ?? range),
      );
      if (result == null || !mounted) return;
      changed(() {
        custom = result;
        period = value;
      });
    } else {
      changed(() {
        period = value;
        anchor = DateTime.now();
      });
    }
  }

  DateTime shiftedAnchor(int direction) => switch (period) {
    Period.week => localDay(anchor, direction * 7),
    Period.month => DateTime(anchor.year, anchor.month + direction),
    Period.year => DateTime(anchor.year + direction),
    Period.custom => anchor,
  };

  VoidCallback? movePeriod(int direction) {
    final next = shiftedAnchor(direction);
    final nextRange = reportRange(period, next);
    if (nextRange.start.isBefore(firstReportDate) ||
        nextRange.end.isAfter(lastReportDate)) {
      return null;
    }
    return () => changed(() => anchor = next);
  }

  Future<void> chooseFilters() async {
    final result = await showModalBottomSheet<HistoryFilters>(
      context: context,
      isScrollControlled: true,
      builder: (_) => HistoryFilterSheet(widget.ledger, filters),
    );
    if (result != null && mounted) changed(() => filters = result);
  }

  @override
  Widget build(BuildContext context) {
    final count = [
      filters.kind,
      filters.wallet,
      filters.category,
    ].nonNulls.length;
    return EntryList(
      key: ValueKey((version, widget.revision)),
      ledger: widget.ledger,
      predicate: predicate,
      args: args,
      onChange: widget.changed,
      empty: count == 0
          ? 'Belum ada transaksi pada periode ini'
          : 'Tidak ada transaksi untuk filter ini',
      header: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 8,
            children: [
              for (final (value, label) in const [
                (Period.week, 'Minggu'),
                (Period.month, 'Bulan'),
                (Period.year, 'Tahun'),
                (Period.custom, 'Rentang'),
              ])
                ChoiceChip(
                  label: Text(label),
                  selected: period == value,
                  onSelected: (_) => choosePeriod(value),
                ),
            ],
          ),
          Row(
            children: [
              if (period != Period.custom)
                IconButton(
                  tooltip: 'Periode sebelumnya',
                  onPressed: movePeriod(-1),
                  icon: const Icon(Icons.chevron_left),
                ),
              Expanded(
                child: Text(
                  rangeLabel(context, range),
                  textAlign: TextAlign.center,
                ),
              ),
              if (period != Period.custom)
                IconButton(
                  tooltip: 'Periode berikutnya',
                  onPressed: movePeriod(1),
                  icon: const Icon(Icons.chevron_right),
                ),
            ],
          ),
          const SizedBox(height: 8),
          QueryView(
            future: totals,
            retry: () => changed(() {}),
            content: (rows) => TotalsPanel(rows, compact: true),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: chooseFilters,
            icon: const Icon(Icons.tune),
            label: Text(
              count == 0
                  ? 'Filter transaksi'
                  : 'Filter transaksi ($count aktif)',
            ),
          ),
        ],
      ),
    );
  }
}

class HistoryFilterSheet extends StatefulWidget {
  const HistoryFilterSheet(this.ledger, this.initial, {super.key});
  final Ledger ledger;
  final HistoryFilters initial;
  @override
  State<HistoryFilterSheet> createState() => _HistoryFilterSheetState();
}

class _HistoryFilterSheetState extends State<HistoryFilterSheet> {
  late String? kind = widget.initial.kind;
  late int? wallet = widget.initial.wallet;
  late int? category = widget.initial.category;
  late Future<List<List<RowData>>> data = read();
  Future<List<List<RowData>>> read() =>
      Future.wait([widget.ledger.wallets(), widget.ledger.categories()]);

  @override
  Widget build(BuildContext context) => SafeArea(
    child: QueryView(
      future: data,
      retry: () => setState(() => data = read()),
      content: (sets) => SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Filter transaksi',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              key: ValueKey(kind),
              initialValue: kind,
              decoration: const InputDecoration(labelText: 'Jenis'),
              items: const [
                DropdownMenuItem(value: null, child: Text('Semua jenis')),
                DropdownMenuItem(value: 'income', child: Text('Pemasukan')),
                DropdownMenuItem(value: 'expense', child: Text('Pengeluaran')),
              ],
              onChanged: (value) => setState(() {
                kind = value;
                category = null;
              }),
            ),
            const SizedBox(height: 12),
            filterField(
              'Dompet',
              sets[0],
              wallet,
              (value) => setState(() => wallet = value),
            ),
            const SizedBox(height: 12),
            filterField(
              'Kategori',
              sets[1]
                  .where((row) => kind == null || row['kind'] == kind)
                  .toList(),
              category,
              (value) => setState(() => category = value),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => Navigator.pop(context, (
                kind: kind,
                wallet: wallet,
                category: category,
              )),
              child: const Text('Terapkan'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, (
                kind: null,
                wallet: null,
                category: null,
              )),
              child: const Text('Hapus semua filter'),
            ),
          ],
        ),
      ),
    ),
  );

  Widget filterField(
    String label,
    List<RowData> rows,
    int? value,
    ValueChanged<int?> change,
  ) => DropdownButtonFormField<int>(
    key: ValueKey((label, value)),
    isExpanded: true,
    initialValue: value,
    decoration: InputDecoration(labelText: label),
    items: [
      DropdownMenuItem(
        value: null,
        child: Text('Semua ${label.toLowerCase()}'),
      ),
      for (final row in rows)
        DropdownMenuItem(
          value: row['id'] as int,
          child: Text(
            '${row['name']}${active(row) ? '' : ' (arsip)'}',
            overflow: TextOverflow.ellipsis,
          ),
        ),
    ],
    onChanged: change,
  );
}
