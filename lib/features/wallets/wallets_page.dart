import 'package:flutter/material.dart';

import 'package:kelola_uang/data/ledger.dart';
import 'package:kelola_uang/features/transactions/transactions.dart';
import 'package:kelola_uang/shared/finance_widgets.dart';
import 'package:kelola_uang/shared/ui_actions.dart';
import 'package:kelola_uang/shared/rupiah_input.dart';

class WalletsPage extends StatefulWidget {
  const WalletsPage(this.ledger, this.changed, this.revision, {super.key});
  final Ledger ledger;
  final VoidCallback changed;
  final int revision;
  @override
  State<WalletsPage> createState() => _WalletsPageState();
}

class _WalletsPageState extends State<WalletsPage> {
  late Future<List<RowData>> data = widget.ledger.wallets();
  bool archived = false;
  void refresh() => setState(() => data = widget.ledger.wallets());

  @override
  void didUpdateWidget(covariant WalletsPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.revision != widget.revision) data = widget.ledger.wallets();
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Expanded(
        child: QueryView(
          future: data,
          retry: refresh,
          content: (rows) {
            final visible = rows
                .where((row) => active(row) != archived)
                .toList();
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                BalancePanel('Saldo gabungan', balanceOf(rows)),
                const SizedBox(height: 12),
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(value: false, label: Text('Dompet aktif')),
                    ButtonSegment(value: true, label: Text('Arsip')),
                  ],
                  selected: {archived},
                  onSelectionChanged: (value) =>
                      setState(() => archived = value.single),
                ),
                const SizedBox(height: 12),
                if (visible.isEmpty)
                  EmptyMessage(
                    archived
                        ? 'Belum ada dompet yang diarsipkan'
                        : 'Tambahkan dompet untuk mulai mencatat',
                  ),
                for (final row in visible)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: FinanceCard(
                      padding: EdgeInsets.zero,
                      child: ListTile(
                        leading: const FinanceIcon(
                          Icons.account_balance_wallet_outlined,
                        ),
                        title: Text(row['name'] as String),
                        subtitle: Money(
                          row['balance'] as int,
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => openPage<void>(
                          context,
                          WalletDetail(widget.ledger, row, widget.changed),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
      if (!archived)
        SafeArea(
          top: false,
          minimum: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () async {
                if (await openPage<bool>(context, WalletForm(widget.ledger)) ==
                        true &&
                    mounted) {
                  widget.changed();
                }
              },
              icon: const Icon(Icons.add),
              label: const Text('Tambah dompet'),
            ),
          ),
        ),
    ],
  );
}

class WalletDetail extends StatefulWidget {
  const WalletDetail(this.ledger, this.initial, this.changed, {super.key});
  final Ledger ledger;
  final RowData initial;
  final VoidCallback changed;
  @override
  State<WalletDetail> createState() => _WalletDetailState();
}

class _WalletDetailState extends State<WalletDetail> {
  late final int id = widget.initial['id'] as int;
  late Future<RowData> wallet = load();
  int revision = 0;
  bool busy = false;

  Future<RowData> load() async =>
      (await widget.ledger.wallets()).firstWhere((row) => row['id'] == id);
  void refresh() => setState(() {
    wallet = load();
    revision++;
  });

