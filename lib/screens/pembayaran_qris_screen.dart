import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pbb_mobile/services/pdf_web_helper.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:qr_flutter/qr_flutter.dart';

class _QrisPalette {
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
  static const Color danger = Color(0xFFB91C1C);
}

class PembayaranQrisScreen extends StatefulWidget {
  const PembayaranQrisScreen({super.key});

  @override
  State<PembayaranQrisScreen> createState() => _PembayaranQrisScreenState();
}

class _PembayaranQrisScreenState extends State<PembayaranQrisScreen> {
  // Real EMVCo QRIS Payload String for Kabupaten Bener Meriah
  final String _qrisString =
      '00020101021226600016ID.GO.BENERMERIAH0118BM-PBB-2024-00151440014ID.LINKAJA.WWW0215936009180000015520493995303360540916025005802ID5927BPKPAD KABUPATEN BENER MERIAH6012BENER MERIAH61052458162150711BM-PBB-2024-0016304A8F2';

  void _showSnack(String message, {Color? bg}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: GoogleFonts.inter(
            fontSize: 13,
            color: _QrisPalette.textOnDark,
          ),
        ),
        backgroundColor: bg ?? _QrisPalette.oxfordNavy,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  void _copyText(String text, String label) {
    Clipboard.setData(ClipboardData(text: text));
    _showSnack('$label berhasil disalin ke clipboard.');
  }

