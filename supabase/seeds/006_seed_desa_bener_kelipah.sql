-- =============================================
-- 006: Seed Data Desa - Kec. Bener Kelipah (12 desa)
-- =============================================

INSERT INTO public.desa (nama, kecamatan_id)
SELECT d.nama, k.id FROM (VALUES
  ('Bener Kelipah Utara'), ('Bener Mulie'), ('Buntul Musara'), ('Gunung Teritit'),
  ('Jongok Meluem'), ('Kala Tenang'), ('Kute Lot'), ('Lot Bener Kelipah'),
  ('Nosar Tawar'), ('Sahra'), ('Simpang Nosar'), ('Tanoh Depet')
) AS d(nama) CROSS JOIN public.kecamatan k WHERE k.nama = 'Bener Kelipah';
