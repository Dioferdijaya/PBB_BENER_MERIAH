-- =============================================
-- 002: Buat Tabel Desa (relasi ke Kecamatan)
-- Database PBB Mobile - Kabupaten Bener Meriah
-- =============================================

CREATE TABLE public.desa (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  nama TEXT NOT NULL,
  kecamatan_id UUID NOT NULL REFERENCES public.kecamatan(id) ON DELETE CASCADE,
  created_at TIMESTAMPTZ DEFAULT timezone('utc'::text, now()) NOT NULL
);

-- Aktifkan RLS
ALTER TABLE public.desa ENABLE ROW LEVEL SECURITY;

-- Kebijakan akses: semua orang bisa baca
CREATE POLICY "Allow public read desa" ON public.desa FOR SELECT USING (true);
