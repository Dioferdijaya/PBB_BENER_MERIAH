-- =============================================
-- 001: Buat ENUM dan Tabel Kecamatan
-- Database PBB Mobile - Kabupaten Bener Meriah
-- =============================================

-- Buat tipe ENUM untuk role user
DO $$ BEGIN
  CREATE TYPE user_role AS ENUM ('user', 'admin', 'super_admin');
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

-- Buat tabel kecamatan
CREATE TABLE public.kecamatan (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  nama TEXT NOT NULL UNIQUE,
  created_at TIMESTAMPTZ DEFAULT timezone('utc'::text, now()) NOT NULL
);

-- Aktifkan RLS
ALTER TABLE public.kecamatan ENABLE ROW LEVEL SECURITY;

-- Kebijakan akses: semua orang bisa baca
CREATE POLICY "Allow public read kecamatan" ON public.kecamatan FOR SELECT USING (true);
