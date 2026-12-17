import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:printing/printing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:pbb_mobile/screens/admin_detail_objek_pajak_screen.dart';
import 'package:pbb_mobile/screens/admin_kasir_screen.dart';
import 'package:pbb_mobile/services/esppt_pdf_service.dart';
import 'package:pbb_mobile/services/pdf_web_helper.dart';

/// Palet "Black and Gold Elegance" selaras dengan DashboardScreen
/// (latar soft off-white, tanpa #FFFFFF murni).
class _PadPalette {
  static const Color bgSoftWhite = Color(0xFFF6F7F6);
  static const Color cardSurface = Color(0xFFFAFAFA);
  static const Color platinum = Color(0xFFE5E5E5);
  static const Color tileSoft = Color(0xFFECECEC);
  static const Color gold = Color(0xFFFCA311);
  static const Color goldDark = Color(0xFFB87100);
  static const Color oxfordNavy = Color(0xFF14213D);
  static const Color deepBlack = Color(0xFF000000);
  static const Color textMuted = Color(0xFF6B7280);
  static const Color textOnDark = Color(0xFFF2F2F2);
  static const Color textOnDarkMuted = Color(0xFFB8C0CC);
  static const Color success = Color(0xFF15803D);
  static const Color successSurface = Color(0xFFEDF7F0);
  static const Color danger = Color(0xFFB91C1C);
}

class AdminRekapitulasiPendapatanScreen extends StatefulWidget {
  final int? initialYear;

  const AdminRekapitulasiPendapatanScreen({
    super.key,
    this.initialYear,
  });

  @override
  State<AdminRekapitulasiPendapatanScreen> createState() =>
      _AdminRekapitulasiPendapatanScreenState();
}

