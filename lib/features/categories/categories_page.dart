import 'package:flutter/material.dart';

import 'package:kelola_uang/data/ledger.dart';
import 'package:kelola_uang/shared/finance_widgets.dart';
import 'package:kelola_uang/shared/ui_actions.dart';

class CategoriesPage extends StatefulWidget {
  const CategoriesPage(this.ledger, {super.key, this.onChanged});
  final VoidCallback? onChanged;
  final Ledger ledger;
  @override
  State<CategoriesPage> createState() => _CategoriesPageState();
}

class _CategoriesPageState extends State<CategoriesPage> {
  String kind = 'income';
  bool archived = false;
  late Future<List<RowData>> data = widget.ledger.categories();
  void refresh() => setState(() {
    data = widget.ledger.categories();
  });

  Future<void> edit([RowData? row]) async {
    if (await openPage<bool>(context, CategoryForm(widget.ledger, kind, row)) ==
            true &&
        mounted) {
      refresh();
      widget.onChanged?.call();
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Kategori')),
    body: Column(
      children: [
        Expanded(
          child: QueryView(
            future: data,
            retry: refresh,
            content: (rows) {
              final visible = rows
                  .where(
                    (row) => row['kind'] == kind && active(row) != archived,
                  )
                  .toList();
              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  KindPicker(kind, (value) => setState(() => kind = value)),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          archived ? 'Kategori arsip' : 'Kategori aktif',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () => setState(() => archived = !archived),
                        icon: Icon(
                          archived
                              ? Icons.arrow_back
                              : Icons.inventory_2_outlined,
                        ),
                        label: Text(archived ? 'Aktif' : 'Lihat arsip'),
                      ),
                    ],
                  ),
                  if (visible.isEmpty)
                    const EmptyMessage('Belum ada kategori di sini'),
                  for (final row in visible)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: FinanceCard(
                        padding: EdgeInsets.zero,
                        child: ListTile(
                          title: Text(row['name'] as String),
                          leading: FinanceIcon(
                            Icons.label_outline,
                            expense: kind == 'expense',
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => edit(row),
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
            minimum: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: edit,
                icon: const Icon(Icons.add),
                label: const Text('Tambah kategori'),
              ),
            ),
          ),
      ],
    ),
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
      () => widget.ledger.saveCategory(data, widget.row?['id'] as int?),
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
    body: SafeArea(
      top: false,
      child: Form(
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
            Text(
              'Jenis kategori',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            FutureBuilder(
              future: used,
              builder: (_, state) {
                final locked = state.data == true;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    KindPicker(
                      kind,
                      state.data == false && !busy
                          ? (value) => setState(() => kind = value)
                          : null,
                    ),
                    if (locked)
                      const ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(Icons.lock_outline),
                        title: Text(
                          'Jenis terkunci karena kategori sudah digunakan.',
                        ),
                      ),
                    if (state.hasError)
                      const Text(
                        'Gagal memeriksa jenis kategori. Nama masih bisa diubah.',
                      ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed:
                          busy || state.connectionState != ConnectionState.done
                          ? null
                          : () {
                              if (form.currentState!.validate()) {
                                write({
                                  'name': name.text.trim(),
                                  if (state.data == false) 'kind': kind,
                                });
                              }
                            },
                      icon: const Icon(Icons.check),
                      label: Text(busy ? 'Menyimpan…' : 'Simpan kategori'),
                    ),
                  ],
                );
              },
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
                              'Arsipkan kategori?',
                              'Kategori tetap tampil pada transaksi yang sudah dicatat.',
                              confirmLabel: 'Arsipkan',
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
    ),
  );
}
