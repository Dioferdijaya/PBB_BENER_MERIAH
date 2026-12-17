-- =============================================
-- 010: Seed Data Desa - Kec. Permata (14 desa)
-- =============================================

INSERT INTO public.desa (nama, kecamatan_id)
SELECT d.nama, k.id FROM (VALUES
  ('Babadak'), ('Buleleng'), ('Burni Telong'), ('Darul Aman'), ('Gelarak'),
  ('Jaluk'), ('Kepies'), ('Musara Pakat'), ('Penosan'), ('Ramung Jaya'),
  ('Rejewali'), ('Tualang'), ('Wih Tenang Toa'), ('Wih Tenang Uken')
) AS d(nama) CROSS JOIN public.kecamatan k WHERE k.nama = 'Permata';
