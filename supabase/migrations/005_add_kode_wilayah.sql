-- =============================================
-- 005: Tambah Kolom Kode untuk Kecamatan & Desa
-- =============================================

-- Tambahkan kolom kode (3 digit angka)
ALTER TABLE public.kecamatan ADD COLUMN IF NOT EXISTS kode VARCHAR(3);
ALTER TABLE public.desa ADD COLUMN IF NOT EXISTS kode VARCHAR(3);

-- Isi data dummy kode kecamatan (karena datanya mungkin sudah ada)
-- Kita akan berikan kode berurutan menggunakan window function
DO $$ 
DECLARE
  rec RECORD;
  counter INT := 1;
BEGIN
  FOR rec IN SELECT id FROM public.kecamatan ORDER BY created_at LOOP
    UPDATE public.kecamatan 
    SET kode = LPAD(counter::TEXT, 3, '0') 
    WHERE id = rec.id AND kode IS NULL;
    counter := counter + 1;
  END LOOP;
END $$;

-- Isi data dummy kode desa
DO $$ 
DECLARE
  rec RECORD;
  counter INT;
  curr_kecamatan UUID := NULL;
BEGIN
  FOR rec IN SELECT id, kecamatan_id FROM public.desa ORDER BY kecamatan_id, created_at LOOP
    IF curr_kecamatan IS DISTINCT FROM rec.kecamatan_id THEN
      curr_kecamatan := rec.kecamatan_id;
      counter := 1;
    ELSE
      counter := counter + 1;
    END IF;
    
    UPDATE public.desa 
    SET kode = LPAD(counter::TEXT, 3, '0') 
    WHERE id = rec.id AND kode IS NULL;
  END LOOP;
END $$;

-- Buat constraint agar kode wajib diisi untuk data ke depannya
ALTER TABLE public.kecamatan ALTER COLUMN kode SET NOT NULL;
ALTER TABLE public.desa ALTER COLUMN kode SET NOT NULL;
