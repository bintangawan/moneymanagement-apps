import 'package:sqflite/sqflite.dart';

typedef RowData = Map<String, Object?>;

String dateKey(DateTime date) => date.toIso8601String().substring(0, 10);

String rupiah(int amount) {
  final digits = amount.abs().toString().replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (_) => '.',
  );
  return '${amount < 0 ? '−' : ''}Rp$digits';
}

class Ledger {
  Ledger(this.db);

  final Database db;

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
    String predicate = '1',
    List<Object?> args = const [],
    int offset = 0,
  }) => db.rawQuery(
    '''
    SELECT e.*, c.name AS category, c.kind, w.name AS wallet $joins
    WHERE $predicate ORDER BY e.day DESC, e.id DESC LIMIT 40 OFFSET ?
  ''',
    [...args, offset],
  );

  Future<List<RowData>> totals(
    String predicate,
    List<Object?> args, {
    String group = 'c.kind',
  }) => db.rawQuery('''
    SELECT $group AS bucket, c.kind, SUM(e.amount) AS total $joins
    WHERE $predicate GROUP BY $group, c.kind ORDER BY total DESC
  ''', args);

  Future<void> save(String table, RowData data, [int? id]) async {
    if (id == null) {
      await db.insert(table, data);
    } else {
      await db.update(table, data, where: 'id = ?', whereArgs: [id]);
    }
  }

  Future<void> deleteEntry(int id) async {
    await db.delete('entries', where: 'id = ?', whereArgs: [id]);
  }

  Future<bool> categoryUsed(int id) async => (await db.query(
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