  void changed() {
    widget.changed();
    refresh();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Detail dompet')),
    body: SafeArea(
      top: false,
      child: QueryView(
        future: wallet,
        retry: refresh,
        content: (row) => EntryList(
          key: ValueKey(revision),
          ledger: widget.ledger,
          predicate: 'e.wallet_id = ?',
          args: [id],
          onChange: changed,
          empty: 'Belum ada transaksi untuk dompet ini',
          header: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                row['name'] as String,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              BalancePanel('Saldo saat ini', row['balance'] as int),
              if (!active(row))
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: Text('Dompet diarsipkan'),
                ),
              const SizedBox(height: 16),
              if (active(row))
                FilledButton.icon(
                  onPressed: busy
                      ? null
                      : () async {
                          if (await openPage<bool>(
                                    context,
                                    EntryForm(
                                      widget.ledger,
                                      wallet: id,
                                      initialKind: 'income',
                                      onCategoriesChanged: changed,
                                    ),
                                  ) ==
                                  true &&
                              mounted) {
                            changed();
                          }
                        },
                  icon: const Icon(Icons.add),
                  label: const Text('Tambah saldo'),
                ),
              OutlinedButton(
                onPressed: busy
                    ? null
                    : () async {
                        if (await openPage<bool>(
                                  context,
                                  WalletForm(widget.ledger, row: row),
                                ) ==
                                true &&
                            mounted) {
                          changed();
                        }
                      },
                child: const Text('Ubah dompet'),
              ),
              TextButton(
                onPressed: busy
                    ? null
                    : () async {
                        final archive = active(row);
                        if (archive &&
                            !await confirm(
                              context,
                              'Arsipkan dompet?',
                              'Saldo gabungan akan mengecualikan dompet ini. Riwayat transaksi tetap tersedia.',
                              confirmLabel: 'Arsipkan',
                            )) {
                          return;
                        }
                        if (!context.mounted) return;
                        setState(() => busy = true);
                        final saved = await saveAction(
                          context,
                          () => widget.ledger.save('wallets', {
                            'archived': archive ? 1 : 0,
                          }, id),
                        );
                        if (!mounted) return;
                        setState(() => busy = false);
                        if (saved) changed();
                      },
                child: Text(active(row) ? 'Arsipkan' : 'Aktifkan kembali'),
              ),
              const SizedBox(height: 16),
              Text(
                'Transaksi dompet',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class WalletForm extends StatefulWidget {
  const WalletForm(this.ledger, {super.key, this.row});
  final Ledger ledger;
  final RowData? row;
  @override
  State<WalletForm> createState() => _WalletFormState();
}

class _WalletFormState extends State<WalletForm> {
  final form = GlobalKey<FormState>();
  late final name = TextEditingController(text: widget.row?['name'] as String?);
  final opening = TextEditingController(text: '0');
  bool busy = false;

  @override
  void dispose() {
    name.dispose();
    opening.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (busy || !form.currentState!.validate()) return;
    setState(() => busy = true);
    final saved = await saveAction(
      context,
      () => widget.ledger.save('wallets', {
        'name': name.text.trim(),
        if (widget.row == null)
          'opening': RupiahInputFormatter.parse(opening.text)!,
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
      title: Text(widget.row == null ? 'Tambah dompet' : 'Ubah dompet'),
    ),
    body: Form(
      key: form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: ListView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.all(16),
              children: [
                TextFormField(
                  controller: name,
                  decoration: const InputDecoration(
                    labelText: 'Nama dompet',
                    hintText: 'Misalnya Tunai',
                  ),
                  maxLength: 60,
                  validator: requiredName,
                ),
                if (widget.row == null)
                  TextFormField(
                    controller: opening,
                    keyboardType: TextInputType.number,
                    inputFormatters: const [RupiahInputFormatter()],
                    style: Theme.of(context).textTheme.headlineSmall,
                    decoration: const InputDecoration(
                      labelText: 'Saldo awal',
                      prefixText: 'Rp ',
                      helperText:
                          'Saldo awal berada di luar laporan pemasukan.',
                    ),
                    validator: (value) =>
                        RupiahInputFormatter.parse(value ?? '') == null
                        ? 'Masukkan saldo awal'
                        : null,
                  ),
              ],
            ),
          ),
          SafeArea(
            top: false,
            minimum: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: FilledButton.icon(
              onPressed: busy ? null : submit,
              icon: const Icon(Icons.check),
              label: Text(busy ? 'Menyimpan…' : 'Simpan dompet'),
            ),
          ),
        ],
      ),
    ),
  );
}
