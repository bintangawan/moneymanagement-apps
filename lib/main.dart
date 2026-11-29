import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'ledger.dart';

part 'categories.dart';
part 'transactions.dart';
part 'wallets.dart';
part 'history.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const KelolaUang());
}

ThemeData financeTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final surface = dark ? const Color(0xff19241e) : Colors.white;
  final background = dark ? const Color(0xff101713) : const Color(0xfff4f8f5);
  final primary = dark ? const Color(0xff83e3b4) : const Color(0xff176449);
  final text = dark ? const Color(0xffedf6f0) : const Color(0xff13251d);
  final scheme =
      ColorScheme.fromSeed(seedColor: primary, brightness: brightness).copyWith(
        primary: primary,
        onPrimary: dark ? const Color(0xff10241b) : Colors.white,
        surface: surface,
        onSurface: text,
        onSurfaceVariant: dark
            ? const Color(0xffafc2b7)
            : const Color(0xff456057),
        tertiary: dark ? const Color(0xffffab82) : const Color(0xff9a431e),
        secondary: dark ? const Color(0xffa6b9ff) : const Color(0xff3556a8),
      );
  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: background,
    visualDensity: VisualDensity.standard,
    appBarTheme: AppBarTheme(
      backgroundColor: background,
      foregroundColor: text,
    ),
    navigationBarTheme: NavigationBarThemeData(backgroundColor: surface),
    inputDecorationTheme: const InputDecorationTheme(
      border: OutlineInputBorder(),
    ),
  );
}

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
                onPressed: () => setState(() => opening = open()),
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

class Home extends StatefulWidget {
  const Home({
    super.key,
    required this.ledger,
    required this.mode,
    required this.changeTheme,
  });
  final Ledger ledger;
  final ThemeMode mode;
  final Future<void> Function(ThemeMode) changeTheme;
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  int index = 0;
  int revision = 0;
  void refresh() => setState(() => revision++);
  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      Center(
        child: FilledButton(
          onPressed: () async {
            if (await openPage<bool>(context, EntryForm(widget.ledger)) ==
                    true &&
                mounted)
              refresh();
          },
          child: const Text('Catat transaksi'),
        ),
      ),
      HistoryPage(widget.ledger, revision, refresh),
      WalletsPage(widget.ledger, refresh, revision),
      ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Tema', style: Theme.of(context).textTheme.titleMedium),
          RadioGroup<ThemeMode>(
            groupValue: widget.mode,
            onChanged: (value) async {
              if (value != null) {
                await saveAction(context, () => widget.changeTheme(value));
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
            onTap: () => openPage<void>(context, CategoriesPage(widget.ledger)),
          ),
          const ListTile(
            leading: Icon(Icons.phone_android),
            title: Text('Data tersimpan di perangkat ini'),
          ),
        ],
      ),
    ];
    const destinations = [
      NavigationDestination(
        icon: Icon(Icons.dashboard_outlined),
        label: 'Dashboard',
      ),
      NavigationDestination(icon: Icon(Icons.history), label: 'Riwayat'),
      NavigationDestination(
        icon: Icon(Icons.account_balance_wallet_outlined),
        label: 'Dompet',
      ),
      NavigationDestination(
        icon: Icon(Icons.settings_outlined),
        label: 'Pengaturan',
      ),
    ];
    return Scaffold(
      appBar: AppBar(
        title: Text(index == 0 ? 'Kelola Uang' : destinations[index].label),
      ),
      body: SafeArea(
        top: false,
        child: IndexedStack(index: index, children: pages),
      ),
      bottomNavigationBar: NavigationBar(
        destinations: destinations,
        selectedIndex: index,
        onDestinationSelected: (value) => setState(() => index = value),
      ),
    );
  }
}

class EmptyMessage extends StatelessWidget {
  const EmptyMessage(this.message, {super.key});
  final String message;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(24),
    child: Center(child: Text(message, textAlign: TextAlign.center)),
  );
}

class Money extends StatelessWidget {
  const Money(this.amount, {super.key, this.prefix = '', this.style});
  final int amount;
  final String prefix;
  final TextStyle? style;
  @override
  Widget build(BuildContext context) => Text(
    '$prefix${rupiah(amount)}',
    style: (style ?? DefaultTextStyle.of(context).style).copyWith(
      fontFeatures: const [FontFeature.tabularFigures()],
    ),
  );
}

Future<bool> saveAction(
  BuildContext context,
  Future<void> Function() action,
) async {
  try {
    await action();
    return true;
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gagal menyimpan perubahan. Coba lagi.')),
      );
    }
    return false;
  }
}
