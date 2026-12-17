-- =========================================================================
-- 009: Tabel Lokasi Bayar & Seed Data Realistis Mutasi & Riwayat Pembayaran
-- Sistem Pengelolaan PBB-P2 BPKPAD Kabupaten Bener Meriah, Aceh
-- =========================================================================

-- =========================================================================
-- 1. TABEL LOKASI BAYAR (Titik Loket Resmi & Kanal Pembayaran Fisik)
-- =========================================================================
CREATE TABLE IF NOT EXISTS public.lokasi_bayar (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  nama_lokasi VARCHAR(150) NOT NULL,
  kategori VARCHAR(50) NOT NULL DEFAULT 'Kantor Utama BPKPAD', -- 'Kantor Utama BPKPAD', 'Bank Mitra', 'Kantor Pos'
  alamat TEXT NOT NULL,
  kecamatan VARCHAR(100) DEFAULT 'Bukit',
  kabupaten VARCHAR(100) DEFAULT 'Kabupaten Bener Meriah',
  latitude DOUBLE PRECISION NOT NULL,
  longitude DOUBLE PRECISION NOT NULL,
  jam_operasional VARCHAR(120) DEFAULT 'Senin - Kamis: 08:00 - 16:30 WIB | Jum''at: 08:00 - 16:30 WIB',
  nomor_kontak VARCHAR(30) DEFAULT '0812-3456-7890',
  status_aktif BOOLEAN DEFAULT true,
  fasilitas JSONB DEFAULT '["Parkir Gratis", "Loket Disabilitas", "Ruang Ber-AC", "Mesin EDC & QRIS"]'::jsonb,
  created_at TIMESTAMPTZ DEFAULT timezone('utc'::text, now()) NOT NULL,
  updated_at TIMESTAMPTZ DEFAULT timezone('utc'::text, now()) NOT NULL
);

-- Index & RLS Lokasi Bayar
CREATE INDEX IF NOT EXISTS idx_lokasi_bayar_kategori ON public.lokasi_bayar(kategori);
ALTER TABLE public.lokasi_bayar ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "Allow public read lokasi_bayar" ON public.lokasi_bayar;
CREATE POLICY "Allow public read lokasi_bayar" ON public.lokasi_bayar FOR SELECT USING (true);
DROP POLICY IF EXISTS "Allow admin modify lokasi_bayar" ON public.lokasi_bayar;
CREATE POLICY "Allow admin modify lokasi_bayar" ON public.lokasi_bayar FOR ALL USING (true);

-- Seed Data Lokasi Bayar Resmi Bener Meriah
INSERT INTO public.lokasi_bayar (nama_lokasi, kategori, alamat, kecamatan, kabupaten, latitude, longitude, jam_operasional, nomor_kontak, fasilitas)
VALUES
(
  'Kantor Badan Pengelolaan Keuangan, Pendapatan dan Aset Daerah (BPKPAD)',
  'Kantor Utama BPKPAD',
  'Komplek Perkantoran Pemkab Bener Meriah, Serule Kayu, Kecamatan Bukit, Kabupaten Bener Meriah, Aceh',
  'Bukit',
  'Kabupaten Bener Meriah',
  4.708666,
  96.859770,
  'Senin - Kamis: 08:00 - 16:30 WIB | Jum''at: 08:00 - 16:30 (Istirahat 12:00 - 14:00)',
  '0812-3456-7890',
  '["Loket Pembayaran Tunai/EDC", "Meja Konsultasi Mutasi", "Pusat Layanan E-SPPT", "Parkir Roda 2 & 4", "Akses Kursi Roda"]'::jsonb
),
(
  'Bank Aceh Syariah - Cabang Simpang Tiga Redelong',
  'Bank Mitra',
  'Jl. Bandara Rembele No. 12, Simpang Tiga Redelong, Bukit, Kabupaten Bener Meriah, Aceh',
  'Bukit',
  'Kabupaten Bener Meriah',
  4.717520,
  96.856230,
  'Senin - Jum''at: 08:00 - 15:30 WIB',
  '0643-21456',
  '["Teller PBB Online", "ATM Setor Tarik", "Mobile Banking Action", "Parkir Luas"]'::jsonb
),
(
  'Kantor Pos Indonesia Simpang Tiga Redelong (Kpc 24582)',
  'Kantor Pos',
  'Jl. Takengon - Bireuen Km. 82, Simpang Tiga Redelong, Kabupaten Bener Meriah, Aceh',
  'Bukit',
  'Kabupaten Bener Meriah',
  4.719850,
  96.854120,
  'Senin - Sabtu: 08:00 - 16:00 WIB',
  '0643-21098',
  '["PosPay Loket PBB", "Resi Resmi Pemda", "Layanan Giropos"]'::jsonb
)
ON CONFLICT DO NOTHING;


-- =========================================================================
-- 2. SEED DATA REALISTIS PENGAJUAN MUTASI PBB (Untuk Verifikasi Admin)
-- =========================================================================
DO $$
DECLARE
  v_wp_id UUID;
  v_op_1 UUID;
  v_op_2 UUID;
  v_op_3 UUID;
