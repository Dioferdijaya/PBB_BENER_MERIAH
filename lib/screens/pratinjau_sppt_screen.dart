import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pbb_mobile/services/esppt_pdf_service.dart';
import 'package:pbb_mobile/services/pbb_tax_rules.dart';
import 'package:pbb_mobile/services/pdf_web_helper.dart';
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';
import 'package:qr_flutter/qr_flutter.dart';

class _SpptPalette {
  static const Color bgSoftWhite = Color(0xFFF6F7F6);
  static const Color cardSurface = Color(0xFFFAFAFA);
  static const Color tileSoft = Color(0xFFECECEC);
  static const Color platinum = Color(0xFFE5E5E5);
  static const Color oxfordNavy = Color(0xFF14213D);
  static const Color deepBlack = Color(0xFF000000);
  static const Color gold = Color(0xFFFCA311);
  static const Color goldDark = Color(0xFFB87100);
  static const Color textMuted = Color(0xFF6B7280);
  static const Color textOnDark = Color(0xFFF2F2F2);
  static const Color textOnDarkMuted = Color(0xFFB8C0CC);
  static const Color success = Color(0xFF15803D);
  static const Color successSurface = Color(0xFFEDF7F0);
  static const Color danger = Color(0xFFB91C1C);
}

class PratinjauSpptScreen extends StatefulWidget {
  final Map<String, dynamic> objekPajak;
  final String tahunPajak;
  final Map<String, dynamic>? tagihan;
  final bool isOfflineMode;

  const PratinjauSpptScreen({
    super.key,
    required this.objekPajak,
    this.tahunPajak = '2026',
    this.tagihan,
    this.isOfflineMode = false,
  });

  @override
  State<PratinjauSpptScreen> createState() => _PratinjauSpptScreenState();
}

class _PratinjauSpptScreenState extends State<PratinjauSpptScreen> {
  bool _isGeneratingPdf = false;
  double _zoomScale = 1.0;

  void _showSnack(String message, {Color? backgroundColor}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: GoogleFonts.inter(
            fontSize: 12.5,
            fontWeight: FontWeight.w500,
            color: _SpptPalette.textOnDark,
          ),
        ),
        backgroundColor: backgroundColor ?? _SpptPalette.oxfordNavy,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Future<void> _handleCetakDokumen() async {
    setState(() => _isGeneratingPdf = true);
    final filename =
        'E-SPPT-${widget.objekPajak['nop']}-${widget.tahunPajak}.pdf';
    try {
      final pdfBytes = await EspptPdfService.generateEspptPdf(
        objekPajak: widget.objekPajak,
        tahunPajak: widget.tahunPajak,
        tagihan: widget.tagihan,
      );

      try {
        await Printing.layoutPdf(
          onLayout: (PdfPageFormat format) async => pdfBytes,
          name: 'E-SPPT-${widget.objekPajak['nop']}-${widget.tahunPajak}',
        );
      } catch (printErr) {
        debugPrint('Printing layoutPdf fallback: $printErr');
        printPdfWeb(pdfBytes, filename);
        _showSnack('Dokumen E-SPPT dibuka di tab baru untuk dicetak/disimpan');
      }
    } catch (e) {
      _showSnack(
        'Gagal menyiapkan dokumen: $e',
        backgroundColor: _SpptPalette.danger,
      );
    } finally {
      if (mounted) setState(() => _isGeneratingPdf = false);
    }
  }

  Future<void> _handleSimpanPdf() async {
    setState(() => _isGeneratingPdf = true);
    final filename =
        'E-SPPT-${widget.objekPajak['nop']}-${widget.tahunPajak}.pdf';
    try {
      final pdfBytes = await EspptPdfService.generateEspptPdf(
        objekPajak: widget.objekPajak,
        tahunPajak: widget.tahunPajak,
        tagihan: widget.tagihan,
      );

      try {
        await Printing.sharePdf(
          bytes: pdfBytes,
          filename: filename,
        );
      } catch (shareErr) {
        debugPrint('Printing sharePdf fallback: $shareErr');
        downloadPdfWeb(pdfBytes, filename);
        _showSnack(
          'Berkas $filename berhasil diunduh ke perangkat Anda!',
          backgroundColor: _SpptPalette.success,
        );
      }
    } catch (e) {
      _showSnack(
        'Gagal mengunduh PDF: $e',
        backgroundColor: _SpptPalette.danger,
      );
    } finally {
      if (mounted) setState(() => _isGeneratingPdf = false);
    }
  }

