import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kelola_uang/app/finance_theme.dart';
import 'package:kelola_uang/core/dates.dart';
import 'package:kelola_uang/core/formatting.dart';
import 'package:kelola_uang/shared/finance_widgets.dart';

void main() {
  test('calendar reporting includes Monday through Sunday across years', () {
    final range = reportRange(Period.week, DateTime(2026, 1, 1));
    expect(dateKey(range.start), '2025-12-29');
    expect(dateKey(range.end), '2026-01-04');
  });

  test('monthly reporting includes all leap-day transactions', () {
    final range = reportRange(Period.month, DateTime(2028, 2, 12));
    expect(dateKey(range.start), '2028-02-01');
    expect(dateKey(range.end), '2028-02-29');
  });

  test('formats whole rupiah and local date keys', () {
    expect(rupiah(-1250000), '−Rp1.250.000');
    expect(dateKey(DateTime(2026, 1, 9)), '2026-01-09');
  });

  testWidgets('renders labeled rupiah amounts in both themes', (tester) async {
    for (final brightness in Brightness.values) {
      await tester.pumpWidget(
        MaterialApp(
          theme: financeTheme(brightness),
          home: const Scaffold(body: Money(12000, prefix: '+')),
        ),
      );
      expect(find.text('+Rp12.000'), findsOneWidget);
    }
  });
}
