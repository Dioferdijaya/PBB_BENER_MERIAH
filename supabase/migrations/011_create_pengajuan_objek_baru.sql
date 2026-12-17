-- ========================================================
-- 1. TABEL PENGAJUAN OBJEK PAJAK BARU
-- ========================================================
CREATE TABLE IF NOT EXISTS public.pengajuan_objek_baru (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  nomor_pengajuan VARCHAR(50) NOT NULL UNIQUE,
  wajib_pajak_id UUID REFERENCES public.users(id) ON DELETE SET NULL,

  -- A. Identitas Pemohon (Subjek Pajak)
  nama_pemohon VARCHAR(150) NOT NULL,
  nik_pemohon VARCHAR(20) NOT NULL,
  no_hp_pemohon VARCHAR(25) NOT NULL,
  email_pemohon VARCHAR(100),
  
  -- Alamat Domisili KTP Pemohon
  alamat_ktp_provinsi VARCHAR(100) DEFAULT 'Aceh',
  alamat_ktp_kabupaten VARCHAR(100) DEFAULT 'Kabupaten Bener Meriah',
  alamat_ktp_kecamatan VARCHAR(100),
  alamat_ktp_desa VARCHAR(100),
  alamat_ktp_jalan TEXT,
  alamat_ktp_rt VARCHAR(5) DEFAULT '001',
  alamat_ktp_rw VARCHAR(5) DEFAULT '001',

  -- B. Lokasi Letak Objek Pajak
  kecamatan_id UUID NOT NULL REFERENCES public.kecamatan(id),
  desa_id UUID NOT NULL REFERENCES public.desa(id),
  alamat_objek TEXT NOT NULL,
  rt_objek VARCHAR(5) DEFAULT '001',
  rw_objek VARCHAR(5) DEFAULT '001',
  patokan_lokasi TEXT,
  latitude DOUBLE PRECISION,
  longitude DOUBLE PRECISION,

  -- C. Data Fisik Tanah (Bumi)
  luas_tanah NUMERIC(12, 2) NOT NULL,
  jenis_tanah VARCHAR(100) DEFAULT 'Tanah Darat / Pekarangan',
  status_hak_tanah VARCHAR(100) DEFAULT 'Sertifikat Hak Milik (SHM)',
  nomor_dokumen_tanah VARCHAR(100),

  -- D. Data Fisik Bangunan
  ada_bangunan BOOLEAN DEFAULT false,
  luas_bangunan NUMERIC(12, 2) DEFAULT 0,
  jenis_bangunan VARCHAR(100) DEFAULT 'Tanah Kosong (Tanpa Bangunan)',
  kondisi_bangunan VARCHAR(50) DEFAULT 'Baik',
  jumlah_lantai INTEGER DEFAULT 1,
  tahun_dibangun INTEGER,

  -- E. Berkas & Dokumen Pendukung
  lampiran_dokumen JSONB DEFAULT '[]'::jsonb,
  foto_ktp TEXT,
  foto_sertifikat TEXT,
  foto_objek TEXT,
  catatan_pemohon TEXT,

  -- F. Status Verifikasi & Penetapan Admin BPKPAD
  status VARCHAR(30) DEFAULT 'Menunggu Verifikasi' NOT NULL,
  catatan_petugas TEXT,
  alasan_penolakan TEXT,
  verifikator_id UUID REFERENCES public.users(id),
  tanggal_verifikasi TIMESTAMPTZ,

  -- G. Hasil Penetapan Resmi (Jika Disetujui)
  nop_diterbitkan VARCHAR(18),
  objek_pajak_id UUID REFERENCES public.objek_pajak(id) ON DELETE SET NULL,
  njop_tanah_per_m2_disetujui NUMERIC(15, 2) DEFAULT 0,
  njop_bangunan_per_m2_disetujui NUMERIC(15, 2) DEFAULT 0,
  pbb_terutang_disetujui NUMERIC(15, 2) DEFAULT 0,

  created_at TIMESTAMPTZ DEFAULT timezone('utc'::text, now()) NOT NULL,
  updated_at TIMESTAMPTZ DEFAULT timezone('utc'::text, now()) NOT NULL
);

-- Indeks Performa
CREATE INDEX IF NOT EXISTS idx_pengajuan_objek_wp ON public.pengajuan_objek_baru(wajib_pajak_id);
CREATE INDEX IF NOT EXISTS idx_pengajuan_objek_status ON public.pengajuan_objek_baru(status);
CREATE INDEX IF NOT EXISTS idx_pengajuan_objek_kecamatan ON public.pengajuan_objek_baru(kecamatan_id);
CREATE INDEX IF NOT EXISTS idx_pengajuan_objek_desa ON public.pengajuan_objek_baru(desa_id);
CREATE INDEX IF NOT EXISTS idx_pengajuan_objek_nik ON public.pengajuan_objek_baru(nik_pemohon);

