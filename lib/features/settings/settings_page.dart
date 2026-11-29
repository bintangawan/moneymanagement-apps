import 'package:flutter/material.dart';

import 'package:kelola_uang/data/ledger.dart';
import 'package:kelola_uang/features/categories/categories_page.dart';
import 'package:kelola_uang/shared/finance_widgets.dart';
import 'package:kelola_uang/shared/ui_actions.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({
    super.key,
    required this.ledger,
    required this.mode,
    required this.changeTheme,
    required this.categoriesChanged,
  });

  final Ledger ledger;
  final ThemeMode mode;
  final Future<void> Function(ThemeMode) changeTheme;
  final VoidCallback categoriesChanged;

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  bool saving = false;

  Future<void> selectTheme(Set<ThemeMode> selection) async {
    if (saving || selection.single == widget.mode) return;
    setState(() => saving = true);
    await saveAction(context, () => widget.changeTheme(selection.single));
    if (mounted) setState(() => saving = false);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        FinanceCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const FinanceIcon(Icons.palette_outlined),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text('Tampilan', style: theme.textTheme.titleMedium),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const Text('Tema aplikasi'),
              const SizedBox(height: 8),
              SegmentedButton<ThemeMode>(
                segments: const [
                  ButtonSegment(value: ThemeMode.system, label: Text('Sistem')),
                  ButtonSegment(value: ThemeMode.light, label: Text('Terang')),
                  ButtonSegment(value: ThemeMode.dark, label: Text('Gelap')),
                ],
                showSelectedIcon: false,
                selected: {widget.mode},
                onSelectionChanged: saving ? null : selectTheme,
              ),
              if (saving) const LinearProgressIndicator(),
            ],
          ),
        ),
        const SizedBox(height: 12),
        FinanceCard(
          padding: EdgeInsets.zero,
          child: ListTile(
            leading: const FinanceIcon(Icons.category_outlined),
            title: const Text('Kelola kategori'),
            subtitle: const Text('Kategori pemasukan dan pengeluaran'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => openPage<void>(
              context,
              CategoriesPage(
                widget.ledger,
                onChanged: widget.categoriesChanged,
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        const FinanceCard(
          tinted: true,
          padding: EdgeInsets.zero,
          child: ListTile(
            leading: FinanceIcon(Icons.phonelink_lock_outlined),
            title: Text('Data tersimpan di perangkat ini'),
            subtitle: Text('Catatan keuangan dapat diakses saat offline.'),
          ),
        ),
      ],
    );
  }
}
