# Desain Aplikasi Kelola Uang

Hasil Google Stitch yang dipilih pengguna menjadi acuan visual. Gunakan aturan di bawah saat menilai desain dan saat menerjemahkannya ke Flutter. Selaraskan token dengan desain terpilih sebelum implementasi.

## Arah visual

- Gunakan latar putih kehijauan, teks gelap, aksen hijau segar, serta aksen jingga dan biru untuk data. Tampilkan saldo sebagai fokus utama dashboard. Beri ruang lebih banyak pada nominal dan grafik.
- Gunakan satu keluarga huruf sans yang mudah dibaca dengan angka tabular jika tersedia. Format nilai seperti `Rp1.250.000`. Pakai tanda `+` dan `−` pada transaksi agar arah arus uang terbaca bersama label dan ikon.
- Pilih permukaan datar, garis pemisah halus, dan sudut 12–16 dp untuk kartu yang memang perlu dikelompokkan. Sisakan gradien, ilustrasi, dan ornamen jika tidak membantu pengguna memahami informasi atau melakukan aksi.
- Terapkan skala spasi 4, 8, 12, 16, 24, dan 32 dp. Gunakan margin layar sekitar 16–24 dp. Pertahankan target sentuh minimal 48 × 48 dp, dukung pembesaran teks dan safe area, serta beri label semantik pada ikon dan grafik.

## Palet awal

| Peran | Terang | Gelap |
| --- | --- | --- |
| Latar | `#F4F8F5` | `#101713` |
| Permukaan | `#FFFFFF` | `#19241E` |
| Teks utama | `#13251D` | `#EDF6F0` |
| Teks sekunder | `#456057` | `#AFC2B7` |
| Aksi utama | `#176449` | `#83E3B4` |
| Teks pada aksi utama | `#FFFFFF` | `#10241B` |
| Pemasukan | `#176449` | `#83E3B4` |
| Pengeluaran | `#9A431E` | `#FFAB82` |
| Aksen grafik | `#3556A8` | `#A6B9FF` |

Jaga rasio kontras teks biasa minimal 4,5:1. Gunakan label atau ikon bersama warna pada grafik, transaksi, status, dan error. Tema gelap memakai token sendiri. Pilihan awal mengikuti tema sistem.

## Alur dan interaksi

- Navigasi bawah untuk Dashboard, Riwayat, Dompet, dan Pengaturan. Kategori diakses dari Pengaturan dan form transaksi. Simpan posisi pengguna saat kembali dari layar detail.
- Dashboard menampilkan aksi **Catat transaksi** dan kontrol **7 hari / 30 hari**. Gunakan satu grafik tren arus kas dan daftar kategori dengan nominal, persentase, serta bar proporsi.
- Utamakan nominal pada form transaksi. Urutkan input secara konsisten dan tampilkan error dekat kolom. Gunakan satu aksi simpan utama di area yang mudah dijangkau saat keyboard tampil.
- Riwayat menggunakan daftar yang dikelompokkan per tanggal. Setiap baris memuat kategori, dompet, dan nominal dengan tanda. Periode aktif serta filter yang dipilih harus mudah ditemukan.
- Sediakan state data kosong, hasil filter kosong, error simpan, dan konfirmasi untuk hapus transaksi atau arsipkan data. Tampilkan tanggal serta nilai pada grafik melalui interaksi, dengan padanan yang bisa dibaca pembaca layar.
