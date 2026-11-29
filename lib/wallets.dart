part of 'main.dart';

int balanceOf(Iterable<RowData> wallets) =>
    wallets.where(active).fold(0, (sum, row) => sum + (row['balance'] as int));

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
  Widget build(BuildContext context) => QueryView(
    future: data,
    retry: refresh,
    content: (rows) {
      final visible = rows.where((row) => active(row) != archived).toList();
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          BalancePanel('Saldo gabungan', balanceOf(rows)),
          const SizedBox(height: 12),
          SwitchListTile(
            title: const Text('Tampilkan arsip'),
            value: archived,
            onChanged: (value) => setState(() => archived = value),
          ),
          if (visible.isEmpty)
            EmptyMessage(
              archived
                  ? 'Belum ada dompet yang diarsipkan'
                  : 'Tambahkan dompet untuk mulai mencatat',
            ),
          for (final row in visible)
            ListTile(
              leading: const Icon(Icons.account_balance_wallet_outlined),
              title: Text(row['name'] as String),
              subtitle: Money(row['balance'] as int),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => openPage<void>(
                context,
                WalletDetail(widget.ledger, row, widget.changed),
              ),
            ),
          const SizedBox(height: 16),
          FilledButton.icon(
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
        ],
      );
    },
  );
}

class BalancePanel extends StatelessWidget {
  const BalancePanel(this.label, this.balance, {super.key});
  final String label;
  final int balance;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.colorScheme.primary,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: TextStyle(color: theme.colorScheme.onPrimary)),
            const SizedBox(height: 8),
            Money(
              balance,
              style: theme.textTheme.headlineLarge?.copyWith(
                color: theme.colorScheme.onPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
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
    body: QueryView(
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
            BalancePanel(row['name'] as String, row['balance'] as int),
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
                            'Arsipkan',
                            'Dompet akan dikeluarkan dari saldo gabungan. Transaksi lama tetap ada.',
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
        if (widget.row == null) 'opening': int.parse(opening.text),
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
      child: ListView(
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
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(12),
              ],
              decoration: const InputDecoration(
                labelText: 'Saldo awal',
                prefixText: 'Rp ',
                helperText: 'Saldo awal berada di luar laporan pemasukan.',
              ),
              validator: (value) => int.tryParse(value ?? '') == null
                  ? 'Masukkan saldo awal'
                  : null,
            ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: busy ? null : submit,
            child: const Text('Simpan'),
          ),
        ],
      ),
    ),
  );
}
