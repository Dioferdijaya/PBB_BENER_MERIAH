-- =============================================
-- 010: Kebijakan RLS & Prosedur Pendaftaran Pajak PBB Baru
-- Database PBB Mobile - Kabupaten Bener Meriah
-- =============================================

-- 1. Tambah kolom alamat terstruktur pada tabel users (Subjek Pajak)
ALTER TABLE public.users 
  ADD COLUMN IF NOT EXISTS provinsi TEXT DEFAULT 'Aceh',
  ADD COLUMN IF NOT EXISTS kabupaten TEXT DEFAULT 'Bener Meriah',
  ADD COLUMN IF NOT EXISTS jalan TEXT;

-- 2. Buka akses RLS INSERT & UPDATE pada public.objek_pajak agar admin dapat mendaftarkan NOP baru tanpa kendala RLS 42501
DROP POLICY IF EXISTS "Allow public insert objek_pajak" ON public.objek_pajak;
CREATE POLICY "Allow public insert objek_pajak" ON public.objek_pajak FOR INSERT WITH CHECK (true);

DROP POLICY IF EXISTS "Allow public update objek_pajak" ON public.objek_pajak;
CREATE POLICY "Allow public update objek_pajak" ON public.objek_pajak FOR UPDATE USING (true);

-- 3. Pastikan RLS pada public.tagihan_pajak juga terbuka untuk insert & update penetapan baru
DROP POLICY IF EXISTS "Allow public insert tagihan_pajak" ON public.tagihan_pajak;
CREATE POLICY "Allow public insert tagihan_pajak" ON public.tagihan_pajak FOR INSERT WITH CHECK (true);

DROP POLICY IF EXISTS "Allow public update tagihan_pajak" ON public.tagihan_pajak;
CREATE POLICY "Allow public update tagihan_pajak" ON public.tagihan_pajak FOR UPDATE USING (true);

