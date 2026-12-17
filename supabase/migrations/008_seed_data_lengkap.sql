-- =============================================
-- 008: Seed Data Sinkron (Objek Pajak, Tagihan, Transaksi, Mutasi, Pengaduan)
-- Database PBB Mobile - Kabupaten Bener Meriah
-- =============================================

DO $$
DECLARE
  v_user_id UUID;
  v_kec_id UUID;
  v_desa_id UUID;
  v_kt_id UUID;
  v_kb_id UUID;
  v_op1_id UUID;
  v_op2_id UUID;
  v_tagihan1_2025 UUID;
  v_tagihan1_2026 UUID;
  v_tagihan2_2025 UUID;
  v_tagihan2_2026 UUID;
BEGIN
  -- 1. Pastikan Kelas Tanah & Kelas Bangunan Ada
  INSERT INTO public.kelas_tanah (kode, deskripsi, njop_per_m2)
  VALUES 
    ('A01', 'Tanah Komersial Utama', 1200000),
    ('A02', 'Tanah Pemukiman Standar', 450000),
    ('A03', 'Tanah Perkebunan Kopi', 150000)
  ON CONFLICT (kode) DO NOTHING;

  INSERT INTO public.kelas_bangunan (kode, deskripsi, njop_per_m2)
  VALUES 
    ('B01', 'Bangunan Ruko / Komersial Bertingkat', 2500000),
    ('B02', 'Rumah Tinggal Permanen', 1200000),
    ('B03', 'Gudang / Rumah Sederhana', 600000)
  ON CONFLICT (kode) DO NOTHING;

  SELECT id INTO v_kt_id FROM public.kelas_tanah LIMIT 1;
  SELECT id INTO v_kb_id FROM public.kelas_bangunan LIMIT 1;

  -- 2. Ambil user target: utamakan role 'user' (bukan admin), jika tidak ada ambil sembarang user
  SELECT id INTO v_user_id FROM public.users WHERE role = 'user'::user_role ORDER BY created_at DESC LIMIT 1;
  IF v_user_id IS NULL THEN
    SELECT id INTO v_user_id FROM public.users ORDER BY created_at DESC LIMIT 1;
  END IF;

  IF v_user_id IS NULL THEN
    RAISE NOTICE 'Belum ada user di public.users. Silakan buat akun login / daftar terlebih dahulu.';
    RETURN;
  END IF;

  -- Ambil ID Kecamatan & Desa di Bener Meriah
  SELECT id INTO v_kec_id FROM public.kecamatan LIMIT 1;
  SELECT id INTO v_desa_id FROM public.desa WHERE kecamatan_id = v_kec_id LIMIT 1;
  IF v_desa_id IS NULL THEN
    SELECT id INTO v_desa_id FROM public.desa LIMIT 1;
  END IF;

  -- 3. Insert Objek Pajak 1: Rumah Tinggal (NOP 18 digit murni angka tanpa titik/strip)
  INSERT INTO public.objek_pajak (
    nop, wajib_pajak_id, alamat_objek, kecamatan_id, desa_id, rt, rw,
    luas_tanah, kelas_tanah_id, njop_tanah_per_m2,
    luas_bangunan, kelas_bangunan_id, njop_bangunan_per_m2,
    jenis_bangunan, kondisi_bangunan, status, catatan
  ) VALUES (
    '111701000100100120', v_user_id, 'Jl. Bandara Rembele No. 45',
    v_kec_id, v_desa_id, '002', '001',
    200, v_kt_id, 450000,
    120, v_kb_id, 1200000,
    'rumah', 'baik', 'aktif', 'Objek Pajak Utama Wajib Pajak'
  )
  ON CONFLICT (nop) DO UPDATE SET alamat_objek = EXCLUDED.alamat_objek
  RETURNING id INTO v_op1_id;

  -- 4. Insert Objek Pajak 2: Ruko Komersial (NOP 18 digit murni angka tanpa titik/strip)
  INSERT INTO public.objek_pajak (
    nop, wajib_pajak_id, alamat_objek, kecamatan_id, desa_id, rt, rw,
    luas_tanah, kelas_tanah_id, njop_tanah_per_m2,
    luas_bangunan, kelas_bangunan_id, njop_bangunan_per_m2,
    jenis_bangunan, kondisi_bangunan, status, catatan
  ) VALUES (
    '111702000500801120', v_user_id, 'Jl. Simpang Tiga Redelong No. 88',
    v_kec_id, v_desa_id, '001', '003',
    350, v_kt_id, 1200000,
    180, v_kb_id, 2500000,
    'ruko', 'baik', 'aktif', 'Ruko Pertokoan'
  )
  ON CONFLICT (nop) DO UPDATE SET alamat_objek = EXCLUDED.alamat_objek
  RETURNING id INTO v_op2_id;

  -- 5. Insert Tagihan Pajak Objek 1:
  -- Tahun 2025 (Sudah Lunas)
  INSERT INTO public.tagihan_pajak (
    objek_pajak_id, tahun_pajak, pokok_pajak, denda, jatuh_tempo, status
  ) VALUES (
    v_op1_id, 2025, 468000, 0, '2025-08-31', 'lunas'
  )
  ON CONFLICT (objek_pajak_id, tahun_pajak) DO UPDATE SET status = 'lunas'
  RETURNING id INTO v_tagihan1_2025;

  -- Tahun 2026 (Belum Bayar)
  INSERT INTO public.tagihan_pajak (
    objek_pajak_id, tahun_pajak, pokok_pajak, denda, jatuh_tempo, status
  ) VALUES (
    v_op1_id, 2026, 468000, 0, '2026-08-31', 'belum_bayar'
  )
  ON CONFLICT (objek_pajak_id, tahun_pajak) DO UPDATE SET status = 'belum_bayar'
  RETURNING id INTO v_tagihan1_2026;

  -- 6. Insert Tagihan Pajak Objek 2:
  -- Tahun 2025 (Sudah Lunas)
  INSERT INTO public.tagihan_pajak (
    objek_pajak_id, tahun_pajak, pokok_pajak, denda, jatuh_tempo, status
  ) VALUES (
    v_op2_id, 2025, 1740000, 0, '2025-08-31', 'lunas'
  )
  ON CONFLICT (objek_pajak_id, tahun_pajak) DO UPDATE SET status = 'lunas'
  RETURNING id INTO v_tagihan2_2025;

  -- Tahun 2026 (Belum Bayar dengan denda simulasi)
  INSERT INTO public.tagihan_pajak (
    objek_pajak_id, tahun_pajak, pokok_pajak, denda, jatuh_tempo, status
  ) VALUES (
    v_op2_id, 2026, 1740000, 34800, '2026-08-31', 'belum_bayar'
  )
  ON CONFLICT (objek_pajak_id, tahun_pajak) DO UPDATE SET status = 'belum_bayar'
  RETURNING id INTO v_tagihan2_2026;

  -- 7. Riwayat Transaksi Pembayaran (Untuk tagihan yang sudah lunas)
  INSERT INTO public.transaksi_pembayaran (
    tagihan_id, wajib_pajak_id, nomor_transaksi, metode_pembayaran, jumlah_dibayar, biaya_admin, status, tanggal_pembayaran
  ) VALUES 
    (v_tagihan1_2025, v_user_id, 'TRX-PBB-20250815-001', 'qris', 468000, 2000, 'berhasil', '2025-08-15 14:30:00+07'),
    (v_tagihan2_2025, v_user_id, 'TRX-PBB-20250820-002', 'bank_transfer', 1740000, 3000, 'berhasil', '2025-08-20 10:15:00+07')
  ON CONFLICT (nomor_transaksi) DO NOTHING;

  -- 8. Contoh Pengajuan Mutasi (Jika tabel pengajuan_mutasi sudah dibuat lewat migrasi 007)
  IF EXISTS (SELECT 1 FROM information_schema.tables WHERE table_name = 'pengajuan_mutasi') THEN
    INSERT INTO public.pengajuan_mutasi (
      nomor_pengajuan, wajib_pajak_id, objek_pajak_id, jenis_mutasi, status, nama_pemohon_baru, nik_pemohon_baru, keterangan
    ) VALUES (
      'MTS-2026-001', v_user_id, v_op2_id, 'Balik Nama (Jual Beli)', 'Menunggu Verifikasi', 'Budi Santoso', '1117011234560001', 'Pengalihan hak atas tanah dan bangunan karena jual beli'
    )
    ON CONFLICT (nomor_pengajuan) DO NOTHING;
  END IF;

  -- 9. Contoh Laporan Masalah (Jika tabel laporan_masalah sudah dibuat lewat migrasi 007)
  IF EXISTS (SELECT 1 FROM information_schema.tables WHERE table_name = 'laporan_masalah') THEN
    INSERT INTO public.laporan_masalah (
      nomor_tiket, wajib_pajak_id, nop, kategori, deskripsi, status, tanggapan_admin
    ) VALUES (
      'REP-2026-001', v_user_id, '111702000500801120', 'Kesalahan Data SPPT', 'Luas bangunan di SPPT tercatat 180 m2 padahal riil 150 m2', 'Dalam Proses', 'Sedang dijadwalkan verifikasi lapangan oleh petugas penilai.'
    )
    ON CONFLICT (nomor_tiket) DO NOTHING;
  END IF;

END $$;