-- Row Level Security (RLS)
ALTER TABLE public.pengajuan_objek_baru ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Allow public read pengajuan_objek_baru" ON public.pengajuan_objek_baru;
CREATE POLICY "Allow public read pengajuan_objek_baru" ON public.pengajuan_objek_baru FOR SELECT USING (true);

DROP POLICY IF EXISTS "Allow public insert pengajuan_objek_baru" ON public.pengajuan_objek_baru;
CREATE POLICY "Allow public insert pengajuan_objek_baru" ON public.pengajuan_objek_baru FOR INSERT WITH CHECK (true);

DROP POLICY IF EXISTS "Allow public update pengajuan_objek_baru" ON public.pengajuan_objek_baru;
CREATE POLICY "Allow public update pengajuan_objek_baru" ON public.pengajuan_objek_baru FOR UPDATE USING (true);

-- ========================================================
-- 2. STORED PROCEDURE: PROSES VERIFIKASI ADMIN BPKPAD
-- ========================================================
CREATE OR REPLACE FUNCTION public.proses_verifikasi_pengajuan_objek(
  p_pengajuan_id UUID,
  p_action VARCHAR(20),
  p_alasan_penolakan TEXT DEFAULT NULL,
  p_catatan_petugas TEXT DEFAULT NULL,
  p_verifikator_id UUID DEFAULT NULL,
  p_nop VARCHAR(25) DEFAULT NULL,
  p_njop_tanah_per_m2 NUMERIC DEFAULT NULL,
  p_njop_bangunan_per_m2 NUMERIC DEFAULT NULL,
  p_tahun_pajak INTEGER DEFAULT NULL
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
  v_pengajuan public.pengajuan_objek_baru%ROWTYPE;
  v_wajib_pajak_id UUID;
  v_objek_pajak_id UUID;
  v_tagihan_id UUID;
  v_clean_nop VARCHAR(18);
  v_tahun INTEGER;
  v_total_njop NUMERIC(18, 2);
  v_njoptkp NUMERIC(18, 2) := 10000000;
  v_njkp NUMERIC(18, 2);
  v_tarif NUMERIC(5, 4);
  v_pokok_pajak NUMERIC(15, 2);
  v_njop_tanah_m2 NUMERIC(15, 2);
  v_njop_bng_m2 NUMERIC(15, 2);
BEGIN
  SELECT * INTO v_pengajuan FROM public.pengajuan_objek_baru WHERE id = p_pengajuan_id;
  
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Data pengajuan dengan ID % tidak ditemukan', p_pengajuan_id;
  END IF;

  IF v_pengajuan.status = 'Disetujui' THEN
    RAISE EXCEPTION 'Pengajuan ini sudah pernah disetujui sebelumnya (NOP: %)', v_pengajuan.nop_diterbitkan;
  END IF;

  IF lower(p_action) = 'tolak' THEN
    UPDATE public.pengajuan_objek_baru
    SET 
      status = 'Ditolak',
      alasan_penolakan = COALESCE(p_alasan_penolakan, 'Persyaratan dokumen atau lokasi fisik belum memenuhi verifikasi BPKPAD'),
      catatan_petugas = p_catatan_petugas,
      verifikator_id = p_verifikator_id,
      tanggal_verifikasi = timezone('utc'::text, now()),
      updated_at = timezone('utc'::text, now())
    WHERE id = p_pengajuan_id;

    RETURN jsonb_build_object(
      'success', true,
      'message', 'Pengajuan objek baru berhasil ditolak',
      'status', 'Ditolak'
    );
  END IF;

  IF lower(p_action) = 'setujui' THEN
    v_clean_nop := replace(replace(COALESCE(p_nop, ''), '.', ''), ' ', '');
    
    IF length(v_clean_nop) != 18 THEN
      RAISE EXCEPTION 'NOP harus 18 digit angka standar nasional (Input: %)', p_nop;
    END IF;

    IF EXISTS (SELECT 1 FROM public.objek_pajak WHERE nop = v_clean_nop) THEN
      RAISE EXCEPTION 'Nomor NOP % sudah terdaftar di sistem!', v_clean_nop;
    END IF;

    v_tahun := COALESCE(p_tahun_pajak, EXTRACT(YEAR FROM CURRENT_DATE)::INTEGER);
    v_njop_tanah_m2 := COALESCE(p_njop_tanah_per_m2, 150000);
    v_njop_bng_m2 := CASE WHEN v_pengajuan.ada_bangunan THEN COALESCE(p_njop_bangunan_per_m2, 650000) ELSE 0 END;

    v_wajib_pajak_id := v_pengajuan.wajib_pajak_id;
    IF v_wajib_pajak_id IS NULL THEN
      SELECT id INTO v_wajib_pajak_id FROM public.users WHERE nik = v_pengajuan.nik_pemohon LIMIT 1;
    END IF;

    IF v_wajib_pajak_id IS NULL THEN
      INSERT INTO public.users (
        email, nama_lengkap, nik, no_hp, provinsi, kabupaten, jalan, alamat_lengkap, role
      ) VALUES (
        v_pengajuan.nik_pemohon || '_' || floor(extract(epoch from now())) || '@wp.bener-meriah.go.id',
        v_pengajuan.nama_pemohon,
        v_pengajuan.nik_pemohon,
        v_pengajuan.no_hp_pemohon,
        COALESCE(v_pengajuan.alamat_ktp_provinsi, 'Aceh'),
        COALESCE(v_pengajuan.alamat_ktp_kabupaten, 'Kabupaten Bener Meriah'),
        v_pengajuan.alamat_ktp_jalan,
        COALESCE(v_pengajuan.alamat_ktp_jalan, '') || ', Desa ' || COALESCE(v_pengajuan.alamat_ktp_desa, '') || ', Kec. ' || COALESCE(v_pengajuan.alamat_ktp_kecamatan, ''),
        'user'::user_role
      ) RETURNING id INTO v_wajib_pajak_id;
    END IF;

    INSERT INTO public.objek_pajak (
      nop, wajib_pajak_id, alamat_objek, kecamatan_id, desa_id, rt, rw,
      luas_tanah, njop_tanah_per_m2, luas_bangunan, njop_bangunan_per_m2,
      jenis_bangunan, kondisi_bangunan, jumlah_lantai, tahun_dibangun,
      latitude, longitude, catatan, status
    ) VALUES (
      v_clean_nop,
      v_wajib_pajak_id,
      v_pengajuan.alamat_objek,
      v_pengajuan.kecamatan_id,
      v_pengajuan.desa_id,
      COALESCE(v_pengajuan.rt_objek, '001'),
      COALESCE(v_pengajuan.rw_objek, '001'),
      v_pengajuan.luas_tanah,
      v_njop_tanah_m2,
      CASE WHEN v_pengajuan.ada_bangunan THEN v_pengajuan.luas_bangunan ELSE 0 END,
      v_njop_bng_m2,
      CASE WHEN v_pengajuan.ada_bangunan THEN v_pengajuan.jenis_bangunan ELSE 'Tanah Kosong (Tanpa Bangunan)' END,
      v_pengajuan.kondisi_bangunan,
      COALESCE(v_pengajuan.jumlah_lantai, 1),
      v_pengajuan.tahun_dibangun,
      v_pengajuan.latitude,
      v_pengajuan.longitude,
      'Penetapan pendaftaran mandiri warga No: ' || v_pengajuan.nomor_pengajuan,
      'aktif'
    ) RETURNING id INTO v_objek_pajak_id;

    v_total_njop := (v_pengajuan.luas_tanah * v_njop_tanah_m2) + 
                    ((CASE WHEN v_pengajuan.ada_bangunan THEN v_pengajuan.luas_bangunan ELSE 0 END) * v_njop_bng_m2);
    v_njkp := GREATEST(0, v_total_njop - v_njoptkp);
    
    IF v_total_njop >= 1000000000 THEN
      v_tarif := 0.002;
    ELSE
      v_tarif := 0.001;
    END IF;

    v_pokok_pajak := GREATEST(25000, ROUND(v_njkp * v_tarif));

    INSERT INTO public.tagihan_pajak (
      objek_pajak_id, tahun, jumlah_tagihan, denda, status, jatuh_tempo
    ) VALUES (
      v_objek_pajak_id,
      v_tahun,
      v_pokok_pajak,
      0,
      'belum_lunas',
      (make_date(v_tahun, 9, 30))
    ) RETURNING id INTO v_tagihan_id;

    UPDATE public.pengajuan_objek_baru
    SET 
      status = 'Disetujui',
      nop_diterbitkan = v_clean_nop,
      objek_pajak_id = v_objek_pajak_id,
      njop_tanah_per_m2_disetujui = v_njop_tanah_m2,
      njop_bangunan_per_m2_disetujui = v_njop_bng_m2,
      pbb_terutang_disetujui = v_pokok_pajak,
      catatan_petugas = p_catatan_petugas,
      verifikator_id = p_verifikator_id,
      tanggal_verifikasi = timezone('utc'::text, now()),
      updated_at = timezone('utc'::text, now())
    WHERE id = p_pengajuan_id;

    RETURN jsonb_build_object(
      'success', true,
      'message', 'Pengajuan berhasil disetujui. NOP resmi dan ketetapan PBB telah diterbitkan.',
      'status', 'Disetujui',
      'nop', v_clean_nop,
      'objek_pajak_id', v_objek_pajak_id,
      'tagihan_id', v_tagihan_id,
      'pbb_terutang', v_pokok_pajak
    );
  END IF;

  RAISE EXCEPTION 'Aksi tidak valid: %. Gunakan "setujui" atau "tolak"', p_action;
END;
$$;