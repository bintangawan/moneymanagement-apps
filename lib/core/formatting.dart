String dateKey(DateTime date) => date.toIso8601String().substring(0, 10);

String rupiah(int amount) {
  final digits = amount.abs().toString().replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (_) => '.',
  );
  return '${amount < 0 ? '−' : ''}Rp$digits';
}

String kindLabel(String kind) => kind == 'income' ? 'Pemasukan' : 'Pengeluaran';
