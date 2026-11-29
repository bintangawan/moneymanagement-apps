import 'package:flutter/material.dart';

import 'package:kelola_uang/core/formatting.dart';

enum Period { week, month, year, custom }

DateTime localDay(DateTime value, [int offset = 0]) =>
    DateTime(value.year, value.month, value.day + offset);

DateTimeRange reportRange(Period period, DateTime anchor) {
  final monday = localDay(anchor, 1 - anchor.weekday);
  return switch (period) {
    Period.week => DateTimeRange(start: monday, end: localDay(monday, 6)),
    Period.month => DateTimeRange(
      start: DateTime(anchor.year, anchor.month),
      end: DateTime(anchor.year, anchor.month + 1, 0),
    ),
    Period.year => DateTimeRange(
      start: DateTime(anchor.year),
      end: DateTime(anchor.year, 12, 31),
    ),
    Period.custom => throw ArgumentError.value(period),
  };
}

String rangeLabel(BuildContext context, DateTimeRange range) =>
    '${readableDate(context, dateKey(range.start))} – ${readableDate(context, dateKey(range.end))}';

String readableDate(BuildContext context, String day) =>
    MaterialLocalizations.of(context).formatMediumDate(DateTime.parse(day));
