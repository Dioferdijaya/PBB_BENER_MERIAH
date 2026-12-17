-- =============================================
-- 005: Seed Data Desa - Kec. Bandar (33 desa)
-- =============================================

INSERT INTO public.desa (nama, kecamatan_id)
SELECT d.nama, k.id FROM (VALUES
  ('Ama Asam'), ('Bahgie Bertona'), ('Beruru'), ('Blang Pulo'), ('Blang Tampu'),
  ('Buge Ara'), ('Buntul'), ('Gelampang Samalanga'), ('Gele Semayang'), ('Janarata'),
  ('Kala Tenang'), ('Keramat Jaya'), ('Kute Kering'), ('Menurut'), ('Mutiara'),
  ('Muyang Kute'), ('Pakat'), ('Pasar Simpang Tiga'), ('Perumpakan'), ('Petet'),
  ('Pondok Baru'), ('Pondok Ulung'), ('Puja Mulia'), ('Purwosari'), ('Reje Guru'),
  ('Rutih'), ('Selingku'), ('Sidodadi'), ('Simpang Utama'), ('Sukarame'),
  ('Sumber Jaya'), ('Tansaran Bidin'), ('Tawar Sedenge')
) AS d(nama) CROSS JOIN public.kecamatan k WHERE k.nama = 'Bandar';