class _AdminRekapitulasiPendapatanScreenState
    extends State<AdminRekapitulasiPendapatanScreen> {
  final _currencyFormat = NumberFormat('#,###', 'id_ID');
  final _searchController = TextEditingController();
  final _detailSearchController = TextEditingController();

  bool _isLoading = true;
  bool _isDownloadingPdf = false;
  int? _selectedYear; // null = Semua Tahun
  List<int> _availableYears = [2026, 2025, 2024];

  // 0 = Rekapitulasi Wilayah (Kecamatan & Desa), 1 = Daftar Rincian SPPT
  int _activeMainTab = 0;

  List<Map<String, dynamic>> _rawTagihanList = [];

  // Filter Tab 0 (Wilayah)
  String _capaianFilter = 'Semua';
  String _wilayahStatusFilter = 'Semua';

  // Filter Tab 1 (Rincian SPPT)
  String _tagihanStatusFilter = 'Semua';
  String? _selectedKecamatanFilterId;
  String? _selectedDesaFilterId;

  final Set<String> _expandedKecamatanIds = {};

  @override
  void initState() {
    super.initState();
    _selectedYear = widget.initialYear;
    _fetchRekapitulasiData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _detailSearchController.dispose();
    super.dispose();
  }

  void _showSnack(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              isError ? LucideIcons.alertTriangle : LucideIcons.checkCircle2,
              color: isError ? _PadPalette.textOnDark : _PadPalette.gold,
              size: 18,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: _PadPalette.textOnDark,
                ),
              ),
            ),
          ],
        ),
        backgroundColor:
            isError ? _PadPalette.danger : _PadPalette.oxfordNavy,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  Future<void> _fetchRekapitulasiData() async {
    setState(() => _isLoading = true);
    try {
      final supabase = Supabase.instance.client;

      final res = await supabase.from('tagihan_pajak').select('''
            id,
            tahun_pajak,
            pokok_pajak,
            denda,
            total_tagihan,
            jatuh_tempo,
            status,
            created_at,
            transaksi_pembayaran (
              id,
              nomor_transaksi,
              metode_pembayaran,
              jumlah_dibayar,
              biaya_admin,
              total_bayar,
              status,
              tanggal_pembayaran
            ),
            objek_pajak:objek_pajak_id (
              id,
              nop,
              alamat_objek,
              rt,
              rw,
              luas_tanah,
              luas_bangunan,
              njop_tanah,
              njop_bangunan,
              njop_tanah_per_m2,
              njop_bangunan_per_m2,
              jenis_bangunan,
              status,
              kecamatan_id,
              desa_id,
              wajib_pajak:wajib_pajak_id (
                id,
                nama_lengkap,
                nik,
                no_hp,
                alamat_lengkap
              ),
              kecamatan:kecamatan_id (id, nama, kode),
              desa:desa_id (id, nama, kode),
              kelas_tanah:kelas_tanah_id (kode, njop_per_m2),
              kelas_bangunan:kelas_bangunan_id (kode, njop_per_m2)
            )
          ''').order('tahun_pajak', ascending: false);

      final data = List<Map<String, dynamic>>.from(res);

      final Set<int> yearsSet = {2026, 2025, 2024};
      for (final item in data) {
        final y = item['tahun_pajak'];
        if (y is int) {
          yearsSet.add(y);
        } else if (y != null) {
          final parsed = int.tryParse(y.toString());
          if (parsed != null) yearsSet.add(parsed);
        }
      }
      final sortedYears = yearsSet.toList()..sort((a, b) => b.compareTo(a));

      if (mounted) {
        setState(() {
          _rawTagihanList = data;
          if (sortedYears.isNotEmpty) _availableYears = sortedYears;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error fetching rekapitulasi: $e');
      if (mounted) {
        setState(() => _isLoading = false);
        _showSnack('Gagal memuat rekapitulasi pendapatan: $e', isError: true);
      }
    }
  }

  String _formatNop(String? nop) {
    if (nop == null || nop.isEmpty) return '-';
    final clean = nop.replaceAll(RegExp(r'[^0-9]'), '');
    if (clean.length != 18) return nop;
    return '${clean.substring(0, 2)}.${clean.substring(2, 4)}.${clean.substring(4, 7)}.'
        '${clean.substring(7, 10)}.${clean.substring(10, 13)}-${clean.substring(13, 17)}.${clean.substring(17)}';
  }

  String _formatDate(dynamic dateStr) {
    if (dateStr == null) return '-';
    try {
      final dt = DateTime.parse(dateStr.toString()).toLocal();
      return DateFormat('dd MMM yyyy', 'id_ID').format(dt);
    } catch (_) {
      return dateStr.toString();
    }
  }

  String _formatMetodeLabel(String? raw) {
    if (raw == null || raw.isEmpty) return '-';
    switch (raw.toLowerCase()) {
      case 'loket_tunai':
      case 'loket':
        return 'Loket Tunai';
      case 'qris':
        return 'QRIS Dinamis';
      case 'bank_transfer':
      case 'va_bank_aceh':
      case 'va_bsi':
        return 'Virtual Account';
      case 'ewallet':
      case 'gopay':
      case 'ovo':
      case 'dana':
        return 'E-Wallet';
      default:
        return raw.toUpperCase().replaceAll('_', ' ');
    }
  }

  bool _isTagihanLunas(Map<String, dynamic> tagihan) {
    return (tagihan['status'] ?? '').toString().toLowerCase() == 'lunas';
  }

  List<Map<String, dynamic>> get _filteredByYear {
    if (_selectedYear == null) return _rawTagihanList;
    return _rawTagihanList
        .where((t) => t['tahun_pajak'] == _selectedYear)
        .toList();
  }

  List<_KecamatanSummary> get _allKecamatanSummaries {
    final Map<String, _KecamatanSummary> mapKecamatan = {};

    for (final tagihan in _filteredByYear) {
      final op = tagihan['objek_pajak'] as Map<String, dynamic>?;
      if (op == null) continue;

      final kec = op['kecamatan'] as Map<String, dynamic>?;
      final desa = op['desa'] as Map<String, dynamic>?;

      final kecId = kec?['id']?.toString() ??
          op['kecamatan_id']?.toString() ??
          'unknown-kec';
      final kecNama =
          kec?['nama']?.toString() ?? 'Kecamatan Tidak Terdaftar';
      final kecKode = kec?['kode']?.toString() ?? '-';

      final desaId =
          desa?['id']?.toString() ?? op['desa_id']?.toString() ?? 'unknown-desa';
      final desaNama = desa?['nama']?.toString() ?? 'Desa Tidak Terdaftar';
      final desaKode = desa?['kode']?.toString() ?? '-';

      final pokok =
          (num.tryParse(tagihan['pokok_pajak']?.toString() ?? '0') ?? 0)
              .toDouble();
      final denda =
          (num.tryParse(tagihan['denda']?.toString() ?? '0') ?? 0).toDouble();
      final totalTagihan =
          (num.tryParse(tagihan['total_tagihan']?.toString() ?? '0') ??
                  (pokok + denda))
              .toDouble();
      final isLunas = _isTagihanLunas(tagihan);
      final opId = op['id']?.toString() ?? tagihan['id'].toString();

      final kecSummary = mapKecamatan.putIfAbsent(
        kecId,
        () => _KecamatanSummary(id: kecId, nama: kecNama, kode: kecKode),
      );

      kecSummary.totalTarget += totalTagihan;
      kecSummary.totalPokok += pokok;
      kecSummary.totalDenda += denda;
      kecSummary.totalTagihanCount++;
      if (isLunas) {
        kecSummary.totalLunas += totalTagihan;
        kecSummary.countLunas++;
      } else {
        kecSummary.countBelumLunas++;
      }
      kecSummary.opIds.add(opId);
      kecSummary.tagihanList.add(tagihan);

      final desaSummary = kecSummary.desaMap.putIfAbsent(
        desaId,
        () => _DesaSummary(
          id: desaId,
          nama: desaNama,
          kode: desaKode,
          kecamatanId: kecId,
          kecamatanNama: kecNama,
          kecamatanKode: kecKode,
        ),
      );

      desaSummary.totalTarget += totalTagihan;
      desaSummary.totalPokok += pokok;
      desaSummary.totalDenda += denda;
      desaSummary.totalTagihanCount++;
      if (isLunas) {
        desaSummary.totalLunas += totalTagihan;
        desaSummary.countLunas++;
      } else {
        desaSummary.countBelumLunas++;
      }
      desaSummary.opIds.add(opId);
      desaSummary.tagihanList.add(tagihan);
    }

    final list = mapKecamatan.values.toList();
    list.sort((a, b) => b.totalLunas.compareTo(a.totalLunas));
    return list;
  }

  List<_KecamatanSummary> get _aggregatedKecamatanList {
    var list = _allKecamatanSummaries;

    final query = _searchController.text.trim().toLowerCase();
    if (query.isNotEmpty) {
      list = list.where((k) {
        final matchKec = k.nama.toLowerCase().contains(query) ||
            k.kode.toLowerCase().contains(query);
        final matchDesa = k.desaList.any((d) =>
            d.nama.toLowerCase().contains(query) ||
            d.kode.toLowerCase().contains(query));
        return matchKec || matchDesa;
      }).toList();
    }

    if (_wilayahStatusFilter == 'Ada Lunas') {
      list = list.where((k) => k.countLunas > 0).toList();
    } else if (_wilayahStatusFilter == 'Ada Belum Lunas') {
      list = list.where((k) => k.countBelumLunas > 0).toList();
    } else if (_wilayahStatusFilter == 'Lunas 100%') {
      list = list
          .where((k) => k.totalTagihanCount > 0 && k.countBelumLunas == 0)
          .toList();
    }

    if (_capaianFilter == 'Tinggi (>=80%)') {
      list = list.where((k) => k.persentaseCapaian >= 80.0).toList();
    } else if (_capaianFilter == 'Sedang (50-79%)') {
      list = list
          .where(
              (k) => k.persentaseCapaian >= 50.0 && k.persentaseCapaian < 80.0)
          .toList();
    } else if (_capaianFilter == 'Rendah (<50%)') {
      list = list.where((k) => k.persentaseCapaian < 50.0).toList();
    }

    return list;
  }

  List<Map<String, dynamic>> get _filteredRincianTagihanList {
    var list = List<Map<String, dynamic>>.from(_filteredByYear);

    if (_tagihanStatusFilter == 'Lunas') {
      list = list.where((t) => _isTagihanLunas(t)).toList();
    } else if (_tagihanStatusFilter == 'Belum Lunas') {
      list = list.where((t) => !_isTagihanLunas(t)).toList();
    }

    if (_selectedKecamatanFilterId != null) {
      list = list.where((t) {
        final op = t['objek_pajak'] as Map<String, dynamic>?;
        final kec = op?['kecamatan'] as Map<String, dynamic>?;
        final kecId =
            kec?['id']?.toString() ?? op?['kecamatan_id']?.toString();
        return kecId == _selectedKecamatanFilterId;
      }).toList();
    }

    if (_selectedDesaFilterId != null) {
      list = list.where((t) {
        final op = t['objek_pajak'] as Map<String, dynamic>?;
        final desa = op?['desa'] as Map<String, dynamic>?;
        final desaId = desa?['id']?.toString() ?? op?['desa_id']?.toString();
        return desaId == _selectedDesaFilterId;
      }).toList();
    }

    final query = _detailSearchController.text.trim().toLowerCase();
    if (query.isNotEmpty) {
      list = list.where((t) {
        final op = t['objek_pajak'] as Map<String, dynamic>?;
        final wp = op?['wajib_pajak'] as Map<String, dynamic>?;
        final kec = op?['kecamatan'] as Map<String, dynamic>?;
        final desa = op?['desa'] as Map<String, dynamic>?;

        return (op?['nop'] ?? '').toString().toLowerCase().contains(query) ||
            (op?['alamat_objek'] ?? '')
                .toString()
                .toLowerCase()
                .contains(query) ||
            (wp?['nama_lengkap'] ?? '')
                .toString()
                .toLowerCase()
                .contains(query) ||
            (wp?['nik'] ?? '').toString().toLowerCase().contains(query) ||
            (kec?['nama'] ?? '').toString().toLowerCase().contains(query) ||
            (desa?['nama'] ?? '').toString().toLowerCase().contains(query);
      }).toList();
    }

    return list;
  }

  double get _totalUangMasuk {
    double sum = 0;
    for (final t in _filteredByYear) {
      if (_isTagihanLunas(t)) {
        sum += (num.tryParse(t['total_tagihan']?.toString() ?? '0') ?? 0)
            .toDouble();
      }
    }
    return sum;
  }

  double get _totalTargetKetetapan {
    double sum = 0;
    for (final t in _filteredByYear) {
      sum +=
          (num.tryParse(t['total_tagihan']?.toString() ?? '0') ?? 0).toDouble();
    }
    return sum;
  }

  double get _totalSisaTunggakan {
    final sisa = _totalTargetKetetapan - _totalUangMasuk;
    return sisa > 0 ? sisa : 0;
  }

  int get _totalCountLunas =>
      _filteredByYear.where((t) => _isTagihanLunas(t)).length;

  int get _totalCountBelumLunas =>
      _filteredByYear.where((t) => !_isTagihanLunas(t)).length;

  double get _persentaseRealisasiTotal {
    if (_totalTargetKetetapan <= 0) return 0.0;
    return (_totalUangMasuk / _totalTargetKetetapan) * 100.0;
  }

  // ===========================================================================
  // PDF DOWNLOAD HELPERS (BATCH E-SPPT, LAPORAN WILAYAH, SINGLE E-SPPT)
  // ===========================================================================

  Future<void> _handleDownloadBatchEsppt({
    required List<Map<String, dynamic>> tagihanList,
    required String filterTitle,
    required String fileNameSuffix,
  }) async {
    if (tagihanList.isEmpty) {
      _showSnack('Tidak ada data E-SPPT untuk filter ini.', isError: true);
      return;
    }

    setState(() => _isDownloadingPdf = true);
    final filename = 'E-SPPT-Gabungan-$fileNameSuffix.pdf';

    try {
      final pdfBytes = await EspptPdfService.generateBatchEspptPdf(
        tagihanList: tagihanList,
        filterTitle: filterTitle,
      );

      try {
        await Printing.sharePdf(bytes: pdfBytes, filename: filename);
      } catch (_) {
        downloadPdfWeb(pdfBytes, filename);
      }

      _showSnack(
        'Berhasil mengunduh $filename (${tagihanList.length} Lembar E-SPPT)',
      );
    } catch (e) {
      debugPrint('Error generating batch esppt: $e');
      _showSnack('Gagal membuat PDF E-SPPT: $e', isError: true);
    } finally {
      if (mounted) setState(() => _isDownloadingPdf = false);
    }
  }

  Future<void> _handleDownloadLaporanWilayah({
    required List<Map<String, dynamic>> tagihanList,
    required String judulWilayah,
    required String filterStatusLabel,
    List<Map<String, dynamic>>? rekapDesaRows,
    required String fileNameSuffix,
  }) async {
    if (tagihanList.isEmpty) {
      _showSnack('Tidak ada data laporan untuk diunduh.', isError: true);
      return;
    }

    setState(() => _isDownloadingPdf = true);
    final filename = 'Laporan-PAD-$fileNameSuffix.pdf';
    final tahunLabel = _selectedYear == null
        ? 'Semua Tahun Pajak'
        : 'Tahun Pajak $_selectedYear';

    try {
      final pdfBytes = await EspptPdfService.generateLaporanWilayahPdf(
        tagihanList: tagihanList,
        judulWilayah: judulWilayah,
        filterStatusLabel: filterStatusLabel,
        tahunLabel: tahunLabel,
        rekapDesaRows: rekapDesaRows,
      );

      try {
        await Printing.sharePdf(bytes: pdfBytes, filename: filename);
      } catch (_) {
        downloadPdfWeb(pdfBytes, filename);
      }

      _showSnack(
        'Laporan $filename (${tagihanList.length} Wajib Pajak) berhasil diunduh.',
      );
    } catch (e) {
      debugPrint('Error generating laporan wilayah pdf: $e');
      _showSnack('Gagal membuat laporan PDF: $e', isError: true);
    } finally {
      if (mounted) setState(() => _isDownloadingPdf = false);
    }
  }

  Future<void> _handleDownloadSingleEsppt(Map<String, dynamic> tagihan) async {
    final op = tagihan['objek_pajak'] as Map<String, dynamic>?;
    final tahun = (tagihan['tahun_pajak'] ?? DateTime.now().year).toString();
    final nop = (op?['nop'] ?? 'SPPT').toString();
    final filename = 'E-SPPT-$nop-$tahun.pdf';

    setState(() => _isDownloadingPdf = true);
    try {
      final pdfBytes = await EspptPdfService.generateEspptPdf(
        objekPajak: op ?? {},
        tahunPajak: tahun,
        tagihan: tagihan,
      );
      try {
        await Printing.sharePdf(bytes: pdfBytes, filename: filename);
      } catch (_) {
        downloadPdfWeb(pdfBytes, filename);
      }
      _showSnack('E-SPPT $filename berhasil diunduh.');
    } catch (e) {
      _showSnack('Gagal mengunduh E-SPPT: $e', isError: true);
    } finally {
      if (mounted) setState(() => _isDownloadingPdf = false);
    }
  }

  void _showExportOptionsModal() {
    final list = _filteredRincianTagihanList;
    final kecNama = _selectedKecamatanFilterId != null
        ? _allKecamatanSummaries
            .where((k) => k.id == _selectedKecamatanFilterId)
            .firstOrNull
            ?.nama
        : null;
    final wilayahLabel = kecNama != null
        ? 'Kecamatan $kecNama'
        : 'Seluruh Wilayah Kab. Bener Meriah';

    showModalBottomSheet(
      context: context,
      backgroundColor: _PadPalette.cardSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: _PadPalette.platinum,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: _PadPalette.oxfordNavy,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: const Icon(
                    LucideIcons.download,
                    color: _PadPalette.gold,
                    size: 19,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Unduh Dokumen & Laporan PAD',
                        style: GoogleFonts.inter(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                          color: _PadPalette.deepBlack,
                        ),
                      ),
                      Text(
                        '$wilayahLabel • $_tagihanStatusFilter (${list.length} SPPT)',
                        style: GoogleFonts.inter(
                          fontSize: 11.5,
                          color: _PadPalette.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _buildExportOptionTile(
              icon: LucideIcons.fileText,
              title: 'Unduh E-SPPT Gabungan (1 File PDF)',
              subtitle:
                  'Gabungkan ${list.length} lembar E-SPPT resmi ber-QR TTE.',
              onTap: () {
                Navigator.pop(ctx);
                final suffix =
                    '${kecNama ?? "Semua"}-Status-$_tagihanStatusFilter-${_selectedYear ?? "Semua"}';
                _handleDownloadBatchEsppt(
                  tagihanList: list,
                  filterTitle:
                      'Cakupan: $wilayahLabel • Filter: $_tagihanStatusFilter • Tahun ${_selectedYear ?? "Semua"}',
                  fileNameSuffix: suffix,
                );
              },
            ),
            const SizedBox(height: 10),
            _buildExportOptionTile(
              icon: LucideIcons.fileSpreadsheet,
              title: 'Unduh Laporan Audit Wajib Pajak',
              subtitle:
                  'Tabel cetak landscape resmi (Lunas & Belum Lunas per wilayah).',
              onTap: () {
                Navigator.pop(ctx);
                final suffix =
                    'Wilayah-${kecNama ?? "Kabupaten"}-Status-$_tagihanStatusFilter-${_selectedYear ?? "Semua"}';
                _handleDownloadLaporanWilayah(
                  tagihanList: list,
                  judulWilayah: wilayahLabel,
                  filterStatusLabel: _tagihanStatusFilter,
                  fileNameSuffix: suffix,
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildExportOptionTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: _PadPalette.tileSoft,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: _PadPalette.platinum),
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: _PadPalette.oxfordNavy,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 18, color: _PadPalette.gold),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: _PadPalette.deepBlack,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        color: _PadPalette.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                LucideIcons.chevronRight,
                size: 16,
                color: _PadPalette.oxfordNavy,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ===========================================================================
  // MAIN BUILD
  // ===========================================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _PadPalette.bgSoftWhite,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final bool isDesktop = constraints.maxWidth >= 900;
            final double hPad = isDesktop ? 28 : 16;

            return Column(
              children: [
                _buildTopBar(isDesktop: isDesktop, hPad: hPad),
                if (_isDownloadingPdf) _buildPdfProgressBanner(hPad: hPad),
                Expanded(
                  child: _isLoading
                      ? const Center(
                          child: CircularProgressIndicator(
                            strokeWidth: 2.4,
                            color: _PadPalette.gold,
                          ),
                        )
                      : RefreshIndicator(
                          color: _PadPalette.gold,
                          backgroundColor: _PadPalette.oxfordNavy,
                          onRefresh: _fetchRekapitulasiData,
                          child: SingleChildScrollView(
                            physics: const AlwaysScrollableScrollPhysics(
                              parent: BouncingScrollPhysics(),
                            ),
                            child: Center(
                              child: ConstrainedBox(
                                constraints:
                                    const BoxConstraints(maxWidth: 1240),
                                child: Padding(
                                  padding:
                                      EdgeInsets.fromLTRB(hPad, 16, hPad, 28),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      // ── 1. Hero Summary PAD ──
                                      _buildHeroPadBanner(isDesktop: isDesktop),
                                      const SizedBox(height: 18),

                                      // ── 2. Segmented Tab Switcher ──
                                      _buildMainTabSwitcher(),
                                      const SizedBox(height: 16),

                                      // ── 3. Tab Content ──
                                      if (_activeMainTab == 0) ...[
                                        _buildWilayahFilterCard(
                                          isDesktop: isDesktop,
                                        ),
                                        const SizedBox(height: 16),
                                        _buildWilayahList(
                                          isDesktop: isDesktop,
                                        ),
                                      ] else ...[
                                        _buildRincianFilterCard(
                                          isDesktop: isDesktop,
                                        ),
                                        const SizedBox(height: 16),
                                        _buildRincianList(
                                          isDesktop: isDesktop,
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  // ══════════════════════════════════════════
  // ── 1. Minimal Top Bar ──
  // ══════════════════════════════════════════
  Widget _buildTopBar({required bool isDesktop, required double hPad}) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: hPad, vertical: 12),
      decoration: const BoxDecoration(
        color: _PadPalette.cardSurface,
        border: Border(
          bottom: BorderSide(color: _PadPalette.platinum, width: 1),
        ),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1240),
          child: Row(
            children: [
              GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: _PadPalette.tileSoft,
                    shape: BoxShape.circle,
                    border: Border.all(color: _PadPalette.platinum),
                  ),
                  child: const Icon(
                    LucideIcons.arrowLeft,
                    size: 18,
                    color: _PadPalette.oxfordNavy,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Rekapitulasi PAD',
                      style: GoogleFonts.inter(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w700,
                        color: _PadPalette.deepBlack,
                        letterSpacing: -0.2,
                      ),
                    ),
                    Text(
                      'Realisasi PBB-P2 per Kecamatan & Desa',
                      style: GoogleFonts.inter(
                        fontSize: 11.5,
                        color: _PadPalette.textMuted,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),

              // Year Selector
              PopupMenuButton<int?>(
                tooltip: 'Pilih Tahun Pajak',
                color: _PadPalette.cardSurface,
                initialValue: _selectedYear,
                onSelected: (val) => setState(() => _selectedYear = val),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                itemBuilder: (_) => [
                  PopupMenuItem<int?>(
                    value: null,
                    child: Text(
                      'Semua Tahun',
                      style: GoogleFonts.inter(
                        fontSize: 12.5,
                        fontWeight: _selectedYear == null
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: _PadPalette.deepBlack,
                      ),
                    ),
                  ),
                  ..._availableYears.map(
                    (yr) => PopupMenuItem<int?>(
                      value: yr,
                      child: Text(
                        'Tahun $yr',
                        style: GoogleFonts.inter(
                          fontSize: 12.5,
                          fontWeight: _selectedYear == yr
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: _PadPalette.deepBlack,
                        ),
                      ),
                    ),
                  ),
                ],
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: _PadPalette.tileSoft,
                    borderRadius: BorderRadius.circular(11),
                    border: Border.all(color: _PadPalette.platinum),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        LucideIcons.calendar,
                        size: 14,
                        color: _PadPalette.oxfordNavy,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        _selectedYear != null ? '$_selectedYear' : 'Semua',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: _PadPalette.oxfordNavy,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(
                        LucideIcons.chevronDown,
                        size: 14,
                        color: _PadPalette.oxfordNavy,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),

              // Export PDF Button (Gold)
              ElevatedButton.icon(
                onPressed: _showExportOptionsModal,
                icon: const Icon(LucideIcons.download, size: 15),
                label: Text(isDesktop ? 'Unduh PDF' : 'PDF'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _PadPalette.gold,
                  foregroundColor: _PadPalette.deepBlack,
                  elevation: 0,
                  padding: EdgeInsets.symmetric(
                    horizontal: isDesktop ? 14 : 11,
                    vertical: 10,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(11),
                  ),
                  textStyle: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPdfProgressBanner({required double hPad}) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: hPad, vertical: 9),
      color: _PadPalette.oxfordNavy,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(
            width: 14,
            height: 14,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: _PadPalette.gold,
            ),
          ),
          const SizedBox(width: 10),
          Text(
            'Sedang menyusun berkas dokumen PDF...',
            style: GoogleFonts.inter(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: _PadPalette.textOnDark,
            ),
          ),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════
  // ── 2. Hero Summary Banner (Terintegrasi, Tidak Menumpuk) ──
  // ══════════════════════════════════════════
  Widget _buildHeroPadBanner({required bool isDesktop}) {
    final kecCount = _allKecamatanSummaries.length;
    int desaCount = 0;
    for (final k in _allKecamatanSummaries) {
      desaCount += k.desaMap.length;
    }

    final statPills = Row(
      children: [
        _buildHeroStatPill(
          title: 'Target Ketetapan',
          value: 'Rp ${_currencyFormat.format(_totalTargetKetetapan.toInt())}',
          sub: '$kecCount Kec • $desaCount Desa',
          onTap: () => setState(() => _activeMainTab = 0),
        ),
        const SizedBox(width: 10),
        _buildHeroStatPill(
          title: 'Piutang / Belum Lunas',
          value: 'Rp ${_currencyFormat.format(_totalSisaTunggakan.toInt())}',
          sub: '$_totalCountBelumLunas SPPT',
          isGoldHighlight: _totalCountBelumLunas > 0,
          onTap: () => setState(() {
            _activeMainTab = 1;
            _tagihanStatusFilter = 'Belum Lunas';
          }),
        ),
      ],
    );

    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            _PadPalette.oxfordNavy,
            _PadPalette.deepBlack,
          ],
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: _PadPalette.deepBlack.withValues(alpha: 0.14),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Stack(
          children: [
            Positioned(
              right: -32,
              top: -32,
              child: Container(
                width: 150,
                height: 150,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _PadPalette.gold.withValues(alpha: 0.14),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.all(isDesktop ? 24 : 18),
              child: isDesktop
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(flex: 6, child: _buildHeroRealisasiBlock()),
                        const SizedBox(width: 24),
                        Expanded(flex: 5, child: statPills),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildHeroRealisasiBlock(),
                        const SizedBox(height: 16),
                        statPills,
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeroRealisasiBlock() {
    final pct = _persentaseRealisasiTotal.clamp(0.0, 100.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
              decoration: BoxDecoration(
                color: _PadPalette.gold.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: _PadPalette.gold.withValues(alpha: 0.4),
                ),
              ),
              child: Text(
                'REALISASI PAJAK LUNAS (${_selectedYear ?? "SEMUA TAHUN"})',
                style: GoogleFonts.inter(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w700,
                  color: _PadPalette.gold,
                  letterSpacing: 0.5,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          'Rp ${_currencyFormat.format(_totalUangMasuk.toInt())}',
          style: GoogleFonts.inter(
            fontSize: 26,
            fontWeight: FontWeight.w700,
            color: _PadPalette.textOnDark,
            letterSpacing: -0.6,
          ),
        ),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: pct / 100,
            minHeight: 7,
            backgroundColor: _PadPalette.textOnDark.withValues(alpha: 0.12),
            valueColor: const AlwaysStoppedAnimation<Color>(_PadPalette.gold),
          ),
        ),
        const SizedBox(height: 7),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              '$_totalCountLunas / ${_filteredByYear.length} SPPT Lunas',
              style: GoogleFonts.inter(
                fontSize: 11.5,
                color: _PadPalette.textOnDarkMuted,
              ),
            ),
            Text(
              'Capaian ${pct.toStringAsFixed(1)}%',
              style: GoogleFonts.inter(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: _PadPalette.gold,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildHeroStatPill({
    required String title,
    required String value,
    required String sub,
    required VoidCallback onTap,
    bool isGoldHighlight = false,
  }) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: isGoldHighlight
                ? _PadPalette.gold.withValues(alpha: 0.14)
                : _PadPalette.textOnDark.withValues(alpha: 0.07),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isGoldHighlight
                  ? _PadPalette.gold.withValues(alpha: 0.45)
                  : _PadPalette.gold.withValues(alpha: 0.2),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: GoogleFonts.inter(
                  fontSize: 10.5,
                  color: _PadPalette.textOnDarkMuted,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 5),
              Text(
                value,
                style: GoogleFonts.inter(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: isGoldHighlight
                      ? _PadPalette.gold
                      : _PadPalette.textOnDark,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              Text(
                sub,
                style: GoogleFonts.inter(
                  fontSize: 10.5,
                  color: _PadPalette.textOnDarkMuted,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ══════════════════════════════════════════
  // ── 3. Segmented Pill Tab Switcher ──
  // ══════════════════════════════════════════
  Widget _buildMainTabSwitcher() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: _PadPalette.tileSoft,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _PadPalette.platinum),
      ),
      child: Row(
        children: [
          _buildSegmentTab(
            index: 0,
            icon: LucideIcons.map,
            label: 'Per Kecamatan (${_allKecamatanSummaries.length})',
          ),
          _buildSegmentTab(
            index: 1,
            icon: LucideIcons.receipt,
            label: 'Rincian SPPT (${_filteredByYear.length})',
          ),
        ],
      ),
    );
  }

  Widget _buildSegmentTab({
    required int index,
    required IconData icon,
    required String label,
  }) {
    final isActive = _activeMainTab == index;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _activeMainTab = index),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 8),
          decoration: BoxDecoration(
            color: isActive ? _PadPalette.oxfordNavy : Colors.transparent,
            borderRadius: BorderRadius.circular(11),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 16,
                color: isActive ? _PadPalette.gold : _PadPalette.oxfordNavy,
              ),
              const SizedBox(width: 7),
              Flexible(
                child: Text(
                  label,
                  style: GoogleFonts.inter(
                    fontSize: 12.5,
                    fontWeight: isActive ? FontWeight.w700 : FontWeight.w600,
                    color: isActive
                        ? _PadPalette.textOnDark
                        : _PadPalette.oxfordNavy,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ══════════════════════════════════════════
  // ── TAB 0: FILTER & LIST WILAYAH (KECAMATAN & DESA) ──
  // ══════════════════════════════════════════
  Widget _buildWilayahFilterCard({required bool isDesktop}) {
    final allKecIds = _allKecamatanSummaries.map((k) => k.id).toSet();
    final isAllExpanded =
        allKecIds.isNotEmpty && _expandedKecamatanIds.containsAll(allKecIds);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _PadPalette.cardSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _PadPalette.platinum),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: _buildSearchBox(
                  controller: _searchController,
                  hint: 'Cari Kecamatan, Desa / Kampung, atau Kode...',
                ),
              ),
              const SizedBox(width: 10),
              GestureDetector(
                onTap: () {
                  setState(() {
                    if (isAllExpanded) {
                      _expandedKecamatanIds.clear();
                    } else {
                      _expandedKecamatanIds.addAll(allKecIds);
                    }
                  });
                },
                child: Container(
                  height: 44,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: _PadPalette.oxfordNavy,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        LucideIcons.chevronsUpDown,
                        size: 15,
                        color: _PadPalette.gold,
                      ),
                      if (isDesktop) ...[
                        const SizedBox(width: 6),
                        Text(
                          isAllExpanded ? 'Tutup Desa' : 'Buka Semua Desa',
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: _PadPalette.textOnDark,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 34,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                for (final f in [
                  'Semua',
                  'Tinggi (>=80%)',
                  'Sedang (50-79%)',
                  'Rendah (<50%)',
                ])
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: _buildPill(
                      label: f,
                      isActive: _capaianFilter == f,
                      onTap: () => setState(() => _capaianFilter = f),
                    ),
                  ),
                const SizedBox(width: 8),
                for (final item in [
                  ('Ada Lunas', 'Ada Lunas'),
                  ('Ada Belum Lunas', 'Ada Tunggakan'),
                  ('Lunas 100%', 'Lunas 100%'),
                ])
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: _buildPill(
                      label: item.$2,
                      isActive: _wilayahStatusFilter == item.$1,
                      onTap: () => setState(() {
                        _wilayahStatusFilter =
                            _wilayahStatusFilter == item.$1
                                ? 'Semua'
                                : item.$1;
                      }),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWilayahList({required bool isDesktop}) {
    final list = _aggregatedKecamatanList;

    if (list.isEmpty) {
      return _buildEmptyCard(
        'Tidak ada data wilayah',
        'Ubah filter capaian, status wilayah, atau tahun pajak.',
      );
    }

    return Column(
      children: list.map((kec) {
        final isExpanded = _expandedKecamatanIds.contains(kec.id);
        final pct = kec.persentaseCapaian.clamp(0.0, 100.0);

        return Container(
          margin: const EdgeInsets.only(bottom: 14),
          decoration: BoxDecoration(
            color: _PadPalette.cardSurface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: isExpanded
                  ? _PadPalette.oxfordNavy.withValues(alpha: 0.3)
                  : _PadPalette.platinum,
            ),
            boxShadow: [
              BoxShadow(
                color: _PadPalette.deepBlack.withValues(alpha: 0.025),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            children: [
              InkWell(
                onTap: () {
                  setState(() {
                    if (isExpanded) {
                      _expandedKecamatanIds.remove(kec.id);
                    } else {
                      _expandedKecamatanIds.add(kec.id);
                    }
                  });
                },
                borderRadius: BorderRadius.circular(18),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: _PadPalette.oxfordNavy,
                              borderRadius: BorderRadius.circular(11),
                            ),
                            child: const Icon(
                              LucideIcons.building,
                              size: 18,
                              color: _PadPalette.gold,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Kecamatan ${kec.nama}',
                                  style: GoogleFonts.inter(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w700,
                                    color: _PadPalette.deepBlack,
                                  ),
                                ),
                                Text(
                                  '${kec.desaMap.length} Desa • ${kec.countLunas} Lunas / ${kec.countBelumLunas} Belum Lunas',
                                  style: GoogleFonts.inter(
                                    fontSize: 11.5,
                                    color: _PadPalette.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          GestureDetector(
                            onTap: () => _showDetailKecamatanDialog(kec),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 11,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: _PadPalette.oxfordNavy,
                                borderRadius: BorderRadius.circular(9),
                              ),
                              child: Text(
                                'Detail',
                                style: GoogleFonts.inter(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: _PadPalette.gold,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Icon(
                            isExpanded
                                ? LucideIcons.chevronUp
                                : LucideIcons.chevronDown,
                            size: 18,
                            color: _PadPalette.oxfordNavy,
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // Progress & Nominal Strip
                      Row(
                        children: [
                          Expanded(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: LinearProgressIndicator(
                                value: pct / 100,
                                minHeight: 6,
                                backgroundColor: _PadPalette.tileSoft,
                                valueColor: const AlwaysStoppedAnimation<Color>(
                                  _PadPalette.gold,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            '${pct.toStringAsFixed(1)}%',
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: _PadPalette.oxfordNavy,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 14,
                        runSpacing: 6,
                        children: [
                          _buildMiniMetric(
                            'Target',
                            'Rp ${_currencyFormat.format(kec.totalTarget.toInt())}',
                            _PadPalette.deepBlack,
                          ),
                          _buildMiniMetric(
                            'Lunas',
                            'Rp ${_currencyFormat.format(kec.totalLunas.toInt())}',
                            _PadPalette.success,
                          ),
                          _buildMiniMetric(
                            'Piutang',
                            'Rp ${_currencyFormat.format(kec.sisaPiutang.toInt())}',
                            kec.sisaPiutang > 0
                                ? _PadPalette.danger
                                : _PadPalette.textMuted,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              // Expanded Desa List
              if (isExpanded)
                Container(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                  child: Column(
                    children: [
                      const Divider(height: 1, color: _PadPalette.platinum),
                      const SizedBox(height: 10),
                      ...kec.desaList.map((desa) {
                        final desaPct = desa.persentaseCapaian.clamp(0.0, 100.0);
                        return GestureDetector(
                          onTap: () => _showDetailDesaDialog(desa),
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: _PadPalette.tileSoft,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: _PadPalette.platinum),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  LucideIcons.mapPin,
                                  size: 15,
                                  color: _PadPalette.oxfordNavy,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Kampung ${desa.nama}',
                                        style: GoogleFonts.inter(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w700,
                                          color: _PadPalette.deepBlack,
                                        ),
                                      ),
                                      Text(
                                        'Lunas: Rp ${_currencyFormat.format(desa.totalLunas.toInt())} (${desa.countLunas}/${desa.totalTagihanCount} SPPT)',
                                        style: GoogleFonts.inter(
                                          fontSize: 11,
                                          color: _PadPalette.textMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: _PadPalette.oxfordNavy,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    '${desaPct.toStringAsFixed(0)}%',
                                    style: GoogleFonts.inter(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                      color: _PadPalette.gold,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                const Icon(
                                  LucideIcons.chevronRight,
                                  size: 15,
                                  color: _PadPalette.oxfordNavy,
                                ),
                              ],
                            ),
                          ),
                        );
                      }),
                    ],
                  ),
                ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildMiniMetric(String label, String value, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '$label: ',
          style: GoogleFonts.inter(
            fontSize: 11,
            color: _PadPalette.textMuted,
          ),
        ),
        Text(
          value,
          style: GoogleFonts.inter(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
      ],
    );
  }

  // ══════════════════════════════════════════
  // ── TAB 1: FILTER & DAFTAR RINCIAN SPPT ──
  // ══════════════════════════════════════════
  Widget _buildRincianFilterCard({required bool isDesktop}) {
    final selectedKec = _selectedKecamatanFilterId != null
        ? _allKecamatanSummaries
            .where((k) => k.id == _selectedKecamatanFilterId)
            .firstOrNull
        : null;
    final desaOptions = selectedKec?.desaList ?? [];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _PadPalette.cardSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _PadPalette.platinum),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSearchBox(
            controller: _detailSearchController,
            hint: 'Cari NOP, Nama Wajib Pajak, NIK, atau Alamat...',
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (final st in ['Semua', 'Lunas', 'Belum Lunas'])
                _buildPill(
                  label: st,
                  isActive: _tagihanStatusFilter == st,
                  onTap: () => setState(() => _tagihanStatusFilter = st),
                ),
              // Kecamatan Filter Dropdown
              _buildCompactDropdown(
                hint: 'Semua Kecamatan',
                value: _selectedKecamatanFilterId,
                items: [
                  const DropdownMenuItem<String?>(
                    value: null,
                    child: Text('Semua Kecamatan'),
                  ),
                  ..._allKecamatanSummaries.map(
                    (k) => DropdownMenuItem<String?>(
                      value: k.id,
                      child: Text(k.nama),
                    ),
                  ),
                ],
                onChanged: (val) => setState(() {
                  _selectedKecamatanFilterId = val;
                  _selectedDesaFilterId = null;
                }),
              ),
              if (desaOptions.isNotEmpty)
                _buildCompactDropdown(
                  hint: 'Semua Desa',
                  value: _selectedDesaFilterId,
                  items: [
                    const DropdownMenuItem<String?>(
                      value: null,
                      child: Text('Semua Desa'),
                    ),
                    ...desaOptions.map(
                      (d) => DropdownMenuItem<String?>(
                        value: d.id,
                        child: Text(d.nama),
                      ),
                    ),
                  ],
                  onChanged: (val) =>
                      setState(() => _selectedDesaFilterId = val),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCompactDropdown({
    required String hint,
    required String? value,
    required List<DropdownMenuItem<String?>> items,
    required ValueChanged<String?> onChanged,
  }) {
    return Container(
      height: 34,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: _PadPalette.tileSoft,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _PadPalette.platinum),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String?>(
          value: value,
          hint: Text(
            hint,
            style: GoogleFonts.inter(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: _PadPalette.oxfordNavy,
            ),
          ),
          dropdownColor: _PadPalette.cardSurface,
          icon: const Icon(
            LucideIcons.chevronDown,
            size: 14,
            color: _PadPalette.oxfordNavy,
          ),
          style: GoogleFonts.inter(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: _PadPalette.oxfordNavy,
          ),
          items: items,
          onChanged: onChanged,
        ),
      ),
    );
  }

  Widget _buildRincianList({required bool isDesktop}) {
    final list = _filteredRincianTagihanList;

    if (list.isEmpty) {
      return _buildEmptyCard(
        'Tidak ada rincian SPPT',
        'Ubah filter status, wilayah, atau kata kunci pencarian.',
      );
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _PadPalette.cardSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _PadPalette.platinum),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 4,
                height: 18,
                decoration: BoxDecoration(
                  color: _PadPalette.gold,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Daftar SPPT (${list.length})',
                  style: GoogleFonts.inter(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: _PadPalette.deepBlack,
                  ),
                ),
              ),
              GestureDetector(
                onTap: _showExportOptionsModal,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                  decoration: BoxDecoration(
                    color: _PadPalette.oxfordNavy,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        LucideIcons.download,
                        size: 13,
                        color: _PadPalette.gold,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        'Ekspor',
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: _PadPalette.gold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ...List.generate(list.length, (idx) {
            final t = list[idx];
            return Padding(
              padding: EdgeInsets.only(bottom: idx < list.length - 1 ? 10 : 0),
              child: _buildTagihanRowCard(t, isDesktop: isDesktop),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildTagihanRowCard(
    Map<String, dynamic> tagihan, {
    required bool isDesktop,
  }) {
    final op = tagihan['objek_pajak'] as Map<String, dynamic>?;
    final wp = op?['wajib_pajak'] as Map<String, dynamic>?;
    final kec = op?['kecamatan'] as Map<String, dynamic>?;
    final desa = op?['desa'] as Map<String, dynamic>?;

    final namaWp = (wp?['nama_lengkap'] ?? 'Wajib Pajak').toString();
    final nop = _formatNop(op?['nop']?.toString());
    final wilayah =
        '${desa?['nama'] ?? '-'}, Kec. ${kec?['nama'] ?? '-'}';
    final tahun = (tagihan['tahun_pajak'] ?? '-').toString();
    final total =
        (num.tryParse(tagihan['total_tagihan']?.toString() ?? '0') ?? 0)
            .toInt();
    final isLunas = _isTagihanLunas(tagihan);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _showDetailTagihanPajakModal(tagihan),
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            color: _PadPalette.tileSoft,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: _PadPalette.platinum),
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: _PadPalette.oxfordNavy,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  isLunas ? LucideIcons.checkCircle2 : LucideIcons.receipt,
                  size: 18,
                  color: _PadPalette.gold,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            namaWp,
                            style: GoogleFonts.inter(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: _PadPalette.deepBlack,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2.5,
                          ),
                          decoration: BoxDecoration(
                            color: isLunas
                                ? _PadPalette.successSurface
                                : _PadPalette.gold.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(7),
                          ),
                          child: Text(
                            isLunas ? 'LUNAS' : 'BELUM LUNAS',
                            style: GoogleFonts.inter(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w700,
                              color: isLunas
                                  ? _PadPalette.success
                                  : _PadPalette.goldDark,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$nop • Thn $tahun',
                      style: GoogleFonts.robotoMono(
                        fontSize: 11,
                        color: _PadPalette.textMuted,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 3),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            wilayah,
                            style: GoogleFonts.inter(
                              fontSize: 11,
                              color: _PadPalette.textMuted,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Rp ${_currencyFormat.format(total)}',
                          style: GoogleFonts.inter(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: _PadPalette.deepBlack,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (isDesktop) ...[
                const SizedBox(width: 10),
                IconButton(
                  tooltip: 'Unduh E-SPPT PDF',
                  onPressed: () => _handleDownloadSingleEsppt(tagihan),
                  icon: const Icon(
                    LucideIcons.printer,
                    size: 18,
                    color: _PadPalette.oxfordNavy,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  // ===========================================================================
  // DIALOG DETAIL KECAMATAN, DESA & TAGIHAN (BLACK & GOLD)
  // ===========================================================================

  void _showDetailKecamatanDialog(_KecamatanSummary kec) {
    String statusFilter = 'Semua';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDlgState) {
          final filtered = kec.tagihanList.where((t) {
            if (statusFilter == 'Lunas') return _isTagihanLunas(t);
            if (statusFilter == 'Belum Lunas') return !_isTagihanLunas(t);
            return true;
          }).toList();

          return Dialog(
            backgroundColor: _PadPalette.cardSurface,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680, maxHeight: 680),
              child: Padding(
                padding: const EdgeInsets.all(22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: _PadPalette.oxfordNavy,
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: const Icon(
                            LucideIcons.building,
                            color: _PadPalette.gold,
                            size: 19,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Kecamatan ${kec.nama}',
                                style: GoogleFonts.inter(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: _PadPalette.deepBlack,
                                ),
                              ),
                              Text(
                                '${kec.desaMap.length} Desa • Capaian ${kec.persentaseCapaian.toStringAsFixed(1)}%',
                                style: GoogleFonts.inter(
                                  fontSize: 11.5,
                                  color: _PadPalette.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.pop(ctx),
                          icon: const Icon(
                            LucideIcons.x,
                            size: 18,
                            color: _PadPalette.oxfordNavy,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        for (final st in ['Semua', 'Lunas', 'Belum Lunas'])
                          Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: _buildPill(
                              label: st,
                              isActive: statusFilter == st,
                              onTap: () =>
                                  setDlgState(() => statusFilter = st),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Expanded(
                      child: filtered.isEmpty
                          ? Center(
                              child: Text(
                                'Tidak ada SPPT untuk status ini.',
                                style: GoogleFonts.inter(
                                  fontSize: 12.5,
                                  color: _PadPalette.textMuted,
                                ),
                              ),
                            )
                          : ListView.separated(
                              itemCount: filtered.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 8),
                              itemBuilder: (_, i) => _buildTagihanRowCard(
                                filtered[i],
                                isDesktop: false,
                              ),
                            ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () {
                              Navigator.pop(ctx);
                              _handleDownloadLaporanWilayah(
                                tagihanList: filtered,
                                judulWilayah:
                                    'Kecamatan ${kec.nama} (Kode: ${kec.kode})',
                                filterStatusLabel: statusFilter,
                                fileNameSuffix:
                                    'Kec-${kec.nama}-$statusFilter',
                              );
                            },
                            icon: const Icon(LucideIcons.fileSpreadsheet,
                                size: 15),
                            label: const Text('Laporan PDF'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: _PadPalette.oxfordNavy,
                              side: const BorderSide(
                                color: _PadPalette.platinum,
                              ),
                              backgroundColor: _PadPalette.tileSoft,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () {
                              Navigator.pop(ctx);
                              _handleDownloadBatchEsppt(
                                tagihanList: filtered,
                                filterTitle:
                                    'E-SPPT Kec. ${kec.nama} • $statusFilter (${filtered.length} Lembar)',
                                fileNameSuffix:
                                    'Kec-${kec.nama}-$statusFilter',
                              );
                            },
                            icon: const Icon(LucideIcons.download, size: 15),
                            label: const Text('E-SPPT Gabungan'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _PadPalette.gold,
                              foregroundColor: _PadPalette.deepBlack,
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              textStyle: GoogleFonts.inter(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  void _showDetailDesaDialog(_DesaSummary desa) {
    String statusFilter = 'Semua';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDlgState) {
          final filtered = desa.tagihanList.where((t) {
            if (statusFilter == 'Lunas') return _isTagihanLunas(t);
            if (statusFilter == 'Belum Lunas') return !_isTagihanLunas(t);
            return true;
          }).toList();

          return Dialog(
            backgroundColor: _PadPalette.cardSurface,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640, maxHeight: 650),
              child: Padding(
                padding: const EdgeInsets.all(22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: _PadPalette.oxfordNavy,
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: const Icon(
                            LucideIcons.mapPin,
                            color: _PadPalette.gold,
                            size: 19,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Kampung ${desa.nama}',
                                style: GoogleFonts.inter(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: _PadPalette.deepBlack,
                                ),
                              ),
                              Text(
                                'Kec. ${desa.kecamatanNama} • Capaian ${desa.persentaseCapaian.toStringAsFixed(1)}%',
                                style: GoogleFonts.inter(
                                  fontSize: 11.5,
                                  color: _PadPalette.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.pop(ctx),
                          icon: const Icon(
                            LucideIcons.x,
                            size: 18,
                            color: _PadPalette.oxfordNavy,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        for (final st in ['Semua', 'Lunas', 'Belum Lunas'])
                          Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: _buildPill(
                              label: st,
                              isActive: statusFilter == st,
                              onTap: () =>
                                  setDlgState(() => statusFilter = st),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Expanded(
                      child: filtered.isEmpty
                          ? Center(
                              child: Text(
                                'Tidak ada SPPT untuk status ini.',
                                style: GoogleFonts.inter(
                                  fontSize: 12.5,
                                  color: _PadPalette.textMuted,
                                ),
                              ),
                            )
                          : ListView.separated(
                              itemCount: filtered.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 8),
                              itemBuilder: (_, i) => _buildTagihanRowCard(
                                filtered[i],
                                isDesktop: false,
                              ),
                            ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () {
                              Navigator.pop(ctx);
                              _handleDownloadLaporanWilayah(
                                tagihanList: filtered,
                                judulWilayah:
                                    'Kampung ${desa.nama}, Kec. ${desa.kecamatanNama}',
                                filterStatusLabel: statusFilter,
                                fileNameSuffix:
                                    'Desa-${desa.nama}-$statusFilter',
                              );
                            },
                            icon: const Icon(LucideIcons.fileSpreadsheet,
                                size: 15),
                            label: const Text('Laporan PDF'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: _PadPalette.oxfordNavy,
                              side: const BorderSide(
                                color: _PadPalette.platinum,
                              ),
                              backgroundColor: _PadPalette.tileSoft,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () {
                              Navigator.pop(ctx);
                              _handleDownloadBatchEsppt(
                                tagihanList: filtered,
                                filterTitle:
                                    'E-SPPT Kampung ${desa.nama} • $statusFilter (${filtered.length} Lembar)',
                                fileNameSuffix:
                                    'Desa-${desa.nama}-$statusFilter',
                              );
                            },
                            icon: const Icon(LucideIcons.download, size: 15),
                            label: const Text('E-SPPT Gabungan'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _PadPalette.gold,
                              foregroundColor: _PadPalette.deepBlack,
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              textStyle: GoogleFonts.inter(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  void _showDetailTagihanPajakModal(Map<String, dynamic> tagihan) {
    final op = tagihan['objek_pajak'] as Map<String, dynamic>?;
    final wp = op?['wajib_pajak'] as Map<String, dynamic>?;
    final isLunas = _isTagihanLunas(tagihan);
    final tahun = (tagihan['tahun_pajak'] ?? '-').toString();
    final pokok =
        (num.tryParse(tagihan['pokok_pajak']?.toString() ?? '0') ?? 0).toInt();
    final denda =
        (num.tryParse(tagihan['denda']?.toString() ?? '0') ?? 0).toInt();
    final total =
        (num.tryParse(tagihan['total_tagihan']?.toString() ?? '0') ??
                (pokok + denda))
            .toInt();

    final txList = tagihan['transaksi_pembayaran'] as List<dynamic>?;
    Map<String, dynamic>? paidTx;
    if (txList != null && txList.isNotEmpty) {
      for (final tx in txList) {
        if ((tx['status'] ?? '').toString().toLowerCase() == 'berhasil') {
          paidTx = Map<String, dynamic>.from(tx as Map);
          break;
        }
      }
    }

    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: _PadPalette.cardSurface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 500),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: _PadPalette.oxfordNavy,
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: const Icon(
                        LucideIcons.receipt,
                        color: _PadPalette.gold,
                        size: 19,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Detail SPPT Tahun $tahun',
                            style: GoogleFonts.inter(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w700,
                              color: _PadPalette.deepBlack,
                            ),
                          ),
                          Text(
                            _formatNop(op?['nop']?.toString()),
                            style: GoogleFonts.robotoMono(
                              fontSize: 11.5,
                              color: _PadPalette.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: isLunas
                            ? _PadPalette.successSurface
                            : _PadPalette.gold.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        isLunas ? 'LUNAS' : 'BELUM LUNAS',
                        style: GoogleFonts.inter(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: isLunas
                              ? _PadPalette.success
                              : _PadPalette.goldDark,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: _PadPalette.tileSoft,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: _PadPalette.platinum),
                  ),
                  child: Column(
                    children: [
                      _buildInfoRow(
                        'Wajib Pajak',
                        (wp?['nama_lengkap'] ?? '-').toString(),
                      ),
                      _buildInfoRow(
                        'Alamat Objek',
                        (op?['alamat_objek'] ?? '-').toString(),
                      ),
                      _buildInfoRow(
                        'Jatuh Tempo',
                        _formatDate(tagihan['jatuh_tempo']),
                      ),
                      _buildInfoRow(
                        'Pokok Pajak',
                        'Rp ${_currencyFormat.format(pokok)}',
                      ),
                      _buildInfoRow(
                        'Denda',
                        'Rp ${_currencyFormat.format(denda)}',
                      ),
                      if (paidTx != null) ...[
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 6),
                          child: Divider(
                            height: 1,
                            color: _PadPalette.platinum,
                          ),
                        ),
                        _buildInfoRow(
                          'Metode Bayar',
                          _formatMetodeLabel(
                            paidTx['metode_pembayaran']?.toString(),
                          ),
                        ),
                        _buildInfoRow(
                          'Tanggal Bayar',
                          _formatDate(paidTx['tanggal_pembayaran']),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [_PadPalette.oxfordNavy, _PadPalette.deepBlack],
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Total Tagihan',
                        style: GoogleFonts.inter(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: _PadPalette.textOnDark,
                        ),
                      ),
                      Text(
                        'Rp ${_currencyFormat.format(total)}',
                        style: GoogleFonts.inter(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: _PadPalette.gold,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.end,
                  children: [
                    if (op != null)
                      OutlinedButton.icon(
                        onPressed: () {
                          Navigator.pop(ctx);
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => AdminDetailObjekPajakScreen(
                                objekPajakId: op['id'].toString(),
                                initialData: op,
                              ),
                            ),
                          );
                        },
                        icon: const Icon(LucideIcons.eye, size: 15),
                        label: const Text('Detail Objek'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: _PadPalette.oxfordNavy,
                          side: const BorderSide(color: _PadPalette.platinum),
                          backgroundColor: _PadPalette.tileSoft,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    if (!isLunas)
                      OutlinedButton.icon(
                        onPressed: () {
                          Navigator.pop(ctx);
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const AdminKasirScreen(),
                            ),
                          ).then((_) => _fetchRekapitulasiData());
                        },
                        icon: const Icon(LucideIcons.creditCard, size: 15),
                        label: const Text('Buka Kasir'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: _PadPalette.oxfordNavy,
                          side: const BorderSide(color: _PadPalette.platinum),
                          backgroundColor: _PadPalette.tileSoft,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ElevatedButton.icon(
                      onPressed: () {
                        Navigator.pop(ctx);
                        _handleDownloadSingleEsppt(tagihan);
                      },
                      icon: const Icon(LucideIcons.printer, size: 15),
                      label: const Text('Unduh E-SPPT'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _PadPalette.gold,
                        foregroundColor: _PadPalette.deepBlack,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        textStyle: GoogleFonts.inter(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3.5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 11.5,
              color: _PadPalette.textMuted,
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: GoogleFonts.inter(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: _PadPalette.deepBlack,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBox({
    required TextEditingController controller,
    required String hint,
  }) {
    return Container(
      height: 44,
      decoration: BoxDecoration(
        color: _PadPalette.tileSoft,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _PadPalette.platinum),
      ),
      child: TextField(
        controller: controller,
        onChanged: (_) => setState(() {}),
        style: GoogleFonts.inter(fontSize: 13, color: _PadPalette.deepBlack),
        decoration: InputDecoration(
          isDense: true,
          hintText: hint,
          hintStyle: GoogleFonts.inter(
            fontSize: 12.5,
            color: _PadPalette.textMuted,
          ),
          prefixIcon: const Icon(
            LucideIcons.search,
            size: 17,
            color: _PadPalette.textMuted,
          ),
          suffixIcon: controller.text.isNotEmpty
              ? IconButton(
                  icon: const Icon(
                    LucideIcons.x,
                    size: 16,
                    color: _PadPalette.textMuted,
                  ),
                  onPressed: () {
                    controller.clear();
                    setState(() {});
                  },
                )
              : null,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 12),
        ),
      ),
    );
  }

  Widget _buildPill({
    required String label,
    required bool isActive,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
        decoration: BoxDecoration(
          color: isActive ? _PadPalette.oxfordNavy : _PadPalette.tileSoft,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isActive ? _PadPalette.oxfordNavy : _PadPalette.platinum,
          ),
        ),
        child: Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 11.5,
            fontWeight: isActive ? FontWeight.w700 : FontWeight.w600,
            color: isActive ? _PadPalette.gold : _PadPalette.oxfordNavy,
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyCard(String title, String subtitle) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 34),
      decoration: BoxDecoration(
        color: _PadPalette.cardSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _PadPalette.platinum),
      ),
      child: Column(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: _PadPalette.oxfordNavy,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              LucideIcons.mapPinOff,
              size: 22,
              color: _PadPalette.gold,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            style: GoogleFonts.inter(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: _PadPalette.deepBlack,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              fontSize: 12,
              color: _PadPalette.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

// Model Pembantu Agregasi Kecamatan
class _KecamatanSummary {
  final String id;
  final String nama;
  final String kode;
  double totalTarget = 0;
  double totalPokok = 0;
  double totalDenda = 0;
  double totalLunas = 0;
  int totalTagihanCount = 0;
  int countLunas = 0;
  int countBelumLunas = 0;
  final Set<String> opIds = {};
  final List<Map<String, dynamic>> tagihanList = [];
  final Map<String, _DesaSummary> desaMap = {};

  _KecamatanSummary({
    required this.id,
    required this.nama,
    required this.kode,
  });

  double get sisaPiutang =>
      totalTarget > totalLunas ? totalTarget - totalLunas : 0;
  double get persentaseCapaian =>
      totalTarget > 0 ? (totalLunas / totalTarget) * 100.0 : 0.0;
  List<_DesaSummary> get desaList => desaMap.values.toList()
    ..sort((a, b) => b.totalLunas.compareTo(a.totalLunas));
}

// Model Pembantu Agregasi Desa
class _DesaSummary {
  final String id;
  final String nama;
  final String kode;
  final String kecamatanId;
  final String kecamatanNama;
  final String kecamatanKode;
  double totalTarget = 0;
  double totalPokok = 0;
  double totalDenda = 0;
  double totalLunas = 0;
  int totalTagihanCount = 0;
  int countLunas = 0;
  int countBelumLunas = 0;
  final Set<String> opIds = {};
  final List<Map<String, dynamic>> tagihanList = [];

  _DesaSummary({
    required this.id,
    required this.nama,
    required this.kode,
    required this.kecamatanId,
    required this.kecamatanNama,
    required this.kecamatanKode,
  });

  double get persentaseCapaian =>
      totalTarget > 0 ? (totalLunas / totalTarget) * 100.0 : 0.0;
}
