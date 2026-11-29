import 'package:flutter/material.dart';

import 'package:kelola_uang/data/ledger.dart';
import 'package:kelola_uang/features/categories/categories_page.dart';
import 'package:kelola_uang/shared/ui_actions.dart';

class SettingsPage extends StatelessWidget {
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
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(16),
    children: [
      Text('Tema', style: Theme.of(context).textTheme.titleMedium),
      RadioGroup<ThemeMode>(
        groupValue: mode,
        onChanged: (value) async {
          if (value != null) {
            await saveAction(context, () => changeTheme(value));
          }
        },
        child: const Column(
          children: [
            RadioListTile(value: ThemeMode.system, title: Text('Sistem')),
            RadioListTile(value: ThemeMode.light, title: Text('Terang')),
            RadioListTile(value: ThemeMode.dark, title: Text('Gelap')),
          ],
        ),
      ),
      ListTile(
        leading: const Icon(Icons.category_outlined),
        title: const Text('Kelola kategori'),
        onTap: () async {
          await openPage<void>(context, CategoriesPage(ledger));
          if (context.mounted) categoriesChanged();
        },
      ),
      const ListTile(
        leading: Icon(Icons.phone_android),
        title: Text('Data tersimpan di perangkat ini'),
      ),
    ],
  );
}
