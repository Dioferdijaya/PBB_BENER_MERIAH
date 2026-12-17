# Sistem Informasi Pembayaran dan Pelacakan PBB-P2 BPKPAD Kabupaten Bener Meriah

Aplikasi **PBB Mobile (Wajib Pajak)** berbasis Android & Web serta **Portal Web Administrator BPKPAD** berbasis **Flutter**, **Supabase (PostgreSQL + Auth + Edge Functions)**, dan **Midtrans Payment Gateway** untuk pengelolaan Pajak Bumi dan Bangunan Perdesaan dan Perkotaan (PBB-P2) pada Badan Pengelolaan Keuangan, Pendapatan dan Aset Daerah (BPKPAD) Kabupaten Bener Meriah, Aceh.

## Fitur Utama

### 1. Aplikasi Mobile Wajib Pajak (Android)
- **Autentikasi & Registrasi Mandiri:** Masuk dengan Email dan Kata Sandi (Supabase Auth) serta pendaftaran akun dan penautan Nomor Objek Pajak (NOP) 18 digit terverifikasi.
- **Beranda & Cek Tagihan PBB-P2:** Ringkasan ketetapan pajak, pencarian NOP 18 digit, dan transparansi rincian NJOP bumi, NJOP bangunan, NJOPTKP, tarif efektif, serta denda keterlambatan.
- **Kesesuaian Regulasi PBB-P2 Bener Meriah:** Kalkulasi terpusat dalam `PbbTaxRules` sesuai **UU No. 1/2022 (HKPD)**, **PP No. 35/2023**, **Qanun Kab. Bener Meriah No. 1/2024 jo. No. 3/2025**, dan **Perbup No. 1/2025** (NJOPTKP Rp10.000.000, tarif umum 0,10% / 0,20%, tarif lahan pangan & ternak 0,08%, denda 1%/bulan maks. 24 bulan, jatuh tempo 30 September).
- **Pembayaran Digital & Sinkronisasi Real-Time:** Dukungan QRIS Dinamis, Virtual Account (termasuk Bank Aceh Syariah), e-Wallet, dan integrasi Midtrans Snap melalui Supabase Edge Functions (`midtrans-snap`, `midtrans-status`, `midtrans-webhook`).
- **E-SPPT & e-SSPD Digital + Cache Offline Terbatas:** Penerbitan dokumen PDF resmi E-SPPT & bukti pelunasan e-SSPD dengan QR verifikasi TTE BSrE, disertai **Offline Cache khusus Wajib Pajak** terbatas hanya untuk pratinjau dan cetak E-SPPT saat koneksi tidak stabil.
- **Layanan Publik Mandiri & Pusat Bantuan:** Pengajuan objek pajak baru, pengajuan mutasi/balik nama, lapor masalah, simulator hitung PBB-P2, daftar FAQ & edukasi dinamis, serta titik lokasi bayar terintegrasi peta.

### 2. Portal Web Administrator BPKPAD *(Black & Gold Elegance UI)*
- **Dashboard Eksekutif PAD:** Pemantauan target dan realisasi Pendapatan Asli Daerah (PAD), grafik realisasi, objek terbaru, dan antrean tiket pengaduan.
- **Manajemen Objek Pajak & Penilaian NJOP:** Daftar master objek pajak, detail objek & penilaian fisik NJOP, tambah objek baru dengan kalkulator pajak otomatis, dan verifikasi pengajuan objek baru warga.
- **Kasir Loket, Audit & Rekapitulasi PAD:** Penerimaan setoran langsung kasir loket, riwayat pembayaran & rekonsiliasi real-time, serta rekapitulasi realisasi PAD per kecamatan dan desa.
- **Mutasi, Helpdesk, Cetak Massal & CMS:** Verifikasi mutasi, proses mutasi langsung admin, tindak lanjut tiket pengaduan, cetak E-SPPT massal (*batch printing*), serta CMS konten info edukasi/FAQ, lokasi bayar, dan keamanan profil admin.

## Struktur Direktori

```text
├── lib/
│   ├── main.dart               # Entry point & konfigurasi routing Mobile & Admin
│   ├── theme/                  # Design tokens (Black & Gold Elegance) & AppTheme
│   ├── widgets/                # Komponen UI reusable & logo resmi Bener Meriah
│   ├── services/               # Aturan pajak, offline cache E-SPPT, PDF, Midtrans, CMS
│   └── screens/                # 20 layar Wajib Pajak + 15 layar Portal Web Admin
├── supabase/
│   ├── migrations/             # 12 migrasi skema PostgreSQL, RLS, & trigger PBB-P2
│   ├── seeds/                  # Data wilayah kecamatan & desa Kab. Bener Meriah + admin
│   └── functions/              # Edge Functions (midtrans-snap, status, webhook)
├── assets/images/              # Aset logo resmi Kabupaten Bener Meriah
├── docs/                       # Dokumentasi aturan PBB-P2 & kuesioner pengujian SUS
└── Gambar/                     # Dokumentasi tangkapan layar aplikasi Mobile & Web Admin
```

## Teknologi yang Digunakan
- **Frontend:** Flutter (SDK `^3.12.0`), Dart, Google Fonts, Lucide Icons, `pdf`, `printing`, `qr_flutter`, `shared_preferences`
- **Backend & Database:** Supabase (PostgreSQL, Auth, Row Level Security, Edge Functions Deno/TypeScript)
- **Payment Gateway:** Midtrans API (Snap, QRIS, Virtual Account, Webhook SHA-512 verification)

## Catatan Konfigurasi
Rahasia server seperti `MIDTRANS_SERVER_KEY` dan `SUPABASE_SERVICE_ROLE_KEY` dikelola melalui **Supabase Edge Function Secrets** dan tidak disimpan di dalam kode sumber repositori ini.
