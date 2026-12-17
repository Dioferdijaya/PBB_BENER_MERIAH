-- =============================================
-- 014: Seed Data Desa - Kec. Wih Pesam (13 desa)
-- =============================================

INSERT INTO public.desa (nama, kecamatan_id)
SELECT d.nama, k.id FROM (VALUES
  ('Blang Bebanka'), ('Blang Kucak'), ('Burni Telong'), ('Jamur Ujung'),
  ('Kebun Baru'), ('Lut Kucak'), ('Merie Satu'), ('Pante Raya'), ('Simpang Balek'),
  ('Suka Rame'), ('Syiah Utama'), ('Wonosobo'), ('Wih Pesam')
) AS d(nama) CROSS JOIN public.kecamatan k WHERE k.nama = 'Wih Pesam';
