import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kelola_uang/app/kelola_uang_app.dart';
import 'package:kelola_uang/core/formatting.dart';
import 'package:kelola_uang/data/ledger.dart';
import 'package:kelola_uang/features/transactions/transactions.dart';

import 'host_sqlite.dart';

void main() {
  testWidgets(
    'loads history pages while scrolling and preserves position on delete',
    (tester) async {
      await tester.runAsync(() async {
        final directory = await useTemporarySqlite();
        final ledger = await Ledger.open();
        addTearDown(() async {
          await ledger.db.close();
          await directory.delete(recursive: true);
        });
        await ledger.saveWallet({'name': 'Tunai', 'opening': 0});
        final wallet = (await ledger.wallets()).single['id'];
        final category = (await ledger.categories()).firstWhere(
          (row) => row['name'] == 'Makan',
        )['id'];
        final day = dateKey(DateTime.now());
        for (var amount = 1; amount <= 92; amount++) {
          await ledger.saveEntry({
            'amount': amount,
            'wallet_id': wallet,
            'category_id': category,
            'day': day,
            'note': '',
          }, kind: 'expense');
        }
      });

      Future<void> waitUntil(bool Function() ready) async {
        for (var trial = 0; trial < 80 && !ready(); trial++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 8)),
          );
          await tester.pump(const Duration(milliseconds: 80));
        }
        expect(ready(), isTrue);
      }

      await tester.pumpWidget(const KelolaUang());
      final history = find.widgetWithText(NavigationDestination, 'Riwayat');
      await waitUntil(() => history.hitTestable().evaluate().isNotEmpty);
      await tester.tap(history);
      await tester.pump();
      await waitUntil(() => find.byType(EntryTile).evaluate().isNotEmpty);

      final list = find.descendant(
        of: find.byType(EntryList),
        matching: find.byType(ListView),
      );
      final scroll = tester.widget<ListView>(list).controller!;
      for (var page = 0; page < 2; page++) {
        final previousEnd = scroll.position.maxScrollExtent;
        scroll.jumpTo(previousEnd - 100);
        await tester.pump();
        await waitUntil(() => scroll.position.maxScrollExtent > previousEnd);
      }

      scroll.jumpTo(scroll.position.maxScrollExtent);
      await tester.pump();
      final amount = find.text('\u2212Rp1');
      expect(amount.hitTestable(), findsOneWidget);
      final oldOffset = scroll.offset;
      await tester.tap(amount);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hapus transaksi'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hapus'));
      await tester.pump();
      await waitUntil(
        () => list.evaluate().isNotEmpty && amount.evaluate().isEmpty,
      );
      await tester.pumpAndSettle();

      expect(tester.widget<ListView>(list).controller, same(scroll));
      expect(scroll.offset, greaterThan(oldOffset - 160));
      expect(find.text('\u2212Rp2').hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
