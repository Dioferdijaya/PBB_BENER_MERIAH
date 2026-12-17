/// Acuan terpusat ketetapan PBB-P2 Kabupaten Bener Meriah.
///
/// Sumber Hukum Resmi:
/// 1. UU No. 1 Tahun 2022 tentang Hubungan Keuangan antara Pemerintah Pusat
///    dan Pemerintahan Daerah (UU HKPD).
/// 2. PP No. 35 Tahun 2023 tentang Ketentuan Umum Pajak Daerah dan Retribusi Daerah.
/// 3. Qanun Kabupaten Bener Meriah No. 1 Tahun 2024 tentang Pajak Kabupaten
///    dan Retribusi Kabupaten jo. Qanun No. 3 Tahun 2025.
/// 4. Peraturan Bupati (Perbup) Kabupaten Bener Meriah No. 1 Tahun 2025
///    tentang Tata Cara Pemungutan PBB-P2.
class PbbTaxRules {
  PbbTaxRules._();

  /// NJOPTKP Rp 10.000.000 per Wajib Pajak (hanya diberikan untuk 1 objek pajak terbesar).
  static const double njoptkp = 10000000.0;

  /// Batas NJOP untuk tarif umum 0,1% vs 0,2%.
  static const double batasNjopTarifTinggi = 1000000000.0;

  /// Tarif khusus lahan produksi pangan dan ternak (0,08%).
  static const double tarifPanganTernak = 0.0008;

  /// Tarif umum untuk NJOP sampai dengan Rp 1.000.000.000 (0,10%).
  static const double tarifUmumRendah = 0.001;

  /// Tarif umum untuk NJOP di atas Rp 1.000.000.000 (0,20%).
  static const double tarifUmumTinggi = 0.002;

  /// Sanksi administratif bunga keterlambatan sesuai UU HKPD & PP 35/2023: 1% per bulan.
  static const double persenDendaPerBulan = 0.01;

  /// Batas maksimal akumulasi bunga keterlambatan: 24 bulan (maks. 24%).
  static const int maksBulanDenda = 24;

  /// Ketetapan minimal SPPT PBB-P2 (jika NJOP > NJOPTKP).
  static const double pbbMinimum = 10000.0;

  /// Deteksi apakah jenis objek/tanah termasuk lahan produksi pangan atau ternak.
  static bool isLahanPanganTernak(String? jenisObjek) {
    if (jenisObjek == null || jenisObjek.trim().isEmpty) return false;
    final lower = jenisObjek.toLowerCase();
    return lower.contains('sawah') ||
        lower.contains('pertanian') ||
        lower.contains('perkebunan') ||
        lower.contains('ladang') ||
        lower.contains('pangan') ||
        lower.contains('ternak') ||
        lower.contains('peternakan') ||
        lower.contains('kebun');
  }

  /// Deteksi lahan pangan/ternak dari map `objek_pajak`.
  static bool isObjekPanganTernak(Map<String, dynamic>? objekPajak) {
    if (objekPajak == null) return false;
    final jenisBangunan = objekPajak['jenis_bangunan']?.toString();
    final jenisTanah = objekPajak['jenis_tanah']?.toString();
    final kategori = objekPajak['kategori_objek']?.toString();
    return isLahanPanganTernak(jenisBangunan) ||
        isLahanPanganTernak(jenisTanah) ||
        isLahanPanganTernak(kategori);
  }

  /// Tentukan tarif efektif sesuai Qanun Kab. Bener Meriah No. 1/2024 jo. No. 3/2025.
  static double tentukanTarif({
    required double totalNjop,
    bool isPanganTernak = false,
  }) {
    if (isPanganTernak) return tarifPanganTernak;
    if (totalNjop > batasNjopTarifTinggi) return tarifUmumTinggi;
    return tarifUmumRendah;
  }

  /// Format label tarif yang rapi untuk ditampilkan di UI/PDF (mis. '0,08%', '0,10%', '0,20%').
  static String formatTarifLabel(double tarif) {
    final persen = tarif * 100;
    return '${persen.toStringAsFixed(2).replaceAll('.', ',')}%';
  }

  /// Hitung dasar pengenaan (NJOP - NJOPTKP, dikalikan persentase NJKP 20%-100%, default 100%).
  static double hitungDasarPengenaan({
    required double totalNjop,
    bool terapkanNjoptkp = true,
    double persentaseNjkp = 1.0,
  }) {
    final setelahTkp =
        terapkanNjoptkp ? (totalNjop - njoptkp) : totalNjop;
    if (setelahTkp <= 0) return 0.0;
    return setelahTkp * persentaseNjkp.clamp(0.2, 1.0);
  }

  /// Hitung estimasi pokok PBB-P2 terutang.
  static double hitungPokokPbb({
    required double totalNjop,
    bool isPanganTernak = false,
    bool terapkanNjoptkp = true,
    double persentaseNjkp = 1.0,
    bool terapkanMinimum = false,
  }) {
    final dasar = hitungDasarPengenaan(
      totalNjop: totalNjop,
      terapkanNjoptkp: terapkanNjoptkp,
      persentaseNjkp: persentaseNjkp,
    );
    if (dasar <= 0) return 0.0;
    final tarif = tentukanTarif(
      totalNjop: totalNjop,
      isPanganTernak: isPanganTernak,
    );
    final hasil = (dasar * tarif).roundToDouble();
    if (terapkanMinimum && hasil < pbbMinimum) return pbbMinimum;
    return hasil;
  }

  /// Default jatuh tempo tahunan SPPT PBB-P2 (format ISO YYYY-MM-DD).
  static String defaultJatuhTempoIso(int tahun) => '$tahun-09-30';

  /// Default jatuh tempo tahunan SPPT PBB-P2 (format Indonesia).
  static String defaultJatuhTempoIndo(dynamic tahun) => '30 September $tahun';

  /// Default jatuh tempo tahunan SPPT PBB-P2 (format DD/MM/YYYY).
  static String defaultJatuhTempoSlash(dynamic tahun) => '30/09/$tahun';
}
