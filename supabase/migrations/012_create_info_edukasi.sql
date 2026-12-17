-- =============================================
-- 012: Tabel Info & Edukasi Pajak (CMS Beranda)
-- Database PBB Mobile - Kabupaten Bener Meriah
-- =============================================

CREATE TABLE IF NOT EXISTS public.info_edukasi (
  id VARCHAR(100) PRIMARY KEY,
  tag VARCHAR(50) NOT NULL DEFAULT 'INFO',
  tag_color VARCHAR(20) NOT NULL DEFAULT 'blue', -- 'red', 'green', 'blue', 'amber', 'purple', 'teal'
  title VARCHAR(200) NOT NULL,
  ringkasan TEXT NOT NULL,
  konten_lengkap TEXT NOT NULL,
  icon_name VARCHAR(50) NOT NULL DEFAULT 'info',
  urutan INTEGER DEFAULT 1,
  status_aktif BOOLEAN DEFAULT true,
  created_at TIMESTAMPTZ DEFAULT timezone('utc'::text, now()) NOT NULL,
  updated_at TIMESTAMPTZ DEFAULT timezone('utc'::text, now()) NOT NULL
);

CREATE INDEX IF NOT EXISTS idx_info_edukasi_urutan ON public.info_edukasi(urutan);
CREATE INDEX IF NOT EXISTS idx_info_edukasi_status ON public.info_edukasi(status_aktif);

ALTER TABLE public.info_edukasi ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "Allow public read info_edukasi" ON public.info_edukasi;
CREATE POLICY "Allow public read info_edukasi" ON public.info_edukasi FOR SELECT USING (true);
DROP POLICY IF EXISTS "Allow admin all info_edukasi" ON public.info_edukasi;
CREATE POLICY "Allow admin all info_edukasi" ON public.info_edukasi FOR ALL USING (true);

-- Seed Data Resmi Bener Meriah
INSERT INTO public.info_edukasi (id, tag, tag_color, title, ringkasan, konten_lengkap, icon_name, urutan, status_aktif)
VALUES
(
  'box-1',
  'PENGINGAT',
  'red',
  'Jatuh Tempo PBB\n30 September 2026',
  'Batas akhir pembayaran PBB-P2 tahun berjalan. Bayar tepat waktu untuk hindari denda administratif.',
  'Batas akhir pembayaran PBB-P2 Kabupaten Bener Meriah untuk tahun pajak 2026 adalah tanggal 30 September 2026.\n\nSesuai Qanun Kabupaten Bener Meriah Nomor 1 Tahun 2024, keterlambatan pembayaran setelah tanggal jatuh tempo akan dikenakan sanksi denda administratif sebesar 1% sampai 2% per bulan dari jumlah pokok pajak terutang, dengan batas maksimal 24 bulan (akumulasi denda tertinggi 48%).\n\nMari manfaatkan kanal pembayaran online seperti QRIS Nasional, Virtual Account Bank Aceh, BSI Mobile, atau gerai Kantor Pos terdekat untuk bertransaksi secara mudah dan cepat tanpa perlu antre.',
  'calendar_month',
  1,
  true
),
(
  'box-2',
  'EDUKASI',
  'green',
  'Pajak Anda\nMembangun Daerah',
  '100% penerimaan PBB-P2 digunakan langsung untuk fasilitas umum, jalan, dan sarana kesehatan di Bener Meriah.',
  'Pajak Bumi dan Bangunan Perdesaan dan Perkotaan (PBB-P2) merupakan salah satu pilar Pendapatan Asli Daerah (PAD) Kabupaten Bener Meriah.\n\nSetiap rupiah pajak yang Anda bayarkan dialokasikan kembali untuk kemaslahatan masyarakat:\n1. Pembangunan dan pemeliharaan infrastruktur jalan serta jembatan antar kampung.\n2. Peningkatan sarana kesehatan Puskesmas dan RSUD Muyang Kute.\n3. Peningkatan mutu fasilitas pendidikan dan beasiswa berprestasi daerah.\n4. Penataan kawasan sentra pertanian kopi Gayo dan irigasi pedesaan.\n\nWajib Pajak yang taat adalah pahlawan pembangunan Bener Meriah!',
  'school',
  2,
  true
),
(
  'box-3',
  'INFO',
  'blue',
  'Cara Mengecek\nNOP Online',
  'Gunakan 18-digit NOP untuk melihat rincian tagihan, nama terdaftar, dan mengunduh lembar e-SPPT.',
  'Nomor Objek Pajak (NOP) adalah identitas tunggal 18 digit penomoran objek pajak tanah/bangunan standar nasional:\n\n• 2 digit pertama: Kode Provinsi (11 = Aceh)\n• 2 digit kedua: Kode Kabupaten (17 = Bener Meriah)\n• 3 digit ketiga: Kode Kecamatan\n• 3 digit keempat: Kode Desa / Gampong\n• 3 digit kelima: Kode Blok\n• 4 digit keenam: Nomor Urut Objek\n• 1 digit terakhir: Kode Tanda Khusus Objek Pajak\n\nAnda dapat menemukan NOP pada lembar SPPT tahun-tahun sebelumnya, sertifikat tanah, atau melalui buku DHKP yang dikelola oleh Reje Kampung setempat.',
  'info',
  3,
  true
),
(
  'box-4',
  'PENGUMUMAN',
  'amber',
  'Keringanan Pajak\nBagi Petani & Veteran',
  'Tersedia program pengurangan pokok pajak hingga 50% untuk pensiunan dan petani yang terkena bencana/hama.',
  'Pemerintah Kabupaten Bener Meriah melalui BPKPAD memberikan fasilitas keringanan dan pengurangan PBB-P2 bagi:\n\n• Veteran, Pejuang Kemerdekaan, dan Pensiunan PNS/TNI/Polri (pengurangan hingga 50%).\n• Lahan pertanian tanaman pangan/perkebunan yang tertimpa gagal panen akibat hama atau cuaca ekstrem (pengurangan hingga 75%).\n• Objek pajak yang terkena bencana alam gempa bumi atau tanah longsor (pengurangan hingga 100%).\n\nPermohonan dapat diajukan dengan menyertakan Surat Pengantar Reje Kampung ke kantor BPKPAD Bener Meriah paling lambat 3 bulan setelah SPPT terbit.',
  'percent',
  4,
  true
)
ON CONFLICT (id) DO UPDATE SET
  tag = EXCLUDED.tag,
  tag_color = EXCLUDED.tag_color,
  title = EXCLUDED.title,
  ringkasan = EXCLUDED.ringkasan,
  konten_lengkap = EXCLUDED.konten_lengkap,
  icon_name = EXCLUDED.icon_name,
  urutan = EXCLUDED.urutan,
  status_aktif = EXCLUDED.status_aktif,
  updated_at = NOW();

