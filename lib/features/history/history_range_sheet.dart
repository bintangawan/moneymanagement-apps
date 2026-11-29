import 'package:flutter/material.dart';

import 'package:kelola_uang/core/dates.dart';
import 'package:kelola_uang/shared/finance_widgets.dart';

final firstReportDate = DateTime(1900);
final lastReportDate = DateTime(2200, 12, 31);

class HistoryRangeSheet extends StatefulWidget {
  const HistoryRangeSheet(this.initial, {super.key});
  final DateTimeRange initial;

  @override
  State<HistoryRangeSheet> createState() => _HistoryRangeSheetState();
}

class _HistoryRangeSheetState extends State<HistoryRangeSheet> {
  late DateTimeRange range = widget.initial;
  late DateTime month = DateTime(range.start.year, range.start.month);
  DateTime? firstSelection;
  int? preset;

  void setRange(DateTimeRange value, {int? shortcut}) {
    setState(() {
      range = value;
      preset = shortcut;
      month = DateTime(value.start.year, value.start.month);
      firstSelection = null;
    });
  }

  void pickDay(DateTime day) {
    setState(() {
      final start = firstSelection;
      range = switch (start) {
        null => DateTimeRange(start: day, end: day),
        _ when day.isBefore(start) => DateTimeRange(start: day, end: start),
        _ => DateTimeRange(start: start, end: day),
      };
      firstSelection = start == null ? day : null;
      preset = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final dates = MaterialLocalizations.of(context);
    final today = localDay(DateTime.now());
    final shortcuts = [
      DateTimeRange(start: localDay(today, -6), end: today),
      DateTimeRange(start: localDay(today, -29), end: today),
      reportRange(Period.month, today),
      reportRange(Period.month, DateTime(today.year, today.month - 1)),
    ];
    final firstWeekday = dates.firstDayOfWeekIndex;
    final leading = (month.weekday % 7 - firstWeekday + 7) % 7;
    final daysInMonth = DateUtils.getDaysInMonth(month.year, month.month);
    final rows = (leading + daysInMonth + 6) ~/ 7;
    final duration =
        DateTime.utc(range.end.year, range.end.month, range.end.day)
            .difference(
              DateTime.utc(
                range.start.year,
                range.start.month,
                range.start.day,
              ),
            )
            .inDays +
        1;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                IconButton(
                  tooltip: 'Tutup filter rentang',
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
                Expanded(
                  child: Text(
                    'Pilih rentang tanggal',
                    style: theme.textTheme.titleLarge,
                  ),
                ),
                TextButton(
                  onPressed: () => setRange(widget.initial),
                  child: const Text('Reset'),
                ),
              ],
            ),
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Pilihan singkat', style: theme.textTheme.titleSmall),
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final (index, label) in const [
                          (0, '7 hari terakhir'),
                          (1, '30 hari terakhir'),
                          (2, 'Bulan ini'),
                          (3, 'Bulan lalu'),
                        ])
                          ChoiceChip(
                            label: Text(label),
                            selected: preset == index,
                            onSelected: (_) =>
                                setRange(shortcuts[index], shortcut: index),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    FinanceCard(
                      tinted: true,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Dari ${dates.formatMediumDate(range.start)}'),
                          Text('Sampai ${dates.formatMediumDate(range.end)}'),
                          const SizedBox(height: 4),
                          Text('$duration hari dipilih'),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        IconButton(
                          tooltip: 'Bulan sebelumnya',
                          onPressed: month.isAfter(firstReportDate)
                              ? () => setState(
                                  () => month = DateTime(
                                    month.year,
                                    month.month - 1,
                                  ),
                                )
                              : null,
                          icon: const Icon(Icons.chevron_left),
                        ),
                        Expanded(
                          child: Text(
                            dates.formatMonthYear(month),
                            textAlign: TextAlign.center,
                            style: theme.textTheme.titleMedium,
                          ),
                        ),
                        IconButton(
                          tooltip: 'Bulan berikutnya',
                          onPressed:
                              month.year == lastReportDate.year &&
                                  month.month == lastReportDate.month
                              ? null
                              : () => setState(
                                  () => month = DateTime(
                                    month.year,
                                    month.month + 1,
                                  ),
                                ),
                          icon: const Icon(Icons.chevron_right),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        for (var col = 0; col < 7; col++)
                          Expanded(
                            child: Center(
                              child: Text(
                                dates.narrowWeekdays[(firstWeekday + col) % 7],
                              ),
                            ),
                          ),
                      ],
                    ),
                    for (var row = 0; row < rows; row++)
                      Row(
                        children: [
                          for (var col = 0; col < 7; col++)
                            Expanded(
                              child: dayCell(
                                row * 7 + col - leading + 1,
                                daysInMonth,
                                dates,
                                colors,
                              ),
                            ),
                        ],
                      ),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Text(
                        firstSelection == null
                            ? 'Ketuk tanggal untuk memulai rentang baru.'
                            : 'Ketuk tanggal akhir untuk menyelesaikan rentang.',
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Batal'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton(
                    onPressed: () => Navigator.pop(context, range),
                    child: const Text('Terapkan filter'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget dayCell(
    int number,
    int days,
    MaterialLocalizations dates,
    ColorScheme colors,
  ) {
    if (number < 1 || number > days) return const SizedBox(height: 48);
    final day = DateTime(month.year, month.month, number);
    final edge = day == range.start || day == range.end;
    final selected = !day.isBefore(range.start) && !day.isAfter(range.end);
    return Semantics(
      label: dates.formatFullDate(day),
      selected: selected,
      excludeSemantics: true,
      button: true,
      onTap: () => pickDay(day),
      child: TextButton(
        style: TextButton.styleFrom(
          minimumSize: const Size(0, 48),
          padding: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(edge ? 24 : 6),
          ),
          backgroundColor: edge
              ? colors.primary
              : selected
              ? colors.primaryContainer
              : null,
          foregroundColor: edge
              ? colors.onPrimary
              : selected
              ? colors.onPrimaryContainer
              : colors.onSurface,
        ),
        onPressed: () => pickDay(day),
        child: Text('$number'),
      ),
    );
  }
}