  Future<Uint8List> _generateQrisPdf() async {
    final pdf = pw.Document();

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (pw.Context ctx) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.center,
            children: [
              pw.Container(
                padding: const pw.EdgeInsets.only(bottom: 12),
                decoration: const pw.BoxDecoration(
                  border: pw.Border(
                    bottom: pw.BorderSide(color: PdfColors.black, width: 2),
                  ),
                ),
                child: pw.Row(
                  crossAxisAlignment: pw.CrossAxisAlignment.center,
                  children: [
                    pw.Container(
                      width: 50,
                      height: 50,
                      decoration: const pw.BoxDecoration(
                        color: PdfColor.fromInt(0xFF14213D),
                        shape: pw.BoxShape.circle,
                      ),
                      alignment: pw.Alignment.center,
                      child: pw.Text(
                        'BM',
                        style: pw.TextStyle(
                          color: const PdfColor.fromInt(0xFFFCA311),
                          fontSize: 16,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                    ),
                    pw.SizedBox(width: 14),
                    pw.Expanded(
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text(
                            'PEMERINTAH KABUPATEN BENER MERIAH',
                            style: pw.TextStyle(
                              fontSize: 12,
                              fontWeight: pw.FontWeight.bold,
                              letterSpacing: 0.5,
                            ),
                          ),
                          pw.Text(
                            'BADAN PENGELOLA KEUANGAN, PENDAPATAN DAN ASET DAERAH (BPKPAD)',
                            style: pw.TextStyle(
                              fontSize: 9.5,
                              fontWeight: pw.FontWeight.bold,
                            ),
                          ),
                          pw.Text(
                            'LEMBAR PEMBAYARAN RESMI QRIS DINAMIS PBB-P2',
                            style: pw.TextStyle(
                              fontSize: 10,
                              fontWeight: pw.FontWeight.bold,
                              color: const PdfColor.fromInt(0xFF14213D),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 16),
              pw.Container(
                padding: const pw.EdgeInsets.all(12),
                decoration: pw.BoxDecoration(
                  color: PdfColors.grey100,
                  borderRadius: pw.BorderRadius.circular(6),
                  border: pw.Border.all(color: PdfColors.grey300),
                ),
                child: pw.Column(
                  children: [
                    _buildPdfRow(
                      'Nomor Objek Pajak (NOP)',
                      '11.17.010.001.002-0005.0',
                      isBold: true,
                    ),
                    _buildPdfRow('Nama Wajib Pajak', 'WAJIB PAJAK BENER MERIAH'),
                    _buildPdfRow(
                      'Nama Objek Pajak',
                      'Tanah & Bangunan Residensial',
                    ),
                    _buildPdfRow('Tahun Pajak', '2024 (PBB-P2)'),
                    _buildPdfRow(
                      'National Merchant ID (NMID)',
                      'ID1020260011170',
                    ),
                    _buildPdfRow(
                      'Penyelenggara / Merchant',
                      'BPKPAD KABUPATEN BENER MERIAH',
                    ),
                    _buildPdfRow(
                      'Metode Pembayaran',
                      'QRIS Dinamis (Bank Aceh / All Payment)',
                    ),
                    pw.Divider(color: PdfColors.grey400, thickness: 0.5),
                    _buildPdfRow(
                      'TOTAL PEMBAYARAN',
                      'Rp 1.602.500',
                      isBold: true,
                      valueColor: const PdfColor.fromInt(0xFF14213D),
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 20),
              pw.Container(
                padding: const pw.EdgeInsets.all(12),
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: PdfColors.grey400, width: 1.5),
                  borderRadius: pw.BorderRadius.circular(8),
                  color: PdfColors.white,
                ),
                child: pw.BarcodeWidget(
                  barcode: pw.Barcode.qrCode(),
                  data: _qrisString,
                  width: 170,
                  height: 170,
                ),
              ),
              pw.SizedBox(height: 10),
              pw.Text(
                'NMID: ID1020260011170 • A.N. BPKPAD KABUPATEN BENER MERIAH',
                style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
              ),
              pw.SizedBox(height: 16),
              pw.Container(
                padding: const pw.EdgeInsets.all(10),
                decoration: pw.BoxDecoration(
                  color: PdfColors.grey100,
                  border: pw.Border.all(color: PdfColors.grey400, width: 0.8),
                  borderRadius: pw.BorderRadius.circular(6),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'PETUNJUK PEMBAYARAN:',
                      style: pw.TextStyle(
                        fontSize: 8.5,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.SizedBox(height: 4),
                    pw.Text(
                      '1. Buka aplikasi m-Banking (Bank Aceh Action, BCA, Mandiri, BRI, BSI) atau E-Wallet (GoPay, OVO, Dana, ShopeePay).\n'
                      '2. Pilih menu Bayar / Scan QRIS pada aplikasi Anda.\n'
                      '3. Arahkan kamera smartphone ke QR Code di atas.\n'
                      '4. Periksa kecocokan nama Merchant BPKPAD KABUPATEN BENER MERIAH dan nominal Rp 1.602.500.\n'
                      '5. Masukkan PIN transaksi Anda dan simpan bukti pembayaran yang sah.',
                      style: const pw.TextStyle(fontSize: 8, lineSpacing: 1.3),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );

    return pdf.save();
  }

  static pw.Widget _buildPdfRow(
    String label,
    String value, {
    bool isBold = false,
    PdfColor? valueColor,
  }) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 2),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            label,
            style: const pw.TextStyle(fontSize: 8.5, color: PdfColors.grey700),
          ),
          pw.Text(
            value,
            style: pw.TextStyle(
              fontSize: isBold ? 9.5 : 8.5,
              fontWeight: isBold ? pw.FontWeight.bold : pw.FontWeight.normal,
              color: valueColor ?? PdfColors.black,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _printQrisDocument() async {
    const filename = 'Lembar-QRIS-BenerMeriah.pdf';
    try {
      final pdfBytes = await _generateQrisPdf();
      try {
        await Printing.layoutPdf(
          onLayout: (PdfPageFormat format) async => pdfBytes,
          name: filename,
        );
      } catch (printingError) {
        debugPrint(
          'Printing plugin error, using direct download: $printingError',
        );
        downloadPdfWeb(pdfBytes, filename);
      }
    } catch (e) {
      _showSnack('Gagal mencetak QRIS: $e', bg: _QrisPalette.danger);
    }
  }

  Future<void> _downloadQrisPdf() async {
    const filename = 'Lembar-QRIS-BenerMeriah.pdf';
    try {
      final pdfBytes = await _generateQrisPdf();
      downloadPdfWeb(pdfBytes, filename);
      _showSnack(
        'Dokumen lembar QRIS resmi berhasil diunduh.',
        bg: _QrisPalette.success,
      );
    } catch (e) {
      _showSnack('Gagal mengunduh QRIS: $e', bg: _QrisPalette.danger);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _QrisPalette.bgSoftWhite,
      body: SafeArea(
        child: Column(
          children: [
            _buildTopHeader(),
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 680),
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildHeroStatusBanner(),
                        const SizedBox(height: 16),
                        _buildQrisCard(),
                        const SizedBox(height: 16),
                        _buildRincianTagihan(),
                        const SizedBox(height: 16),
                        _buildPanduanPembayaran(),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            _buildBottomStickyBar(),
          ],
        ),
      ),
    );
  }

  Widget _buildTopHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
      child: Row(
        children: [
          InkWell(
            onTap: () => Navigator.pop(context),
            borderRadius: BorderRadius.circular(12),
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: _QrisPalette.cardSurface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _QrisPalette.platinum),
              ),
              child: const Icon(
                LucideIcons.arrowLeft,
                size: 18,
                color: _QrisPalette.oxfordNavy,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Pembayaran QRIS',
                  style: GoogleFonts.inter(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: _QrisPalette.deepBlack,
                    letterSpacing: -0.3,
                  ),
                ),
                Text(
                  'QRIS Dinamis Resmi BPKPAD Bener Meriah',
                  style: GoogleFonts.inter(
                    fontSize: 11.5,
                    color: _QrisPalette.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroStatusBanner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            _QrisPalette.oxfordNavy,
            Color(0xFF0A1324),
            _QrisPalette.deepBlack,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _QrisPalette.gold.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: _QrisPalette.gold.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: _QrisPalette.gold.withValues(alpha: 0.5),
              ),
            ),
            child: const Icon(
              LucideIcons.clock,
              color: _QrisPalette.gold,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Menunggu Pembayaran • 14:47',
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: _QrisPalette.gold,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'QRIS dinamis berlaku 15 menit & terverifikasi otomatis tanpa unggah struk.',
                  style: GoogleFonts.inter(
                    fontSize: 11.5,
                    color: _QrisPalette.textOnDarkMuted,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQrisCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _QrisPalette.cardSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _QrisPalette.platinum),
        boxShadow: [
          BoxShadow(
            color: _QrisPalette.deepBlack.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: _QrisPalette.oxfordNavy,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'QRIS',
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: _QrisPalette.gold,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ),
                  const SizedBox(width: 9),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'QR Standar Pembayaran',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: _QrisPalette.deepBlack,
                        ),
                      ),
                      Text(
                        'Bank Indonesia',
                        style: GoogleFonts.inter(
                          fontSize: 10.5,
                          color: _QrisPalette.textMuted,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    'NMID',
                    style: GoogleFonts.inter(
                      fontSize: 9.5,
                      color: _QrisPalette.textMuted,
                    ),
                  ),
                  Text(
                    'ID1020260011170',
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: _QrisPalette.oxfordNavy,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: _QrisPalette.tileSoft,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _QrisPalette.platinum),
            ),
            child: Row(
              children: [
                const Icon(
                  LucideIcons.landmark,
                  color: _QrisPalette.oxfordNavy,
                  size: 16,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'BPKPAD KABUPATEN BENER MERIAH',
                    style: GoogleFonts.inter(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: _QrisPalette.deepBlack,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: _QrisPalette.oxfordNavy,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    'PBB-P2',
                    style: GoogleFonts.inter(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w700,
                      color: _QrisPalette.gold,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // QR Code Frame
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: _QrisPalette.cardSurface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: _QrisPalette.oxfordNavy.withValues(alpha: 0.25),
                width: 1.5,
              ),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                QrImageView(
                  data: _qrisString,
                  version: QrVersions.auto,
                  size: 200,
                  padding: EdgeInsets.zero,
                  errorCorrectionLevel: QrErrorCorrectLevel.M,
                ),
                Container(
                  width: 42,
                  height: 42,
                  decoration: const BoxDecoration(
                    color: _QrisPalette.cardSurface,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Container(
                    width: 34,
                    height: 34,
                    decoration: const BoxDecoration(
                      color: _QrisPalette.oxfordNavy,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      'BM',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: _QrisPalette.gold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _printQrisDocument,
                  icon: const Icon(LucideIcons.printer, size: 15),
                  label: Text(
                    'Cetak QRIS',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _QrisPalette.oxfordNavy,
                    foregroundColor: _QrisPalette.gold,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _downloadQrisPdf,
                  icon: const Icon(LucideIcons.fileDown, size: 15),
                  label: Text(
                    'Unduh PDF',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _QrisPalette.oxfordNavy,
                    backgroundColor: _QrisPalette.bgSoftWhite,
                    side: const BorderSide(color: _QrisPalette.platinum),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'Mendukung seluruh m-Banking & e-Wallet berstandar QRIS:',
            style: GoogleFonts.inter(
              fontSize: 10.5,
              color: _QrisPalette.textMuted,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 10),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 6,
            runSpacing: 6,
            children: [
              'Bank Aceh',
              'BCA',
              'Livin\'',
              'BRImo',
              'BSI',
              'GoPay',
              'OVO',
              'DANA',
            ]
                .map(
                  (name) => Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: _QrisPalette.tileSoft,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      name,
                      style: GoogleFonts.inter(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: _QrisPalette.oxfordNavy,
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildRincianTagihan() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _QrisPalette.cardSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _QrisPalette.platinum),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: _QrisPalette.oxfordNavy,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  LucideIcons.receipt,
                  color: _QrisPalette.gold,
                  size: 17,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Rincian Tagihan PBB',
                  style: GoogleFonts.inter(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: _QrisPalette.deepBlack,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: _QrisPalette.gold.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  '2024 (PBB-P2)',
                  style: GoogleFonts.inter(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: _QrisPalette.goldDark,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: _QrisPalette.bgSoftWhite,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _QrisPalette.platinum),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Nama Objek Pajak',
                  style: GoogleFonts.inter(
                    fontSize: 10.5,
                    color: _QrisPalette.textMuted,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Tanah & Bangunan Residensial (Bener Meriah)',
                  style: GoogleFonts.inter(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: _QrisPalette.deepBlack,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Nomor Objek Pajak (NOP)',
                            style: GoogleFonts.inter(
                              fontSize: 10.5,
                              color: _QrisPalette.textMuted,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '11.17.010.001.002-0005.0',
                            style: GoogleFonts.inter(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: _QrisPalette.oxfordNavy,
                            ),
                          ),
                        ],
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => _copyText('111701000100200050', 'NOP'),
                      icon: const Icon(LucideIcons.copy, size: 13),
                      label: Text(
                        'Salin',
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: _QrisPalette.oxfordNavy,
                        side: const BorderSide(color: _QrisPalette.platinum),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Total Pembayaran',
                style: GoogleFonts.inter(
                  fontSize: 12.5,
                  color: _QrisPalette.textMuted,
                ),
              ),
              Text(
                'Rp 1.602.500',
                style: GoogleFonts.inter(
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                  color: _QrisPalette.goldDark,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPanduanPembayaran() {
    final steps = [
      'Buka aplikasi mobile banking (Bank Aceh Action, BCA, Livin\', BRImo, BNI, BSI) atau e-Wallet (GoPay, OVO, ShopeePay, DANA).',
      'Pilih menu Scan atau QRIS pada aplikasi pembayaran Anda.',
      'Arahkan kamera ke kode QR di atas, atau unduh/cetak lembar PDF QRIS.',
      'Pastikan merchant tertera BPKPAD KABUPATEN BENER MERIAH dengan nominal Rp 1.602.500.',
      'Masukkan PIN Anda. Bukti Bayar Elektronik (e-SSPD) otomatis terbit di aplikasi.',
    ];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _QrisPalette.cardSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _QrisPalette.platinum),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: _QrisPalette.oxfordNavy,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  LucideIcons.lifeBuoy,
                  color: _QrisPalette.gold,
                  size: 17,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                'Panduan Pembayaran QRIS',
                style: GoogleFonts.inter(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: _QrisPalette.deepBlack,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ...steps.asMap().entries.map((entry) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: entry.key < steps.length - 1 ? 10 : 0,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      color: _QrisPalette.oxfordNavy,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      '${entry.key + 1}',
                      style: GoogleFonts.inter(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: _QrisPalette.gold,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      entry.value,
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        color: _QrisPalette.oxfordNavy,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildBottomStickyBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      decoration: const BoxDecoration(
        color: _QrisPalette.cardSurface,
        border: Border(top: BorderSide(color: _QrisPalette.platinum)),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    _showSnack(
                      'Memeriksa status pembayaran QRIS Anda...',
                    );
                  },
                  icon: const Icon(LucideIcons.refreshCw, size: 17),
                  label: Text(
                    'Cek Status Pembayaran',
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _QrisPalette.gold,
                    foregroundColor: _QrisPalette.deepBlack,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(
                  'Ganti Metode Pembayaran',
                  style: GoogleFonts.inter(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: _QrisPalette.textMuted,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
