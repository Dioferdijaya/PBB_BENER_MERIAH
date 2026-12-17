import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pbb_mobile/screens/riwayat_screen.dart';
import 'package:pbb_mobile/services/midtrans_service.dart';
import 'package:pbb_mobile/services/pdf_web_helper.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:qr_flutter/qr_flutter.dart';

class _MidtransPalette {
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

class PembayaranMidtransScreen extends StatefulWidget {
  final MidtransSnapResult snapResult;
  final Map<String, dynamic>? objekPajak;
  final List<BulkTagihanItem>? bulkItems;

  const PembayaranMidtransScreen({
    super.key,
    required this.snapResult,
    this.objekPajak,
    this.bulkItems,
  });

  @override
  State<PembayaranMidtransScreen> createState() =>
      _PembayaranMidtransScreenState();
}

class _PembayaranMidtransScreenState extends State<PembayaranMidtransScreen> {
  final _currencyFmt =
      NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);

  bool _isChecking = false;
  bool _isSettling = false;
  bool _isPaid = false;
  bool _isUploadingProof = false;
  bool _isPendingVerification = false;

  int _selectedBankAcehTab = 0; // 0 = Action Mobile, 1 = ATM, 2 = Loket / Teller
  Timer? _countdownTimer;
  Duration _remaining = const Duration(hours: 23, minutes: 59, seconds: 48);

  // Bukti transfer Bank Aceh
  Uint8List? _buktiBytes;
  String? _buktiBase64;
  String? _buktiFileName;

  bool get _isQris => widget.snapResult.channelCode == 'qris';

  List<BulkTagihanItem> get _effectiveBulkItems {
    if (widget.bulkItems != null && widget.bulkItems!.isNotEmpty) {
      return widget.bulkItems!;
    }
    return widget.snapResult.bulkItems;
  }

  bool get _isBulk =>
      _effectiveBulkItems.length > 1 || widget.snapResult.isBulk;

  String get _primaryRawNop {
    final opNop = widget.objekPajak?['nop']?.toString();
    if (opNop != null && opNop.isNotEmpty) return opNop;
    if (_effectiveBulkItems.isNotEmpty) return _effectiveBulkItems.first.nop;
    return '111701000100100120';
  }

  String get _displayNopSummary {
    if (_isBulk) {
      final count = _effectiveBulkItems.isNotEmpty
          ? _effectiveBulkItems.length
          : widget.snapResult.tagihanIds.length;
      return 'Kolektif ($count Objek Pajak)';
    }
    return _formatNop(_primaryRawNop);
  }

  String get _vaBankAceh {
    if (_isBulk) {
      final orderDigits =
          widget.snapResult.orderId.replaceAll(RegExp(r'[^0-9]'), '');
      return '90117$orderDigits';
    }
    final rawNop = _primaryRawNop.replaceAll(RegExp(r'[^0-9]'), '');
    return '90117$rawNop';
  }

  String get _qrisString {
    final nop = _primaryRawNop.replaceAll(RegExp(r'[^0-9]'), '');
    final amount = widget.snapResult.grossAmount.toInt();
    final orderId = widget.snapResult.orderId;
    final amtStr = amount.toString();
    final amtTag = '54${amtStr.length.toString().padLeft(2, '0')}$amtStr';
    return '00020101021226600016ID.GO.BENERMERIAH0118$orderId'
        '51440014ID.LINKAJA.WWW0215936009180000015520493995303360'
        '$amtTag'
        '5802ID5927BPKPAD KABUPATEN BENER MERIAH6012BENER MERIAH610524582'
        '62250118NOP$nop'
        '6304A1B2';
  }

