import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pbb_mobile/screens/metode_pembayaran_screen.dart';
import 'package:pbb_mobile/services/pbb_tax_rules.dart';

class _DendaPalette {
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
  static const Color danger = Color(0xFFB91C1C);
  static const Color dangerSurface = Color(0xFFFDF2F2);
}

class RincianDendaScreen extends StatefulWidget {
  final Map<String, dynamic>? objekPajak;
  final Map<String, dynamic>? tagihan;

  const RincianDendaScreen({
    super.key,
    this.objekPajak,
    this.tagihan,
  });

  @override
  State<RincianDendaScreen> createState() => _RincianDendaScreenState();
}

class _RincianDendaScreenState extends State<RincianDendaScreen> {
  final _currencyFmt =
      NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);

  double get _pokok {
    if (widget.tagihan == null) return 1600000;
    return (num.tryParse(widget.tagihan?['pokok_pajak']?.toString() ?? '0') ??
            468000)
        .toDouble();
  }

  double get _denda {
    if (widget.tagihan == null) return 150000;
    return (num.tryParse(widget.tagihan?['denda']?.toString() ?? '0') ?? 0)
        .toDouble();
  }

  double get _total => _pokok + _denda;

  String get _nopRaw =>
      widget.objekPajak?['nop']?.toString() ?? '111701000100100120';

  String get _tahunPajak =>
      widget.tagihan?['tahun_pajak']?.toString() ??
      DateTime.now().year.toString();

  String _formatNop(String nop) {
    final clean = nop.replaceAll(RegExp(r'[^0-9]'), '');
    if (clean.length != 18) return nop;
    return '${clean.substring(0, 2)}.${clean.substring(2, 4)}.${clean.substring(4, 7)}.'
        '${clean.substring(7, 10)}.${clean.substring(10, 13)}-${clean.substring(13, 17)}.${clean.substring(17)}';
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: GoogleFonts.inter(
            fontSize: 12.5,
            fontWeight: FontWeight.w500,
            color: _DendaPalette.textOnDark,
          ),
        ),
        backgroundColor: _DendaPalette.oxfordNavy,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  void _copyNop() {
    final formatted = _formatNop(_nopRaw);
    Clipboard.setData(ClipboardData(text: _nopRaw));
    _showSnack('NOP $formatted berhasil disalin');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _DendaPalette.bgSoftWhite,
      body: SafeArea(
        child: Column(
          children: [
            _buildTopBar(),
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 700),
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildHeroKewajibanCard(),
                        const SizedBox(height: 16),
                        _buildProgramKeringananCard(),
                        const SizedBox(height: 16),
                        _buildKronologiDendaCard(),
                        const SizedBox(height: 16),
                        _buildDokumenTerbitanCard(),
                        const SizedBox(height: 16),
                        _buildInformasiPentingCard(),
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

  Widget _buildTopBar() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: const BoxDecoration(
        color: _DendaPalette.cardSurface,
        border: Border(
          bottom: BorderSide(color: _DendaPalette.platinum, width: 1),
        ),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 700),
          child: Row(
            children: [
              InkWell(
                onTap: () => Navigator.pop(context),
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: _DendaPalette.tileSoft,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: _DendaPalette.platinum),
                  ),
                  child: const Icon(
                    LucideIcons.arrowLeft,
                    color: _DendaPalette.oxfordNavy,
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
                      'Rincian Denda PBB',
                      style: GoogleFonts.inter(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: _DendaPalette.deepBlack,
                      ),
                    ),
                    Text(
                      'BPKPAD Kabupaten Bener Meriah',
                      style: GoogleFonts.inter(
                        fontSize: 11.5,
                        color: _DendaPalette.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: _DendaPalette.oxfordNavy,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  'Tahun $_tahunPajak',
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: _DendaPalette.gold,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeroKewajibanCard() {
    final alamat =
        widget.objekPajak?['alamat_objek']?.toString() ?? 'Objek Pajak Terdaftar';
    final jenis = (widget.objekPajak?['jenis_bangunan'] ?? 'Objek Pajak')
        .toString()
        .toUpperCase();
    final nopFormatted = _formatNop(_nopRaw);
    final totalPositive = _total > 0 ? _total : 1;
    final pokokFlex = ((_pokok / totalPositive) * 1000).round().clamp(1, 1000);
    final dendaFlex = ((_denda / totalPositive) * 1000).round().clamp(0, 1000);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_DendaPalette.oxfordNavy, _DendaPalette.deepBlack],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: _DendaPalette.deepBlack.withValues(alpha: 0.14),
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
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: _DendaPalette.dangerSurface,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      LucideIcons.triangleAlert,
                      size: 13,
                      color: _DendaPalette.danger,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      _denda > 0 ? 'TERTUNGGAK + DENDA' : 'TERTUNGGAK',
                      style: GoogleFonts.inter(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: _DendaPalette.danger,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: _DendaPalette.gold.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: _DendaPalette.gold.withValues(alpha: 0.4),
                  ),
                ),
                child: Text(
                  'Objek $jenis',
                  style: GoogleFonts.inter(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: _DendaPalette.gold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'TOTAL KEWAJIBAN PEMBAYARAN',
            style: GoogleFonts.inter(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: _DendaPalette.textOnDarkMuted,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            _currencyFmt.format(_total.toInt()),
            style: GoogleFonts.inter(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              color: _DendaPalette.gold,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Perhitungan terverifikasi melalui BPKPAD Kabupaten Bener Meriah',
            style: GoogleFonts.inter(
              fontSize: 11.5,
              color: _DendaPalette.textOnDarkMuted,
            ),
          ),
          const SizedBox(height: 16),

          // Proportion bar
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: SizedBox(
              height: 8,
              child: Row(
                children: [
                  Expanded(
                    flex: pokokFlex,
                    child: Container(color: _DendaPalette.gold),
                  ),
                  if (dendaFlex > 0)
                    Expanded(
                      flex: dendaFlex,
                      child: Container(color: _DendaPalette.danger),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          Row(
            children: [
              Expanded(
                child: _buildHeroMetricTile(
                  label: 'Pokok Pajak PBB',
                  value: _currencyFmt.format(_pokok.toInt()),
                  dotColor: _DendaPalette.gold,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildHeroMetricTile(
                  label: 'Akumulasi Denda',
                  value: _currencyFmt.format(_denda.toInt()),
                  dotColor: _DendaPalette.danger,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Objek pajak & NOP strip
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: _DendaPalette.textOnDark.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: _DendaPalette.textOnDark.withValues(alpha: 0.1),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  LucideIcons.mapPin,
                  size: 16,
                  color: _DendaPalette.gold,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        alamat,
                        style: GoogleFonts.inter(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: _DendaPalette.textOnDark,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'NOP: $nopFormatted',
                        style: GoogleFonts.jetBrainsMono(
                          fontSize: 11,
                          color: _DendaPalette.textOnDarkMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                InkWell(
                  onTap: _copyNop,
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: _DendaPalette.gold.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      LucideIcons.copy,
                      size: 14,
                      color: _DendaPalette.gold,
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

  Widget _buildHeroMetricTile({
    required String label,
    required String value,
    required Color dotColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _DendaPalette.textOnDark.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: _DendaPalette.textOnDark.withValues(alpha: 0.1),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: dotColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    color: _DendaPalette.textOnDarkMuted,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Text(
            value,
            style: GoogleFonts.inter(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: _DendaPalette.textOnDark,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProgramKeringananCard() {
    final dendaStr = _currencyFmt.format(_denda.toInt());
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _DendaPalette.cardSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: _DendaPalette.gold.withValues(alpha: 0.65),
          width: 1.2,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildIconBadge(LucideIcons.megaphone),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: _DendaPalette.gold.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    'Peluang Pembebasan Denda',
                    style: GoogleFonts.inter(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: _DendaPalette.goldDark,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Program Keringanan PBB-P2 Daerah',
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: _DendaPalette.deepBlack,
                  ),
                ),
                const SizedBox(height: 5),
                RichText(
                  text: TextSpan(
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      color: _DendaPalette.textMuted,
                      height: 1.45,
                    ),
                    children: [
                      const TextSpan(
                        text: 'Sanksi administratif bunga denda ',
                      ),
                      TextSpan(
                        text: dendaStr,
                        style: GoogleFonts.inter(
                          fontWeight: FontWeight.w700,
                          color: _DendaPalette.deepBlack,
                        ),
                      ),
                      const TextSpan(
                        text:
                            ' berpeluang mendapat keringanan apabila pelunasan pokok pajak dilakukan selama masa program relaksasi BPKPAD berlangsung.',
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildKronologiDendaCard() {
    final monthlyRate = (_pokok * PbbTaxRules.persenDendaPerBulan).round();
    final periodItems = _denda > 0
        ? [
            (1, 'Bulan ke-1 Lewat Tempo', 'Sanksi 1% x ${_currencyFmt.format(_pokok.toInt())}', _currencyFmt.format((_denda * 0.22).round()), false),
            (2, 'Bulan ke-2 Lewat Tempo', 'Sanksi 1% x ${_currencyFmt.format(_pokok.toInt())}', _currencyFmt.format((_denda * 0.22).round()), false),
            (3, 'Bulan ke-3 Lewat Tempo', 'Sanksi 1% x ${_currencyFmt.format(_pokok.toInt())}', _currencyFmt.format((_denda * 0.22).round()), false),
            (4, 'Bulan ke-4 Lewat Tempo', 'Sanksi 1% x ${_currencyFmt.format(_pokok.toInt())}', _currencyFmt.format((_denda * 0.22).round()), false),
            (5, 'Bulan Berjalan', 'Penyesuaian Relaksasi Pemda', _currencyFmt.format(_denda.round() - ((_denda * 0.22).round() * 4)), true),
          ]
        : [
            (1, 'Belum Ada Akumulasi', 'Estimasi sanksi 1%/bulan (${_currencyFmt.format(monthlyRate)}) berlaku setelah jatuh tempo', 'Rp 0', true),
          ];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _DendaPalette.cardSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _DendaPalette.platinum),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _buildIconBadge(LucideIcons.calendarClock),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Kronologi Akumulasi Denda',
                      style: GoogleFonts.inter(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: _DendaPalette.deepBlack,
                      ),
                    ),
                    Text(
                      'Dasar regulasi bunga sanksi administrasi keterlambatan',
                      style: GoogleFonts.inter(
                        fontSize: 11.5,
                        color: _DendaPalette.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: _DendaPalette.tileSoft,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: _DendaPalette.platinum),
                ),
                child: Text(
                  '${periodItems.length} Periode',
                  style: GoogleFonts.inter(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: _DendaPalette.oxfordNavy,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: _DendaPalette.tileSoft,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _DendaPalette.platinum),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  LucideIcons.scale,
                  size: 16,
                  color: _DendaPalette.oxfordNavy,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: RichText(
                    text: TextSpan(
                      style: GoogleFonts.inter(
                        fontSize: 11.5,
                        color: _DendaPalette.textMuted,
                        height: 1.45,
                      ),
                      children: [
                        const TextSpan(
                          text:
                              'Berdasarkan UU No. 1/2022 (HKPD), PP No. 35/2023, Qanun Kab. Bener Meriah No. 1/2024 jo. No. 3/2025, dan Perbup No. 1/2025, sanksi bunga keterlambatan dikenakan sebesar ',
                        ),
                        TextSpan(
                          text: '1% per bulan',
                          style: GoogleFonts.inter(
                            fontWeight: FontWeight.w700,
                            color: _DendaPalette.deepBlack,
                          ),
                        ),
                        const TextSpan(
                          text:
                              ' dari ketetapan pokok pajak dengan jangka waktu paling lama 24 bulan (maksimal 24%).',
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          ...periodItems.map((item) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _buildPeriodeRow(
                item.$1,
                item.$2,
                item.$3,
                item.$4,
                isAdjusted: item.$5,
              ),
            );
          }),

          const SizedBox(height: 6),
          const Divider(height: 1, color: _DendaPalette.platinum),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Subtotal Denda Bunga',
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: _DendaPalette.deepBlack,
                ),
              ),
              Text(
                _currencyFmt.format(_denda.toInt()),
                style: GoogleFonts.inter(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w800,
                  color: _denda > 0
                      ? _DendaPalette.danger
                      : _DendaPalette.oxfordNavy,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPeriodeRow(
    int number,
    String title,
    String desc,
    String amount, {
    bool isAdjusted = false,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: _DendaPalette.tileSoft,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isAdjusted
              ? _DendaPalette.gold.withValues(alpha: 0.6)
              : _DendaPalette.platinum,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 24,
            height: 24,
            decoration: const BoxDecoration(
              color: _DendaPalette.oxfordNavy,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Text(
              '$number',
              style: GoogleFonts.inter(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: _DendaPalette.gold,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        title,
                        style: GoogleFonts.inter(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: _DendaPalette.deepBlack,
                        ),
                      ),
                    ),
                    if (isAdjusted) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: _DendaPalette.oxfordNavy,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          'Penyesuaian',
                          style: GoogleFonts.inter(
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                            color: _DendaPalette.gold,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  desc,
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    color: _DendaPalette.textMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '+ $amount',
            style: GoogleFonts.inter(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: _DendaPalette.oxfordNavy,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDokumenTerbitanCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _DendaPalette.cardSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _DendaPalette.platinum),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _buildIconBadge(LucideIcons.fileText),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Dokumen Terbitan BPKPAD',
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: _DendaPalette.deepBlack,
                      ),
                    ),
                    Text(
                      '1 berkas surat pemberitahuan tersedia',
                      style: GoogleFonts.inter(
                        fontSize: 11.5,
                        color: _DendaPalette.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: _DendaPalette.tileSoft,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _DendaPalette.platinum),
            ),
            child: Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                  decoration: BoxDecoration(
                    color: _DendaPalette.oxfordNavy,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'PDF',
                    style: GoogleFonts.inter(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: _DendaPalette.gold,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'SPK-PBB-$_tahunPajak-0112.pdf',
                        style: GoogleFonts.inter(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: _DendaPalette.deepBlack,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Surat Pemberitahuan Keterlambatan PBB-P2',
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          color: _DendaPalette.textMuted,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                InkWell(
                  onTap: () => _showSnack(
                    'Menyiapkan unduhan SPK-PBB-$_tahunPajak-0112.pdf...',
                  ),
                  borderRadius: BorderRadius.circular(999),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                    decoration: BoxDecoration(
                      color: _DendaPalette.gold,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          LucideIcons.download,
                          size: 13,
                          color: _DendaPalette.deepBlack,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Unduh',
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: _DendaPalette.deepBlack,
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
    );
  }

  Widget _buildInformasiPentingCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _DendaPalette.cardSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _DendaPalette.platinum),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Informasi Penting',
            style: GoogleFonts.inter(
              fontSize: 14.5,
              fontWeight: FontWeight.w700,
              color: _DendaPalette.deepBlack,
            ),
          ),
          const SizedBox(height: 12),
          _buildInfoItem(
            title: 'Bagaimana cara memanfaatkan pemutihan denda?',
            desc:
                'Bayar pokok tagihan sebelum masa program relaksasi berakhir. Denda keterlambatan akan otomatis disesuaikan pada catatan pajak Anda sesuai kebijakan BPKPAD.',
            icon: LucideIcons.circleCheck,
          ),
          const SizedBox(height: 10),
          _buildInfoItem(
            title: 'Metode pembayaran yang didukung',
            desc:
                'QRIS Nasional, Bank Aceh Syariah (Action Mobile, ATM, Loket Kasda), serta kanal pembayaran resmi yang terdaftar.',
            icon: LucideIcons.creditCard,
          ),
        ],
      ),
    );
  }

  Widget _buildInfoItem({
    required String title,
    required String desc,
    required IconData icon,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _DendaPalette.tileSoft,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _DendaPalette.platinum),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: _DendaPalette.oxfordNavy,
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(icon, size: 15, color: _DendaPalette.gold),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.inter(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: _DendaPalette.deepBlack,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  desc,
                  style: GoogleFonts.inter(
                    fontSize: 11.5,
                    color: _DendaPalette.textMuted,
                    height: 1.45,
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
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 18),
      decoration: BoxDecoration(
        color: _DendaPalette.cardSurface,
        border: const Border(
          top: BorderSide(color: _DendaPalette.platinum, width: 1),
        ),
        boxShadow: [
          BoxShadow(
            color: _DendaPalette.deepBlack.withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 700),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Total Tagihan Saat Ini',
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: _DendaPalette.textMuted,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _currencyFmt.format(_total.toInt()),
                        style: GoogleFonts.inter(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: _DendaPalette.deepBlack,
                        ),
                      ),
                    ],
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: _DendaPalette.gold.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      'Bebas Denda Jika Bayar Pokok',
                      style: GoogleFonts.inter(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: _DendaPalette.goldDark,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: SizedBox(
                      height: 48,
                      child: OutlinedButton(
                        onPressed: () => _showSnack(
                          'Pengajuan keringanan denda dapat disampaikan melalui menu Bantuan atau loket BPKPAD.',
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: _DendaPalette.oxfordNavy,
                          side: const BorderSide(
                            color: _DendaPalette.platinum,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(13),
                          ),
                        ),
                        child: Text(
                          'Keringanan',
                          style: GoogleFonts.inter(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 3,
                    child: SizedBox(
                      height: 48,
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => MetodePembayaranScreen(
                                objekPajak: widget.objekPajak,
                                tagihan: widget.tagihan,
                              ),
                            ),
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _DendaPalette.gold,
                          foregroundColor: _DendaPalette.deepBlack,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(13),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              'Bayar Tagihan',
                              style: GoogleFonts.inter(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(width: 6),
                            const Icon(LucideIcons.arrowRight, size: 17),
                          ],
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
  }

  Widget _buildIconBadge(IconData icon) {
    return Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        color: _DendaPalette.oxfordNavy,
        borderRadius: BorderRadius.circular(11),
      ),
      child: Icon(icon, size: 18, color: _DendaPalette.gold),
    );
  }
}
