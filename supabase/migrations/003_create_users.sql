-- =============================================
-- 003: Buat Tabel Users (relasi ke Kecamatan & Desa)
-- Database PBB Mobile - Kabupaten Bener Meriah
-- =============================================

CREATE TABLE public.users (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  auth_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
  email TEXT UNIQUE NOT NULL,
  nama_lengkap TEXT NOT NULL,
  nik VARCHAR(16) NOT NULL,
  kecamatan_id UUID REFERENCES public.kecamatan(id),
  desa_id UUID REFERENCES public.desa(id),
  alamat_lengkap TEXT,
  no_hp TEXT,
  role user_role DEFAULT 'user'::user_role NOT NULL,
  created_at TIMESTAMPTZ DEFAULT timezone('utc'::text, now()) NOT NULL
);

-- Aktifkan RLS
ALTER TABLE public.users ENABLE ROW LEVEL SECURITY;

-- Kebijakan akses
CREATE POLICY "Allow public read users" ON public.users FOR SELECT USING (true);
CREATE POLICY "Allow public insert users" ON public.users FOR INSERT WITH CHECK (true);
