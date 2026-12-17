import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:pbb_mobile/services/esppt_pdf_service.dart';
import 'package:pbb_mobile/services/pbb_tax_rules.dart';
import 'package:pbb_mobile/services/pdf_web_helper.dart';
import 'package:pbb_mobile/widgets/app_logo.dart';

/// Palet "Black and Gold Elegance" selaras dengan DashboardScreen
/// (latar soft off-white, tanpa #FFFFFF murni).
class _EspptAdminPalette {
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

/// Screen Penerbitan & Cetak Dokumen E-SPPT Kedinasan Portal Admin.
class AdminCetakEspptScreen extends StatefulWidget {
  final String? initialFilterStatus;
  final String? initialNop;

  const AdminCetakEspptScreen({
    super.key,
    this.initialFilterStatus,
    this.initialNop,
  });

  @override
  State<AdminCetakEspptScreen> createState() => _AdminCetakEspptScreenState();
}

class _AdminCetakEspptScreenState extends State<AdminCetakEspptScreen> {
  final _supabase = Supabase.instance.client;
  final _searchController = TextEditingController();
  final _currencyFormat = NumberFormat('#,###', 'id_ID');

  bool _isLoading = true;
  bool _isProcessingPdf = false;
  String? _errorMessage;

  // Filter States
  String _selectedTahun = '2026';
  String _selectedStatus = 'semua'; // 'semua', 'lunas', 'belum_bayar'
  String? _selectedKecamatanId;

  // Data
  List<Map<String, dynamic>> _allTagihanList = [];
  List<Map<String, dynamic>> _kecamatanList = [];
  final Set<String> _selectedTagihanIds = {};

  // Active Preview
  Map<String, dynamic>? _activePreviewTagihan;

  final List<String> _tahunOptions = ['2026', '2025', '2024', '2023', 'Semua'];

