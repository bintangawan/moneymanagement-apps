part of 'main.dart';

String kindLabel(String kind) => kind == 'income' ? 'Pemasukan' : 'Pengeluaran';
bool active(RowData row) => row['archived'] == 0;

Future<bool> confirm(
  BuildContext context,
  String title,
  String message,
) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(title),
          ),
        ],
      ),
    ) ??
    false;

Future<T?> openPage<T>(BuildContext context, Widget page) =>
    Navigator.of(context).push<T>(MaterialPageRoute(builder: (_) => page));

class QueryView<T> extends StatelessWidget {
  const QueryView({
    super.key,
    required this.future,
    required this.content,
    required this.retry,
  });
  final Future<T> future;
  final Widget Function(T) content;
  final VoidCallback retry;

  @override
  Widget build(BuildContext context) => FutureBuilder<T>(
    future: future,
    builder: (_, snapshot) {
      if (snapshot.hasError) {
        return Center(
          child: TextButton(
            onPressed: retry,
            child: const Text('Gagal memuat. Coba lagi'),
          ),
        );
      }
      if (!snapshot.hasData) {
        return const Center(child: CircularProgressIndicator());
      }
      return content(snapshot.requireData);
    },
  );
}

class CategoriesPage extends StatefulWidget {
  const CategoriesPage(this.ledger, {super.key});
  final Ledger ledger;
  @override
  State<CategoriesPage> createState() => _CategoriesPageState();
}

class _CategoriesPageState extends State<CategoriesPage> {
  String kind = 'income';
  bool archived = false;
  late Future<List<RowData>> data = widget.ledger.categories();
  void refresh() => setState(() => data = widget.ledger.categories());

  Future<void> edit([RowData? row]) async {
    if (await openPage<bool>(context, CategoryForm(widget.ledger, kind, row)) ==
            true &&
        mounted) {
      refresh();
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Kategori')),
    body: QueryView(
      future: data,
      retry: refresh,
      content: (rows) {
        final visible = rows
            .where((row) => row['kind'] == kind && active(row) != archived)
            .toList();
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            KindPicker(kind, (value) => setState(() => kind = value)),
            SwitchListTile(
              title: const Text('Tampilkan arsip'),
              value: archived,
              onChanged: (value) => setState(() => archived = value),
            ),
            if (visible.isEmpty)
              const EmptyMessage('Belum ada kategori di sini'),
            for (final row in visible)
              ListTile(
                title: Text(row['name'] as String),
                leading: const Icon(Icons.label_outline),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => edit(row),
              ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: edit,
              icon: const Icon(Icons.add),
              label: const Text('Tambah kategori'),
            ),
          ],
        );
      },
    ),
  );
}

class KindPicker extends StatelessWidget {
  const KindPicker(this.kind, this.change, {super.key});
  final String kind;
  final ValueChanged<String>? change;
  @override
  Widget build(BuildContext context) => SegmentedButton<String>(
    segments: const [
      ButtonSegment(value: 'income', label: Text('Pemasukan')),
      ButtonSegment(value: 'expense', label: Text('Pengeluaran')),
    ],
    selected: {kind},
    onSelectionChanged: change == null
        ? null
        : (value) => change!(value.single),
  );
}

class CategoryForm extends StatefulWidget {
  const CategoryForm(this.ledger, this.kind, this.row, {super.key});
  final Ledger ledger;
  final String kind;
  final RowData? row;
  @override
  State<CategoryForm> createState() => _CategoryFormState();
}

class _CategoryFormState extends State<CategoryForm> {
  final form = GlobalKey<FormState>();
  late final name = TextEditingController(text: widget.row?['name'] as String?);
  late String kind = widget.row?['kind'] as String? ?? widget.kind;
  late final Future<bool> used = widget.row == null
      ? Future.value(false)
      : widget.ledger.categoryUsed(widget.row!['id'] as int);
  bool busy = false;

  @override
  void dispose() {
    name.dispose();
    super.dispose();
  }

  Future<void> write(RowData data) async {
    if (busy) return;
    setState(() => busy = true);
    final saved = await saveAction(
      context,
      () => widget.ledger.save('categories', data, widget.row?['id'] as int?),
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
      title: Text(widget.row == null ? 'Tambah kategori' : 'Ubah kategori'),
    ),
    body: Form(
      key: form,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextFormField(
            controller: name,
            maxLength: 60,
            decoration: const InputDecoration(labelText: 'Nama kategori'),
            validator: requiredName,
          ),
          const SizedBox(height: 12),
          FutureBuilder(
            future: used,
            builder: (_, state) => KindPicker(
              kind,
              state.data == false && !busy
                  ? (value) => setState(() => kind = value)
                  : null,
            ),
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: busy
                ? null
                : () {
                    if (form.currentState!.validate()) {
                      write({'name': name.text.trim(), 'kind': kind});
                    }
                  },
            child: const Text('Simpan'),
          ),
          if (widget.row != null)
            TextButton(
              onPressed: busy
                  ? null
                  : () async {
                      final archive = active(widget.row!);
                      if (archive &&
                          !await confirm(
                            context,
                            'Arsipkan',
                            'Kategori tetap tampil pada transaksi yang sudah dicatat.',
                          )) {
                        return;
                      }
                      if (mounted) await write({'archived': archive ? 1 : 0});
                    },
              child: Text(
                active(widget.row!) ? 'Arsipkan' : 'Aktifkan kembali',
              ),
            ),
        ],
      ),
    ),
  );
}

String? requiredName(String? value) =>
    (value ?? '').trim().isEmpty ? 'Masukkan nama' : null;
