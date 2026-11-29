import 'package:flutter/material.dart';

import 'package:kelola_uang/core/dates.dart';
import 'package:kelola_uang/core/formatting.dart';
import 'package:kelola_uang/data/ledger.dart';
import 'package:kelola_uang/features/categories/categories_page.dart';
import 'package:kelola_uang/shared/finance_widgets.dart';
import 'package:kelola_uang/shared/ui_actions.dart';
import 'package:kelola_uang/shared/rupiah_input.dart';

class EntryList extends StatefulWidget {
  const EntryList({
    super.key,
    required this.ledger,
    required this.filter,
    required this.revision,
    required this.onChange,
    required this.empty,
    required this.header,
  });
  final Ledger ledger;
  final EntryFilter filter;
  final int revision;
  final VoidCallback onChange;
  final String empty;
  final Widget header;
  @override
  State<EntryList> createState() => _EntryListState();
}

class _EntryListState extends State<EntryList> {
  final rows = <RowData>[];
  final scroll = ScrollController();
  bool loading = false;
  bool failed = false;
  bool failedReload = false;
  bool more = true;
  int request = 0;

  @override
  void initState() {
    super.initState();
    scroll.addListener(loadNearEnd);
    load();
  }

  @override
  void didUpdateWidget(covariant EntryList oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.revision != widget.revision) load(reload: true);
  }

  @override
  void dispose() {
    scroll.dispose();
    super.dispose();
  }

  void loadNearEnd() {
    if (!failed && scroll.position.extentAfter < 320) load();
  }

  Future<void> load({bool reload = false}) async {
    if (!reload && (loading || !more)) return;
    final currentRequest = ++request;
    final offset = reload ? 0 : rows.length;
    final limit = reload && rows.length > Ledger.entryPageSize
        ? rows.length
        : Ledger.entryPageSize;
    setState(() {
      loading = true;
      failed = false;
    });
    try {
      final entries = await widget.ledger.entries(
        filter: widget.filter,
        offset: offset,
        limit: limit,
      );
      if (!mounted || currentRequest != request) return;
      setState(() {
        if (reload) rows.clear();
        rows.addAll(entries);
        more = entries.length == limit;
        loading = false;
      });
    } catch (_) {
      if (!mounted || currentRequest != request) return;
      setState(() {
        failed = true;
        failedReload = reload;
        loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) => ListView.builder(
    controller: scroll,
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
        if (failed || more) {
          return TextButton(
            onPressed: () => load(reload: failed && failedReload),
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
          FinanceCard(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: EntryTile(row, () async {
              final changed = await openPage<bool>(
                context,
                EntryDetail(widget.ledger, row),
              );
              if (changed == true && mounted) widget.onChange();
            }),
          ),
          const SizedBox(height: 6),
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
    final amount = Money(
      row['amount'] as int,
      prefix: income ? '+' : '−',
      style: TextStyle(
        color: income ? colors.primary : colors.tertiary,
        fontWeight: FontWeight.w700,
      ),
    );
    final wallet = Text(row['wallet'] as String);
    return LayoutBuilder(
      builder: (context, constraints) {
        final sideBySide =
            constraints.maxWidth >= 320 &&
            MediaQuery.textScalerOf(context).scale(16) <= 20;
        return ListTile(
          contentPadding: EdgeInsets.zero,
          isThreeLine: !sideBySide,
          leading: FinanceIcon(
            income ? Icons.south_west : Icons.north_east,
            expense: !income,
          ),
          title: Text(row['category'] as String),
          subtitle: sideBySide
              ? wallet
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [wallet, amount],
                ),
          trailing: sideBySide ? amount : null,
          onTap: onTap,
        );
      },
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
    final income = kind == 'income';
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Detail transaksi')),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            FinanceCard(
              tinted: income,
              child: Column(
                children: [
                  FinanceIcon(
                    income ? Icons.south_west : Icons.north_east,
                    expense: !income,
                  ),
                  const SizedBox(height: 8),
                  Money(
                    row['amount'] as int,
                    prefix: income ? '+' : '−',
                    style: theme.textTheme.headlineLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: income ? colors.primary : colors.tertiary,
                    ),
                  ),
                  Text(kindLabel(kind), style: theme.textTheme.titleSmall),
                ],
              ),
            ),
            const SizedBox(height: 12),
            FinanceCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.label_outline),
                    title: const Text('Kategori'),
                    subtitle: Text(row['category'] as String),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.account_balance_wallet_outlined),
                    title: const Text('Dompet'),
                    subtitle: Text(row['wallet'] as String),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.event_outlined),
                    title: const Text('Tanggal'),
                    subtitle: Text(readableDate(context, row['day'] as String)),
                  ),
                  if ((row['note'] as String).isNotEmpty) ...[
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.notes),
                      title: const Text('Catatan'),
                      subtitle: Text(row['note'] as String),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: busy
                  ? null
                  : () async {
                      var categoriesChanged = false;
                      final changed = await openPage<bool>(
                        context,
                        EntryForm(
                          widget.ledger,
                          row: row,
                          onCategoriesChanged: () => categoriesChanged = true,
                        ),
                      );
                      if ((changed == true || categoriesChanged) &&
                          context.mounted) {
                        Navigator.pop(context, true);
                      }
                    },
              child: const Text('Ubah transaksi'),
            ),
            TextButton(
              style: TextButton.styleFrom(foregroundColor: colors.error),
              onPressed: busy
                  ? null
                  : () async {
                      if (!await confirm(
                        context,
                        'Hapus transaksi?',
                        "Saldo dompet ${row['wallet']} dan laporan akan dihitung ulang.",
                        confirmLabel: 'Hapus',
                        destructive: true,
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
    this.onCategoriesChanged,
  });
  final Ledger ledger;
  final RowData? row;
  final int? wallet;
  final String initialKind;
  final VoidCallback? onCategoriesChanged;
  @override
  State<EntryForm> createState() => _EntryFormState();
}

class _EntryFormState extends State<EntryForm> {
  final form = GlobalKey<FormState>();
  late final amount = TextEditingController(
    text: widget.row == null
        ? null
        : RupiahInputFormatter.format(widget.row!['amount'] as int),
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
  void refresh() => setState(() {
    choices = loadChoices();
  });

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
      () => widget.ledger.saveEntry(
        {
          'amount': RupiahInputFormatter.parse(amount.text)!,
          'wallet_id': walletId,
          'category_id': categoryId,
          'note': note.text.trim(),
          'day': dateKey(date),
        },
        kind: kind,
        id: widget.row?['id'] as int?,
      ),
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
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: ListView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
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
                      inputFormatters: const [RupiahInputFormatter()],
                      enabled: !busy,
                      style: Theme.of(context).textTheme.headlineSmall,
                      decoration: const InputDecoration(
                        labelText: 'Nominal',
                        prefixText: 'Rp ',
                        hintText: '0',
                      ),
                      validator: (value) =>
                          (RupiahInputFormatter.parse(value ?? '') ?? 0) <= 0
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
                                  CategoriesPage(
                                    widget.ledger,
                                    onChanged: widget.onCategoriesChanged,
                                  ),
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
                    const SizedBox(height: 12),
                    FinanceCard(
                      padding: EdgeInsets.zero,
                      child: ListTile(
                        title: const Text('Tanggal'),
                        subtitle: Text(readableDate(context, dateKey(date))),
                        trailing: const Icon(Icons.calendar_today),
                        onTap: busy
                            ? null
                            : () async {
                                final chosen = await showDatePicker(
                                  context: context,
                                  firstDate: DateTime(1900),
                                  lastDate: DateTime(2200, 12, 31),
                                  initialDate: date,
                                );
                                if (chosen != null && mounted) {
                                  setState(() => date = chosen);
                                }
                              },
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: note,
                      enabled: !busy,
                      maxLength: 300,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'Catatan (opsional)',
                      ),
                    ),
                  ],
                ),
              ),
              SafeArea(
                top: false,
                minimum: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: FilledButton.icon(
                  onPressed: busy
                      ? null
                      : () => submit(selectedWallet, selectedCategory),
                  icon: const Icon(Icons.check),
                  label: Text(busy ? 'Menyimpan…' : 'Simpan transaksi'),
                ),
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
