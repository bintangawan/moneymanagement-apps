import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kelola_uang/app/finance_theme.dart';
import 'package:kelola_uang/core/dates.dart';
import 'package:kelola_uang/core/formatting.dart';
import 'package:kelola_uang/features/transactions/transactions.dart';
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

  testWidgets('fits a large amount and transaction labels at 320 dp', (
    tester,
  ) async {
    final font = FontLoader('Hanken Grotesk')
      ..addFont(rootBundle.load('assets/fonts/HankenGrotesk-Regular.ttf'))
      ..addFont(rootBundle.load('assets/fonts/HankenGrotesk-Bold.ttf'));
    await tester.runAsync(font.load);
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await tester.pumpWidget(
      MaterialApp(
        theme: financeTheme(Brightness.light),
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: FinanceCard(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: EntryTile(const {
                'kind': 'expense',
                'category': 'Transportasi Umum',
                'wallet': 'Rekening utama',
                'amount': 999999999999,
              }, () {}),
            ),
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.text('\u2212Rp999.999.999.999').hitTestable(), findsOneWidget);
    expect(
      tester.getSize(find.text('Transportasi Umum')).width,
      greaterThan(100),
    );
  });
}
