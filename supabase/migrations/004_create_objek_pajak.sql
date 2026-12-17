-- =============================================
-- 004: Buat Tabel Kelas Tanah, Kelas Bangunan,
--      dan Objek Pajak (Tabel Inti PBB)
-- Database PBB Mobile - Kabupaten Bener Meriah
-- =============================================

-- ===================
-- A. KELAS TANAH
-- ===================
-- Klasifikasi NJOP tanah berdasarkan Peraturan Menteri Keuangan
-- Contoh: Kelas A1, A2, ... A50 dst. Setiap kelas punya range NJOP per m²
CREATE TABLE public.kelas_tanah (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  kode VARCHAR(10) NOT NULL UNIQUE,          -- Contoh: 'A01', 'A02', dst.
  deskripsi TEXT,                             -- Contoh: 'Kelas A01 - Tanah sangat strategis'
  njop_per_m2 NUMERIC(15, 2) NOT NULL,       -- Nilai NJOP per m² untuk kelas ini
  created_at TIMESTAMPTZ DEFAULT timezone('utc'::text, now()) NOT NULL
);

-- Aktifkan RLS
ALTER TABLE public.kelas_tanah ENABLE ROW LEVEL SECURITY;

-- Kebijakan akses: semua orang bisa baca
CREATE POLICY "Allow public read kelas_tanah" ON public.kelas_tanah FOR SELECT USING (true);


-- ===================
-- B. KELAS BANGUNAN
-- ===================
-- Klasifikasi NJOP bangunan berdasarkan Peraturan Menteri Keuangan
-- Contoh: Kelas B01, B02, ... B20 dst.
CREATE TABLE public.kelas_bangunan (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  kode VARCHAR(10) NOT NULL UNIQUE,          -- Contoh: 'B01', 'B02', dst.
  deskripsi TEXT,                             -- Contoh: 'Kelas B01 - Bangunan mewah'
  njop_per_m2 NUMERIC(15, 2) NOT NULL,       -- Nilai NJOP per m² untuk kelas ini
  created_at TIMESTAMPTZ DEFAULT timezone('utc'::text, now()) NOT NULL
);

-- Aktifkan RLS
ALTER TABLE public.kelas_bangunan ENABLE ROW LEVEL SECURITY;

-- Kebijakan akses: semua orang bisa baca
CREATE POLICY "Allow public read kelas_bangunan" ON public.kelas_bangunan FOR SELECT USING (true);


