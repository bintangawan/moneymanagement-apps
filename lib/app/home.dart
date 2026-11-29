import 'package:flutter/material.dart';

import 'package:kelola_uang/data/ledger.dart';
import 'package:kelola_uang/features/dashboard/dashboard_page.dart';
import 'package:kelola_uang/features/history/history_page.dart';
import 'package:kelola_uang/features/settings/settings_page.dart';
import 'package:kelola_uang/features/wallets/wallets_page.dart';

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
      DashboardPage(widget.ledger, revision, refresh),
      HistoryPage(widget.ledger, revision, refresh),
      WalletsPage(widget.ledger, refresh, revision),
      SettingsPage(
        ledger: widget.ledger,
        mode: widget.mode,
        changeTheme: widget.changeTheme,
        categoriesChanged: refresh,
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