BEGIN
  -- Ambil ID wajib pajak yang ada
  SELECT id INTO v_wp_id FROM public.users WHERE role = 'user'::user_role LIMIT 1;
  IF v_wp_id IS NULL THEN
    SELECT id INTO v_wp_id FROM public.users LIMIT 1;
  END IF;

  -- Ambil beberapa objek pajak yang ada
  SELECT id INTO v_op_1 FROM public.objek_pajak ORDER BY created_at ASC LIMIT 1;
  SELECT id INTO v_op_2 FROM public.objek_pajak ORDER BY created_at ASC OFFSET 1 LIMIT 1;
  SELECT id INTO v_op_3 FROM public.objek_pajak ORDER BY created_at ASC OFFSET 2 LIMIT 1;

  IF v_wp_id IS NOT NULL AND v_op_1 IS NOT NULL THEN
    -- A. Menunggu Verifikasi (Balik Nama Jual Beli)
    INSERT INTO public.pengajuan_mutasi (
      nomor_pengajuan, wajib_pajak_id, objek_pajak_id, jenis_mutasi, status,
      nama_pemohon_baru, nik_pemohon_baru, alamat_pemohon_baru, no_hp_pemohon_baru,
      keterangan, lampiran_dokumen, catatan_petugas, created_at, updated_at
    )
    VALUES (
      'MTS-2026-002',
      v_wp_id,
      v_op_1,
      'Balik Nama (Jual Beli)',
      'Menunggu Verifikasi',
      'Teuku Cut Meurah',
      '1117011905880002',
      'Jl. Raya Bandara Rembele No. 45, Desa Bale Atu, Kec. Bukit',
      '082278901234',
      'Permohonan balik nama SPPT PBB sesuai Akta Jual Beli PPAT No. 14/AJB/2026 tanggal 15 Januari 2026.',
      '[{"nama": "KTP Pemohon Baru", "url": "ktp_meurah.jpg"}, {"nama": "Sertifikat Hak Milik", "url": "shm_4421.pdf"}, {"nama": "Akta Jual Beli PPAT", "url": "ajb_ppat_14.pdf"}]'::jsonb,
      'Menunggu kelengkapan tanda terima bukti bayar PBB tahun terakhir.',
      NOW() - INTERVAL '2 days',
      NOW() - INTERVAL '2 days'
    )
    ON CONFLICT (nomor_pengajuan) DO UPDATE SET status = EXCLUDED.status;

    -- B. Sedang Diproses (Pemecahan Bidang)
    IF v_op_2 IS NOT NULL THEN
      INSERT INTO public.pengajuan_mutasi (
        nomor_pengajuan, wajib_pajak_id, objek_pajak_id, jenis_mutasi, status,
        nama_pemohon_baru, nik_pemohon_baru, alamat_pemohon_baru, no_hp_pemohon_baru,
        keterangan, lampiran_dokumen, catatan_petugas, created_at, updated_at
      )
      VALUES (
        'MTS-2026-003',
        v_wp_id,
        v_op_2,
        'Pemecahan Bidang',
        'Sedang Diproses',
        'Siti Nurhaliza Br. Ginting',
        '1117025804920003',
        'Kampung Serule Kayu, Kec. Bukit, Kab. Bener Meriah',
        '085290123456',
        'Pemecahan satu bidang tanah warisan menjadi 2 bidang kavling perumahan keluarga.',
        '[{"nama": "Surat Ukur BPN", "url": "surat_ukur_bpn.pdf"}, {"nama": "KTP", "url": "ktp_siti.jpg"}, {"nama": "SPPT PBB Asal", "url": "sppt_asal.pdf"}]'::jsonb,
        'Tim teknis BPKPAD telah melakukan pengukuran lapangan bersama petugas BPN pada 28 Januari 2026.',
        NOW() - INTERVAL '5 days',
        NOW() - INTERVAL '1 day'
      )
      ON CONFLICT (nomor_pengajuan) DO UPDATE SET status = EXCLUDED.status;
    END IF;

    -- C. Selesai (Balik Nama Waris)
    IF v_op_3 IS NOT NULL THEN
      INSERT INTO public.pengajuan_mutasi (
        nomor_pengajuan, wajib_pajak_id, objek_pajak_id, jenis_mutasi, status,
        nama_pemohon_baru, nik_pemohon_baru, alamat_pemohon_baru, no_hp_pemohon_baru,
        keterangan, lampiran_dokumen, catatan_petugas, created_at, updated_at
      )
      VALUES (
        'MTS-2026-004',
        v_wp_id,
        v_op_3,
        'Balik Nama (Waris)',
        'Selesai',
        'Muhammad Ikhsan, S.T.',
        '1117011002900004',
        'Desa Pante Raya, Kec. Wih Pesam, Kab. Bener Meriah',
        '081367890123',
        'Pengalihan hak berdasarkan Surat Keterangan Ahli Waris Camat Bukit No. 04/SKAW/2025.',
        '[{"nama": "Surat Kematian", "url": "surat_kematian.pdf"}, {"nama": "Surat Ahli Waris", "url": "skaw_camat.pdf"}, {"nama": "KTP Ahli Waris", "url": "ktp_ikhsan.jpg"}]'::jsonb,
        'Subjek pajak pada database telah diperbarui ke nama pemohon baru. SPPT tahun 2026 akan terbit atas nama baru.',
        NOW() - INTERVAL '12 days',
        NOW() - INTERVAL '3 days'
      )
      ON CONFLICT (nomor_pengajuan) DO UPDATE SET status = EXCLUDED.status;
    END IF;

    -- D. Ditolak (Koreksi Data Tidak Sesuai)
    INSERT INTO public.pengajuan_mutasi (
      nomor_pengajuan, wajib_pajak_id, objek_pajak_id, jenis_mutasi, status,
      nama_pemohon_baru, nik_pemohon_baru, alamat_pemohon_baru, no_hp_pemohon_baru,
      keterangan, lampiran_dokumen, catatan_petugas, created_at, updated_at
    )
    VALUES (
      'MTS-2026-005',
      v_wp_id,
      v_op_1,
      'Koreksi Data',
      'Ditolak',
      'Zulkifli Hasan',
      '1117031508850005',
      'Simpang Tiga Redelong, Bener Meriah',
      '082165432109',
      'Permohonan penurunan luas bangunan dari 250 m2 menjadi 120 m2.',
      '[{"nama": "Foto Bangunan", "url": "foto_fisik_buram.jpg"}]'::jsonb,
      'Ditolak: Dokumen IMB/PBG tidak dilampirkan dan foto fisik bangunan tidak jelas menunjukkan adanya pengurangan luas.',
      NOW() - INTERVAL '18 days',
      NOW() - INTERVAL '15 days'
    )
    ON CONFLICT (nomor_pengajuan) DO UPDATE SET status = EXCLUDED.status;

  END IF;
