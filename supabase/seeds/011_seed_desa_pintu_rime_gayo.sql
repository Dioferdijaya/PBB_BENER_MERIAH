-- =============================================
-- 011: Seed Data Desa - Kec. Pintu Rime Gayo (13 desa)
-- =============================================

INSERT INTO public.desa (nama, kecamatan_id)
SELECT d.nama, k.id FROM (VALUES
  ('Alur Gading'), ('Arul Cincin'), ('Blang Rakal'), ('Buntu Pepanyi'), ('Gemuruh'),
  ('Musara Pakat'), ('Neger Antara'), ('Pace Keje'), ('Persempangan'), ('Pintu Rime'),
  ('Rimba Raya'), ('Singah Mulo'), ('Ulu Nunik')
) AS d(nama) CROSS JOIN public.kecamatan k WHERE k.nama = 'Pintu Rime Gayo';