  void _handleKirimWhatsApp() {
    final nop =
        EspptPdfService.formatNop(widget.objekPajak['nop']?.toString());
    final wp = widget.objekPajak['wajib_pajak'] as Map<String, dynamic>? ?? {};
    final nama = wp['nama_lengkap'] ?? 'Wajib Pajak';
    final shareText = '''
*DOKUMEN E-SPPT PBB-P2 KAB. BENER MERIAH*
• Tahun Pajak: ${widget.tahunPajak}
• NOP: $nop
• Wajib Pajak: $nama
• Status Dokumen: SAH & Terverifikasi BSrE
Cek & cetak mandiri di portal PBB Mobile Kab. Bener Meriah.
''';

    Clipboard.setData(ClipboardData(text: shareText));
    _showSnack(
      'Ringkasan E-SPPT berhasil disalin untuk dibagikan ke WhatsApp!',
      backgroundColor: _SpptPalette.success,
    );
  }

  void _handleSalinanEmail() {
    if (widget.isOfflineMode) {
      _showSnack(
        'Kirim email memerlukan internet. Mode offline hanya untuk cetak & unduh PDF e-SPPT.',
      );
      return;
    }
    final emailController = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _SpptPalette.cardSurface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Row(
          children: [
            _buildIconBadge(LucideIcons.mail, size: 34, iconSize: 16),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Kirim Salinan E-SPPT',
                style: GoogleFonts.inter(
                  fontWeight: FontWeight.w700,
                  fontSize: 15.5,
                  color: _SpptPalette.deepBlack,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Dokumen PDF resmi E-SPPT Tahun ${widget.tahunPajak} akan dikirimkan ke alamat email tujuan:',
              style: GoogleFonts.inter(
                fontSize: 12.5,
                color: _SpptPalette.textMuted,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: emailController,
              keyboardType: TextInputType.emailAddress,
              style: GoogleFonts.inter(
                fontSize: 13.5,
                color: _SpptPalette.deepBlack,
              ),
              decoration: InputDecoration(
                hintText: 'contoh@email.com',
                hintStyle: GoogleFonts.inter(color: _SpptPalette.textMuted),
                filled: true,
                fillColor: _SpptPalette.tileSoft,
                prefixIcon: const Icon(
                  LucideIcons.mail,
                  size: 18,
                  color: _SpptPalette.oxfordNavy,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: _SpptPalette.platinum),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: _SpptPalette.platinum),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(
                    color: _SpptPalette.gold,
                    width: 1.5,
                  ),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            style: TextButton.styleFrom(
              foregroundColor: _SpptPalette.textMuted,
            ),
            child: Text(
              'Batal',
              style: GoogleFonts.inter(fontWeight: FontWeight.w600),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: _SpptPalette.gold,
              foregroundColor: _SpptPalette.deepBlack,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () {
              final email = emailController.text.trim();
              if (email.isNotEmpty && email.contains('@')) {
                Navigator.pop(ctx);
                _showSnack(
                  'E-SPPT berhasil dijadwalkan untuk dikirim ke $email',
                  backgroundColor: _SpptPalette.success,
                );
              } else {
                _showSnack(
                  'Harap masukkan alamat email yang valid',
                  backgroundColor: _SpptPalette.danger,
                );
              }
            },
            child: Text(
              'Kirim Sekarang',
              style: GoogleFonts.inter(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _SpptPalette.bgSoftWhite,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 740),
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
                    child: Column(
                      children: [
                        _buildHeroCertificateBanner(),
                        const SizedBox(height: 16),
                        _buildToolsRow(),
                        const SizedBox(height: 12),
                        Transform.scale(
                          scale: _zoomScale,
                          alignment: Alignment.topCenter,
                          child: _buildDocumentPaper(),
                        ),
                        const SizedBox(height: 22),
                        _buildBottomActions(),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: const BoxDecoration(
        color: _SpptPalette.cardSurface,
        border: Border(
          bottom: BorderSide(color: _SpptPalette.platinum, width: 1),
        ),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 740),
          child: Row(
            children: [
              InkWell(
                onTap: () => Navigator.maybePop(context),
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: _SpptPalette.tileSoft,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: _SpptPalette.platinum),
                  ),
                  child: const Icon(
                    LucideIcons.arrowLeft,
                    size: 18,
                    color: _SpptPalette.oxfordNavy,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Pratinjau Dokumen E-SPPT',
                      style: GoogleFonts.inter(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: _SpptPalette.deepBlack,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      'Tahun Pajak ${widget.tahunPajak} • BPKPAD Bener Meriah',
                      style: GoogleFonts.inter(
                        fontSize: 11.5,
                        color: _SpptPalette.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              InkWell(
                onTap: _isGeneratingPdf ? null : _handleSimpanPdf,
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: _SpptPalette.tileSoft,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: _SpptPalette.platinum),
                  ),
                  child: const Icon(
                    LucideIcons.download,
                    size: 17,
                    color: _SpptPalette.oxfordNavy,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              InkWell(
                onTap: _isGeneratingPdf ? null : _handleCetakDokumen,
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: _SpptPalette.gold,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    LucideIcons.printer,
                    size: 17,
                    color: _SpptPalette.deepBlack,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeroCertificateBanner() {
    final rawNop = widget.objekPajak['nop']?.toString() ?? '111700000000000000';
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_SpptPalette.oxfordNavy, _SpptPalette.deepBlack],
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: _SpptPalette.deepBlack.withValues(alpha: 0.14),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: _SpptPalette.gold.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: _SpptPalette.gold.withValues(alpha: 0.45),
              ),
            ),
            child: const Icon(
              LucideIcons.shieldCheck,
              color: _SpptPalette.gold,
              size: 22,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.isOfflineMode
                      ? 'Mode Offline • Cache Lokal e-SPPT'
                      : 'Tersertifikasi BSrE • BPKPAD Bener Meriah',
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: _SpptPalette.gold,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Dokumen Sah & Berlaku Resmi',
                  style: GoogleFonts.inter(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: _SpptPalette.textOnDark,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'No. Seri: E-SPPT/${widget.tahunPajak}/BM/$rawNop',
                  style: GoogleFonts.jetBrainsMono(
                    fontSize: 10,
                    color: _SpptPalette.textOnDarkMuted,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Container(
            width: 46,
            height: 46,
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: _SpptPalette.cardSurface,
              borderRadius: BorderRadius.circular(9),
            ),
            child: QrImageView(
              data: 'https://pbb.benermeriahkab.go.id/sppt/$rawNop',
              version: QrVersions.auto,
              size: 38,
              padding: EdgeInsets.zero,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildToolsRow() {
    return Row(
      children: [
        Expanded(
          child: Text(
            'Halaman 1 dari 1 (Format A4)',
            style: GoogleFonts.inter(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: _SpptPalette.textMuted,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: 8),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            InkWell(
              onTap: () {
                if (_zoomScale > 0.7) {
                  setState(() => _zoomScale -= 0.1);
                }
              },
              borderRadius: BorderRadius.circular(8),
              child: _buildToolIcon(LucideIcons.minus),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Text(
                '${(_zoomScale * 100).toInt()}%',
                style: GoogleFonts.jetBrainsMono(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: _SpptPalette.oxfordNavy,
                ),
              ),
            ),
            InkWell(
              onTap: () {
                if (_zoomScale < 1.3) {
                  setState(() => _zoomScale += 0.1);
                }
              },
              borderRadius: BorderRadius.circular(8),
              child: _buildToolIcon(LucideIcons.plus),
            ),
            const SizedBox(width: 8),
            InkWell(
              onTap: () => setState(() => _zoomScale = 1.0),
              borderRadius: BorderRadius.circular(8),
              child: _buildToolIcon(LucideIcons.refreshCw),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildToolIcon(IconData icon) {
    return Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        color: _SpptPalette.cardSurface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: _SpptPalette.platinum),
      ),
      child: Icon(icon, size: 15, color: _SpptPalette.oxfordNavy),
    );
  }

  Widget _buildDocumentPaper() {
    final objek = widget.objekPajak;
    final currencyFmt =
        NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
    final numFmt = NumberFormat('#,###', 'id_ID');

    final nop = EspptPdfService.formatNop(objek['nop']?.toString());
    final alamat =
        '${objek['alamat_objek'] ?? '-'}, RT ${objek['rt'] ?? '001'}/RW ${objek['rw'] ?? '001'}\n'
        'Kecamatan ${objek['kecamatan']?['nama'] ?? '-'}, Desa ${objek['desa']?['nama'] ?? '-'}';
    final wp = objek['wajib_pajak'] as Map<String, dynamic>? ?? {};
    final namaWp = wp['nama_lengkap']?.toString() ?? '-';
    final nikWp = wp['nik']?.toString() ?? '-';

    final luasTanah =
        (num.tryParse(objek['luas_tanah']?.toString() ?? '0') ?? 0).toDouble();
    final njopTanahM2 =
        (num.tryParse(objek['njop_tanah_per_m2']?.toString() ?? '0') ?? 0)
            .toDouble();
    final njopTanahRaw =
        (num.tryParse(objek['njop_tanah']?.toString() ?? '0') ?? 0).toDouble();
    final njopTanahTotal =
        njopTanahRaw > 0 ? njopTanahRaw : luasTanah * njopTanahM2;

    final luasBangunan =
        (num.tryParse(objek['luas_bangunan']?.toString() ?? '0') ?? 0)
            .toDouble();
    final njopBangunanM2 =
        (num.tryParse(objek['njop_bangunan_per_m2']?.toString() ?? '0') ?? 0)
            .toDouble();
    final njopBangunanRaw =
        (num.tryParse(objek['njop_bangunan']?.toString() ?? '0') ?? 0)
            .toDouble();
    final njopBangunanTotal =
        njopBangunanRaw > 0 ? njopBangunanRaw : luasBangunan * njopBangunanM2;

    final totalNjop = njopTanahTotal + njopBangunanTotal;
    const njoptkp = PbbTaxRules.njoptkp;
    final dasarPbb = PbbTaxRules.hitungDasarPengenaan(totalNjop: totalNjop);
    final isPanganTernak = PbbTaxRules.isObjekPanganTernak(objek);
    final tarifEfektif = PbbTaxRules.tentukanTarif(
      totalNjop: totalNjop,
      isPanganTernak: isPanganTernak,
    );
    final tarifLabel = PbbTaxRules.formatTarifLabel(tarifEfektif);

    final pokokPajak = widget.tagihan != null
        ? (num.tryParse(widget.tagihan!['pokok_pajak']?.toString() ?? '0') ?? 0)
            .toDouble()
        : PbbTaxRules.hitungPokokPbb(
            totalNjop: totalNjop,
            isPanganTernak: isPanganTernak,
          );
    final denda = widget.tagihan != null
        ? (num.tryParse(widget.tagihan!['denda']?.toString() ?? '0') ?? 0)
            .toDouble()
        : 0.0;
    final totalBayar = pokokPajak + denda;

    final statusTagihan =
        widget.tagihan?['status']?.toString().toLowerCase() ?? 'belum_bayar';
    final isLunas = statusTagihan == 'lunas';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _SpptPalette.cardSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _SpptPalette.platinum, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: _SpptPalette.deepBlack.withValues(alpha: 0.06),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: Center(
              child: Transform.rotate(
                angle: -math.pi / 6,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      isLunas ? 'LUNAS' : 'SALINAN SAH',
                      style: GoogleFonts.inter(
                        fontSize: 44,
                        fontWeight: FontWeight.w800,
                        color: isLunas
                            ? _SpptPalette.success.withValues(alpha: 0.08)
                            : _SpptPalette.oxfordNavy.withValues(alpha: 0.06),
                        letterSpacing: 6,
                      ),
                    ),
                    Text(
                      'BPKPAD BENER MERIAH • ${widget.tahunPajak}',
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: _SpptPalette.oxfordNavy.withValues(alpha: 0.07),
                        letterSpacing: 2,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Kop Surat
              Row(
                children: [
                  _buildIconBadge(LucideIcons.landmark, size: 48, iconSize: 22),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'PEMERINTAH KAB. BENER MERIAH',
                          style: GoogleFonts.inter(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            color: _SpptPalette.deepBlack,
                          ),
                        ),
                        Text(
                          'Badan Pengelolaan Keuangan, Pendapatan dan Aset Daerah',
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            color: _SpptPalette.textMuted,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'SPPT PBB-P2 TAHUN ${widget.tahunPajak}',
                          style: GoogleFonts.inter(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: _SpptPalette.goldDark,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              const Divider(height: 1, color: _SpptPalette.oxfordNavy),
              const SizedBox(height: 18),

              // Section A
              _buildSectionTitle('A. Objek Pajak'),
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: _SpptPalette.tileSoft,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: _SpptPalette.platinum),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildDocLabelValue(
                      'Nomor Objek Pajak (NOP)',
                      nop,
                      valueSize: 14,
                      isMono: true,
                    ),
                    const SizedBox(height: 10),
                    _buildDocLabelValue('Letak Objek Pajak', alamat),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: _buildAreaBox(
                            'Bumi / Tanah',
                            '${numFmt.format(luasTanah.toInt())} m²',
                            '${currencyFmt.format(njopTanahM2)} / m²',
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _buildAreaBox(
                            'Bangunan',
                            '${numFmt.format(luasBangunan.toInt())} m²',
                            '${currencyFmt.format(njopBangunanM2)} / m²',
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // Section B
              _buildSectionTitle('B. Subjek Pajak (Wajib Pajak)'),
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: _SpptPalette.tileSoft,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: _SpptPalette.platinum),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: _buildDocLabelValue(
                            'Nama Wajib Pajak',
                            namaWp,
                            valueSize: 14,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: _SpptPalette.oxfordNavy,
                            borderRadius: BorderRadius.circular(7),
                          ),
                          child: Text(
                            'NIK: $nikWp',
                            style: GoogleFonts.jetBrainsMono(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: _SpptPalette.gold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    _buildDocLabelValue(
                      'Alamat Wajib Pajak',
                      wp['alamat_lengkap']?.toString() ?? alamat,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // Section C
              _buildSectionTitle('C. Ketetapan Pajak PBB-P2'),
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: _SpptPalette.tileSoft,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: _SpptPalette.platinum),
                ),
                child: Column(
                  children: [
                    _buildTableRow(
                      'Total NJOP Bumi & Bangunan',
                      currencyFmt.format(totalNjop),
                    ),
                    const SizedBox(height: 8),
                    _buildTableRow(
                      'NJOPTKP (Tidak Kena Pajak)',
                      '- ${currencyFmt.format(njoptkp)}',
                    ),
                    const SizedBox(height: 8),
                    _buildTableRow(
                      'Dasar Pengenaan PBB',
                      currencyFmt.format(dasarPbb),
                    ),
                    const SizedBox(height: 8),
                    _buildTableRow('Tarif Pajak Efektif', tarifLabel),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [
                            _SpptPalette.oxfordNavy,
                            _SpptPalette.deepBlack,
                          ],
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'PBB Terutang (Tahun ${widget.tahunPajak})',
                                  style: GoogleFonts.inter(
                                    fontSize: 11,
                                    color: _SpptPalette.textOnDarkMuted,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    currencyFmt.format(totalBayar),
                                    style: GoogleFonts.inter(
                                      fontSize: 19,
                                      fontWeight: FontWeight.w800,
                                      color: _SpptPalette.gold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: isLunas
                                  ? _SpptPalette.successSurface
                                  : _SpptPalette.gold.withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  isLunas
                                      ? LucideIcons.circleCheck
                                      : LucideIcons.info,
                                  size: 14,
                                  color: isLunas
                                      ? _SpptPalette.success
                                      : _SpptPalette.gold,
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  isLunas ? 'LUNAS' : 'BELUM BAYAR',
                                  style: GoogleFonts.inter(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: isLunas
                                        ? _SpptPalette.success
                                        : _SpptPalette.gold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          isLunas
                              ? 'Ketetapan: Telah Dilunasi'
                              : 'Ketetapan: Belum Bayar',
                          style: GoogleFonts.inter(
                            fontSize: 10.5,
                            color: _SpptPalette.textMuted,
                          ),
                        ),
                        Text(
                          'Jatuh Tempo: ${widget.tagihan?['jatuh_tempo'] ?? PbbTaxRules.defaultJatuhTempoSlash(widget.tahunPajak)}',
                          style: GoogleFonts.inter(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            color: _SpptPalette.oxfordNavy,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Signature block
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _SpptPalette.tileSoft,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: _SpptPalette.platinum),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 54,
                      height: 54,
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: _SpptPalette.cardSurface,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: _SpptPalette.platinum),
                      ),
                      child: QrImageView(
                        data:
                            'https://pbb.benermeriahkab.go.id/sppt/${widget.objekPajak['nop'] ?? '111700000000000000'}',
                        version: QrVersions.auto,
                        size: 46,
                        padding: EdgeInsets.zero,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Ditandatangani Secara Elektronik',
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: _SpptPalette.deepBlack,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Kepala BPKPAD Kab. Bener Meriah',
                            style: GoogleFonts.inter(
                              fontSize: 11,
                              color: _SpptPalette.textMuted,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'Validasi BSrE / BSSN',
                            style: GoogleFonts.inter(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: _SpptPalette.goldDark,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'PBB Digital Kab. Bener Meriah',
                    style: GoogleFonts.inter(
                      fontSize: 10,
                      color: _SpptPalette.textMuted,
                    ),
                  ),
                  Text(
                    'Halaman 1/1',
                    style: GoogleFonts.inter(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: _SpptPalette.textMuted,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: const BoxDecoration(
            color: _SpptPalette.gold,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 8),
        Text(
          title,
          style: GoogleFonts.inter(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: _SpptPalette.oxfordNavy,
          ),
        ),
      ],
    );
  }

  Widget _buildDocLabelValue(
    String label,
    String value, {
    double valueSize = 12.5,
    bool isMono = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 11,
            color: _SpptPalette.textMuted,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: isMono
              ? GoogleFonts.jetBrainsMono(
                  fontSize: valueSize,
                  fontWeight: FontWeight.w700,
                  color: _SpptPalette.deepBlack,
                )
              : GoogleFonts.inter(
                  fontSize: valueSize,
                  fontWeight: FontWeight.w600,
                  color: _SpptPalette.deepBlack,
                  height: 1.35,
                ),
        ),
      ],
    );
  }

  Widget _buildAreaBox(String type, String area, String njop) {
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: _SpptPalette.cardSurface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _SpptPalette.platinum),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            type,
            style: GoogleFonts.inter(
              fontSize: 10.5,
              color: _SpptPalette.textMuted,
            ),
          ),
          const SizedBox(height: 3),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              area,
              style: GoogleFonts.inter(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: _SpptPalette.oxfordNavy,
              ),
            ),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              njop,
              style: GoogleFonts.inter(
                fontSize: 10.5,
                color: _SpptPalette.textMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTableRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 11.5,
              color: _SpptPalette.textMuted,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            value,
            style: GoogleFonts.inter(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: _SpptPalette.deepBlack,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  Widget _buildBottomActions() {
    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          height: 50,
          child: ElevatedButton(
            onPressed: _isGeneratingPdf ? null : _handleCetakDokumen,
            style: ElevatedButton.styleFrom(
              backgroundColor: _SpptPalette.gold,
              foregroundColor: _SpptPalette.deepBlack,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (_isGeneratingPdf)
                  const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      color: _SpptPalette.deepBlack,
                      strokeWidth: 2,
                    ),
                  )
                else
                  const Icon(LucideIcons.printer, size: 18),
                const SizedBox(width: 8),
                Text(
                  _isGeneratingPdf
                      ? 'Menyiapkan Printer...'
                      : 'Cetak Dokumen Sekarang',
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        InkWell(
          onTap: _isGeneratingPdf ? null : _handleSimpanPdf,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: _SpptPalette.cardSurface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: _SpptPalette.platinum),
            ),
            child: Row(
              children: [
                _buildIconBadge(LucideIcons.fileDown, size: 36, iconSize: 16),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Unduh / Simpan Berkas PDF',
                        style: GoogleFonts.inter(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: _SpptPalette.deepBlack,
                        ),
                      ),
                      Text(
                        'Dokumen resmi siap cetak format A4',
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          color: _SpptPalette.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: _SpptPalette.tileSoft,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    'A4 PDF',
                    style: GoogleFonts.inter(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: _SpptPalette.oxfordNavy,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: InkWell(
                onTap: _handleKirimWhatsApp,
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  decoration: BoxDecoration(
                    color: _SpptPalette.cardSurface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: _SpptPalette.platinum),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _buildIconBadge(
                        LucideIcons.messageSquare,
                        size: 30,
                        iconSize: 14,
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          'WhatsApp',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.inter(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: _SpptPalette.deepBlack,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: InkWell(
                onTap: _handleSalinanEmail,
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  decoration: BoxDecoration(
                    color: _SpptPalette.cardSurface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: _SpptPalette.platinum),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _buildIconBadge(
                        LucideIcons.mail,
                        size: 30,
                        iconSize: 14,
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          'Salinan Email',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.inter(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: _SpptPalette.deepBlack,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildIconBadge(
    IconData icon, {
    double size = 38,
    double iconSize = 18,
  }) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: _SpptPalette.oxfordNavy,
        borderRadius: BorderRadius.circular(size * 0.28),
      ),
      child: Icon(icon, size: iconSize, color: _SpptPalette.gold),
    );
  }
}