END $$;


-- =========================================================================
-- 3. SEED TRANSAKSI PEMBAYARAN KASIR & MULTI-KANAL (Untuk Log Kas Admin)
-- =========================================================================
DO $$
DECLARE
  v_tagihan_id UUID;
  v_admin_id UUID;
  v_wp_id UUID;
  v_nominal NUMERIC(15,2);
BEGIN
  -- Ambil ID tagihan pajak yang berstatus lunas
  SELECT id, total_tagihan INTO v_tagihan_id, v_nominal 
  FROM public.tagihan_pajak 
  WHERE status = 'lunas' 
  LIMIT 1;

  -- Ambil Admin ID dan WP ID
  SELECT id INTO v_admin_id FROM public.users WHERE role = 'admin'::user_role LIMIT 1;
  SELECT id INTO v_wp_id FROM public.users WHERE role = 'user'::user_role LIMIT 1;

  IF v_tagihan_id IS NOT NULL THEN
    -- Transaksi 1: Loket Kasir Tunai Kantor BPKPAD
    INSERT INTO public.transaksi_pembayaran (
      nomor_transaksi, tagihan_id, wajib_pajak_id,
      jumlah_dibayar, biaya_admin, metode_pembayaran, status, tanggal_pembayaran, created_at
    )
    VALUES (
      'TRX-LOKET-' || to_char(NOW(), 'YYYYMMDD') || '-001',
      v_tagihan_id,
      v_wp_id,
      COALESCE(v_nominal, 175000),
      0,
      'loket_tunai',
      'berhasil',
      NOW() - INTERVAL '1 hour',
      NOW() - INTERVAL '1 hour'
    )
    ON CONFLICT (nomor_transaksi) DO NOTHING;

    -- Transaksi 2: Pembayaran QRIS Dinamis
    INSERT INTO public.transaksi_pembayaran (
      nomor_transaksi, tagihan_id, wajib_pajak_id,
      jumlah_dibayar, biaya_admin, metode_pembayaran, status, tanggal_pembayaran, created_at
    )
    VALUES (
      'TRX-QRIS-' || to_char(NOW(), 'YYYYMMDD') || '-002',
      v_tagihan_id,
      v_wp_id,
      COALESCE(v_nominal, 250000),
      0,
      'qris',
      'berhasil',
      NOW() - INTERVAL '4 hours',
      NOW() - INTERVAL '4 hours'
    )
    ON CONFLICT (nomor_transaksi) DO NOTHING;

    -- Transaksi 3: Virtual Account / Bank Transfer Bank Aceh
    INSERT INTO public.transaksi_pembayaran (
      nomor_transaksi, tagihan_id, wajib_pajak_id,
      jumlah_dibayar, biaya_admin, metode_pembayaran, status, tanggal_pembayaran, created_at
    )
    VALUES (
      'TRX-VA-' || to_char(NOW(), 'YYYYMMDD') || '-003',
      v_tagihan_id,
      v_wp_id,
      COALESCE(v_nominal, 480000),
      2500,
      'bank_transfer',
      'berhasil',
      NOW() - INTERVAL '1 day',
      NOW() - INTERVAL '1 day'
    )
    ON CONFLICT (nomor_transaksi) DO NOTHING;
  END IF;
END $$;
