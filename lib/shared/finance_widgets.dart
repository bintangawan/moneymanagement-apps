import 'package:flutter/material.dart';

import 'package:kelola_uang/core/formatting.dart';
import 'package:kelola_uang/data/ledger.dart';

class QueryView<T> extends StatelessWidget {
  const QueryView({
    super.key,
    required this.future,
    required this.content,
    required this.retry,
  });
  final Future<T> future;
  final Widget Function(T) content;
  final VoidCallback retry;

  @override
  Widget build(BuildContext context) => FutureBuilder<T>(
    future: future,
    builder: (_, snapshot) {
      if (snapshot.hasError) {
        return Center(
          child: TextButton(
            onPressed: retry,
            child: const Text('Gagal memuat. Coba lagi'),
          ),
        );
      }
      if (!snapshot.hasData) {
        return const Center(child: CircularProgressIndicator());
      }
      return content(snapshot.requireData);
    },
  );
}

class EmptyMessage extends StatelessWidget {
  const EmptyMessage(this.message, {super.key});
  final String message;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(24),
    child: Center(child: Text(message, textAlign: TextAlign.center)),
  );
}

class Money extends StatelessWidget {
  const Money(this.amount, {super.key, this.prefix = '', this.style});
  final int amount;
  final String prefix;
  final TextStyle? style;
  @override
  Widget build(BuildContext context) => Text(
    '$prefix${rupiah(amount)}',
    style: (style ?? DefaultTextStyle.of(context).style).copyWith(
      fontFeatures: const [FontFeature.tabularFigures()],
    ),
  );
}

class KindPicker extends StatelessWidget {
  const KindPicker(this.kind, this.change, {super.key});
  final String kind;
  final ValueChanged<String>? change;
  @override
  Widget build(BuildContext context) => SegmentedButton<String>(
    segments: const [
      ButtonSegment(value: 'income', label: Text('Pemasukan')),
      ButtonSegment(value: 'expense', label: Text('Pengeluaran')),
    ],
    selected: {kind},
    onSelectionChanged: change == null
        ? null
        : (value) => change!(value.single),
  );
}

class BalancePanel extends StatelessWidget {
  const BalancePanel(this.label, this.balance, {super.key});
  final String label;
  final int balance;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.colorScheme.primary,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: TextStyle(color: theme.colorScheme.onPrimary)),
            const SizedBox(height: 8),
            Money(
              balance,
              style: theme.textTheme.headlineLarge?.copyWith(
                color: theme.colorScheme.onPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class TotalsPanel extends StatelessWidget {
  const TotalsPanel(this.totals, {super.key});
  final List<RowData> totals;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    int sum(String kind) => totals
        .where((row) => row['kind'] == kind)
        .fold(0, (total, row) => total + (row['total'] as int));
    final income = sum('income');
    final expense = sum('expense');
    return Column(
      children: [
        amountLine('Pemasukan', income, colors.primary),
        amountLine('Pengeluaran', expense, colors.tertiary),
        const Divider(),
        amountLine('Selisih', income - expense, colors.onSurface),
      ],
    );
  }

  Widget amountLine(String label, int amount, Color color) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(child: Text(label)),
        const SizedBox(width: 8),
        Flexible(
          child: Money(
            amount,
            style: TextStyle(color: color, fontWeight: FontWeight.w700),
          ),
        ),
      ],
    ),
  );
}
