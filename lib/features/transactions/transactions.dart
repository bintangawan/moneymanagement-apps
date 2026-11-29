import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:kelola_uang/core/dates.dart';
import 'package:kelola_uang/core/formatting.dart';
import 'package:kelola_uang/data/ledger.dart';
import 'package:kelola_uang/features/categories/categories_page.dart';
import 'package:kelola_uang/shared/finance_widgets.dart';
import 'package:kelola_uang/shared/ui_actions.dart';

class EntryList extends StatefulWidget {
  const EntryList({
    super.key,
    required this.ledger,
    required this.predicate,
    required this.args,
    required this.onChange,
    required this.empty,
    required this.header,
  });
  final Ledger ledger;
  final String predicate;
  final List<Object?> args;
  final VoidCallback onChange;
  final String empty;
  final Widget header;
  @override
  State<EntryList> createState() => _EntryListState();
}

class _EntryListState extends State<EntryList> {
  final rows = <RowData>[];
  bool loading = false;
  bool failed = false;
  bool more = true;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    if (loading || !more) return;
    setState(() {
      loading = true;
      failed = false;
    });
    try {
      final entries = await widget.ledger.entries(
        predicate: widget.predicate,
        args: widget.args,
        offset: rows.length,
      );
      if (!mounted) return;
      setState(() {
        rows.addAll(entries);
        more = entries.length == 40;
      });
    } catch (_) {
      if (mounted) setState(() => failed = true);
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => ListView.builder(
    padding: const EdgeInsets.all(16),
    itemCount: rows.length + 2,
    itemBuilder: (context, index) {
      if (index == 0) return widget.header;
      if (index == rows.length + 1) {
        if (loading) {
          return const Padding(
            padding: EdgeInsets.all(16),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        if (more) {
          return TextButton(
            onPressed: load,
            child: Text(failed ? 'Gagal memuat. Coba lagi' : 'Muat lagi'),
          );
        }
        return rows.isEmpty
            ? EmptyMessage(widget.empty)
            : const SizedBox(height: 16);
      }
      final row = rows[index - 1];
      final day = row['day'] as String;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (index == 1 || rows[index - 2]['day'] != day)
            Padding(
              padding: const EdgeInsets.only(top: 16, bottom: 4),
              child: Text(
                readableDate(context, day),
                style: Theme.of(context).textTheme.titleSmall,
              ),
            ),
          EntryTile(row, () async {
            final changed = await openPage<bool>(
              context,
              EntryDetail(widget.ledger, row),
            );
            if (changed == true && mounted) widget.onChange();
          }),
          const Divider(height: 1),
        ],
      );
    },
  );
}

class EntryTile extends StatelessWidget {
  const EntryTile(this.row, this.onTap, {super.key});
  final RowData row;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final income = row['kind'] == 'income';
    final colors = Theme.of(context).colorScheme;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(
        income ? Icons.south_west : Icons.north_east,
        color: income ? colors.primary : colors.tertiary,
      ),
      title: Text(row['category'] as String),
      subtitle: Text(row['wallet'] as String),
      trailing: Money(
        row['amount'] as int,
        prefix: income ? '+' : '−',
        style: TextStyle(
          color: income ? colors.primary : colors.tertiary,
          fontWeight: FontWeight.w700,
        ),
      ),
      onTap: onTap,
    );
  }
}

class EntryDetail extends StatefulWidget {
  const EntryDetail(this.ledger, this.row, {super.key});
  final Ledger ledger;
  final RowData row;
  @override
  State<EntryDetail> createState() => _EntryDetailState();
}

class _EntryDetailState extends State<EntryDetail> {
  bool busy = false;

  @override
  Widget build(BuildContext context) {
    final row = widget.row;
    final kind = row['kind'] as String;
    return Scaffold(
      appBar: AppBar(title: const Text('Detail transaksi')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(kindLabel(kind)),
          Money(
            row['amount'] as int,
            prefix: kind == 'income' ? '+' : '−',
            style: Theme.of(context).textTheme.headlineLarge,
          ),
          const SizedBox(height: 16),
          ListTile(
            title: const Text('Kategori'),
            subtitle: Text(row['category'] as String),
          ),
          ListTile(
            title: const Text('Dompet'),
            subtitle: Text(row['wallet'] as String),
          ),
          ListTile(
            title: const Text('Tanggal'),
            subtitle: Text(readableDate(context, row['day'] as String)),
          ),
          if ((row['note'] as String).isNotEmpty)
            ListTile(
              title: const Text('Catatan'),
              subtitle: Text(row['note'] as String),
            ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: busy
                ? null
                : () async {
                    final changed = await openPage<bool>(
                      context,
                      EntryForm(widget.ledger, row: row),
                    );
                    if (changed == true && context.mounted) {
                      Navigator.pop(context, true);
                    }
                  },
            child: const Text('Ubah'),
          ),
          TextButton(
            onPressed: busy
                ? null
                : () async {
                    if (!await confirm(
                      context,
                      'Hapus',
                      'Saldo dan ringkasan akan dihitung ulang.',
                    )) {
                      return;
                    }
                    if (!context.mounted) return;
                    setState(() => busy = true);
                    final saved = await saveAction(
                      context,
                      () => widget.ledger.deleteEntry(row['id'] as int),
                    );
                    if (!context.mounted) return;
                    if (saved) {
                      Navigator.pop(context, true);
                    } else {
                      setState(() => busy = false);
                    }
                  },
            child: const Text('Hapus transaksi'),
          ),
        ],
      ),
    );
  }
}

