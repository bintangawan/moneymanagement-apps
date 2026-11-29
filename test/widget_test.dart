import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kelola_uang/ledger.dart';
import 'package:kelola_uang/main.dart';

void main() {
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