-- ===================
-- C. OBJEK PAJAK
-- ===================
-- Tabel inti: menyimpan data bidang tanah/bangunan beserta penilaiannya
CREATE TABLE public.objek_pajak (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),

  -- Nomor Objek Pajak (NOP) — 18 digit, format standar nasional
  -- Format: PP.KK.CC.DDD.BBB.LLLL.S (Provinsi.Kab.Kec.Desa.Blok.NoUrut.Tipe)
  nop VARCHAR(18) NOT NULL UNIQUE,

  -- Relasi ke wajib pajak (tabel users)
  wajib_pajak_id UUID NOT NULL REFERENCES public.users(id) ON DELETE RESTRICT,

  -- Lokasi objek pajak
  alamat_objek TEXT NOT NULL,
  kecamatan_id UUID NOT NULL REFERENCES public.kecamatan(id),
  desa_id UUID NOT NULL REFERENCES public.desa(id),
  rt VARCHAR(5),                             -- RT lokasi objek
  rw VARCHAR(5),                             -- RW lokasi objek

  -- Data fisik tanah
  luas_tanah NUMERIC(12, 2) NOT NULL DEFAULT 0,          -- dalam m²
  kelas_tanah_id UUID REFERENCES public.kelas_tanah(id),
  njop_tanah_per_m2 NUMERIC(15, 2) NOT NULL DEFAULT 0,   -- bisa diisi manual atau dari kelas

  -- Data fisik bangunan
  luas_bangunan NUMERIC(12, 2) NOT NULL DEFAULT 0,       -- dalam m²
  jumlah_lantai INTEGER DEFAULT 1,
  tahun_dibangun INTEGER,
  kondisi_bangunan VARCHAR(20) DEFAULT 'baik',            -- 'baik', 'sedang', 'rusak'
  jenis_bangunan VARCHAR(50),                             -- 'rumah', 'ruko', 'gedung', dll
  kelas_bangunan_id UUID REFERENCES public.kelas_bangunan(id),
  njop_bangunan_per_m2 NUMERIC(15, 2) NOT NULL DEFAULT 0,

  -- Penilaian NJOP total (computed / diisi saat penetapan)
  njop_tanah NUMERIC(18, 2) GENERATED ALWAYS AS (luas_tanah * njop_tanah_per_m2) STORED,
  njop_bangunan NUMERIC(18, 2) GENERATED ALWAYS AS (luas_bangunan * njop_bangunan_per_m2) STORED,

  -- Status objek pajak
  status VARCHAR(20) DEFAULT 'aktif' NOT NULL,            -- 'aktif', 'tidak_aktif', 'sengketa'

  -- Koordinat GPS (opsional, untuk peta)
  latitude DOUBLE PRECISION,
  longitude DOUBLE PRECISION,

  -- Catatan tambahan
  catatan TEXT,

  -- Timestamps
  created_at TIMESTAMPTZ DEFAULT timezone('utc'::text, now()) NOT NULL,
  updated_at TIMESTAMPTZ DEFAULT timezone('utc'::text, now()) NOT NULL
);

-- Indeks untuk pencarian cepat
CREATE INDEX idx_objek_pajak_nop ON public.objek_pajak(nop);
CREATE INDEX idx_objek_pajak_wajib_pajak ON public.objek_pajak(wajib_pajak_id);
CREATE INDEX idx_objek_pajak_desa ON public.objek_pajak(desa_id);
CREATE INDEX idx_objek_pajak_kecamatan ON public.objek_pajak(kecamatan_id);
CREATE INDEX idx_objek_pajak_status ON public.objek_pajak(status);

-- Aktifkan RLS
ALTER TABLE public.objek_pajak ENABLE ROW LEVEL SECURITY;

-- Kebijakan akses:
-- 1. Semua user bisa baca (untuk transparansi data publik)
CREATE POLICY "Allow public read objek_pajak"
  ON public.objek_pajak FOR SELECT USING (true);

-- 2. Admin & super_admin bisa insert
CREATE POLICY "Allow admin insert objek_pajak"
  ON public.objek_pajak FOR INSERT
  WITH CHECK (
    EXISTS (
      SELECT 1 FROM public.users
      WHERE users.auth_id = auth.uid()
      AND users.role IN ('admin', 'super_admin')
    )
  );

-- 3. Admin & super_admin bisa update
CREATE POLICY "Allow admin update objek_pajak"
  ON public.objek_pajak FOR UPDATE
  USING (
    EXISTS (
      SELECT 1 FROM public.users
      WHERE users.auth_id = auth.uid()
      AND users.role IN ('admin', 'super_admin')
    )
  );

-- 4. Hanya super_admin bisa delete
CREATE POLICY "Allow super_admin delete objek_pajak"
  ON public.objek_pajak FOR DELETE
  USING (
    EXISTS (
      SELECT 1 FROM public.users
      WHERE users.auth_id = auth.uid()
      AND users.role = 'super_admin'
    )
  );

-- ===================
-- D. TRIGGER AUTO-UPDATE updated_at
-- ===================
CREATE OR REPLACE FUNCTION public.handle_updated_at()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = timezone('utc'::text, now());
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_objek_pajak_updated_at
  BEFORE UPDATE ON public.objek_pajak
  FOR EACH ROW
  EXECUTE FUNCTION public.handle_updated_at();