  @override
  void initState() {
    super.initState();
    if (widget.initialFilterStatus != null) {
      final st = widget.initialFilterStatus!.toLowerCase();
      if (st.contains('lunas')) {
        _selectedStatus = 'lunas';
      } else if (st.contains('belum')) {
        _selectedStatus = 'belum_bayar';
      }
    }
    if (widget.initialNop != null) {
      _searchController.text = widget.initialNop!;
    }
    _initData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _initData() async {
    setState(() => _isLoading = true);
    await Future.wait([
      _fetchKecamatan(),
      _fetchTagihanPajak(),
    ]);
    if (mounted) setState(() => _isLoading = false);
  }

  Future<void> _fetchKecamatan() async {
    try {
      final res = await _supabase
          .from('kecamatan')
          .select('id, nama, kode')
          .order('nama', ascending: true);
      if (mounted) {
        setState(() {
          _kecamatanList = List<Map<String, dynamic>>.from(res);
        });
      }
    } catch (e) {
      debugPrint('Error fetching kecamatan: $e');
    }
  }

  Future<void> _fetchTagihanPajak() async {
    setState(() => _errorMessage = null);

    try {
      final res = await _supabase.from('tagihan_pajak').select('''
            id,
            tahun_pajak,
            pokok_pajak,
            denda,
            total_tagihan,
            jatuh_tempo,
            status,
            objek_pajak_id,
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

      final list = List<Map<String, dynamic>>.from(res);

      if (mounted) {
        setState(() {
          _allTagihanList = list;
          if (_activePreviewTagihan == null && list.isNotEmpty) {
            _activePreviewTagihan = list.first;
          }
        });
      }
    } catch (e) {
      debugPrint('Error fetch tagihan pajak for cetak: $e');
      if (mounted) {
        setState(() {
          _errorMessage = 'Gagal memuat data ketetapan SPPT: $e';
        });
      }
    }
  }

  List<Map<String, dynamic>> get _filteredList {
    return _allTagihanList.where((item) {
      if (_selectedTahun != 'Semua') {
        if (item['tahun_pajak']?.toString() != _selectedTahun) return false;
      }

      final status = (item['status'] ?? '').toString().toLowerCase();
      if (_selectedStatus == 'lunas' && status != 'lunas') return false;
      if (_selectedStatus == 'belum_bayar' && status == 'lunas') return false;

      final op = item['objek_pajak'] as Map<String, dynamic>? ?? {};

      if (_selectedKecamatanId != null && _selectedKecamatanId!.isNotEmpty) {
        if (op['kecamatan_id']?.toString() != _selectedKecamatanId) return false;
      }

      final query = _searchController.text.trim().toLowerCase();
      if (query.isNotEmpty) {
        final nop = (op['nop'] ?? '').toString().toLowerCase();
        final alamat = (op['alamat_objek'] ?? '').toString().toLowerCase();
        final wp = op['wajib_pajak'] as Map<String, dynamic>?;
        final namaWp = (wp?['nama_lengkap'] ?? '').toString().toLowerCase();
        final nikWp = (wp?['nik'] ?? '').toString().toLowerCase();

        if (!nop.contains(query) &&
            !alamat.contains(query) &&
            !namaWp.contains(query) &&
            !nikWp.contains(query)) {
          return false;
        }
      }

      return true;
    }).toList();
  }

  // --- ACTIONS PRINT / PDF ---

  Future<void> _printSingleTagihan(Map<String, dynamic> tagihan) async {
    final op = tagihan['objek_pajak'] as Map<String, dynamic>?;
    if (op == null) {
      _showToast('Objek Pajak tidak terlampir pada tagihan ini', isError: true);
      return;
    }

    final tahun = tagihan['tahun_pajak']?.toString() ?? '2026';
    final nop = op['nop']?.toString() ?? 'SPPT';
    final filename = 'SPPT-Resmi-$nop-$tahun.pdf';

    setState(() => _isProcessingPdf = true);
    try {
      final pdfBytes = await EspptPdfService.generateEspptPdf(
        objekPajak: op,
        tahunPajak: tahun,
        tagihan: tagihan,
      );

      try {
        await Printing.layoutPdf(
          onLayout: (PdfPageFormat format) async => pdfBytes,
          name: filename,
        );
      } catch (printErr) {
        debugPrint('Printing layoutPdf fallback: $printErr');
        printPdfWeb(pdfBytes, filename);
        _showToast('Dokumen E-SPPT dibuka di tab pencetakan browser');
      }
    } catch (e) {
      _showToast('Gagal memproses cetak dokumen: $e', isError: true);
    } finally {
      if (mounted) setState(() => _isProcessingPdf = false);
    }
  }

  Future<void> _downloadSinglePdf(Map<String, dynamic> tagihan) async {
    final op = tagihan['objek_pajak'] as Map<String, dynamic>?;
    if (op == null) return;

    final tahun = tagihan['tahun_pajak']?.toString() ?? '2026';
    final nop = op['nop']?.toString() ?? 'SPPT';
    final filename = 'E-SPPT-Bener-Meriah-$nop-$tahun.pdf';

    setState(() => _isProcessingPdf = true);
    try {
      final pdfBytes = await EspptPdfService.generateEspptPdf(
        objekPajak: op,
        tahunPajak: tahun,
        tagihan: tagihan,
      );

      try {
        await Printing.sharePdf(bytes: pdfBytes, filename: filename);
      } catch (shareErr) {
        debugPrint('Fallback to web download: $shareErr');
        downloadPdfWeb(pdfBytes, filename);
      }
      _showToast('Berkas $filename berhasil diunduh');
    } catch (e) {
      _showToast('Gagal mengunduh PDF: $e', isError: true);
    } finally {
      if (mounted) setState(() => _isProcessingPdf = false);
    }
  }

  Future<void> _batchPrintSelected({bool printAllFiltered = false}) async {
    final targets = printAllFiltered
        ? _filteredList
        : _filteredList
            .where((t) => _selectedTagihanIds.contains(t['id']?.toString()))
            .toList();

    if (targets.isEmpty) {
      _showToast('Pilih minimal 1 dokumen SPPT untuk dicetak', isError: true);
      return;
    }

    setState(() => _isProcessingPdf = true);
    final count = targets.length;
    final filename = 'Batch-ESppt-Bener-Meriah-$count-lembar.pdf';

    try {
      final pdfBytes = await EspptPdfService.generateBatchEspptPdf(
        tagihanList: targets,
        filterTitle:
            'BATCH CETAK RESMI BPKPAD BENER MERIAH (${targets.length} DOKUMEN)',
      );

      try {
        await Printing.layoutPdf(
          onLayout: (PdfPageFormat format) async => pdfBytes,
          name: filename,
        );
      } catch (_) {
        printPdfWeb(pdfBytes, filename);
      }
      _showToast('Berhasil menyiapkan $count lembar dokumen SPPT');
    } catch (e) {
      _showToast('Gagal cetak batch dokumen: $e', isError: true);
    } finally {
      if (mounted) setState(() => _isProcessingPdf = false);
    }
  }

  void _showToast(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              isError ? LucideIcons.alertTriangle : LucideIcons.checkCircle2,
              color: isError
                  ? _EspptAdminPalette.textOnDark
                  : _EspptAdminPalette.gold,
              size: 18,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: _EspptAdminPalette.textOnDark,
                ),
              ),
            ),
          ],
        ),
        backgroundColor: isError
            ? _EspptAdminPalette.danger
            : _EspptAdminPalette.oxfordNavy,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  void _openPreviewSheet(Map<String, dynamic> tagihan) {
    setState(() => _activePreviewTagihan = tagihan);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(ctx).size.height * 0.90,
        ),
        decoration: const BoxDecoration(
          color: _EspptAdminPalette.cardSurface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          children: [
            Container(
              margin: const EdgeInsets.only(top: 10, bottom: 6),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: _EspptAdminPalette.platinum,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                child: _buildOfficialDocumentSheetPreview(isModal: true),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- UI BUILDING ---

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _EspptAdminPalette.bgSoftWhite,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final bool isWide = constraints.maxWidth >= 1040;
            final double hPad = isWide ? 28 : 16;

            return Column(
              children: [
                _buildTopBar(isWide: isWide, hPad: hPad),
                if (_isProcessingPdf) _buildProcessingBanner(hPad: hPad),
                Expanded(
                  child: _isLoading
                      ? const Center(
                          child: CircularProgressIndicator(
                            color: _EspptAdminPalette.gold,
                            strokeWidth: 2.4,
                          ),
                        )
                      : _errorMessage != null
                          ? _buildErrorState()
                          : RefreshIndicator(
                              color: _EspptAdminPalette.gold,
                              backgroundColor: _EspptAdminPalette.oxfordNavy,
                              onRefresh: _initData,
                              child: SingleChildScrollView(
                                physics: const AlwaysScrollableScrollPhysics(
                                  parent: BouncingScrollPhysics(),
                                ),
                                child: Center(
                                  child: ConstrainedBox(
                                    constraints:
                                        const BoxConstraints(maxWidth: 1280),
                                    child: Padding(
                                      padding: EdgeInsets.fromLTRB(
                                        hPad,
                                        16,
                                        hPad,
                                        28,
                                      ),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.stretch,
                                        children: [
                                          // ── 1. Hero Summary Terpadu ──
                                          _buildHeroStats(isWide: isWide),
                                          const SizedBox(height: 16),

                                          // ── 2. Compact Filter Card ──
                                          _buildFilterCard(isWide: isWide),
                                          const SizedBox(height: 18),

                                          // ── 3. List + Preview ──
                                          if (isWide)
                                            Row(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Expanded(
                                                  flex: 6,
                                                  child: _buildDocumentsList(
                                                    isWide: true,
                                                  ),
                                                ),
                                                const SizedBox(width: 20),
                                                Expanded(
                                                  flex: 5,
                                                  child:
                                                      _buildOfficialDocumentSheetPreview(),
                                                ),
                                              ],
                                            )
                                          else
                                            _buildDocumentsList(isWide: false),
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
  Widget _buildTopBar({required bool isWide, required double hPad}) {
    final selectedCount = _selectedTagihanIds.length;
    final filteredCount = _filteredList.length;

    return Container(
      padding: EdgeInsets.symmetric(horizontal: hPad, vertical: 12),
      decoration: const BoxDecoration(
        color: _EspptAdminPalette.cardSurface,
        border: Border(
          bottom: BorderSide(color: _EspptAdminPalette.platinum, width: 1),
        ),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1280),
          child: Row(
            children: [
              GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: _EspptAdminPalette.tileSoft,
                    shape: BoxShape.circle,
                    border: Border.all(color: _EspptAdminPalette.platinum),
                  ),
                  child: const Icon(
                    LucideIcons.arrowLeft,
                    size: 18,
                    color: _EspptAdminPalette.oxfordNavy,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Cetak E-SPPT Resmi',
                      style: GoogleFonts.inter(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w700,
                        color: _EspptAdminPalette.deepBlack,
                        letterSpacing: -0.2,
                      ),
                    ),
                    Text(
                      'Penerbitan Dokumen SPPT • BPKPAD Bener Meriah',
                      style: GoogleFonts.inter(
                        fontSize: 11.5,
                        color: _EspptAdminPalette.textMuted,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              Tooltip(
                message: 'Sinkron ulang data',
                child: GestureDetector(
                  onTap: _isLoading || _isProcessingPdf ? null : _initData,
                  child: Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: _EspptAdminPalette.tileSoft,
                      shape: BoxShape.circle,
                      border: Border.all(color: _EspptAdminPalette.platinum),
                    ),
                    child: const Icon(
                      LucideIcons.refreshCw,
                      size: 16,
                      color: _EspptAdminPalette.oxfordNavy,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton.icon(
                onPressed: _isProcessingPdf || filteredCount == 0
                    ? null
                    : () => _batchPrintSelected(
                          printAllFiltered: selectedCount == 0,
                        ),
                icon: const Icon(LucideIcons.printer, size: 15),
                label: Text(
                  selectedCount > 0
                      ? 'Cetak ($selectedCount)'
                      : (isWide
                          ? 'Cetak Semua ($filteredCount)'
                          : 'Batch ($filteredCount)'),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _EspptAdminPalette.gold,
                  foregroundColor: _EspptAdminPalette.deepBlack,
                  disabledBackgroundColor:
                      _EspptAdminPalette.gold.withValues(alpha: 0.5),
                  elevation: 0,
                  padding: EdgeInsets.symmetric(
                    horizontal: isWide ? 14 : 11,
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

  Widget _buildProcessingBanner({required double hPad}) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: hPad, vertical: 8),
      color: _EspptAdminPalette.oxfordNavy,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(
            width: 14,
            height: 14,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: _EspptAdminPalette.gold,
            ),
          ),
          const SizedBox(width: 10),
          Text(
            'Menyiapkan berkas cetak E-SPPT PDF...',
            style: GoogleFonts.inter(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: _EspptAdminPalette.textOnDark,
            ),
          ),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════
  // ── 2. Hero Summary Card (Oxford Navy → Deep Black) ──
  // ══════════════════════════════════════════
  Widget _buildHeroStats({required bool isWide}) {
    final filtered = _filteredList;
    final totalDokumen = filtered.length;
    final totalLunas = filtered
        .where((t) => (t['status'] ?? '').toString().toLowerCase() == 'lunas')
        .length;
    final totalBelumLunas = totalDokumen - totalLunas;

    double totalPBB = 0;
    for (final t in filtered) {
      totalPBB +=
          (num.tryParse(t['pokok_pajak']?.toString() ?? '0') ?? 0).toDouble();
    }

    final statChips = Row(
      children: [
        _buildHeroStatPill('$totalDokumen', 'Total SPPT'),
        const SizedBox(width: 10),
        _buildHeroStatPill('$totalLunas', 'Lunas Sah'),
        const SizedBox(width: 10),
        _buildHeroStatPill(
          '$totalBelumLunas',
          'Terutang',
          highlight: totalBelumLunas > 0,
        ),
      ],
    );

    final leftBlock = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
          decoration: BoxDecoration(
            color: _EspptAdminPalette.gold.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: _EspptAdminPalette.gold.withValues(alpha: 0.4),
            ),
          ),
          child: Text(
            'KETETAPAN E-SPPT • ${_selectedTahun == "Semua" ? "SEMUA TAHUN" : "TAHUN $_selectedTahun"}',
            style: GoogleFonts.inter(
              fontSize: 9.5,
              fontWeight: FontWeight.w700,
              color: _EspptAdminPalette.gold,
              letterSpacing: 0.5,
            ),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          'Rp ${_currencyFormat.format(totalPBB.toInt())}',
          style: GoogleFonts.inter(
            fontSize: 25,
            fontWeight: FontWeight.w700,
            color: _EspptAdminPalette.textOnDark,
            letterSpacing: -0.6,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          'Total pokok ketetapan dari $totalDokumen lembar E-SPPT sesuai filter aktif.',
          style: GoogleFonts.inter(
            fontSize: 11.5,
            color: _EspptAdminPalette.textOnDarkMuted,
          ),
        ),
      ],
    );

    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            _EspptAdminPalette.oxfordNavy,
            _EspptAdminPalette.deepBlack,
          ],
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: _EspptAdminPalette.deepBlack.withValues(alpha: 0.14),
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
              right: -34,
              top: -34,
              child: Container(
                width: 146,
                height: 146,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _EspptAdminPalette.gold.withValues(alpha: 0.14),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.all(isWide ? 24 : 18),
              child: isWide
                  ? Row(
                      children: [
                        Expanded(flex: 6, child: leftBlock),
                        const SizedBox(width: 24),
                        Expanded(flex: 5, child: statChips),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        leftBlock,
                        const SizedBox(height: 16),
                        statChips,
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeroStatPill(
    String value,
    String label, {
    bool highlight = false,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        decoration: BoxDecoration(
          color: highlight
              ? _EspptAdminPalette.gold.withValues(alpha: 0.15)
              : _EspptAdminPalette.textOnDark.withValues(alpha: 0.07),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: highlight
                ? _EspptAdminPalette.gold.withValues(alpha: 0.45)
                : _EspptAdminPalette.gold.withValues(alpha: 0.2),
          ),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: GoogleFonts.inter(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: _EspptAdminPalette.gold,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.inter(
                fontSize: 10.5,
                color: _EspptAdminPalette.textOnDarkMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ══════════════════════════════════════════
  // ── 3. Compact Filter Card ──
  // ══════════════════════════════════════════
  Widget _buildFilterCard({required bool isWide}) {
    final searchField = Container(
      height: 44,
      decoration: BoxDecoration(
        color: _EspptAdminPalette.tileSoft,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _EspptAdminPalette.platinum),
      ),
      child: TextField(
        controller: _searchController,
        onChanged: (_) => setState(() {}),
        style: GoogleFonts.inter(
          fontSize: 13,
          color: _EspptAdminPalette.deepBlack,
        ),
        decoration: InputDecoration(
          isDense: true,
          hintText: 'Cari NOP, Nama Wajib Pajak, NIK, atau Alamat...',
          hintStyle: GoogleFonts.inter(
            fontSize: 12.5,
            color: _EspptAdminPalette.textMuted,
          ),
          prefixIcon: const Icon(
            LucideIcons.search,
            size: 17,
            color: _EspptAdminPalette.textMuted,
          ),
          suffixIcon: _searchController.text.isNotEmpty
              ? IconButton(
                  icon: const Icon(
                    LucideIcons.x,
                    size: 16,
                    color: _EspptAdminPalette.textMuted,
                  ),
                  onPressed: () {
                    _searchController.clear();
                    setState(() {});
                  },
                )
              : null,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 12),
        ),
      ),
    );

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _EspptAdminPalette.cardSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _EspptAdminPalette.platinum),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          searchField,
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              // Status Pills
              for (final item in [
                ('semua', 'Semua Status'),
                ('lunas', 'Lunas'),
                ('belum_bayar', 'Belum Bayar'),
              ])
                _buildPill(
                  label: item.$2,
                  isActive: _selectedStatus == item.$1,
                  onTap: () => setState(() => _selectedStatus = item.$1),
                ),

              // Tahun Dropdown Pill
              _buildCompactDropdown<String>(
                value: _selectedTahun,
                items: _tahunOptions
                    .map(
                      (t) => DropdownMenuItem<String>(
                        value: t,
                        child: Text(t == 'Semua' ? 'Semua Tahun' : 'Thn $t'),
                      ),
                    )
                    .toList(),
                onChanged: (val) {
                  if (val != null) setState(() => _selectedTahun = val);
                },
              ),

              // Kecamatan Dropdown Pill
              _buildCompactDropdown<String?>(
                value: _selectedKecamatanId,
                hint: 'Semua Kecamatan',
                items: [
                  const DropdownMenuItem<String?>(
                    value: null,
                    child: Text('Semua Kecamatan'),
                  ),
                  ..._kecamatanList.map(
                    (k) => DropdownMenuItem<String?>(
                      value: k['id']?.toString(),
                      child: Text('Kec. ${k['nama']}'),
                    ),
                  ),
                ],
                onChanged: (val) => setState(() => _selectedKecamatanId = val),
              ),
            ],
          ),
        ],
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
          color: isActive
              ? _EspptAdminPalette.oxfordNavy
              : _EspptAdminPalette.tileSoft,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isActive
                ? _EspptAdminPalette.oxfordNavy
                : _EspptAdminPalette.platinum,
          ),
        ),
        child: Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 11.5,
            fontWeight: isActive ? FontWeight.w700 : FontWeight.w600,
            color: isActive
                ? _EspptAdminPalette.gold
                : _EspptAdminPalette.oxfordNavy,
          ),
        ),
      ),
    );
  }

  Widget _buildCompactDropdown<T>({
    required T value,
    String? hint,
    required List<DropdownMenuItem<T>> items,
    required ValueChanged<T?> onChanged,
  }) {
    return Container(
      height: 34,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: _EspptAdminPalette.tileSoft,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _EspptAdminPalette.platinum),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: value,
          hint: hint != null
              ? Text(
                  hint,
                  style: GoogleFonts.inter(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: _EspptAdminPalette.oxfordNavy,
                  ),
                )
              : null,
          dropdownColor: _EspptAdminPalette.cardSurface,
          icon: const Icon(
            LucideIcons.chevronDown,
            size: 14,
            color: _EspptAdminPalette.oxfordNavy,
          ),
          style: GoogleFonts.inter(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: _EspptAdminPalette.oxfordNavy,
          ),
          items: items,
          onChanged: onChanged,
        ),
      ),
    );
  }

  // ══════════════════════════════════════════
  // ── 4. Daftar Ketetapan SPPT ──
  // ══════════════════════════════════════════
  Widget _buildDocumentsList({required bool isWide}) {
    final list = _filteredList;
    final allSelected =
        list.isNotEmpty && _selectedTagihanIds.length == list.length;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _EspptAdminPalette.cardSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _EspptAdminPalette.platinum),
        boxShadow: [
          BoxShadow(
            color: _EspptAdminPalette.deepBlack.withValues(alpha: 0.025),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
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
                  color: _EspptAdminPalette.gold,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Daftar Ketetapan SPPT (${list.length})',
                  style: GoogleFonts.inter(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: _EspptAdminPalette.deepBlack,
                  ),
                ),
              ),
              GestureDetector(
                onTap: () {
                  setState(() {
                    if (allSelected) {
                      _selectedTagihanIds.clear();
                    } else {
                      _selectedTagihanIds
                          .addAll(list.map((t) => t['id'].toString()));
                    }
                  });
                },
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      allSelected
                          ? LucideIcons.checkSquare
                          : LucideIcons.square,
                      size: 16,
                      color: _EspptAdminPalette.oxfordNavy,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Pilih Semua',
                      style: GoogleFonts.inter(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: _EspptAdminPalette.oxfordNavy,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (list.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 36),
              child: Center(
                child: Column(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: _EspptAdminPalette.oxfordNavy,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        LucideIcons.fileSearch,
                        size: 22,
                        color: _EspptAdminPalette.gold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Tidak ada data SPPT yang cocok',
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: _EspptAdminPalette.deepBlack,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Ubah kata kunci pencarian atau filter tahun & status.',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        color: _EspptAdminPalette.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            Column(
              children: List.generate(list.length, (index) {
                final tagihan = list[index];
                final tagihanId = tagihan['id']?.toString() ?? '';
                final op = tagihan['objek_pajak'] as Map<String, dynamic>? ?? {};
                final wp = op['wajib_pajak'] as Map<String, dynamic>? ?? {};
                final kec = op['kecamatan'] as Map<String, dynamic>? ?? {};
                final desa = op['desa'] as Map<String, dynamic>? ?? {};

                final nop = op['nop']?.toString() ?? '-';
                final formattedNop = EspptPdfService.formatNop(nop);
                final namaWp = wp['nama_lengkap']?.toString() ?? 'Wajib Pajak';
                final tahun = tagihan['tahun_pajak']?.toString() ?? '2026';
                final pokok =
                    (num.tryParse(tagihan['pokok_pajak']?.toString() ?? '0') ??
                            0)
                        .toDouble();
                final isLunas =
                    (tagihan['status'] ?? '').toString().toLowerCase() ==
                        'lunas';
                final isSelected = _selectedTagihanIds.contains(tagihanId);
                final isActivePreview =
                    isWide && _activePreviewTagihan?['id'] == tagihan['id'];

                return Padding(
                  padding: EdgeInsets.only(
                    bottom: index < list.length - 1 ? 10 : 0,
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () {
                        if (isWide) {
                          setState(() => _activePreviewTagihan = tagihan);
                        } else {
                          _openPreviewSheet(tagihan);
                        }
                      },
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        padding: const EdgeInsets.all(13),
                        decoration: BoxDecoration(
                          color: isActivePreview
                              ? _EspptAdminPalette.oxfordNavy
                                  .withValues(alpha: 0.06)
                              : _EspptAdminPalette.tileSoft,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: isActivePreview
                                ? _EspptAdminPalette.oxfordNavy
                                : _EspptAdminPalette.platinum,
                            width: isActivePreview ? 1.4 : 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            // Select Checkbox
                            GestureDetector(
                              onTap: () {
                                setState(() {
                                  if (isSelected) {
                                    _selectedTagihanIds.remove(tagihanId);
                                  } else {
                                    _selectedTagihanIds.add(tagihanId);
                                  }
                                });
                              },
                              child: Container(
                                width: 22,
                                height: 22,
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? _EspptAdminPalette.oxfordNavy
                                      : _EspptAdminPalette.cardSurface,
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(
                                    color: isSelected
                                        ? _EspptAdminPalette.oxfordNavy
                                        : _EspptAdminPalette.platinum,
                                    width: 1.5,
                                  ),
                                ),
                                child: isSelected
                                    ? const Icon(
                                        LucideIcons.check,
                                        size: 14,
                                        color: _EspptAdminPalette.gold,
                                      )
                                    : null,
                              ),
                            ),
                            const SizedBox(width: 12),

                            // Info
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
                                            color: _EspptAdminPalette.deepBlack,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 7,
                                          vertical: 2.5,
                                        ),
                                        decoration: BoxDecoration(
                                          color: isLunas
                                              ? _EspptAdminPalette.successSurface
                                              : _EspptAdminPalette.gold
                                                  .withValues(alpha: 0.16),
                                          borderRadius:
                                              BorderRadius.circular(7),
                                        ),
                                        child: Text(
                                          isLunas ? 'LUNAS' : 'TERUTANG',
                                          style: GoogleFonts.inter(
                                            fontSize: 9.5,
                                            fontWeight: FontWeight.w700,
                                            color: isLunas
                                                ? _EspptAdminPalette.success
                                                : _EspptAdminPalette.goldDark,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '$formattedNop • Thn $tahun',
                                    style: GoogleFonts.robotoMono(
                                      fontSize: 11,
                                      color: _EspptAdminPalette.textMuted,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 3),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Expanded(
                                        child: Text(
                                          '${desa['nama'] ?? '-'}, Kec. ${kec['nama'] ?? '-'}',
                                          style: GoogleFonts.inter(
                                            fontSize: 11,
                                            color: _EspptAdminPalette.textMuted,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        'Rp ${_currencyFormat.format(pokok.toInt())}',
                                        style: GoogleFonts.inter(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                          color: _EspptAdminPalette.deepBlack,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),

                            // Quick Print / Menu
                            PopupMenuButton<String>(
                              color: _EspptAdminPalette.cardSurface,
                              icon: const Icon(
                                LucideIcons.moreVertical,
                                size: 17,
                                color: _EspptAdminPalette.oxfordNavy,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              onSelected: (action) {
                                if (action == 'preview') {
                                  if (isWide) {
                                    setState(
                                      () => _activePreviewTagihan = tagihan,
                                    );
                                  } else {
                                    _openPreviewSheet(tagihan);
                                  }
                                } else if (action == 'print') {
                                  _printSingleTagihan(tagihan);
                                } else if (action == 'download') {
                                  _downloadSinglePdf(tagihan);
                                }
                              },
                              itemBuilder: (_) => [
                                PopupMenuItem(
                                  value: 'preview',
                                  child: Row(
                                    children: [
                                      const Icon(
                                        LucideIcons.eye,
                                        size: 15,
                                        color: _EspptAdminPalette.oxfordNavy,
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        'Pratinjau Lembar SPPT',
                                        style: GoogleFonts.inter(fontSize: 12.5),
                                      ),
                                    ],
                                  ),
                                ),
                                PopupMenuItem(
                                  value: 'print',
                                  child: Row(
                                    children: [
                                      const Icon(
                                        LucideIcons.printer,
                                        size: 15,
                                        color: _EspptAdminPalette.oxfordNavy,
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        'Cetak Dokumen',
                                        style: GoogleFonts.inter(fontSize: 12.5),
                                      ),
                                    ],
                                  ),
                                ),
                                PopupMenuItem(
                                  value: 'download',
                                  child: Row(
                                    children: [
                                      const Icon(
                                        LucideIcons.download,
                                        size: 15,
                                        color: _EspptAdminPalette.oxfordNavy,
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        'Unduh PDF',
                                        style: GoogleFonts.inter(fontSize: 12.5),
                                      ),
                                    ],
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
              }),
            ),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════
  // ── 5. Pratinjau Lembar Fisik Dokumen SPPT ──
  // ══════════════════════════════════════════
  Widget _buildOfficialDocumentSheetPreview({bool isModal = false}) {
    final tagihan = _activePreviewTagihan;

    if (tagihan == null) {
      return Container(
        padding: const EdgeInsets.all(32),
        decoration: BoxDecoration(
          color: _EspptAdminPalette.cardSurface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: _EspptAdminPalette.platinum),
        ),
        child: Center(
          child: Text(
            'Pilih salah satu SPPT di sebelah kiri untuk melihat pratinjau lembar resmi.',
            style: GoogleFonts.inter(
              fontSize: 12.5,
              color: _EspptAdminPalette.textMuted,
            ),
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    final op = tagihan['objek_pajak'] as Map<String, dynamic>? ?? {};
    final wp = op['wajib_pajak'] as Map<String, dynamic>? ?? {};
    final kec = op['kecamatan'] as Map<String, dynamic>? ?? {};
    final desa = op['desa'] as Map<String, dynamic>? ?? {};
    final kelasTanah = op['kelas_tanah'] as Map<String, dynamic>? ?? {};
    final kelasBangunan = op['kelas_bangunan'] as Map<String, dynamic>? ?? {};

    final nop = op['nop']?.toString() ?? '-';
    final formattedNop = EspptPdfService.formatNop(nop);
    final tahun = tagihan['tahun_pajak']?.toString() ?? '2026';
    final namaWp = wp['nama_lengkap']?.toString() ?? 'Wajib Pajak';
    final nikWp = wp['nik']?.toString() ?? '-';
    final alamatWp =
        wp['alamat_lengkap']?.toString() ?? op['alamat_objek']?.toString() ?? '-';
    final alamatObjek = op['alamat_objek']?.toString() ?? '-';

    final luasTanah =
        (num.tryParse(op['luas_tanah']?.toString() ?? '0') ?? 0).toDouble();
    final luasBangunan =
        (num.tryParse(op['luas_bangunan']?.toString() ?? '0') ?? 0).toDouble();
    final njopTanahM2 =
        (num.tryParse(op['njop_tanah_per_m2']?.toString() ?? '0') ??
                num.tryParse(kelasTanah['njop_per_m2']?.toString() ?? '0') ??
                0)
            .toDouble();
    final njopBangunanM2 =
        (num.tryParse(op['njop_bangunan_per_m2']?.toString() ?? '0') ??
                num.tryParse(kelasBangunan['njop_per_m2']?.toString() ?? '0') ??
                0)
            .toDouble();

    final totalNjopTanah =
        (num.tryParse(op['njop_tanah']?.toString() ?? '0') ??
                (luasTanah * njopTanahM2))
            .toDouble();
    final totalNjopBangunan =
        (num.tryParse(op['njop_bangunan']?.toString() ?? '0') ??
                (luasBangunan * njopBangunanM2))
            .toDouble();
    final totalNjop = totalNjopTanah + totalNjopBangunan;
    const double njoptkp = PbbTaxRules.njoptkp;
    final double njopPerhitungan =
        PbbTaxRules.hitungDasarPengenaan(totalNjop: totalNjop);
    final double tarifQanun = PbbTaxRules.tentukanTarif(
      totalNjop: totalNjop,
      isPanganTernak: PbbTaxRules.isObjekPanganTernak(op),
    );
    final String tarifQanunLabel = PbbTaxRules.formatTarifLabel(tarifQanun);
    final double pokokPajak =
        (num.tryParse(tagihan['pokok_pajak']?.toString() ?? '0') ?? 0)
            .toDouble();
    final double denda =
        (num.tryParse(tagihan['denda']?.toString() ?? '0') ?? 0).toDouble();
    final double totalTagihan = pokokPajak + denda;
    final isLunas =
        (tagihan['status'] ?? '').toString().toLowerCase() == 'lunas';

    return Container(
      decoration: BoxDecoration(
        color: _EspptAdminPalette.cardSurface,
        borderRadius: BorderRadius.circular(20),
        border: isModal ? null : Border.all(color: _EspptAdminPalette.platinum),
        boxShadow: isModal
            ? null
            : [
                BoxShadow(
                  color: _EspptAdminPalette.deepBlack.withValues(alpha: 0.03),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Dark Header Controls
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  _EspptAdminPalette.oxfordNavy,
                  _EspptAdminPalette.deepBlack,
                ],
              ),
              borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
            ),
            child: Wrap(
              spacing: 10,
              runSpacing: 8,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      LucideIcons.fileCheck2,
                      size: 16,
                      color: _EspptAdminPalette.gold,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Pratinjau Lembar SPPT',
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: _EspptAdminPalette.textOnDark,
                      ),
                    ),
                  ],
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ElevatedButton.icon(
                      onPressed: _isProcessingPdf
                          ? null
                          : () => _printSingleTagihan(tagihan),
                      icon: const Icon(LucideIcons.printer, size: 14),
                      label: const Text('Cetak'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _EspptAdminPalette.gold,
                        foregroundColor: _EspptAdminPalette.deepBlack,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        textStyle: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton.icon(
                      onPressed: _isProcessingPdf
                          ? null
                          : () => _downloadSinglePdf(tagihan),
                      icon: const Icon(
                        LucideIcons.download,
                        size: 14,
                        color: _EspptAdminPalette.gold,
                      ),
                      label: const Text('PDF'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: _EspptAdminPalette.textOnDark,
                        side: BorderSide(
                          color: _EspptAdminPalette.gold.withValues(alpha: 0.4),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        textStyle: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Paper Sheet Preview
          Container(
            margin: const EdgeInsets.all(14),
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: _EspptAdminPalette.cardSurface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: _EspptAdminPalette.oxfordNavy.withValues(alpha: 0.25),
                width: 1.2,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 1. KOP RESMI
                Row(
                  children: [
                    const LogoBenerMeriah(width: 46, height: 46),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        children: [
                          Text(
                            'PEMERINTAH KABUPATEN BENER MERIAH',
                            style: GoogleFonts.inter(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: _EspptAdminPalette.deepBlack,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          Text(
                            'BADAN PENGELOLAAN KEUANGAN, PENDAPATAN & ASET DAERAH',
                            style: GoogleFonts.inter(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w600,
                              color: _EspptAdminPalette.oxfordNavy,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          Text(
                            'Serule Kayu, Simpang Tiga Redelong • Kode Pos 24582',
                            style: GoogleFonts.inter(
                              fontSize: 8.5,
                              color: _EspptAdminPalette.textMuted,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        border: Border.all(
                          color: isLunas
                              ? _EspptAdminPalette.success
                              : _EspptAdminPalette.danger,
                          width: 1.6,
                        ),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        isLunas ? 'LUNAS SAH' : 'TERUTANG',
                        style: GoogleFonts.inter(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                          color: isLunas
                              ? _EspptAdminPalette.success
                              : _EspptAdminPalette.danger,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Container(height: 2, color: _EspptAdminPalette.oxfordNavy),
                const SizedBox(height: 1),
                Container(height: 0.6, color: _EspptAdminPalette.oxfordNavy),
                const SizedBox(height: 8),

                // 2. JUDUL SPPT
                Center(
                  child: Column(
                    children: [
                      Text(
                        'SURAT PEMBERITAHUAN PAJAK TERUTANG (SPPT)',
                        style: GoogleFonts.inter(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: _EspptAdminPalette.deepBlack,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      Text(
                        'PBB-P2 • TAHUN PAJAK $tahun',
                        style: GoogleFonts.inter(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: _EspptAdminPalette.goldDark,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),

                // 3. NOP BOX
                Container(
                  padding: const EdgeInsets.symmetric(
                    vertical: 6,
                    horizontal: 10,
                  ),
                  decoration: BoxDecoration(
                    color: _EspptAdminPalette.tileSoft,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: _EspptAdminPalette.platinum),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'NOP : ',
                        style: GoogleFonts.inter(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: _EspptAdminPalette.textMuted,
                        ),
                      ),
                      Flexible(
                        child: Text(
                          formattedNop,
                          style: GoogleFonts.robotoMono(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: _EspptAdminPalette.deepBlack,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),

                // 4. OBJEK & SUBJEK PAJAK
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          border: Border.all(color: _EspptAdminPalette.platinum),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'LETAK OBJEK PAJAK',
                              style: GoogleFonts.inter(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w700,
                                color: _EspptAdminPalette.oxfordNavy,
                              ),
                            ),
                            const SizedBox(height: 4),
                            _buildDocInfoRow('Alamat', alamatObjek),
                            _buildDocInfoRow(
                              'RT / RW',
                              '${op['rt'] ?? '-'}/${op['rw'] ?? '-'}',
                            ),
                            _buildDocInfoRow('Desa', desa['nama'] ?? '-'),
                            _buildDocInfoRow('Kec.', kec['nama'] ?? '-'),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          border: Border.all(color: _EspptAdminPalette.platinum),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'WAJIB PAJAK',
                              style: GoogleFonts.inter(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w700,
                                color: _EspptAdminPalette.oxfordNavy,
                              ),
                            ),
                            const SizedBox(height: 4),
                            _buildDocInfoRow('Nama', namaWp),
                            _buildDocInfoRow('NIK', nikWp),
                            _buildDocInfoRow('Alamat', alamatWp),
                            _buildDocInfoRow('Kab.', 'Bener Meriah'),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                // 5. TABEL BUMI & BANGUNAN
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Table(
                    columnWidths: const {
                      0: FlexColumnWidth(2.0),
                      1: FlexColumnWidth(1.1),
                      2: FlexColumnWidth(0.9),
                      3: FlexColumnWidth(1.5),
                      4: FlexColumnWidth(1.7),
                    },
                    border: TableBorder.all(
                      color: _EspptAdminPalette.platinum,
                      width: 0.7,
                    ),
                    children: [
                      TableRow(
                        decoration: const BoxDecoration(
                          color: _EspptAdminPalette.tileSoft,
                        ),
                        children: [
                          _buildTableCell('OBJEK', isHeader: true),
                          _buildTableCell('LUAS',
                              isHeader: true, align: TextAlign.right),
                          _buildTableCell('KLS',
                              isHeader: true, align: TextAlign.center),
                          _buildTableCell('NJOP/m²',
                              isHeader: true, align: TextAlign.right),
                          _buildTableCell('TOTAL NJOP',
                              isHeader: true, align: TextAlign.right),
                        ],
                      ),
                      TableRow(
                        children: [
                          _buildTableCell('BUMI'),
                          _buildTableCell(luasTanah.toStringAsFixed(0),
                              align: TextAlign.right),
                          _buildTableCell(
                            kelasTanah['kode']?.toString() ?? 'A35',
                            align: TextAlign.center,
                          ),
                          _buildTableCell(
                            _currencyFormat.format(njopTanahM2.toInt()),
                            align: TextAlign.right,
                          ),
                          _buildTableCell(
                            _currencyFormat.format(totalNjopTanah.toInt()),
                            align: TextAlign.right,
                          ),
                        ],
                      ),
                      TableRow(
                        children: [
                          _buildTableCell('BANGUNAN'),
                          _buildTableCell(luasBangunan.toStringAsFixed(0),
                              align: TextAlign.right),
                          _buildTableCell(
                            kelasBangunan['kode']?.toString() ??
                                (luasBangunan > 0 ? 'B12' : '-'),
                            align: TextAlign.center,
                          ),
                          _buildTableCell(
                            luasBangunan > 0
                                ? _currencyFormat.format(njopBangunanM2.toInt())
                                : '-',
                            align: TextAlign.right,
                          ),
                          _buildTableCell(
                            _currencyFormat.format(totalNjopBangunan.toInt()),
                            align: TextAlign.right,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),

                // 6. PERHITUNGAN PBB TERUTANG
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: _EspptAdminPalette.tileSoft,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: _EspptAdminPalette.platinum),
                  ),
                  child: Column(
                    children: [
                      _buildCalcRow(
                        'NJOP Bumi & Bangunan',
                        'Rp ${_currencyFormat.format(totalNjop.toInt())}',
                      ),
                      _buildCalcRow(
                        'NJOPTKP (Tidak Kena Pajak)',
                        'Rp ${_currencyFormat.format(njoptkp.toInt())}',
                      ),
                      _buildCalcRow(
                        'NJOP Perhitungan Pajak',
                        'Rp ${_currencyFormat.format(njopPerhitungan.toInt())}',
                      ),
                      _buildCalcRow('Tarif PBB-P2 (Qanun)', tarifQanunLabel),
                      if (denda > 0)
                        _buildCalcRow(
                          'Denda Administrasi',
                          'Rp ${_currencyFormat.format(denda.toInt())}',
                          textColor: _EspptAdminPalette.danger,
                        ),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: _EspptAdminPalette.oxfordNavy,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              isLunas ? 'DIBAYAR (LUNAS SAH)' : 'TOTAL TAGIHAN',
                              style: GoogleFonts.inter(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: _EspptAdminPalette.textOnDark,
                              ),
                            ),
                            Text(
                              'Rp ${_currencyFormat.format(totalTagihan.toInt())}',
                              style: GoogleFonts.inter(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: _EspptAdminPalette.gold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),

                // 7. JATUH TEMPO & QR TTE BSrE
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 6,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildDocInfoRow(
                            'Jatuh Tempo',
                            tagihan['jatuh_tempo'] != null
                                ? DateFormat('dd MMM yyyy', 'id_ID').format(
                                    DateTime.parse(tagihan['jatuh_tempo']),
                                  )
                                : '31 Agu $tahun',
                          ),
                          _buildDocInfoRow(
                            'Kanal Bayar',
                            'Bank Aceh Syariah, Loket BPKPAD, QRIS PBB-P2',
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 4,
                      child: Column(
                        children: [
                          Text(
                            'a.n. KEPALA BPKPAD',
                            style: GoogleFonts.inter(
                              fontSize: 8.5,
                              fontWeight: FontWeight.w700,
                              color: _EspptAdminPalette.oxfordNavy,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 4),
                          Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              border: Border.all(
                                color: _EspptAdminPalette.platinum,
                              ),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: QrImageView(
                              data:
                                  'https://pbb.benermeriahkab.go.id/verify-esppt/${tagihan['nomor_sppt'] ?? nop}',
                              version: QrVersions.auto,
                              size: 46,
                              padding: EdgeInsets.zero,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'TTE BSrE • NIP 197405121998031004',
                            style: GoogleFonts.inter(
                              fontSize: 7.5,
                              color: _EspptAdminPalette.textMuted,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDocInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 58,
            child: Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 9,
                color: _EspptAdminPalette.textMuted,
              ),
            ),
          ),
          Text(
            ': ',
            style: GoogleFonts.inter(
              fontSize: 9,
              color: _EspptAdminPalette.textMuted,
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: GoogleFonts.inter(
                fontSize: 9,
                fontWeight: FontWeight.w600,
                color: _EspptAdminPalette.deepBlack,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTableCell(
    String text, {
    bool isHeader = false,
    TextAlign align = TextAlign.left,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 4.5),
      child: Text(
        text,
        textAlign: align,
        style: GoogleFonts.inter(
          fontSize: 9,
          fontWeight: isHeader ? FontWeight.w700 : FontWeight.w500,
          color: isHeader
              ? _EspptAdminPalette.oxfordNavy
              : _EspptAdminPalette.deepBlack,
        ),
      ),
    );
  }

  Widget _buildCalcRow(
    String label,
    String value, {
    Color? textColor,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 9.5,
                color: _EspptAdminPalette.textMuted,
              ),
            ),
          ),
          Text(
            value,
            style: GoogleFonts.inter(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: textColor ?? _EspptAdminPalette.deepBlack,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Container(
        padding: const EdgeInsets.all(26),
        margin: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: _EspptAdminPalette.cardSurface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: _EspptAdminPalette.platinum),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: _EspptAdminPalette.oxfordNavy,
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(
                LucideIcons.alertTriangle,
                size: 22,
                color: _EspptAdminPalette.gold,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Gagal Memuat Data E-SPPT',
              style: GoogleFonts.inter(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: _EspptAdminPalette.deepBlack,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              _errorMessage ?? 'Terjadi kesalahan saat mengambil data.',
              style: GoogleFonts.inter(
                fontSize: 12.5,
                color: _EspptAdminPalette.textMuted,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _initData,
              icon: const Icon(LucideIcons.rotateCcw, size: 15),
              label: const Text('Coba Lagi'),
              style: ElevatedButton.styleFrom(
                backgroundColor: _EspptAdminPalette.gold,
                foregroundColor: _EspptAdminPalette.deepBlack,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
