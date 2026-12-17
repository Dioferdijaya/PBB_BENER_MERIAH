-- =============================================
-- 007: Seed Data Desa - Kec. Bukit (27 desa)
-- =============================================

INSERT INTO public.desa (nama, kecamatan_id)
SELECT d.nama, k.id FROM (VALUES
  ('Babussalam'), ('Bale Atu'), ('Blang Awe'), ('Blang Sentang'), ('Delung Musara'),
  ('Delung Tue'), ('Isaq Busur'), ('Karang Rejo'), ('Kute Kering'), ('Kute Lintang'),
  ('Kute Rusip'), ('Melayu'), ('Mute Ridge'), ('Panji Mulia'), ('Pilar Jaya'),
  ('Rembele'), ('Reuleut'), ('Sedie Utama'), ('Serule Kayu'), ('Simpang Asam'),
  ('Simpang Teritit'), ('Subamelayu'), ('Tegersing'), ('Tengku Antara'),
  ('Tingkem Asam'), ('Tingkem Benyer'), ('Uring')
) AS d(nama) CROSS JOIN public.kecamatan k WHERE k.nama = 'Bukit';
