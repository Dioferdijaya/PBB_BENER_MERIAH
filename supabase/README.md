# Database PBB Mobile - Kabupaten Bener Meriah

Folder ini berisi file-file SQL untuk membuat dan mengisi database di **Supabase**.

## Struktur Folder

```
supabase/
├── migrations/          # DDL - Membuat struktur tabel
│   ├── 001_create_kecamatan.sql
│   ├── 002_create_desa.sql
│   └── 003_create_users.sql
│
├── seeds/               # DML - Mengisi data awal
│   ├── 004_seed_kecamatan.sql
│   ├── 005_seed_desa_bandar.sql
│   ├── 006_seed_desa_bener_kelipah.sql
│   ├── 007_seed_desa_bukit.sql
│   ├── 008_seed_desa_gajah_putih.sql
│   ├── 009_seed_desa_mesidah.sql
│   ├── 010_seed_desa_permata.sql
│   ├── 011_seed_desa_pintu_rime_gayo.sql
│   ├── 012_seed_desa_syiah_utama.sql
│   ├── 013_seed_desa_timang_gajah.sql
│   |── 014_seed_desa_wih_pesam.sql
│   └── 0015_seed_admin.sql
│
└── README.md            # File ini

```

## Urutan Eksekusi

Jalankan file-file SQL di **SQL Editor Supabase** sesuai urutan nomor:

1. `001` → Buat tabel `kecamatan` + ENUM `user_role`
2. `002` → Buat tabel `desa`
3. `003` → Buat tabel `users`
4. `004` → Isi data 10 kecamatan
5. `005 - 014` → Isi data desa per kecamatan

> **Tips:** Anda bisa menggabungkan semua file dan menjalankannya sekaligus di SQL Editor.

## Ringkasan Data

| Kecamatan        | Jumlah Desa |
|------------------|:-----------:|
| Bandar           | 33          |
| Bener Kelipah    | 12          |
| Bukit            | 27          |
| Gajah Putih      | 10          |
| Mesidah          | 12          |
| Permata          | 14          |
| Pintu Rime Gayo  | 13          |
| Syiah Utama      | 11          |
| Timang Gajah     | 15          |
| Wih Pesam        | 13          |
| **Total**        | **160**     |

## Role User

Tabel `users` menggunakan ENUM `user_role` dengan 3 nilai:
- `user` — Pengguna biasa (default)
- `admin` — Administrator
- `super_admin` — Super Administrator
