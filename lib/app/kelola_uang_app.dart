import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'package:kelola_uang/app/finance_theme.dart';
import 'package:kelola_uang/app/home.dart';
import 'package:kelola_uang/data/ledger.dart';

class KelolaUang extends StatefulWidget {
  const KelolaUang({super.key});
  @override
  State<KelolaUang> createState() => _KelolaUangState();
}

class _KelolaUangState extends State<KelolaUang> {
  late Future<Ledger> opening = open();
  ThemeMode mode = ThemeMode.system;

  Future<Ledger> open() async {
    final ledger = await Ledger.open();
    final saved = await ledger.theme();
    if (mounted) {
      setState(() => mode = ThemeMode.values.byName(saved ?? 'system'));
    }
    return ledger;
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Kelola Uang',
    debugShowCheckedModeBanner: false,
    locale: const Locale('id', 'ID'),
    supportedLocales: const [Locale('id', 'ID')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    theme: financeTheme(Brightness.light),
    darkTheme: financeTheme(Brightness.dark),
    themeMode: mode,
    home: FutureBuilder<Ledger>(
      future: opening,
      builder: (context, state) {
        if (state.hasError) {
          return Scaffold(
            body: Center(
              child: FilledButton(
                onPressed: () => setState(() {
                  opening = open();
                }),
                child: const Text('Gagal membuka data. Coba lagi'),
              ),
            ),
          );
        }
        if (!state.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        return Home(
          ledger: state.requireData,
          mode: mode,
          changeTheme: (value) async {
            await state.requireData.saveTheme(value.name);
            if (mounted) setState(() => mode = value);
          },
        );
      },
    ),
  );
}
