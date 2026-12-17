import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pbb_mobile/screens/pembayaran_midtrans_screen.dart';
import 'package:pbb_mobile/services/midtrans_service.dart';

class _MetodePalette {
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
}

class MetodePembayaranScreen extends StatefulWidget {
  final Map<String, dynamic>? objekPajak;
  final Map<String, dynamic>? tagihan;
  final List<BulkTagihanItem>? bulkItems;
  final double? totalNominal;

  const MetodePembayaranScreen({
    super.key,
    this.objekPajak,
    this.tagihan,
    this.bulkItems,
    this.totalNominal,
  });

  @override
  State<MetodePembayaranScreen> createState() => _MetodePembayaranScreenState();
}

class _MetodePembayaranScreenState extends State<MetodePembayaranScreen> {
  // 0 = QRIS, 1 = Bank Aceh Syariah
  int _selectedMethod = 0;
  bool _isProcessing = false;

  bool get _isBulk => widget.bulkItems != null && widget.bulkItems!.length > 1;

  double get _pokokPajak {
    if (widget.bulkItems != null && widget.bulkItems!.isNotEmpty) {
      return widget.bulkItems!.fold<double>(
        0,
        (sum, item) => sum + item.pokokPajak,
      );
    }
    if (widget.tagihan != null) {
      return (num.tryParse(widget.tagihan!['pokok_pajak']?.toString() ?? '0') ??
              0)
          .toDouble();
    }
    if (widget.totalNominal != null) {
      return widget.totalNominal!;
    }
    return 468000;
  }

  double get _dendaPajak {
    if (widget.bulkItems != null && widget.bulkItems!.isNotEmpty) {
      return widget.bulkItems!.fold<double>(0, (sum, item) => sum + item.denda);
    }
    if (widget.tagihan != null) {
      return (num.tryParse(widget.tagihan!['denda']?.toString() ?? '0') ?? 0)
          .toDouble();
    }
    return 0;
  }

  double get _biayaAdmin => 0;

  String get _channelCode => _selectedMethod == 1 ? 'bank_aceh' : 'qris';

  String get _channelLabel => _selectedMethod == 1
      ? 'Bank Aceh Syariah (Kasda)'
      : 'QRIS Dinamis PBB-P2';

  String _formatNop(String nop) {
    final clean = nop.replaceAll(RegExp(r'[^0-9]'), '');
    if (clean.length != 18) return nop;
    return '${clean.substring(0, 2)}.${clean.substring(2, 4)}.${clean.substring(4, 7)}.'
        '${clean.substring(7, 10)}.${clean.substring(10, 13)}-${clean.substring(13, 17)}.${clean.substring(17)}';
  }

