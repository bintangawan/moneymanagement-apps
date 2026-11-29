import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kelola_uang/data/ledger.dart';

import 'host_sqlite.dart';

void main() {
  late Directory directory;
  late Ledger ledger;

  setUp(() async {
    directory = await useTemporarySqlite();
    ledger = await Ledger.open();
  });

  tearDown(() async {
    await ledger.db.close();
    await directory.delete(recursive: true);
  });

  test('uses one inclusive date filter for entries and reports', () async {
    await ledger.saveWallet({'name': 'Tunai', 'opening': 1000});
    final wallet = (await ledger.wallets()).single['id'] as int;
    final expense =
        (await ledger.categories()).firstWhere(
              (item) => item['name'] == 'Makan',
            )['id']
            as int;
    for (final (day, amount) in [
      ('2028-01-31', 100),
      ('2028-02-01', 200),
      ('2028-02-29', 300),
      ('2028-03-01', 400),
    ]) {
      await ledger.saveEntry({
        'wallet_id': wallet,
        'category_id': expense,
        'day': day,
        'amount': amount,
        'note': '',
      }, kind: 'expense');
    }

    final filter = EntryFilter(
      start: DateTime(2028, 2),
      end: DateTime(2028, 2, 29),
      kind: 'expense',
      wallet: wallet,
      category: expense,
    );
    expect((await ledger.entries(filter: filter)).map((row) => row['day']), [
      '2028-02-29',
      '2028-02-01',
    ]);
    expect((await ledger.totals(filter)).single['total'], 500);
    expect(
      (await ledger.totals(filter, group: TotalsGroup.category)).single['name'],
      'Makan',
    );
    expect(await ledger.totals(const EntryFilter(kind: 'income')), isEmpty);
    expect(balanceOf(await ledger.wallets()), 0);
  });

  test(
    'recalculates moves and deletes, and preserves archived records on reopen',
    () async {
      await ledger.saveWallet({'name': 'Bank', 'opening': 10000});
      await ledger.saveWallet({'name': 'Tunai', 'opening': 20000});
      final [bank, cash] = (await ledger.wallets())
          .map((row) => row['id'] as int)
          .toList();
      final categories = await ledger.categories();
      int category(String name) =>
          categories.firstWhere((row) => row['name'] == name)['id'] as int;
      final income = category('Gaji');
      final expense = category('Makan');
      final values = {
        'day': '2028-02-29',
        'amount': 3000,
        'note': 'Makan siang',
      };

      await ledger.saveEntry({
        ...values,
        'wallet_id': cash,
        'category_id': expense,
      }, kind: 'expense');
      final entry = (await ledger.entries()).single['id'] as int;
      expect(balanceOf(await ledger.wallets()), 27000);

      await ledger.saveEntry(
        {...values, 'wallet_id': bank, 'category_id': income},
        kind: 'income',
        id: entry,
      );
      expect((await ledger.wallets()).map((row) => row['balance']), [
        13000,
        20000,
      ]);
      expect(
        (await ledger.totals(const EntryFilter())).single['kind'],
        'income',
      );
      await expectLater(
        ledger.saveCategory({'kind': 'expense'}, income),
        throwsStateError,
      );

      await ledger.saveWallet({'archived': 1}, bank);
      await ledger.saveCategory({'archived': 1}, income);
      await expectLater(
        ledger.saveEntry({
          ...values,
          'wallet_id': bank,
          'category_id': income,
        }, kind: 'income'),
        throwsStateError,
      );
      await ledger.saveEntry(
        {...values, 'wallet_id': bank, 'category_id': income, 'amount': 4000},
        kind: 'income',
        id: entry,
      );
      await ledger.saveTheme('dark');

      await ledger.db.close();
      ledger = await Ledger.open();
      expect(await ledger.theme(), 'dark');
      expect(balanceOf(await ledger.wallets()), 20000);
      expect((await ledger.entries()).single['category'], 'Gaji');
      expect((await ledger.entries()).single['wallet'], 'Bank');
      expect((await ledger.totals(const EntryFilter())).single['total'], 4000);

      await ledger.deleteEntry(entry);
      expect(await ledger.entries(), isEmpty);
      expect(await ledger.totals(const EntryFilter()), isEmpty);
      expect(
        (await ledger.wallets()).firstWhere(
          (row) => row['id'] == bank,
        )['balance'],
        10000,
      );
    },
  );
}
