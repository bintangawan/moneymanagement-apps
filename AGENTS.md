# Panduan Codex untuk Aplikasi Kelola Uang

- Baca `README.md`, `DESIGN.md`, dan `RULES.md` sebelum mengubah proyek. `STITCH.txt` menjelaskan alur dan cakupan desain. Gunakan hasil Stitch yang dipilih pengguna sebagai acuan visual implementasi.
- Fase saat ini hanya dokumentasi. Mulai scaffold dan implementasi Flutter setelah pengguna meminta coding dan memberikan atau memilih desain Stitch.
- Bangun aplikasi mobile Flutter berbahasa Indonesia dengan IDR sebagai default. Prioritaskan Android dan build APK yang dapat dipasang langsung. Gunakan penyimpanan lokal persisten dan pastikan fitur inti bisa dipakai dalam mode pesawat.
- Pisahkan UI, aturan pencatatan, dan penyimpanan secukupnya. Buat satu sumber kebenaran untuk saldo, filter tanggal, dan agregasi laporan. Gunakan transaksi database jika satu operasi perlu beberapa penulisan dan gunakan migrasi yang mempertahankan data lama.
- Gunakan komponen dan token tema yang sama di tiap layar. Ikuti aturan aksesibilitas, navigasi, dan state di `DESIGN.md`. Jaga ukuran aset dan dependensi serta kueri data sesuai kebutuhan layar.
- Verifikasi perilaku lewat alur pengguna normal. Prioritaskan kasus perubahan dompet atau jenis transaksi, penghapusan transaksi, pengarsipan, batas periode, penyimpanan setelah aplikasi dimulai ulang, dan kedua tema.
- Ikuti `RULES.md` untuk commit lokal berbahasa Inggris setiap fitur selesai. Cek perubahan pengguna sebelum staging dan lakukan push hanya jika diminta.
