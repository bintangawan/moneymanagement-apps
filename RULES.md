# Aturan Pengerjaan dan Commit

1. Kerjakan satu fitur yang bisa ditinjau dalam satu commit. Saat fitur selesai dan hasil verifikasinya sesuai, langsung buat commit lokal sebelum pindah ke fitur berikutnya.
2. Gunakan Conventional Commits dengan subjek bahasa Inggris dalam bentuk perintah. Format pesan adalah `<type>(<scope>): <description>`. Gunakan `feat` untuk fitur, `fix` untuk perbaikan, `docs` untuk dokumentasi, dan `chore` untuk persiapan proyek.
3. Cek diff sebelum staging. Stage hanya file atau bagian diff yang termasuk pekerjaan tersebut. Pertahankan perubahan pengguna dan riwayat Git yang ada.
4. Saat proyek Flutter tersedia, jalankan `dart format` pada file Dart yang diubah, `flutter analyze`, dan `flutter test` jika suite sudah tersedia. Uji alur fitur di emulator atau perangkat saat tersedia. Catat pemeriksaan yang terhalang oleh lingkungan.
5. Simpan commit secara lokal. Jalankan push ke `origin` ketika pengguna memintanya.

Contoh pesan commit:

```text
docs: define the personal finance app specification
feat(wallets): add wallet creation and opening balances
feat(transactions): record income and expenses
feat(dashboard): show 7-day and 30-day summaries
feat(history): add date-range filters
fix(wallets): recalculate balances after transaction edits
```
