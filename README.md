# Aqua Reminder

Aplikasi Android pengingat minum air putih harian menggunakan **Flutter** dan **Supabase**.

## Fitur Utama
1. **Autentikasi Akun**: Daftar (Nama Panggilan, Email, Password) dan Login menggunakan Supabase Auth.
2. **Beranda**: Progres minum harian, tombol catat cepat (`+100 ml`, `+200 ml`, `+250 ml`), dan daftar Log Minum Hari Ini dengan tombol hapus.
3. **Riwayat**: Grafik batang 7 hari terakhir dan daftar pencapaian harian (target tersimpan per tanggal).
4. **Pengingat**: Daftar jadwal pengingat mirip alarm yang tetap aktif offline dan setelah perangkat dimulai ulang.
5. **Pengaturan**: Informasi akun, pengaturan target harian (pilihan cepat & manual), dan tombol Logout.

## Struktur Folder
- `lib/core/` — Tema aplikasi, konfigurasi Supabase, dan helper pesan error.
- `lib/models/` — Model data aplikasi.
- `lib/services/` — Layanan Supabase Auth, data minum air, jadwal pengingat, dan notifikasi lokal Android.
- `lib/pages/` — Seluruh halaman UI aplikasi (`auth`, `home`, `history`, `reminder`, `settings`).
- `lib/widgets/` — Komponen tampilan yang dipakai ulang.
- `supabase/` — Skrip SQL tabel database dan aturan keamanan Row Level Security (RLS).
- `android/` — Konfigurasi native Android (izin internet, notifikasi, dan alarm terjadwal).
