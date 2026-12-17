-- =============================================
-- 012: Seed Data Desa - Kec. Syiah Utama (11 desa)
-- =============================================

INSERT INTO public.desa (nama, kecamatan_id)
SELECT d.nama, k.id FROM (VALUES
  ('Blang Panu'), ('Gerpa'), ('Kerenge'), ('Pahlawan'), ('Pasir Putih'),
  ('Payung'), ('Rata Mulia'), ('Tembolon'), ('Uning Sejuk'), ('Willow'),
  ('Kutepanang')
) AS d(nama) CROSS JOIN public.kecamatan k WHERE k.nama = 'Syiah Utama';