  void _copyNop(String rawNop) {
    Clipboard.setData(ClipboardData(text: rawNop));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'NOP berhasil disalin.',
          style: GoogleFonts.inter(
            fontSize: 13,
            color: _MetodePalette.textOnDark,
          ),
        ),
        backgroundColor: _MetodePalette.oxfordNavy,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _MetodePalette.bgSoftWhite,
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
                        _buildHeroSummaryCard(),
                        const SizedBox(height: 16),
                        _buildRincianTagihanCard(),
                        const SizedBox(height: 22),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Pilih Saluran Pembayaran',
                              style: GoogleFonts.inter(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w700,
                                color: _MetodePalette.deepBlack,
                              ),
                            ),
                            Text(
                              'Bebas biaya admin',
                              style: GoogleFonts.inter(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: _MetodePalette.goldDark,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        _buildMetodeOptions(),
                        const SizedBox(height: 18),
                        _buildSecurityBanner(),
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
                color: _MetodePalette.cardSurface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _MetodePalette.platinum),
              ),
              child: const Icon(
                LucideIcons.arrowLeft,
                size: 18,
                color: _MetodePalette.oxfordNavy,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Metode Pembayaran',
                  style: GoogleFonts.inter(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: _MetodePalette.deepBlack,
                    letterSpacing: -0.3,
                  ),
                ),
                Text(
                  'Kas Umum Daerah BPKPAD Bener Meriah',
                  style: GoogleFonts.inter(
                    fontSize: 11.5,
                    color: _MetodePalette.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroSummaryCard() {
    final currencyFmt = NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    );
    final totalBayar = _pokokPajak + _dendaPajak + _biayaAdmin;
    final tahunPajak = widget.tagihan?['tahun_pajak']?.toString() ??
        DateTime.now().year.toString();
    final jenis = _isBulk
        ? '${widget.bulkItems!.length} NOP SEKALIGUS'
        : (widget.objekPajak?['jenis_bangunan'] ?? 'PBB-P2')
            .toString()
            .toUpperCase();
    final alamat = _isBulk
        ? 'Pembayaran Kolektif (${widget.bulkItems!.length} Objek Pajak)'
        : (widget.objekPajak?['alamat_objek'] ?? 'Objek Pajak Terdaftar')
            .toString();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            _MetodePalette.oxfordNavy,
            Color(0xFF0A1324),
            _MetodePalette.deepBlack,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _MetodePalette.gold.withValues(alpha: 0.3)),
        boxShadow: [
          BoxShadow(
            color: _MetodePalette.deepBlack.withValues(alpha: 0.14),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: _MetodePalette.gold.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: _MetodePalette.gold.withValues(alpha: 0.45),
                  ),
                ),
                child: Text(
                  'PBB-P2 $tahunPajak • $jenis',
                  style: GoogleFonts.inter(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: _MetodePalette.gold,
                    letterSpacing: 0.4,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: _MetodePalette.textOnDark.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      LucideIcons.clock,
                      size: 12,
                      color: _MetodePalette.gold,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      '23:59:44',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: _MetodePalette.textOnDark,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            'TOTAL TAGIHAN PEMBAYARAN',
            style: GoogleFonts.inter(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: _MetodePalette.textOnDarkMuted,
              letterSpacing: 0.7,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            currencyFmt.format(totalBayar.toInt()),
            style: GoogleFonts.inter(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              color: _MetodePalette.gold,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            alamat,
            style: GoogleFonts.inter(
              fontSize: 12.5,
              color: _MetodePalette.textOnDarkMuted,
              height: 1.35,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildRincianTagihanCard() {
    final currencyFmt = NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    );
    final nopRaw = widget.objekPajak?['nop']?.toString() ??
        (widget.bulkItems != null && widget.bulkItems!.isNotEmpty
            ? widget.bulkItems!.first.nop
            : '111701000100100120');
    final nopFormatted = _formatNop(nopRaw);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _MetodePalette.cardSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _MetodePalette.platinum),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_isBulk) ...[
            Text(
              'Rincian NOP yang Dibayar (${widget.bulkItems!.length} Objek)',
              style: GoogleFonts.inter(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: _MetodePalette.oxfordNavy,
              ),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _MetodePalette.bgSoftWhite,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _MetodePalette.platinum),
              ),
              child: Column(
                children: widget.bulkItems!.asMap().entries.map((entry) {
                  final idx = entry.key;
                  final item = entry.value;
                  return Padding(
                    padding: EdgeInsets.only(
                      bottom: idx < widget.bulkItems!.length - 1 ? 10 : 0,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _formatNop(item.nop),
                                style: GoogleFonts.inter(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: _MetodePalette.deepBlack,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                item.alamat,
                                style: GoogleFonts.inter(
                                  fontSize: 10.5,
                                  color: _MetodePalette.textMuted,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          currencyFmt.format(item.totalNominal.toInt()),
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: _MetodePalette.goldDark,
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),
          ] else ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: _MetodePalette.tileSoft,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _MetodePalette.platinum),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Nomor Objek Pajak (NOP)',
                          style: GoogleFonts.inter(
                            fontSize: 10.5,
                            color: _MetodePalette.textMuted,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          nopFormatted,
                          style: GoogleFonts.inter(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: _MetodePalette.deepBlack,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  InkWell(
                    onTap: () => _copyNop(nopRaw),
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: _MetodePalette.cardSurface,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: _MetodePalette.platinum),
                      ),
                      child: const Icon(
                        LucideIcons.copy,
                        size: 15,
                        color: _MetodePalette.oxfordNavy,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 14),
          _buildSummaryRow('Pokok Pajak', currencyFmt.format(_pokokPajak.toInt())),
          if (_dendaPajak > 0) ...[
            const SizedBox(height: 8),
            _buildSummaryRow(
              'Denda Keterlambatan',
              currencyFmt.format(_dendaPajak.toInt()),
            ),
          ],
          const SizedBox(height: 8),
          _buildSummaryRow(
            'Biaya Layanan Admin',
            'Gratis (${currencyFmt.format(_biayaAdmin.toInt())})',
            valueColor: _MetodePalette.success,
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryRow(String label, String value, {Color? valueColor}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 12.5,
            color: _MetodePalette.textMuted,
          ),
        ),
        Text(
          value,
          style: GoogleFonts.inter(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: valueColor ?? _MetodePalette.deepBlack,
          ),
        ),
      ],
    );
  }

  Widget _buildMetodeOptions() {
    return Column(
      children: [
        _buildMetodeCard(
          index: 0,
          iconData: LucideIcons.qrCode,
          title: 'QRIS PBB-P2',
          badgeText: 'Instan',
          subtitle:
              'Scan QR via Action Bank Aceh, BCA, Livin, BRImo, GoPay, OVO, DANA',
          verifyText: 'QRIS Resmi Kas Daerah BPKPAD Kab. Bener Meriah',
          feeText: 'Bebas Biaya Admin (Rp 0)',
        ),
        const SizedBox(height: 12),
        _buildMetodeCard(
          index: 1,
          iconData: LucideIcons.landmark,
          title: 'Bank Aceh Syariah',
          badgeText: 'Resmi Pemda',
          subtitle:
              'Action Mobile Banking Bank Aceh, ATM Bank Aceh, atau Loket Kasda',
          verifyText: 'Rekening Kas Umum Daerah Kab. Bener Meriah',
          feeText: 'Bebas Biaya Admin (Rp 0)',
        ),
      ],
    );
  }

  Widget _buildMetodeCard({
    required int index,
    required IconData iconData,
    required String title,
    required String badgeText,
    required String subtitle,
    required String verifyText,
    required String feeText,
  }) {
    final isSelected = _selectedMethod == index;

    return InkWell(
      onTap: () => setState(() => _selectedMethod = index),
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: _MetodePalette.cardSurface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected
                ? _MetodePalette.oxfordNavy
                : _MetodePalette.platinum,
            width: isSelected ? 1.8 : 1.0,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: _MetodePalette.oxfordNavy.withValues(alpha: 0.08),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: _MetodePalette.oxfordNavy,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(iconData, color: _MetodePalette.gold, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        title,
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: _MetodePalette.deepBlack,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: _MetodePalette.gold.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          badgeText,
                          style: GoogleFonts.inter(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: _MetodePalette.goldDark,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    subtitle,
                    style: GoogleFonts.inter(
                      fontSize: 11.5,
                      color: _MetodePalette.textMuted,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        LucideIcons.shieldCheck,
                        color: _MetodePalette.success,
                        size: 14,
                      ),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          verifyText,
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: _MetodePalette.success,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    feeText,
                    style: GoogleFonts.inter(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: _MetodePalette.oxfordNavy,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isSelected
                    ? _MetodePalette.oxfordNavy
                    : Colors.transparent,
                border: Border.all(
                  color: isSelected
                      ? _MetodePalette.oxfordNavy
                      : _MetodePalette.textMuted,
                  width: 1.8,
                ),
              ),
              child: isSelected
                  ? const Icon(
                      LucideIcons.check,
                      size: 13,
                      color: _MetodePalette.gold,
                    )
                  : null,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSecurityBanner() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _MetodePalette.cardSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _MetodePalette.platinum),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: _MetodePalette.successSurface,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              LucideIcons.shieldCheck,
              color: _MetodePalette.success,
              size: 17,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Terverifikasi Otomatis & SSPD Sah',
                  style: GoogleFonts.inter(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: _MetodePalette.deepBlack,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Pembayaran diproses melalui saluran resmi Bank Aceh Syariah & QRIS Nasional, lalu SSPD digital otomatis diterbitkan di aplikasi.',
                  style: GoogleFonts.inter(
                    fontSize: 11.5,
                    color: _MetodePalette.textMuted,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomStickyBar() {
    final currencyFmt = NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    );
    final subtotal = _pokokPajak + _dendaPajak;
    final totalBayar = subtotal + _biayaAdmin;
    final formattedTotal = currencyFmt.format(totalBayar.toInt());

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      decoration: const BoxDecoration(
        color: _MetodePalette.cardSurface,
        border: Border(top: BorderSide(color: _MetodePalette.platinum)),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Total Pembayaran',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        color: _MetodePalette.textMuted,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      formattedTotal,
                      style: GoogleFonts.inter(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: _MetodePalette.deepBlack,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              ElevatedButton.icon(
                onPressed: _isProcessing
                    ? null
                    : () async {
                        setState(() => _isProcessing = true);
                        final res = await MidtransService.instance
                            .createSandboxTransaction(
                              objekPajak: widget.objekPajak,
                              tagihan: widget.tagihan,
                              bulkItems: widget.bulkItems,
                              pokokBayar: subtotal,
                              biayaAdmin: _biayaAdmin,
                              channelCode: _channelCode,
                              channelLabel: _channelLabel,
                            );
                        if (!mounted) return;
                        setState(() => _isProcessing = false);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => PembayaranMidtransScreen(
                              snapResult: res,
                              objekPajak: widget.objekPajak,
                              bulkItems: widget.bulkItems,
                            ),
                          ),
                        );
                      },
                icon: _isProcessing
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: _MetodePalette.deepBlack,
                        ),
                      )
                    : const Icon(LucideIcons.arrowRight, size: 17),
                label: Text(
                  _isProcessing ? 'Memproses...' : 'Bayar Sekarang',
                  style: GoogleFonts.inter(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _MetodePalette.gold,
                  foregroundColor: _MetodePalette.deepBlack,
                  disabledBackgroundColor:
                      _MetodePalette.gold.withValues(alpha: 0.55),
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 14,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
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
