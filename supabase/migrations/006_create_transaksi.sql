-- =============================================
-- 006: Buat Tabel Transaksi & Tagihan
-- Database PBB Mobile - Kabupaten Bener Meriah
-- =============================================

-- ===================
-- A. TAGIHAN PAJAK (SPPT)
-- ===================
CREATE TABLE public.tagihan_pajak (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  objek_pajak_id UUID NOT NULL REFERENCES public.objek_pajak(id) ON DELETE CASCADE,
  tahun_pajak INTEGER NOT NULL,
  
  pokok_pajak NUMERIC(15, 2) NOT NULL DEFAULT 0,
  denda NUMERIC(15, 2) NOT NULL DEFAULT 0,
  total_tagihan NUMERIC(15, 2) GENERATED ALWAYS AS (pokok_pajak + denda) STORED,
  
  jatuh_tempo DATE NOT NULL,
  status VARCHAR(20) DEFAULT 'belum_bayar' NOT NULL, -- 'belum_bayar', 'lunas', 'menunggu_pembayaran'
  
  created_at TIMESTAMPTZ DEFAULT timezone('utc'::text, now()) NOT NULL,
  updated_at TIMESTAMPTZ DEFAULT timezone('utc'::text, now()) NOT NULL,
  
  UNIQUE(objek_pajak_id, tahun_pajak)
);

CREATE INDEX idx_tagihan_pajak_objek ON public.tagihan_pajak(objek_pajak_id);
CREATE INDEX idx_tagihan_pajak_status ON public.tagihan_pajak(status);

ALTER TABLE public.tagihan_pajak ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Allow public read tagihan_pajak" ON public.tagihan_pajak FOR SELECT USING (true);
CREATE POLICY "Allow public insert tagihan_pajak" ON public.tagihan_pajak FOR INSERT WITH CHECK (true);
CREATE POLICY "Allow public update tagihan_pajak" ON public.tagihan_pajak FOR UPDATE USING (true);


-- ===================
-- B. TRANSAKSI PEMBAYARAN
-- ===================
CREATE TABLE public.transaksi_pembayaran (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  
  -- Relasi
  tagihan_id UUID NOT NULL REFERENCES public.tagihan_pajak(id) ON DELETE CASCADE,
  wajib_pajak_id UUID NOT NULL REFERENCES public.users(id),
  
  -- Detail Pembayaran
  nomor_transaksi VARCHAR(50) NOT NULL UNIQUE,
  metode_pembayaran VARCHAR(50) NOT NULL, -- 'qris', 'bank_transfer', 'ewallet'
  jumlah_dibayar NUMERIC(15, 2) NOT NULL,
  biaya_admin NUMERIC(15, 2) DEFAULT 0,
  total_bayar NUMERIC(15, 2) GENERATED ALWAYS AS (jumlah_dibayar + biaya_admin) STORED,
  
  -- Status
  status VARCHAR(20) DEFAULT 'pending' NOT NULL, -- 'pending', 'berhasil', 'gagal', 'kadaluarsa'
  tanggal_pembayaran TIMESTAMPTZ,
  
  -- Log payment gateway
  payment_gateway_response JSONB,
  
  created_at TIMESTAMPTZ DEFAULT timezone('utc'::text, now()) NOT NULL,
  updated_at TIMESTAMPTZ DEFAULT timezone('utc'::text, now()) NOT NULL
);

CREATE INDEX idx_transaksi_wajib_pajak ON public.transaksi_pembayaran(wajib_pajak_id);
CREATE INDEX idx_transaksi_tagihan ON public.transaksi_pembayaran(tagihan_id);
CREATE INDEX idx_transaksi_status ON public.transaksi_pembayaran(status);

ALTER TABLE public.transaksi_pembayaran ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Allow public read transaksi_pembayaran" ON public.transaksi_pembayaran FOR SELECT USING (true);
CREATE POLICY "Allow public insert transaksi_pembayaran" ON public.transaksi_pembayaran FOR INSERT WITH CHECK (true);
CREATE POLICY "Allow public update transaksi_pembayaran" ON public.transaksi_pembayaran FOR UPDATE USING (true);


-- ===================
-- C. TRIGGER AUTO-UPDATE
-- ===================
CREATE TRIGGER trigger_tagihan_pajak_updated_at
  BEFORE UPDATE ON public.tagihan_pajak
  FOR EACH ROW EXECUTE FUNCTION public.handle_updated_at();

CREATE TRIGGER trigger_transaksi_pembayaran_updated_at
  BEFORE UPDATE ON public.transaksi_pembayaran
  FOR EACH ROW EXECUTE FUNCTION public.handle_updated_at();
