import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kelola_uang/app/kelola_uang_app.dart';
import 'package:kelola_uang/data/ledger.dart';

import 'host_sqlite.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    final font = FontLoader('Hanken Grotesk');
    for (final weight in ['Regular', 'SemiBold', 'Bold']) {
      font.addFont(rootBundle.load('assets/fonts/HankenGrotesk-$weight.ttf'));
    }
    await font.load();
  });

  for (final (mode, label, size, textScale) in [
    (ThemeMode.light, 'Terang', const Size(390, 844), 1.0),
    (ThemeMode.dark, 'Gelap', const Size(390, 844), 1.0),
    (ThemeMode.light, 'Terang', const Size(320, 640), 1.65),
    (ThemeMode.dark, 'Gelap', const Size(320, 640), 1.65),
  ]) {
    final viewport = '${size.width} x ${size.height}, ${textScale}x text';
    testWidgets('uses the financial screens in $label at $viewport', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.platformDispatcher.textScaleFactorTestValue = textScale;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetViewInsets);

      await tester.runAsync(() async {
        final directory = await useTemporarySqlite();
        addTearDown(() async {
          final ledger = await Ledger.open();
          await ledger.db.close();
          await directory.delete(recursive: true);
        });
      });

      Future<void> frame() async {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 8)),
        );
        await tester.pump(const Duration(milliseconds: 80));
      }

      Future<void> rendered(Finder finder) async {
        for (var trial = 0; trial < 80; trial++) {
          if (finder.evaluate().isNotEmpty) break;
          await frame();
        }
        expect(finder, findsWidgets);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
      }

      Future<void> tap(Finder finder) async {
        await rendered(finder);
        for (var trial = 0; trial < 16; trial++) {
          await tester.ensureVisible(finder);
          if (finder.hitTestable().evaluate().isNotEmpty) break;
          await frame();
        }
        expect(finder.hitTestable(), findsWidgets);
        await tester.tap(finder);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
      }

      Future<void> text(String value) async {
        final matches = find.text(value);
        await rendered(matches);
        await tap(matches.last);
      }

      Future<void> tab(String value) =>
          tap(find.widgetWithText(NavigationDestination, value));
      Finder field(String value) => find.widgetWithText(TextFormField, value);
      Future<void> enter(String label, String value) async {
        final input = field(label);
        await rendered(input);
        await tester.ensureVisible(input);
        await tester.enterText(input, value);
        await tester.pump();
      }

      Future<void> choose(String label, String value) async {
        await tap(find.widgetWithText(DropdownButtonFormField<int>, label));
        await text(value);
      }

      Future<void> wallet(String name, String amount) async {
        await text('Tambah dompet');
        await enter('Nama dompet', name);
        await enter('Saldo awal', amount);
        await text('Simpan dompet');
        await rendered(find.text(name));
      }

      await tester.pumpWidget(const KelolaUang());
      await rendered(find.text('Total saldo saat ini'));
      await tab('Pengaturan');
      await text(label);
      for (var retry = 0; retry < 30; retry++) {
        if (tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode ==
            mode) {
          break;
        }
        await frame();
      }
      expect(
        tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
        mode,
      );

      await tab('Dompet');
      await wallet('Bank', '20000');
      await wallet('Tunai', '100000');
      await text('Tunai');
      await rendered(find.text('Rp100.000'));
      await text('Tambah saldo');
      await rendered(find.text('Catat transaksi'));
      await enter('Nominal', '10000');
      expect(
        tester.widget<TextFormField>(field('Nominal')).controller?.text,
        '10.000',
      );
      tester.view.viewInsets = const FakeViewPadding(bottom: 280);
      await tester.pump();
      expect(
        tester.getBottomLeft(find.text('Simpan transaksi')).dy,
        lessThan(size.height - 280),
      );
      tester.view.resetViewInsets();
      await tester.pump();
      await choose('Kategori', 'Gaji');
      await text('Simpan transaksi');
      await rendered(find.text('Rp110.000'));
      await tap(find.byType(BackButton));

      await tab('Dashboard');
      await rendered(find.text('Rp130.000'));
      await text('30 hari');
      await rendered(find.text('Tren arus kas harian'));
      expect(tester.widget<Slider>(find.byType(Slider)).value, 29);
      await tap(find.byType(Slider));
      expect(tester.widget<Slider>(find.byType(Slider)).value, lessThan(29));
      await tab('Riwayat');
      await text('Gaji');
      await rendered(find.text('+Rp10.000'));
      await text('Ubah transaksi');
      await text('Pengeluaran');
      await text('Simpan transaksi');
      await rendered(find.text('Pilih kategori'));
      await choose('Kategori', 'Makan');
      await choose('Dompet', 'Bank');
      await text('Simpan transaksi');
      await rendered(find.text('−Rp10.000'));

      await tab('Pengaturan');
      await text('Kelola kategori');
      await text('Tambah kategori');
      await enter('Nama kategori', 'Hadiah');
      await text('Simpan kategori');
      await rendered(find.text('Hadiah'));
      await text('Pengeluaran');
      await text('Makan');
      await rendered(
        find.text('Jenis terkunci karena kategori sudah digunakan.'),
      );
      await text('Arsipkan');
      await rendered(find.text('Arsipkan kategori?'));
      await text('Arsipkan');
      await rendered(find.text('Lihat arsip'));
      await text('Lihat arsip');
      await rendered(find.text('Makan'));
      await tap(find.byType(BackButton));

      await tab('Dompet');
      await text('Bank');
      await rendered(find.text('Rp10.000'));
      await text('Ubah dompet');
      expect(find.text('Saldo awal'), findsNothing);
      await enter('Nama dompet', 'Rekening');
      await text('Simpan dompet');
      await rendered(find.text('Rekening'));
      await text('Arsipkan');
      await rendered(find.text('Arsipkan dompet?'));
      await text('Arsipkan');
      await rendered(find.text('Dompet diarsipkan'));
      await tap(find.byType(BackButton));
      await text('Arsip');
      await rendered(find.text('Rekening'));

      await tab('Riwayat');
      await text('Minggu');
      await tap(find.byTooltip('Periode sebelumnya'));
      await tap(find.byTooltip('Periode berikutnya'));
      await text('Tahun');
      await text('Rentang');
      await rendered(find.text('Pilih rentang tanggal'));
      await text('7 hari terakhir');
      await text('Terapkan filter');
      await rendered(find.text('Makan'));
      await text('Filter transaksi');
      await choose('Dompet', 'Rekening (arsip)');
      await choose('Kategori', 'Makan (arsip)');
      await text('Terapkan');
      await rendered(find.text('Makan'));
      await text('Filter transaksi (2 aktif)');
      await tap(find.widgetWithText(DropdownButtonFormField<String>, 'Jenis'));
      await text('Pemasukan');
      await text('Terapkan');
      await rendered(find.text('Tidak ada transaksi untuk filter ini'));

      await tester.pumpWidget(const SizedBox());
      await tester.runAsync(() async {
        final ledger = await Ledger.open();
        await ledger.db.close();
      });
      await tester.pumpWidget(const KelolaUang());
      await rendered(find.text('Rp100.000'));
      expect(
        tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
        mode,
      );

      await tab('Riwayat');
      await text('Makan');
      await text('Hapus transaksi');
      await rendered(find.text('Hapus transaksi?'));
      await text('Hapus');
      await rendered(find.text('Belum ada transaksi pada periode ini'));
      await tab('Dashboard');
      await text('Catat transaksi');
      await enter('Nominal', '5000');
      await choose('Kategori', 'Belanja');
      await tester.runAsync(() async {
        final ledger = await Ledger.open();
        await ledger.db.close();
      });
      await text('Simpan transaksi');
      await rendered(find.text('Gagal menyimpan perubahan. Coba lagi.'));
      expect(find.text('Simpan transaksi'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
