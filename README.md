# Aplikasi Kelola Uang

Aplikasi Flutter untuk mencatat pemasukan, pengeluaran, dan saldo dompet pribadi di HP. Rupiah (IDR) dan bahasa Indonesia menjadi default. Seluruh fitur inti berjalan offline, tanpa akun, hosting, atau backend.

## Fitur yang direncanakan

| Area | Yang bisa dilakukan |
| --- | --- |
| Dashboard | Lihat saldo gabungan dompet aktif, total pemasukan, total pengeluaran, selisih, tren harian, dan rincian pengeluaran per kategori. Pilih 7 atau 30 hari terakhir, termasuk hari ini. Saldo gabungan menampilkan saldo saat ini. |
| Transaksi | Tambah, lihat, ubah, dan hapus pemasukan atau pengeluaran. Isi nominal, tanggal, kategori yang sesuai jenis transaksi, dompet, dan catatan opsional. |
| Kategori | Pakai kategori awal seperti Gaji, Bonus, Makan, dan Transportasi. Tambah, ubah, serta arsipkan kategori pemasukan dan pengeluaran. |
| Riwayat | Lihat ringkasan dan daftar transaksi untuk minggu, bulan, tahun, atau rentang tanggal pilihan. Pindah periode dan filter menurut jenis, dompet, serta kategori. Buka transaksi dari daftar. |
| Dompet | Buat beberapa dompet seperti Tunai, Rekening, dan E-wallet. Isi saldo awal saat membuat dompet dan gunakan aksi **Tambah saldo** untuk mencatat pemasukan ke dompet yang dipilih. Lihat saldo dan transaksi per dompet, ubah nama, serta arsipkan dompet. |
| Pengaturan | Pilih tema Sistem, Terang, atau Gelap. Simpan pilihan tema secara lokal. |

## Aturan pencatatan

- Saldo dompet dihitung dari saldo awal ditambah seluruh pemasukan dan dikurangi seluruh pengeluaran. Saldo awal berada di luar laporan pemasukan. Perubahan dan penghapusan transaksi langsung tercermin pada saldo dan laporan.
- Simpan nominal sebagai bilangan bulat rupiah. Transaksi membutuhkan nominal positif, kategori sesuai jenis, dan satu dompet. Dompet baru boleh dimulai dengan saldo nol.
- Minggu dimulai hari Senin. Gunakan tanggal lokal perangkat dan sertakan tanggal awal serta akhir dalam laporan. Hari tanpa transaksi tetap muncul pada tren harian.
- Data yang diarsipkan tetap tersedia pada transaksi lama dan laporan. Hanya opsi aktif yang dapat dipilih untuk transaksi baru. Riwayat mencakup dompet yang diarsipkan.

## Penyimpanan dan distribusi

Gunakan database lokal persisten berbasis SQLite di direktori data aplikasi. Data harus tetap tersedia saat aplikasi ditutup atau HP direstart. Cache sementara boleh dipakai untuk hasil perhitungan yang dapat dibuat ulang. Penghapusan data aplikasi atau uninstall dapat menghapus data lokal.

Utamakan Android sebagai rilis pertama dengan APK yang bisa dipasang langsung. Gunakan kueri agregat sesuai periode, indeks tanggal dan dompet, daftar yang dimuat bertahap, serta aset kecil untuk menjaga aplikasi ringan.

## Acuan sebelum implementasi

- [STITCH.txt](STITCH.txt) berisi prompt Google Stitch untuk 10 layar.
- [DESIGN.md](DESIGN.md) memuat aturan visual dan perilaku antarmuka.
- [AGENTS.md](AGENTS.md) memandu Codex saat implementasi.
- [RULES.md](RULES.md) mengatur verifikasi dan commit per fitur.

Status saat ini adalah persiapan spesifikasi. Implementasi Flutter dimulai setelah desain Stitch dipilih.
