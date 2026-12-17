-- =============================================
-- 007: Buat Tabel Mutasi PBB & Laporan Masalah
-- Database PBB Mobile - Kabupaten Bener Meriah
-- =============================================

-- ===================
-- A. TABEL PENGAJUAN MUTASI PBB
-- ===================
CREATE TABLE IF NOT EXISTS public.pengajuan_mutasi (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  nomor_pengajuan VARCHAR(50) NOT NULL UNIQUE,
  wajib_pajak_id UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
  objek_pajak_id UUID REFERENCES public.objek_pajak(id) ON DELETE SET NULL,
  
  -- Jenis Mutasi: 'Balik Nama (Jual Beli)', 'Balik Nama (Waris)', 'Pemecahan Bidang', 'Penggabungan SPPT', 'Koreksi Data'
  jenis_mutasi VARCHAR(100) NOT NULL,
  status VARCHAR(30) DEFAULT 'Menunggu Verifikasi' NOT NULL, -- 'Menunggu Verifikasi', 'Sedang Diproses', 'Selesai', 'Ditolak'
  
  -- Data pemohon baru (jika balik nama)
  nama_pemohon_baru TEXT,
  nik_pemohon_baru VARCHAR(20),
  alamat_pemohon_baru TEXT,
  no_hp_pemohon_baru VARCHAR(20),
  
  keterangan TEXT,
  lampiran_dokumen JSONB DEFAULT '[]'::jsonb, -- URL file KTP, Sertifikat, SPPT, Surat Kematian dsb.
  catatan_petugas TEXT,
  
  created_at TIMESTAMPTZ DEFAULT timezone('utc'::text, now()) NOT NULL,
  updated_at TIMESTAMPTZ DEFAULT timezone('utc'::text, now()) NOT NULL
);

CREATE INDEX IF NOT EXISTS idx_pengajuan_mutasi_wp ON public.pengajuan_mutasi(wajib_pajak_id);
CREATE INDEX IF NOT EXISTS idx_pengajuan_mutasi_status ON public.pengajuan_mutasi(status);

ALTER TABLE public.pengajuan_mutasi ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Allow public read pengajuan_mutasi" ON public.pengajuan_mutasi FOR SELECT USING (true);
CREATE POLICY "Allow public insert pengajuan_mutasi" ON public.pengajuan_mutasi FOR INSERT WITH CHECK (true);
CREATE POLICY "Allow public update pengajuan_mutasi" ON public.pengajuan_mutasi FOR UPDATE USING (true);

-- Trigger auto-update
CREATE TRIGGER trigger_pengajuan_mutasi_updated_at
  BEFORE UPDATE ON public.pengajuan_mutasi
  FOR EACH ROW EXECUTE FUNCTION public.handle_updated_at();


-- ===================
-- B. TABEL LAPORAN MASALAH / PENGADUAN
-- ===================
CREATE TABLE IF NOT EXISTS public.laporan_masalah (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  nomor_tiket VARCHAR(50) NOT NULL UNIQUE,
  wajib_pajak_id UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
  nop VARCHAR(25),
  
  kategori VARCHAR(100) NOT NULL, -- 'Tagihan Tidak Muncul', 'Kesalahan Data SPPT', 'Masalah Pembayaran', 'Lainnya'
  deskripsi TEXT NOT NULL,
  status VARCHAR(30) DEFAULT 'Dalam Proses' NOT NULL, -- 'Dalam Proses', 'Selesai', 'Ditolak'
  
  lampiran_foto TEXT,
  tanggapan_admin TEXT,
  
  created_at TIMESTAMPTZ DEFAULT timezone('utc'::text, now()) NOT NULL,
  updated_at TIMESTAMPTZ DEFAULT timezone('utc'::text, now()) NOT NULL
);

CREATE INDEX IF NOT EXISTS idx_laporan_masalah_wp ON public.laporan_masalah(wajib_pajak_id);
CREATE INDEX IF NOT EXISTS idx_laporan_masalah_status ON public.laporan_masalah(status);

ALTER TABLE public.laporan_masalah ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Allow public read laporan_masalah" ON public.laporan_masalah FOR SELECT USING (true);
CREATE POLICY "Allow public insert laporan_masalah" ON public.laporan_masalah FOR INSERT WITH CHECK (true);
CREATE POLICY "Allow public update laporan_masalah" ON public.laporan_masalah FOR UPDATE USING (true);

-- Trigger auto-update
CREATE TRIGGER trigger_laporan_masalah_updated_at
  BEFORE UPDATE ON public.laporan_masalah
  FOR EACH ROW EXECUTE FUNCTION public.handle_updated_at();
