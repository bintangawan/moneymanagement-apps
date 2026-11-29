import 'package:flutter/material.dart';

import 'package:kelola_uang/core/formatting.dart';
import 'package:kelola_uang/data/ledger.dart';

class FinanceCard extends StatelessWidget {
  const FinanceCard({
    super.key,
    required this.child,
    this.tinted = false,
    this.padding = const EdgeInsets.all(16),
  });
  final Widget child;
  final bool tinted;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: tinted ? colors.primaryContainer : colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: colors.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(padding: padding, child: child),
    );
  }
}

class FinanceIcon extends StatelessWidget {
  const FinanceIcon(this.icon, {super.key, this.expense = false});
  final IconData icon;
  final bool expense;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final foreground = expense ? colors.tertiary : colors.primary;
    return SizedBox.square(
      dimension: 40,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: expense
              ? Color.alphaBlend(
                  foreground.withValues(alpha: 0.13),
                  colors.surface,
                )
              : colors.primaryContainer,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, size: 20, color: foreground),
      ),
    );
  }
}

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
    return FinanceCard(
      tinted: true,
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.titleSmall?.copyWith(
              color: theme.colorScheme.onPrimaryContainer,
            ),
          ),
          const SizedBox(height: 8),
          Money(
            balance,
            style: theme.textTheme.headlineLarge?.copyWith(
              color: theme.colorScheme.onPrimaryContainer,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class TotalsPanel extends StatelessWidget {
  const TotalsPanel(this.totals, {super.key, this.compact = false});
  final List<RowData> totals;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    int sum(String kind) => totals
        .where((row) => row['kind'] == kind)
        .fold(0, (total, row) => total + (row['total'] as int));
    final income = sum('income');
    final expense = sum('expense');
    if (compact && MediaQuery.textScalerOf(context).scale(14) <= 18) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          compactTotal(
            context,
            'Pemasukan',
            income,
            colors.primary,
            Icons.south_west,
          ),
          const SizedBox(width: 6),
          compactTotal(
            context,
            'Pengeluaran',
            expense,
            colors.tertiary,
            Icons.north_east,
          ),
          const SizedBox(width: 6),
          compactTotal(
            context,
            'Selisih',
            income - expense,
            colors.onSurface,
            Icons.compare_arrows,
          ),
        ],
      );
    }
    return Column(
      children: [
        amountLine('Pemasukan', income, colors.primary),
        amountLine('Pengeluaran', expense, colors.tertiary),
        const Divider(),
        amountLine('Selisih', income - expense, colors.onSurface),
      ],
    );
  }

  Widget compactTotal(
    BuildContext context,
    String label,
    int amount,
    Color color,
    IconData icon,
  ) => Expanded(
    child: FinanceCard(
      padding: const EdgeInsets.all(8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: color),
          Text(label, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 4),
          Money(
            amount,
            style: TextStyle(color: color, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    ),
  );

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