class EntryForm extends StatefulWidget {
  const EntryForm(
    this.ledger, {
    super.key,
    this.row,
    this.wallet,
    this.initialKind = 'expense',
  });
  final Ledger ledger;
  final RowData? row;
  final int? wallet;
  final String initialKind;
  @override
  State<EntryForm> createState() => _EntryFormState();
}

class _EntryFormState extends State<EntryForm> {
  final form = GlobalKey<FormState>();
  late final amount = TextEditingController(
    text: widget.row?['amount']?.toString(),
  );
  late final note = TextEditingController(text: widget.row?['note'] as String?);
  late String kind = widget.row?['kind'] as String? ?? widget.initialKind;
  late int? wallet = widget.row?['wallet_id'] as int? ?? widget.wallet;
  late int? category = widget.row?['category_id'] as int?;
  late DateTime date = widget.row == null
      ? DateTime.now()
      : DateTime.parse(widget.row!['day'] as String);
  late Future<List<List<RowData>>> choices = loadChoices();
  bool busy = false;

  Future<List<List<RowData>>> loadChoices() =>
      Future.wait([widget.ledger.wallets(), widget.ledger.categories()]);
  void refresh() => setState(() => choices = loadChoices());

  @override
  void dispose() {
    amount.dispose();
    note.dispose();
    super.dispose();
  }

  Future<void> submit(int? walletId, int? categoryId) async {
    if (busy ||
        !form.currentState!.validate() ||
        walletId == null ||
        categoryId == null) {
      return;
    }
    setState(() => busy = true);
    final saved = await saveAction(
      context,
      () => widget.ledger.save('entries', {
        'amount': int.parse(amount.text),
        'wallet_id': walletId,
        'category_id': categoryId,
        'note': note.text.trim(),
        'day': dateKey(date),
      }, widget.row?['id'] as int?),
    );
    if (!mounted) return;
    if (saved) {
      Navigator.pop(context, true);
    } else {
      setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(widget.row == null ? 'Catat transaksi' : 'Ubah transaksi'),
    ),
    body: QueryView(
      future: choices,
      retry: refresh,
      content: (sets) {
        final wallets = sets[0]
            .where(
              (row) => active(row) || row['id'] == widget.row?['wallet_id'],
            )
            .toList();
        final categories = sets[1]
            .where(
              (row) =>
                  row['kind'] == kind &&
                  (active(row) || row['id'] == widget.row?['category_id']),
            )
            .toList();
        final selectedWallet = wallets.any((row) => row['id'] == wallet)
            ? wallet
            : wallets.length == 1
            ? wallets.single['id'] as int
            : null;
        final selectedCategory = categories.any((row) => row['id'] == category)
            ? category
            : null;
        return Form(
          key: form,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              KindPicker(
                kind,
                busy
                    ? null
                    : (value) => setState(() {
                        kind = value;
                        category = null;
                      }),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: amount,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(12),
                ],
                decoration: const InputDecoration(
                  labelText: 'Nominal',
                  prefixText: 'Rp ',
                ),
                validator: (value) => (int.tryParse(value ?? '') ?? 0) <= 0
                    ? 'Masukkan nominal lebih dari nol'
                    : null,
              ),
              const SizedBox(height: 16),
              choiceField(
                'Kategori',
                categories,
                selectedCategory,
                (value) => setState(() => category = value),
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  onPressed: busy
                      ? null
                      : () async {
                          await openPage<void>(
                            context,
                            CategoriesPage(widget.ledger),
                          );
                          if (mounted) refresh();
                        },
                  child: const Text('Kelola kategori'),
                ),
              ),
              choiceField(
                'Dompet',
                wallets,
                selectedWallet,
                (value) => setState(() => wallet = value),
              ),
              if (wallets.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: Text(
                    'Buat dompet dari tab Dompet untuk mulai mencatat.',
                  ),
                ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Tanggal'),
                subtitle: Text(readableDate(context, dateKey(date))),
                trailing: const Icon(Icons.calendar_today),
                onTap: busy
                    ? null
                    : () async {
                        final chosen = await showDatePicker(
                          context: context,
                          firstDate: DateTime(1900),
                          lastDate: DateTime(2200),
                          initialDate: date,
                        );
                        if (chosen != null && mounted) {
                          setState(() => date = chosen);
                        }
                      },
              ),
              TextFormField(
                controller: note,
                maxLength: 300,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Catatan (opsional)',
                ),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: busy
                    ? null
                    : () => submit(selectedWallet, selectedCategory),
                child: const Text('Simpan'),
              ),
            ],
          ),
        );
      },
    ),
  );

  Widget choiceField(
    String label,
    List<RowData> rows,
    int? selected,
    ValueChanged<int?> onChange,
  ) => DropdownButtonFormField<int>(
    key: ValueKey((label, selected, rows.map((row) => row['id']).join(','))),
    isExpanded: true,
    initialValue: selected,
    decoration: InputDecoration(labelText: label),
    items: [
      for (final row in rows)
        DropdownMenuItem(
          value: row['id'] as int,
          child: Text(
            '${row['name']}${active(row) ? '' : ' (arsip)'}',
            overflow: TextOverflow.ellipsis,
          ),
        ),
    ],
    onChanged: busy || rows.isEmpty ? null : onChange,
    validator: (value) => value == null ? 'Pilih ${label.toLowerCase()}' : null,
  );
}
