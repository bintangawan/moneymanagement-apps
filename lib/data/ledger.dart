import 'package:kelola_uang/core/formatting.dart';
import 'package:sqflite/sqflite.dart';

typedef RowData = Map<String, Object?>;

bool active(RowData row) => row['archived'] == 0;

int balanceOf(Iterable<RowData> wallets) =>
    wallets.where(active).fold(0, (sum, row) => sum + (row['balance'] as int));

enum TotalsGroup { kind, day, category }

class EntryFilter {
  const EntryFilter({
    this.start,
    this.end,
    this.kind,
    this.wallet,
    this.category,
  });

  final DateTime? start;
  final DateTime? end;
  final String? kind;
  final int? wallet;
  final int? category;

  String get _predicate => [
    '1',
    if (start != null) 'e.day >= ?',
    if (end != null) 'e.day <= ?',
    if (kind != null) 'c.kind = ?',
    if (wallet != null) 'e.wallet_id = ?',
    if (category != null) 'e.category_id = ?',
  ].join(' AND ');

  List<Object> get _arguments => [
    if (start case final value?) dateKey(value),
    if (end case final value?) dateKey(value),
    ?kind,
    ?wallet,
    ?category,
  ];
}

class Ledger {
  Ledger(this.db);

  final Database db;

  static const entryPageSize = 40;

  static Future<Ledger> open() async => Ledger(
    await openDatabase(
      '${await getDatabasesPath()}/kelola_uang.db',
      version: 1,
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: (db, _) async {
        await db.execute(
          'CREATE TABLE wallets (id INTEGER PRIMARY KEY, name TEXT NOT NULL, opening INTEGER NOT NULL, archived INTEGER NOT NULL DEFAULT 0)',
        );
        await db.execute(
          "CREATE TABLE categories (id INTEGER PRIMARY KEY, name TEXT NOT NULL, kind TEXT NOT NULL CHECK(kind IN ('income','expense')), archived INTEGER NOT NULL DEFAULT 0)",
        );
        await db.execute(
          'CREATE TABLE entries (id INTEGER PRIMARY KEY, amount INTEGER NOT NULL CHECK(amount > 0), day TEXT NOT NULL, note TEXT NOT NULL, wallet_id INTEGER NOT NULL REFERENCES wallets(id), category_id INTEGER NOT NULL REFERENCES categories(id))',
        );
        await db.execute(
          'CREATE INDEX entries_day ON entries(day DESC, id DESC)',
        );
        await db.execute(
          'CREATE INDEX entries_wallet ON entries(wallet_id, day DESC)',
        );
        await db.execute(
          'CREATE INDEX entries_category ON entries(category_id)',
        );
        await db.execute(
          'CREATE TABLE settings (id INTEGER PRIMARY KEY, theme TEXT NOT NULL)',
        );
        for (final (name, kind) in [
          ('Gaji', 'income'),
          ('Bonus', 'income'),
          ('Lainnya', 'income'),
          ('Makan', 'expense'),
          ('Transportasi', 'expense'),
          ('Belanja', 'expense'),
          ('Tagihan', 'expense'),
          ('Lainnya', 'expense'),
        ]) {
          await db.insert('categories', {'name': name, 'kind': kind});
        }
      },
    ),
  );

  Future<List<RowData>> wallets() => db.rawQuery('''
    SELECT w.*, w.opening + COALESCE((SELECT SUM(CASE c.kind WHEN 'income'
    THEN e.amount ELSE -e.amount END) FROM entries e JOIN categories c
    ON c.id = e.category_id WHERE e.wallet_id = w.id), 0) AS balance
    FROM wallets w ORDER BY w.archived, w.name COLLATE NOCASE
  ''');

  Future<List<RowData>> categories() =>
      db.query('categories', orderBy: 'archived, name COLLATE NOCASE');

  static const joins =
      'FROM entries e JOIN categories c ON e.category_id = c.id JOIN wallets w ON e.wallet_id = w.id';

  Future<List<RowData>> entries({
    EntryFilter filter = const EntryFilter(),
    int offset = 0,
    int limit = entryPageSize,
  }) => db.rawQuery(
    '''
    SELECT e.*, c.name AS category, c.kind, w.name AS wallet $joins
    WHERE ${filter._predicate} ORDER BY e.day DESC, e.id DESC LIMIT ? OFFSET ?
  ''',
    [...filter._arguments, limit, offset],
  );

  Future<List<RowData>> totals(
    EntryFilter filter, {
    TotalsGroup group = TotalsGroup.kind,
  }) {
    final bucket = switch (group) {
      TotalsGroup.kind => 'c.kind',
      TotalsGroup.day => 'e.day',
      TotalsGroup.category => 'c.id',
    };
    final categoryName = group == TotalsGroup.category
        ? ', c.name AS name'
        : '';
    return db.rawQuery('''
      SELECT $bucket AS bucket, c.kind, SUM(e.amount) AS total$categoryName $joins
      WHERE ${filter._predicate} GROUP BY $bucket, c.kind ORDER BY total DESC
    ''', filter._arguments);
  }

  Future<void> saveWallet(RowData data, [int? id]) async {
    if (id == null) {
      await db.insert('wallets', data);
    } else {
      await db.update('wallets', data, where: 'id = ?', whereArgs: [id]);
    }
  }

  Future<void> deleteEntry(int id) async {
    await db.delete('entries', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> saveEntry(RowData values, {required String kind, int? id}) =>
      db.transaction((transaction) async {
        final previous = id == null
            ? null
            : await _rowById(transaction, 'entries', id);
        final wallet = await _rowById(
          transaction,
          'wallets',
          values['wallet_id'] as int,
        );
        final category = await _rowById(
          transaction,
          'categories',
          values['category_id'] as int,
        );
        if ((!active(wallet) && wallet['id'] != previous?['wallet_id']) ||
            (!active(category) && category['id'] != previous?['category_id']) ||
            category['kind'] != kind) {
          throw StateError('Pilihan dompet atau kategori telah berubah.');
        }
        if (id == null) {
          await transaction.insert('entries', values);
        } else {
          await transaction.update(
            'entries',
            values,
            where: 'id = ?',
            whereArgs: [id],
          );
        }
      });

  Future<void> saveCategory(RowData values, [int? id]) =>
      db.transaction((transaction) async {
        if (id == null) {
          await transaction.insert('categories', values);
          return;
        }
        final previous = await _rowById(transaction, 'categories', id);
        if (values.containsKey('kind') &&
            values['kind'] != previous['kind'] &&
            await _categoryUsed(transaction, id)) {
          throw StateError('Jenis kategori yang sudah digunakan terkunci.');
        }
        await transaction.update(
          'categories',
          values,
          where: 'id = ?',
          whereArgs: [id],
        );
      });

  Future<RowData> _rowById(DatabaseExecutor db, String table, int id) async =>
      (await db.query(table, where: 'id = ?', whereArgs: [id])).single;

  Future<bool> categoryUsed(int id) => _categoryUsed(db, id);

  Future<bool> _categoryUsed(DatabaseExecutor db, int id) async =>
      (await db.query(
        'entries',
        columns: ['id'],
        where: 'category_id = ?',
        whereArgs: [id],
        limit: 1,
      )).isNotEmpty;

  Future<String?> theme() async =>
      (await db.query('settings', limit: 1)).firstOrNull?['theme'] as String?;

  Future<void> saveTheme(String theme) async {
    await db.insert('settings', {
      'id': 1,
      'theme': theme,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }
}