  Future<Uint8List> _generateQrisPdf() async {
    final pdf = pw.Document();
    final formattedNop = _displayNopSummary;
    final primaryOp = widget.objekPajak ??
        (_effectiveBulkItems.isNotEmpty
            ? _effectiveBulkItems.first.objekPajak
            : null);
    final wp = primaryOp?['wajib_pajak'] as Map<String, dynamic>? ?? {};
    final namaWp = wp['nama_lengkap']?.toString() ?? 'Wajib Pajak';
    final alamat = _isBulk
        ? _effectiveBulkItems.map((e) => _formatNop(e.nop)).join(', ')
        : (primaryOp?['alamat_objek']?.toString() ?? '-');
    final orderId = widget.snapResult.orderId;
    final amount = widget.snapResult.grossAmount.toInt();
    final qrisData = _qrisString;
    const navyPdf = PdfColor.fromInt(0xFF14213D);
    const goldPdf = PdfColor.fromInt(0xFFFCA311);
    const softGoldPdf = PdfColor.fromInt(0xFFFFF8EB);

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.center,
            children: [
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.center,
                children: [
                  pw.Text(
                    'PEMERINTAH KABUPATEN BENER MERIAH',
                    style: pw.TextStyle(
                      fontSize: 14,
                      fontWeight: pw.FontWeight.bold,
                      color: navyPdf,
                    ),
                  ),
                  pw.Text(
                    'BADAN PENGELOLAAN KEUANGAN, PENDAPATAN DAN ASET DAERAH',
                    style: pw.TextStyle(
                      fontSize: 11,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.Text(
                    'Kompleks Perkantoran Serule Kayu, Simpang Tiga Redelong • Kode Pos 24582',
                    style: const pw.TextStyle(
                      fontSize: 9,
                      color: PdfColors.grey700,
                    ),
                  ),
                ],
              ),
              pw.SizedBox(height: 8),
              pw.Divider(thickness: 1.5, color: navyPdf),
              pw.SizedBox(height: 8),
              pw.Container(
                padding:
                    const pw.EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                decoration: pw.BoxDecoration(
                  color: navyPdf,
                  borderRadius: pw.BorderRadius.circular(6),
                ),
                child: pw.Text(
                  'LEMBAR CETAK TAGIHAN QRIS STANDAR NASIONAL (PBB-P2)',
                  style: pw.TextStyle(
                    fontSize: 11.5,
                    fontWeight: pw.FontWeight.bold,
                    color: goldPdf,
                  ),
                ),
              ),
              pw.SizedBox(height: 14),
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
                      formattedNop,
                      isBold: true,
                    ),
                    _buildPdfRow('Nama Wajib Pajak', namaWp),
                    _buildPdfRow('Letak Objek Pajak', alamat),
                    _buildPdfRow('Order ID / Billing ID', orderId),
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
                      _currencyFmt.format(amount),
                      isBold: true,
                      valueColor: navyPdf,
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 20),
              pw.Container(
                padding: const pw.EdgeInsets.all(12),
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: navyPdf, width: 1.5),
                  borderRadius: pw.BorderRadius.circular(8),
                  color: PdfColors.white,
                ),
                child: pw.BarcodeWidget(
                  barcode: pw.Barcode.qrCode(),
                  data: qrisData,
                  width: 170,
                  height: 170,
                ),
              ),
              pw.SizedBox(height: 10),
              pw.Text(
                'NMID: ID1020260011170 • A.N. BPKPAD KABUPATEN BENER MERIAH',
                style: pw.TextStyle(
                  fontSize: 9,
                  fontWeight: pw.FontWeight.bold,
                  color: navyPdf,
                ),
              ),
              pw.SizedBox(height: 16),
              pw.Container(
                padding: const pw.EdgeInsets.all(10),
                decoration: pw.BoxDecoration(
                  color: softGoldPdf,
                  border: pw.Border.all(color: goldPdf, width: 0.8),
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
                        color: navyPdf,
                      ),
                    ),
                    pw.SizedBox(height: 4),
                    pw.Text(
                      '1. Buka aplikasi m-Banking (Bank Aceh Action, BCA, Mandiri, BRI, BSI) atau E-Wallet (GoPay, OVO, Dana, ShopeePay).\n'
                      '2. Pilih menu Bayar / Scan QRIS pada aplikasi Anda.\n'
                      '3. Arahkan kamera smartphone ke QR Code di atas.\n'
                      '4. Periksa kecocokan nama Merchant BPKPAD KABUPATEN BENER MERIAH dan nominal pembayaran.\n'
                      '5. Masukkan PIN transaksi Anda dan simpan bukti pembayaran yang sah.',
                      style: const pw.TextStyle(
                        fontSize: 8,
                        color: navyPdf,
                        lineSpacing: 1.3,
                      ),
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

  void _showSnack(String message, {Color? backgroundColor}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: GoogleFonts.inter(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: _MidtransPalette.textOnDark,
          ),
        ),
        backgroundColor: backgroundColor ?? _MidtransPalette.oxfordNavy,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Future<void> _printQrisDocument() async {
    final filename = 'Lembar-QRIS-${widget.snapResult.orderId}.pdf';
    try {
      final pdfBytes = await _generateQrisPdf();
      try {
        await Printing.layoutPdf(
          onLayout: (PdfPageFormat format) async => pdfBytes,
          name: filename,
        );
      } catch (e) {
        printPdfWeb(pdfBytes, filename);
      }
    } catch (e) {
      _showSnack(
        'Gagal mencetak QRIS: $e',
        backgroundColor: _MidtransPalette.danger,
      );
    }
  }

  Future<void> _downloadQrisPdf() async {
    final filename = 'Lembar-QRIS-${widget.snapResult.orderId}.pdf';
    try {
      final pdfBytes = await _generateQrisPdf();
      try {
        await Printing.sharePdf(bytes: pdfBytes, filename: filename);
      } catch (e) {
        downloadPdfWeb(pdfBytes, filename);
      }
      _showSnack(
        'Dokumen lembar QRIS resmi berhasil diunduh ($filename)',
        backgroundColor: _MidtransPalette.success,
      );
    } catch (e) {
      _showSnack(
        'Gagal mengunduh QRIS: $e',
        backgroundColor: _MidtransPalette.danger,
      );
    }
  }

  @override
  void initState() {
    super.initState();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && !_isPaid && _remaining.inSeconds > 0) {
        setState(() {
          _remaining = _remaining - const Duration(seconds: 1);
        });
      }
    });
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
  }

  String _formatDuration(Duration d) {
    final h = d.inHours.toString().padLeft(2, '0');
    final m = (d.inMinutes % 60).toString().padLeft(2, '0');
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$h:$m:$s';
  }

  String _formatNop(String nop) {
    final clean = nop.replaceAll(RegExp(r'[^0-9]'), '');
    if (clean.length != 18) return nop;
    return '${clean.substring(0, 2)}.${clean.substring(2, 4)}.${clean.substring(4, 7)}.'
        '${clean.substring(7, 10)}.${clean.substring(10, 13)}-${clean.substring(13, 17)}.${clean.substring(17)}';
  }

  void _copyText(String value, String label) {
    Clipboard.setData(ClipboardData(text: value));
    _showSnack('$label berhasil disalin ke clipboard.');
  }

  Future<void> _pickBuktiImage(ImageSource source) async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(source: source, imageQuality: 80);
      if (picked != null) {
        final bytes = await picked.readAsBytes();
        final ext = picked.name.contains('.')
            ? picked.name.split('.').last.toLowerCase()
            : 'jpg';
        final mime = ext == 'png' ? 'image/png' : 'image/jpeg';
        setState(() {
          _buktiBytes = bytes;
          _buktiFileName = picked.name;
          _buktiBase64 = 'data:$mime;base64,${base64Encode(bytes)}';
        });
        _showSnack('Bukti transfer berhasil dipilih: ${picked.name}');
      }
    } catch (e) {
      debugPrint('Error pick bukti image: $e');
    }
  }

  void _useSampleReceipt() {
    final orderId = widget.snapResult.orderId;
    final suffix = orderId.length >= 4
        ? orderId.substring(orderId.length - 4)
        : orderId;
    setState(() {
      _buktiBytes = null;
      _buktiFileName = 'struk_action_bank_aceh_$suffix.jpg';
      _buktiBase64 = 'SIMULASI_STRUK_BANK_ACEH_$orderId';
    });
    _showSnack('Struk simulasi Bank Aceh berhasil dipasang.');
  }

  Future<void> _handleKirimBukti() async {
    if (_buktiBase64 == null) {
      _showSnack(
        'Harap pilih foto struk / bukti transfer terlebih dahulu.',
        backgroundColor: _MidtransPalette.danger,
      );
      return;
    }

    setState(() => _isUploadingProof = true);
    final success = await MidtransService.instance.submitBankAcehTransferProof(
      orderId: widget.snapResult.orderId,
      tagihanId: widget.snapResult.tagihanId,
      tagihanIds: widget.snapResult.tagihanIds,
      bulkItems: _effectiveBulkItems,
      grossAmount: widget.snapResult.grossAmount,
      biayaAdmin: 0,
      objekPajak: widget.objekPajak,
      base64Proof: _buktiBase64!,
      fileName: _buktiFileName ?? 'struk_bank_aceh.jpg',
    );
    if (!mounted) return;
    setState(() => _isUploadingProof = false);

    if (success) {
      setState(() => _isPendingVerification = true);
    } else {
      _showSnack(
        'Gagal mengirim bukti pembayaran ke server.',
        backgroundColor: _MidtransPalette.danger,
      );
    }
  }

  Future<void> _handleCheckStatus() async {
    setState(() => _isChecking = true);
    final status = await MidtransService.instance
        .checkTransactionStatus(widget.snapResult.orderId);
    if (!mounted) return;
    setState(() => _isChecking = false);

    if (status == 'berhasil' || status == 'lunas') {
      setState(() => _isPaid = true);
      _showSnack(
        'Pembayaran telah terverifikasi LUNAS.',
        backgroundColor: _MidtransPalette.success,
      );
    } else if (status == 'menunggu_verifikasi') {
      setState(() => _isPendingVerification = true);
      _showSnack(
        'Bukti pembayaran Anda sedang menunggu verifikasi petugas BPKPAD.',
        backgroundColor: _MidtransPalette.goldDark,
      );
    } else {
      _showSnack('Status pembayaran saat ini: MENUNGGU PEMBAYARAN');
    }
  }

  Future<void> _handleSettleSandbox() async {
    setState(() => _isSettling = true);
    final success = await MidtransService.instance.settleSandboxPayment(
      orderId: widget.snapResult.orderId,
      tagihanId: widget.snapResult.tagihanId,
      tagihanIds: widget.snapResult.tagihanIds,
      bulkItems: _effectiveBulkItems,
      channelCode: widget.snapResult.channelCode,
      grossAmount: widget.snapResult.grossAmount,
      biayaAdmin: 0,
      objekPajak: widget.objekPajak,
    );
    if (!mounted) return;
    setState(() => _isSettling = false);

    if (success) {
      setState(() {
        _isPaid = true;
        _isPendingVerification = false;
      });
      _showSnack(
        'Pembayaran berhasil diselesaikan & tercatat lunas!',
        backgroundColor: _MidtransPalette.success,
      );
    } else {
      _showSnack(
        'Gagal memproses pembayaran sandbox.',
        backgroundColor: _MidtransPalette.danger,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = _isQris ? 'Pembayaran QRIS PBB-P2' : 'Pembayaran Bank Aceh';

    return Scaffold(
      backgroundColor: _MidtransPalette.bgSoftWhite,
      body: SafeArea(
        child: Column(
          children: [
            _buildTopBar(title),
            Expanded(
              child: _isPaid
                  ? _buildSuccessView()
                  : (_isPendingVerification
                      ? _buildPendingVerificationView()
                      : _buildPaymentView()),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar(String title) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: const BoxDecoration(
        color: _MidtransPalette.cardSurface,
        border: Border(
          bottom: BorderSide(color: _MidtransPalette.platinum, width: 1),
        ),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Row(
            children: [
              InkWell(
                onTap: () => Navigator.pop(context),
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: _MidtransPalette.tileSoft,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: _MidtransPalette.platinum),
                  ),
                  child: const Icon(
                    LucideIcons.arrowLeft,
                    color: _MidtransPalette.oxfordNavy,
                    size: 18,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: GoogleFonts.inter(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: _MidtransPalette.deepBlack,
                      ),
                    ),
                    Text(
                      'BPKPAD Kabupaten Bener Meriah',
                      style: GoogleFonts.inter(
                        fontSize: 11.5,
                        color: _MidtransPalette.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: _MidtransPalette.oxfordNavy,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  'SANDBOX',
                  style: GoogleFonts.inter(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: _MidtransPalette.gold,
                    letterSpacing: 0.4,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPaymentView() {
    final res = widget.snapResult;
    final formattedTotal = _currencyFmt.format(res.grossAmount.toInt());
    final rawNop = _primaryRawNop;
    final formattedNop = _displayNopSummary;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Dark Hero Summary Card ──
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      _MidtransPalette.oxfordNavy,
                      _MidtransPalette.deepBlack,
                    ],
                  ),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color:
                          _MidtransPalette.deepBlack.withValues(alpha: 0.14),
                      blurRadius: 18,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      alignment: WrapAlignment.spaceBetween,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color:
                                _MidtransPalette.gold.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color:
                                  _MidtransPalette.gold.withValues(alpha: 0.4),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                LucideIcons.clock,
                                size: 13,
                                color: _MidtransPalette.gold,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'Sisa ${_formatDuration(_remaining)}',
                                style: GoogleFonts.jetBrainsMono(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: _MidtransPalette.gold,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: _MidtransPalette.textOnDark
                                .withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            _isQris
                                ? 'QRIS Dinamis PBB-P2'
                                : 'Bank Aceh Syariah (Kasda)',
                            style: GoogleFonts.inter(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: _MidtransPalette.textOnDark,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Text(
                      'Total Tagihan Pembayaran',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        color: _MidtransPalette.textOnDarkMuted,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      formattedTotal,
                      style: GoogleFonts.inter(
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        color: _MidtransPalette.gold,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 16),

                    // NOP / Kolektif Box
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: _MidtransPalette.textOnDark
                            .withValues(alpha: 0.06),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: _MidtransPalette.textOnDark
                              .withValues(alpha: 0.1),
                        ),
                      ),
                      child: _isBulk
                          ? Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Objek Pajak Kolektif (${_effectiveBulkItems.length} NOP)',
                                  style: GoogleFonts.inter(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: _MidtransPalette.textOnDarkMuted,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                ..._effectiveBulkItems.map(
                                  (item) => Padding(
                                    padding: const EdgeInsets.only(bottom: 5),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Expanded(
                                          child: Text(
                                            _formatNop(item.nop),
                                            style: GoogleFonts.jetBrainsMono(
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w600,
                                              color:
                                                  _MidtransPalette.textOnDark,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          _currencyFmt.format(
                                            item.totalNominal.toInt(),
                                          ),
                                          style: GoogleFonts.inter(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w600,
                                            color: _MidtransPalette.gold,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            )
                          : Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Nomor Objek Pajak (NOP)',
                                        style: GoogleFonts.inter(
                                          fontSize: 11,
                                          color:
                                              _MidtransPalette.textOnDarkMuted,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        formattedNop,
                                        style: GoogleFonts.jetBrainsMono(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w600,
                                          color: _MidtransPalette.textOnDark,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                ),
                                InkWell(
                                  onTap: () => _copyText(rawNop, 'NOP'),
                                  borderRadius: BorderRadius.circular(8),
                                  child: Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: _MidtransPalette.gold
                                          .withValues(alpha: 0.16),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: const Icon(
                                      LucideIcons.copy,
                                      size: 14,
                                      color: _MidtransPalette.gold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                    ),
                    const SizedBox(height: 8),

                    // Order ID Box
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: _MidtransPalette.textOnDark
                            .withValues(alpha: 0.06),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: _MidtransPalette.textOnDark
                              .withValues(alpha: 0.1),
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Order ID Transaksi',
                                  style: GoogleFonts.inter(
                                    fontSize: 11,
                                    color: _MidtransPalette.textOnDarkMuted,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  res.orderId,
                                  style: GoogleFonts.jetBrainsMono(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    color: _MidtransPalette.textOnDark,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                          InkWell(
                            onTap: () => _copyText(res.orderId, 'Order ID'),
                            borderRadius: BorderRadius.circular(8),
                            child: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: _MidtransPalette.gold
                                    .withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(
                                LucideIcons.copy,
                                size: 14,
                                color: _MidtransPalette.gold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // ── Payment Method Card ──
              if (_isQris) _buildQrisSection() else _buildBankAcehSection(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildQrisSection() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _MidtransPalette.cardSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _MidtransPalette.platinum),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: _MidtransPalette.oxfordNavy,
                      borderRadius: BorderRadius.circular(7),
                    ),
                    child: Text(
                      'QRIS',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: _MidtransPalette.gold,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Standar Pembayaran Nasional',
                    style: GoogleFonts.inter(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: _MidtransPalette.deepBlack,
                    ),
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
                      color: _MidtransPalette.textMuted,
                    ),
                  ),
                  Text(
                    'ID1020260011170',
                    style: GoogleFonts.jetBrainsMono(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: _MidtransPalette.oxfordNavy,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),

          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: _MidtransPalette.tileSoft,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _MidtransPalette.platinum),
            ),
            child: Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: _MidtransPalette.oxfordNavy,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: const Icon(
                    LucideIcons.landmark,
                    color: _MidtransPalette.gold,
                    size: 16,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'BPKPAD KABUPATEN BENER MERIAH',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: _MidtransPalette.deepBlack,
                    ),
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: _MidtransPalette.gold.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    'PBB-P2',
                    style: GoogleFonts.inter(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: _MidtransPalette.goldDark,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: _MidtransPalette.cardSurface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: _MidtransPalette.oxfordNavy, width: 1.5),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                QrImageView(
                  data: _qrisString,
                  version: QrVersions.auto,
                  size: 190,
                  padding: EdgeInsets.zero,
                  errorCorrectionLevel: QrErrorCorrectLevel.M,
                ),
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: _MidtransPalette.cardSurface,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color:
                            _MidtransPalette.deepBlack.withValues(alpha: 0.15),
                        blurRadius: 6,
                      ),
                    ],
                  ),
                  alignment: Alignment.center,
                  child: Container(
                    width: 32,
                    height: 32,
                    decoration: const BoxDecoration(
                      color: _MidtransPalette.oxfordNavy,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      'BM',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: _MidtransPalette.gold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Scan dengan Action Bank Aceh, BCA, Livin, BRImo, atau E-Wallet',
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              fontSize: 11.5,
              color: _MidtransPalette.textMuted,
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
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _MidtransPalette.oxfordNavy,
                    foregroundColor: _MidtransPalette.textOnDark,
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
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _MidtransPalette.oxfordNavy,
                    side: const BorderSide(color: _MidtransPalette.platinum),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton.icon(
              onPressed: _isSettling ? null : _handleSettleSandbox,
              icon: _isSettling
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: _MidtransPalette.deepBlack,
                      ),
                    )
                  : const Icon(LucideIcons.circleCheck, size: 17),
              label: Text(
                _isSettling
                    ? 'Memproses Pelunasan...'
                    : 'Selesaikan Pembayaran QRIS (Instan)',
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: _MidtransPalette.gold,
                foregroundColor: _MidtransPalette.deepBlack,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(13),
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),

          SizedBox(
            width: double.infinity,
            height: 46,
            child: OutlinedButton.icon(
              onPressed: _isChecking ? null : _handleCheckStatus,
              icon: _isChecking
                  ? const SizedBox(
                      width: 15,
                      height: 15,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: _MidtransPalette.oxfordNavy,
                      ),
                    )
                  : const Icon(LucideIcons.refreshCw, size: 15),
              label: Text(
                _isChecking
                    ? 'Memeriksa Mutasi...'
                    : 'Cek Status Pembayaran (Real-Time)',
                style: GoogleFonts.inter(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: _MidtransPalette.oxfordNavy,
                side: const BorderSide(color: _MidtransPalette.platinum),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(13),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBankAcehSection() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _MidtransPalette.cardSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _MidtransPalette.platinum),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _buildIconBadge(LucideIcons.landmark),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Bank Aceh Syariah',
                      style: GoogleFonts.inter(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: _MidtransPalette.deepBlack,
                      ),
                    ),
                    Text(
                      'Rekening Kasda Pemkab Bener Meriah',
                      style: GoogleFonts.inter(
                        fontSize: 11.5,
                        color: _MidtransPalette.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: _MidtransPalette.gold.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  'Kasda',
                  style: GoogleFonts.inter(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: _MidtransPalette.goldDark,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // VA Number Box
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: _MidtransPalette.tileSoft,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: _MidtransPalette.platinum),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Text(
                        'Virtual Account / Rekening Kasda',
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          color: _MidtransPalette.textMuted,
                        ),
                      ),
                    ),
                    Text(
                      'Kode Bank: 116',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: _MidtransPalette.oxfordNavy,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        _vaBankAceh,
                        style: GoogleFonts.jetBrainsMono(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: _MidtransPalette.deepBlack,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    InkWell(
                      onTap: () =>
                          _copyText(_vaBankAceh, 'Nomor VA Bank Aceh'),
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: _MidtransPalette.gold,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              LucideIcons.copy,
                              size: 13,
                              color: _MidtransPalette.deepBlack,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              'Salin',
                              style: GoogleFonts.inter(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: _MidtransPalette.deepBlack,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Penerima: BPKPAD KABUPATEN BENER MERIAH',
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: _MidtransPalette.oxfordNavy,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Tabs Panduan
          Row(
            children: [
              _buildTabButton(0, 'Action Mobile'),
              const SizedBox(width: 8),
              _buildTabButton(1, 'ATM Bank Aceh'),
              const SizedBox(width: 8),
              _buildTabButton(2, 'Loket Kasda'),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: _MidtransPalette.tileSoft,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: _MidtransPalette.platinum),
            ),
            child: _buildBankAcehTabContent(),
          ),
          const SizedBox(height: 20),

          // Upload Bukti Pembayaran
          Row(
            children: [
              _buildIconBadge(LucideIcons.fileCheck2),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Upload Bukti Pembayaran',
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: _MidtransPalette.deepBlack,
                      ),
                    ),
                    Text(
                      'Foto struk ATM atau screenshot transfer Action Mobile',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        color: _MidtransPalette.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          if (_buktiBase64 == null)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: _MidtransPalette.tileSoft,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: _MidtransPalette.platinum, width: 1.2),
              ),
              child: Column(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: const BoxDecoration(
                      color: _MidtransPalette.oxfordNavy,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      LucideIcons.camera,
                      size: 20,
                      color: _MidtransPalette.gold,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Belum ada bukti transfer yang dipilih',
                    style: GoogleFonts.inter(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: _MidtransPalette.deepBlack,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Format JPG, PNG maksimal 5 MB',
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      color: _MidtransPalette.textMuted,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _pickBuktiImage(ImageSource.gallery),
                          icon: const Icon(LucideIcons.image, size: 14),
                          label: Text(
                            'Pilih Galeri',
                            style: GoogleFonts.inter(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: _MidtransPalette.oxfordNavy,
                            backgroundColor: _MidtransPalette.cardSurface,
                            side: const BorderSide(
                              color: _MidtransPalette.platinum,
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 11),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(11),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _pickBuktiImage(ImageSource.camera),
                          icon: const Icon(LucideIcons.camera, size: 14),
                          label: Text(
                            'Foto Kamera',
                            style: GoogleFonts.inter(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: _MidtransPalette.oxfordNavy,
                            backgroundColor: _MidtransPalette.cardSurface,
                            side: const BorderSide(
                              color: _MidtransPalette.platinum,
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 11),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(11),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  InkWell(
                    onTap: _useSampleReceipt,
                    borderRadius: BorderRadius.circular(8),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            LucideIcons.sparkles,
                            size: 13,
                            color: _MidtransPalette.goldDark,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            'Gunakan Struk Simulasi (Mode Pengujian Cepat)',
                            style: GoogleFonts.inter(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: _MidtransPalette.goldDark,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            )
          else
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _MidtransPalette.successSurface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: _MidtransPalette.success.withValues(alpha: 0.4),
                  width: 1.2,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(5),
                        decoration: const BoxDecoration(
                          color: _MidtransPalette.success,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          LucideIcons.check,
                          size: 12,
                          color: _MidtransPalette.textOnDark,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _buktiFileName ?? 'struk_transfer.jpg',
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: _MidtransPalette.deepBlack,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      IconButton(
                        onPressed: () {
                          setState(() {
                            _buktiBytes = null;
                            _buktiBase64 = null;
                            _buktiFileName = null;
                          });
                        },
                        icon: const Icon(
                          LucideIcons.trash2,
                          size: 16,
                          color: _MidtransPalette.danger,
                        ),
                        tooltip: 'Hapus Bukti',
                      ),
                    ],
                  ),
                  if (_buktiBytes != null) ...[
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.memory(
                        _buktiBytes!,
                        height: 150,
                        width: double.infinity,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ] else ...[
                    const SizedBox(height: 8),
                    Container(
                      height: 54,
                      width: double.infinity,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: _MidtransPalette.cardSurface,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: _MidtransPalette.platinum),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            LucideIcons.fileText,
                            size: 16,
                            color: _MidtransPalette.oxfordNavy,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Berkas Struk Transaksi Digital Siap Dikirim',
                            style: GoogleFonts.inter(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: _MidtransPalette.deepBlack,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          const SizedBox(height: 18),

          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton.icon(
              onPressed: _isUploadingProof ? null : _handleKirimBukti,
              icon: _isUploadingProof
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: _MidtransPalette.deepBlack,
                      ),
                    )
                  : const Icon(LucideIcons.send, size: 16),
              label: Text(
                _isUploadingProof
                    ? 'Mengirim Bukti Bayar...'
                    : 'Kirim Bukti Pembayaran untuk Verifikasi',
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: _MidtransPalette.gold,
                foregroundColor: _MidtransPalette.deepBlack,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(13),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Opsi Cepat Demo Sidang
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: _MidtransPalette.tileSoft,
              borderRadius: BorderRadius.circular(13),
              border: Border.all(color: _MidtransPalette.platinum),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Mode Pengujian Cepat (Sidang)',
                        style: GoogleFonts.inter(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: _MidtransPalette.deepBlack,
                        ),
                      ),
                      Text(
                        'Simulasikan pelunasan instan tanpa menunggu petugas kasda.',
                        style: GoogleFonts.inter(
                          fontSize: 10.5,
                          color: _MidtransPalette.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                InkWell(
                  onTap: _isSettling ? null : _handleSettleSandbox,
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: _MidtransPalette.oxfordNavy,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      'Lunas Cepat',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: _MidtransPalette.gold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabButton(int index, String title) {
    final bool active = _selectedBankAcehTab == index;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _selectedBankAcehTab = index),
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 9),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active
                ? _MidtransPalette.oxfordNavy
                : _MidtransPalette.tileSoft,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: active
                  ? _MidtransPalette.oxfordNavy
                  : _MidtransPalette.platinum,
            ),
          ),
          child: Text(
            title,
            style: GoogleFonts.inter(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: active
                  ? _MidtransPalette.gold
                  : _MidtransPalette.oxfordNavy,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ),
    );
  }

  Widget _buildBankAcehTabContent() {
    switch (_selectedBankAcehTab) {
      case 0:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildStepItem(
              '1',
              'Buka aplikasi Action Mobile Banking Bank Aceh di smartphone Anda.',
            ),
            const SizedBox(height: 8),
            _buildStepItem(
              '2',
              'Pilih menu Pembayaran > Pajak Daerah / PBB-P2.',
            ),
            const SizedBox(height: 8),
            _buildStepItem(
              '3',
              'Pilih Kabupaten Bener Meriah dan masukkan Nomor VA / NOP di atas.',
            ),
            const SizedBox(height: 8),
            _buildStepItem(
              '4',
              'Simpan bukti transfer / struk digital, lalu lampirkan pada form upload di bawah.',
            ),
          ],
        );
      case 1:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildStepItem(
              '1',
              'Masukkan Kartu ATM dan PIN Bank Aceh Anda.',
            ),
            const SizedBox(height: 8),
            _buildStepItem(
              '2',
              'Pilih menu Transaksi Lainnya > Pembayaran > Pajak Daerah.',
            ),
            const SizedBox(height: 8),
            _buildStepItem(
              '3',
              'Masukkan Kode Bayar / Nomor Virtual Account di atas.',
            ),
            const SizedBox(height: 8),
            _buildStepItem(
              '4',
              'Ambil foto fisik struk ATM Anda, lalu lampirkan pada form upload di bawah.',
            ),
          ],
        );
      case 2:
      default:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildStepItem(
              '1',
              'Kunjungi Kantor Cabang Bank Aceh Syariah atau Loket BPKPAD Bener Meriah.',
            ),
            const SizedBox(height: 8),
            _buildStepItem(
              '2',
              'Tunjukkan Nomor Objek Pajak (NOP) atau Kode Bayar VA kepada petugas teller.',
            ),
            const SizedBox(height: 8),
            _buildStepItem(
              '3',
              'Serahkan pembayaran dan terima Bukti Surat Setoran Pajak Daerah (SSPD).',
            ),
          ],
        );
    }
  }

  Widget _buildStepItem(String number, String text) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 20,
          height: 20,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            color: _MidtransPalette.oxfordNavy,
            shape: BoxShape.circle,
          ),
          child: Text(
            number,
            style: GoogleFonts.inter(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: _MidtransPalette.gold,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: GoogleFonts.inter(
              fontSize: 11.5,
              color: _MidtransPalette.deepBlack,
              height: 1.45,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPendingVerificationView() {
    final res = widget.snapResult;
    final formattedTotal = _currencyFmt.format(res.grossAmount.toInt());
    final tglSekarang = DateFormat('dd MMM yyyy, HH:mm').format(DateTime.now());
    final formattedNop = _displayNopSummary;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      _MidtransPalette.oxfordNavy,
                      _MidtransPalette.deepBlack,
                    ],
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: _MidtransPalette.gold.withValues(alpha: 0.16),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: _MidtransPalette.gold.withValues(alpha: 0.5),
                        ),
                      ),
                      child: const Icon(
                        LucideIcons.clock,
                        size: 26,
                        color: _MidtransPalette.gold,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: _MidtransPalette.gold.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        'MENUNGGU VERIFIKASI PETUGAS',
                        style: GoogleFonts.inter(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: _MidtransPalette.gold,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      formattedTotal,
                      style: GoogleFonts.inter(
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        color: _MidtransPalette.textOnDark,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Bukti transfer Bank Aceh berhasil dikirim. Petugas kasda BPKPAD Kab. Bener Meriah akan memeriksa mutasi rekening Anda.',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        color: _MidtransPalette.textOnDarkMuted,
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: _MidtransPalette.cardSurface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: _MidtransPalette.platinum),
                ),
                child: Column(
                  children: [
                    _buildSuccessRow('Order ID', res.orderId),
                    const SizedBox(height: 10),
                    _buildSuccessRow('NOP', formattedNop),
                    const SizedBox(height: 10),
                    _buildSuccessRow('Metode', 'Bank Aceh Syariah'),
                    const SizedBox(height: 10),
                    _buildSuccessRow(
                      'Nama Berkas',
                      _buktiFileName ?? 'struk_transfer.jpg',
                    ),
                    const SizedBox(height: 10),
                    _buildSuccessRow('Waktu Kirim', '$tglSekarang WIB'),
                    const SizedBox(height: 10),
                    _buildSuccessRow('Status', 'Menunggu Persetujuan Admin'),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      height: 46,
                      child: ElevatedButton.icon(
                        onPressed: () {
                          Navigator.pushReplacement(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const RiwayatScreen(),
                            ),
                          );
                        },
                        icon: const Icon(LucideIcons.receipt, size: 16),
                        label: Text(
                          'Lihat Status di Riwayat Transaksi',
                          style: GoogleFonts.inter(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _MidtransPalette.gold,
                          foregroundColor: _MidtransPalette.deepBlack,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      height: 46,
                      child: OutlinedButton(
                        onPressed: () {
                          Navigator.pushNamedAndRemoveUntil(
                            context,
                            '/dashboard',
                            (route) => false,
                          );
                        },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: _MidtransPalette.oxfordNavy,
                          side: const BorderSide(
                            color: _MidtransPalette.platinum,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Text(
                          'Kembali ke Beranda',
                          style: GoogleFonts.inter(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    InkWell(
                      onTap: _isSettling ? null : _handleSettleSandbox,
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 11,
                        ),
                        decoration: BoxDecoration(
                          color: _MidtransPalette.oxfordNavy,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              LucideIcons.sparkles,
                              size: 14,
                              color: _MidtransPalette.gold,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'Simulasi Persetujuan Langsung (Mode Sidang)',
                              style: GoogleFonts.inter(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: _MidtransPalette.gold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSuccessView() {
    final res = widget.snapResult;
    final formattedTotal = _currencyFmt.format(res.grossAmount.toInt());
    final tglSekarang = DateFormat('dd MMM yyyy, HH:mm').format(DateTime.now());
    final formattedNop = _displayNopSummary;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      _MidtransPalette.oxfordNavy,
                      _MidtransPalette.deepBlack,
                    ],
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  children: [
                    Container(
                      width: 58,
                      height: 58,
                      decoration: BoxDecoration(
                        color: _MidtransPalette.success.withValues(alpha: 0.2),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: _MidtransPalette.gold.withValues(alpha: 0.6),
                        ),
                      ),
                      child: const Icon(
                        LucideIcons.circleCheck,
                        size: 28,
                        color: _MidtransPalette.gold,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: _MidtransPalette.successSurface,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        'PEMBAYARAN LUNAS (BPKPAD)',
                        style: GoogleFonts.inter(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: _MidtransPalette.success,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      formattedTotal,
                      style: GoogleFonts.inter(
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        color: _MidtransPalette.gold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Pajak Bumi & Bangunan (PBB-P2) telah berhasil diverifikasi lunas & sah di kas daerah Kab. Bener Meriah.',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        color: _MidtransPalette.textOnDarkMuted,
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: _MidtransPalette.cardSurface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: _MidtransPalette.platinum),
                ),
                child: Column(
                  children: [
                    _buildSuccessRow('Order ID', res.orderId),
                    const SizedBox(height: 10),
                    _buildSuccessRow('NOP', formattedNop),
                    const SizedBox(height: 10),
                    _buildSuccessRow(
                      'Metode',
                      _isQris ? 'QRIS Dinamis PBB-P2' : 'Bank Aceh Syariah',
                    ),
                    const SizedBox(height: 10),
                    _buildSuccessRow('Waktu Lunas', '$tglSekarang WIB'),
                    const SizedBox(height: 10),
                    _buildSuccessRow('Status', 'Lunas & Sah BPKPAD'),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      height: 46,
                      child: ElevatedButton.icon(
                        onPressed: () {
                          Navigator.pushReplacement(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const RiwayatScreen(),
                            ),
                          );
                        },
                        icon: const Icon(LucideIcons.receipt, size: 16),
                        label: Text(
                          'Lihat Riwayat & Bukti Pembayaran',
                          style: GoogleFonts.inter(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _MidtransPalette.gold,
                          foregroundColor: _MidtransPalette.deepBlack,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      height: 46,
                      child: OutlinedButton(
                        onPressed: () {
                          Navigator.pushNamedAndRemoveUntil(
                            context,
                            '/dashboard',
                            (route) => false,
                          );
                        },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: _MidtransPalette.oxfordNavy,
                          side: const BorderSide(
                            color: _MidtransPalette.platinum,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Text(
                          'Kembali ke Beranda',
                          style: GoogleFonts.inter(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSuccessRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 12,
            color: _MidtransPalette.textMuted,
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: GoogleFonts.inter(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: _MidtransPalette.deepBlack,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  Widget _buildIconBadge(IconData icon) {
    return Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        color: _MidtransPalette.oxfordNavy,
        borderRadius: BorderRadius.circular(11),
      ),
      child: Icon(icon, size: 18, color: _MidtransPalette.gold),
    );
  }
}
