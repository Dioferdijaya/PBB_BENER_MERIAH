-- =============================================
-- 008: Seed Data Desa - Kec. Gajah Putih (10 desa)
-- =============================================

INSERT INTO public.desa (nama, kecamatan_id)
SELECT d.nama, k.id FROM (VALUES
  ('Alam Jaya'), ('Gajah Putih'), ('Gegarang'), ('Meriah Jaya'), ('Pante Karya'),
  ('Reronga'), ('Timang Rasa'), ('Umang'), ('Timang Gajah II'), ('Sukaramai Jaya')
) AS d(nama) CROSS JOIN public.kecamatan k WHERE k.nama = 'Gajah Putih';