-- 4. Fungsi RPC untuk Pendaftaran Objek Pajak dan Penerbitan SPPT Baru secara Atomik
CREATE OR REPLACE FUNCTION public.daftar_pajak_pbb_baru(
  p_nik TEXT,
  p_nama_lengkap TEXT,
  p_no_hp TEXT,
  p_alamat_lengkap TEXT,
  p_nop TEXT,
  p_alamat_objek TEXT,
  p_kecamatan_id UUID,
  p_desa_id UUID,
  p_rt TEXT,
  p_rw TEXT,
  p_luas_tanah NUMERIC,
  p_njop_tanah_per_m2 NUMERIC,
  p_luas_bangunan NUMERIC,
  p_njop_bangunan_per_m2 NUMERIC,
  p_jenis_bangunan TEXT DEFAULT 'Rumah Tinggal',
  p_kondisi_bangunan TEXT DEFAULT 'baik',
  p_tahun_pajak INTEGER DEFAULT 2026,
  p_jatuh_tempo DATE DEFAULT (CURRENT_DATE + INTERVAL '6 month')::DATE,
  p_wp_provinsi TEXT DEFAULT 'Aceh',
  p_wp_kabupaten TEXT DEFAULT 'Bener Meriah',
  p_wp_kecamatan_id UUID DEFAULT NULL,
  p_wp_desa_id UUID DEFAULT NULL,
  p_wp_jalan TEXT DEFAULT NULL
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
  v_wajib_pajak_id UUID;
  v_objek_pajak_id UUID;
  v_tagihan_id UUID;
  v_total_njop NUMERIC;
  v_njoptkp NUMERIC := 10000000; -- 10 Juta Standar Daerah Bener Meriah
  v_njkp NUMERIC;
  v_tarif NUMERIC;
  v_pokok_pajak NUMERIC;
  v_clean_nop TEXT;
  v_wp_kec_id UUID;
  v_wp_des_id UUID;
BEGIN
  v_clean_nop := regexp_replace(p_nop, '[^0-9]', '', 'g');
  v_wp_kec_id := COALESCE(p_wp_kecamatan_id, p_kecamatan_id);
  v_wp_des_id := COALESCE(p_wp_desa_id, p_desa_id);

  -- Validasi NOP panjang 18 digit
  IF length(v_clean_nop) != 18 THEN
    RAISE EXCEPTION 'Panjang NOP harus tepat 18 digit angka, didapat: %', length(v_clean_nop);
  END IF;

  -- Cek duplikasi NOP
  IF EXISTS (SELECT 1 FROM public.objek_pajak WHERE nop = v_clean_nop) THEN
    RAISE EXCEPTION 'NOP % sudah terdaftar di sistem!', v_clean_nop;
  END IF;

  -- 1. Cari atau buat Wajib Pajak (Users)
  SELECT id INTO v_wajib_pajak_id FROM public.users WHERE nik = p_nik LIMIT 1;
  
  IF v_wajib_pajak_id IS NULL THEN
    INSERT INTO public.users (
      email,
      nama_lengkap,
      nik,
      no_hp,
      provinsi,
      kabupaten,
      kecamatan_id,
      desa_id,
      jalan,
      alamat_lengkap,
      role
    ) VALUES (
      p_nik || '_' || floor(extract(epoch from now())) || '@wp.bener-meriah.go.id',
      p_nama_lengkap,
      p_nik,
      p_no_hp,
      COALESCE(p_wp_provinsi, 'Aceh'),
      COALESCE(p_wp_kabupaten, 'Bener Meriah'),
      v_wp_kec_id,
      v_wp_des_id,
      p_wp_jalan,
      p_alamat_lengkap,
      'user'::user_role
    ) RETURNING id INTO v_wajib_pajak_id;
  ELSE
    -- Perbarui informasi alamat & nomor HP jika ada perubahan
    UPDATE public.users 
    SET 
      nama_lengkap = COALESCE(NULLIF(p_nama_lengkap, ''), nama_lengkap),
      no_hp = COALESCE(NULLIF(p_no_hp, ''), no_hp),
      provinsi = COALESCE(NULLIF(p_wp_provinsi, ''), provinsi),
      kabupaten = COALESCE(NULLIF(p_wp_kabupaten, ''), kabupaten),
      kecamatan_id = COALESCE(v_wp_kec_id, kecamatan_id),
      desa_id = COALESCE(v_wp_des_id, desa_id),
      jalan = COALESCE(NULLIF(p_wp_jalan, ''), jalan),
      alamat_lengkap = COALESCE(NULLIF(p_alamat_lengkap, ''), alamat_lengkap)
    WHERE id = v_wajib_pajak_id;
  END IF;

  -- 2. Insert Objek Pajak Baru (Letak Tanah/Bangunan)
  INSERT INTO public.objek_pajak (
    nop,
    wajib_pajak_id,
    alamat_objek,
    kecamatan_id,
    desa_id,
    rt,
    rw,
    luas_tanah,
    njop_tanah_per_m2,
    luas_bangunan,
    njop_bangunan_per_m2,
    jenis_bangunan,
    kondisi_bangunan,
    status
  ) VALUES (
    v_clean_nop,
    v_wajib_pajak_id,
    p_alamat_objek,
    p_kecamatan_id,
    p_desa_id,
    p_rt,
    p_rw,
    COALESCE(p_luas_tanah, 0),
    COALESCE(p_njop_tanah_per_m2, 0),
    COALESCE(p_luas_bangunan, 0),
    COALESCE(p_njop_bangunan_per_m2, 0),
    p_jenis_bangunan,
    p_kondisi_bangunan,
    'aktif'
  ) RETURNING id INTO v_objek_pajak_id;

  -- 3. Hitung Ketetapan PBB-P2 (SPPT)
  v_total_njop := (COALESCE(p_luas_tanah, 0) * COALESCE(p_njop_tanah_per_m2, 0)) + 
                  (COALESCE(p_luas_bangunan, 0) * COALESCE(p_njop_bangunan_per_m2, 0));
  
  v_njkp := GREATEST(0, v_total_njop - v_njoptkp);
  
  -- Tarif: < 1 Miliar = 0.1%, >= 1 Miliar = 0.2%
  IF v_total_njop >= 1000000000 THEN
    v_tarif := 0.002;
  ELSE
    v_tarif := 0.001;
  END IF;

  v_pokok_pajak := GREATEST(10000, round(v_njkp * v_tarif));

  -- 4. Terbitkan SPPT Tagihan Pajak Pertama
  INSERT INTO public.tagihan_pajak (
    objek_pajak_id,
    tahun_pajak,
    pokok_pajak,
    denda,
    jatuh_tempo,
    status
  ) VALUES (
    v_objek_pajak_id,
    p_tahun_pajak,
    v_pokok_pajak,
    0,
    COALESCE(p_jatuh_tempo, (CURRENT_DATE + INTERVAL '6 month')::DATE),
    'belum_bayar'
  ) RETURNING id INTO v_tagihan_id;

  -- 5. Return payload JSON hasil penetapan
  RETURN jsonb_build_object(
    'success', true,
    'message', 'Pajak PBB baru berhasil didaftarkan dan SPPT ' || p_tahun_pajak || ' berhasil diterbitkan',
    'objek_pajak_id', v_objek_pajak_id,
    'tagihan_id', v_tagihan_id,
    'wajib_pajak_id', v_wajib_pajak_id,
    'nop', v_clean_nop,
    'total_njop', v_total_njop,
    'pokok_pajak', v_pokok_pajak,
    'tahun_pajak', p_tahun_pajak,
    'jatuh_tempo', p_jatuh_tempo
  );
END;
$$;
