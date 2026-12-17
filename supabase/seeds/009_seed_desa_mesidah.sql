-- =============================================
-- 009: Seed Data Desa - Kec. Mesidah (12 desa)
-- =============================================

INSERT INTO public.desa (nama, kecamatan_id)
SELECT d.nama, k.id FROM (VALUES
  ('Amor'), ('Bwer'), ('Cemparam Jaya'), ('Cemparam Lama'), ('Hakim Peteresan'),
  ('Jamur Atu'), ('Mesidah'), ('Pantan Tengah'), ('Perueran'), ('Simpang Jamur'),
  ('Simpang Puwer'), ('Wer Tingkem')
) AS d(nama) CROSS JOIN public.kecamatan k WHERE k.nama = 'Mesidah';
