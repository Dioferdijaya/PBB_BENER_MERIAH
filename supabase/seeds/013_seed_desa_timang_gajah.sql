-- =============================================
-- 013: Seed Data Desa - Kec. Timang Gajah (15 desa)
-- =============================================

INSERT INTO public.desa (nama, kecamatan_id)
SELECT d.nama, k.id FROM (VALUES
  ('Alur Cukal'), ('Ara Payung'), ('Blang Rongka'), ('Bumi Ayu'), ('Cekal Barat'),
  ('Fajar Harapan'), ('Gajah Putih'), ('Jungke Gajah'), ('Lampahan Induk'),
  ('Lampahan Barat'), ('Lampahan Timur'), ('Meriah Jaya'), ('Setie'),
  ('Timang Gajah'), ('Tunyang')
) AS d(nama) CROSS JOIN public.kecamatan k WHERE k.nama = 'Timang Gajah';
