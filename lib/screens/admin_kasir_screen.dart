import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pbb_mobile/services/pbb_tax_rules.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Palet "Black and Gold Elegance" selaras dengan DashboardScreen
/// (latar soft off-white, tanpa #FFFFFF murni).
class _KasirPalette {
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

class AdminKasirScreen extends StatefulWidget {
  const AdminKasirScreen({super.key});

  @override
  State<AdminKasirScreen> createState() => _AdminKasirScreenState();
}

class _AdminKasirScreenState extends State<AdminKasirScreen> {
  final _searchNopController = TextEditingController();
  final _supabase = Supabase.instance.client;
  final _currencyFormat = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  bool _isSearching = false;
  bool _isProcessing = false;
  String _selectedMetode = 'loket_tunai';
  String? _lastNomorTransaksi;

  Map<String, dynamic>? _tagihanData;
  Map<String, dynamic>? _objekPajak;
  List<String> _recentNops = [];

  static const List<(String, String, IconData)> _metodeOptions = [
    ('loket_tunai', 'Tunai', LucideIcons.banknote),
    ('loket_qris', 'QRIS Loket', LucideIcons.qrCode),
    ('loket_edc', 'EDC / Debit', LucideIcons.creditCard),
  ];

  @override
  void initState() {
    super.initState();
    _loadRecentNops();
  }

  @override
  void dispose() {
    _searchNopController.dispose();
    super.dispose();
  }

  Future<void> _loadRecentNops() async {
    try {
      final res = await _supabase
          .from('objek_pajak')
          .select('nop')
          .order('created_at', ascending: false)
          .limit(4);
      if (mounted) {
        setState(() {
          _recentNops = List<Map<String, dynamic>>.from(res)
              .map((e) => (e['nop'] ?? '').toString())
              .where((n) => n.isNotEmpty)
              .toList();
        });
      }
    } catch (_) {}
  }

  String _formatNop(String nop) {
    final clean = nop.replaceAll(RegExp(r'[^0-9]'), '');
    if (clean.length != 18) return nop;
    return '${clean.substring(0, 2)}.${clean.substring(2, 4)}.${clean.substring(4, 7)}.'
        '${clean.substring(7, 10)}.${clean.substring(10, 13)}-${clean.substring(13, 17)}.${clean.substring(17)}';
  }

  String _metodeLabel(String code) {
    for (final m in _metodeOptions) {
      if (m.$1 == code) return m.$2;
    }
    return 'Tunai';
  }

  void _showSnack(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              isError ? LucideIcons.alertTriangle : LucideIcons.checkCircle2,
              color: isError ? _KasirPalette.textOnDark : _KasirPalette.gold,
              size: 18,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: _KasirPalette.textOnDark,
                ),
              ),
            ),
          ],
        ),
        backgroundColor:
            isError ? _KasirPalette.danger : _KasirPalette.oxfordNavy,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  Future<void> _cariTagihan([String? presetNop]) async {
    if (presetNop != null) {
      _searchNopController.text = presetNop;
    }
    final nop =
        _searchNopController.text.trim().replaceAll(RegExp(r'[^0-9]'), '');
    if (nop.isEmpty) {
      _showSnack('Masukkan Nomor Objek Pajak (NOP) terlebih dahulu',
          isError: true);
      return;
    }

    setState(() {
      _isSearching = true;
      _tagihanData = null;
      _objekPajak = null;
      _lastNomorTransaksi = null;
    });

    try {
      // 1. Cari Objek Pajak
      final objekRes = await _supabase
          .from('objek_pajak')
          .select('*, wajib_pajak:wajib_pajak_id(nama_lengkap, alamat_lengkap)')
          .eq('nop', nop)
          .maybeSingle();

      if (objekRes == null) {
        _showSnack('Data NOP tidak ditemukan di sistem.', isError: true);
        if (mounted) setState(() => _isSearching = false);
        return;
      }

      // 2. Cari Tagihan Tahun Ini
      final tahunIni = DateTime.now().year;
      var tagihanRes = await _supabase
          .from('tagihan_pajak')
          .select('*')
          .eq('objek_pajak_id', objekRes['id'])
          .eq('tahun_pajak', tahunIni)
          .maybeSingle();

      // Jika belum ada tagihan tahun ini, buatkan on the fly sesuai Qanun Kab. Bener Meriah
      if (tagihanRes == null) {
        final double njopTanah =
            (num.tryParse(objekRes['njop_tanah']?.toString() ?? '0') ?? 0)
                .toDouble();
        final double njopBangunan =
            (num.tryParse(objekRes['njop_bangunan']?.toString() ?? '0') ?? 0)
                .toDouble();
        final double totalNjop = njopTanah + njopBangunan;
        final double pokok = PbbTaxRules.hitungPokokPbb(
          totalNjop: totalNjop,
          isPanganTernak: PbbTaxRules.isObjekPanganTernak(objekRes),
          terapkanMinimum: true,
        );

        final newTagihan = await _supabase
            .from('tagihan_pajak')
            .insert({
              'objek_pajak_id': objekRes['id'],
              'tahun_pajak': tahunIni,
              'pokok_pajak': pokok,
              'denda': 0,
              'jatuh_tempo': PbbTaxRules.defaultJatuhTempoIso(tahunIni),
              'status': 'belum_bayar',
            })
            .select('*')
            .single();

        tagihanRes = newTagihan;
      }

      if (mounted) {
        setState(() {
          _objekPajak = objekRes;
          _tagihanData = tagihanRes;
        });
      }
    } catch (e) {
      debugPrint('Error search tagihan: $e');
      _showSnack('Terjadi kesalahan: $e', isError: true);
    } finally {
      if (mounted) setState(() => _isSearching = false);
    }
  }

  Future<void> _prosesPembayaran() async {
    if (_tagihanData == null || _objekPajak == null) return;

    if (_tagihanData!['status'] == 'lunas') {
      _showSnack('Tagihan ini sudah lunas!');
      return;
    }

    setState(() => _isProcessing = true);

    try {
      final num pokok =
          num.tryParse(_tagihanData!['pokok_pajak']?.toString() ?? '0') ?? 0;
      final num denda =
          num.tryParse(_tagihanData!['denda']?.toString() ?? '0') ?? 0;
      final jumlahDibayar = pokok + denda;
      final nomorTransaksi = 'LKT-${DateTime.now().millisecondsSinceEpoch}';

      // 1. Catat ke transaksi_pembayaran
      await _supabase.from('transaksi_pembayaran').insert({
        'tagihan_id': _tagihanData!['id'],
        'wajib_pajak_id': _objekPajak!['wajib_pajak_id'],
        'nomor_transaksi': nomorTransaksi,
        'metode_pembayaran': _selectedMetode,
        'jumlah_dibayar': jumlahDibayar,
        'biaya_admin': 0,
        'status': 'berhasil',
        'tanggal_pembayaran': DateTime.now().toIso8601String(),
      });

      // 2. Update status tagihan
      await _supabase
          .from('tagihan_pajak')
          .update({'status': 'lunas'})
          .eq('id', _tagihanData!['id']);

      if (mounted) {
        setState(() {
          _tagihanData!['status'] = 'lunas';
          _lastNomorTransaksi = nomorTransaksi;
        });
        _showReceiptDialog(nomorTransaksi, jumlahDibayar);
      }
    } catch (e) {
      debugPrint('Error bayar: $e');
      _showSnack('Gagal memproses pembayaran: $e', isError: true);
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  void _showReceiptDialog(String nomorTransaksi, num jumlahDibayar) {
    final nop = _formatNop((_objekPajak?['nop'] ?? '-').toString());
    final nama =
        (_objekPajak?['wajib_pajak']?['nama_lengkap'] ?? '-').toString();
    final tahun = (_tagihanData?['tahun_pajak'] ?? DateTime.now().year)
        .toString();
    final waktu =
        DateFormat('dd MMM yyyy, HH:mm', 'id_ID').format(DateTime.now());

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _KasirPalette.cardSurface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        content: SizedBox(
          width: 380,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: _KasirPalette.oxfordNavy,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(
                  LucideIcons.checkCircle2,
                  color: _KasirPalette.gold,
                  size: 28,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Pembayaran Loket Berhasil',
                style: GoogleFonts.inter(
                  fontSize: 16.5,
                  fontWeight: FontWeight.w700,
                  color: _KasirPalette.deepBlack,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Status SPPT tahun $tahun telah diperbarui menjadi LUNAS.',
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(
                  fontSize: 12,
                  color: _KasirPalette.textMuted,
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: _KasirPalette.tileSoft,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: _KasirPalette.platinum),
                ),
                child: Column(
                  children: [
                    _buildReceiptRow('No. Transaksi', nomorTransaksi),
                    _buildReceiptRow('NOP', nop),
                    _buildReceiptRow('Wajib Pajak', nama),
                    _buildReceiptRow('Metode', _metodeLabel(_selectedMetode)),
                    _buildReceiptRow('Waktu', waktu),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 8),
                      child: Divider(height: 1, color: _KasirPalette.platinum),
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Total Dibayar',
                          style: GoogleFonts.inter(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: _KasirPalette.oxfordNavy,
                          ),
                        ),
                        Text(
                          _currencyFormat.format(jumlahDibayar),
                          style: GoogleFonts.inter(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: _KasirPalette.deepBlack,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: nomorTransaksi));
                        _showSnack('Nomor transaksi disalin!');
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: _KasirPalette.oxfordNavy,
                        side: const BorderSide(color: _KasirPalette.platinum),
                        backgroundColor: _KasirPalette.tileSoft,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        'Salin No.',
                        style: GoogleFonts.inter(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.pop(ctx);
                        setState(() {
                          _searchNopController.clear();
                          _tagihanData = null;
                          _objekPajak = null;
                          _lastNomorTransaksi = null;
                        });
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _KasirPalette.gold,
                        foregroundColor: _KasirPalette.deepBlack,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        'Transaksi Baru',
                        style: GoogleFonts.inter(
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
  }

  Widget _buildReceiptRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 11.5,
              color: _KasirPalette.textMuted,
            ),
          ),
          const SizedBox(width: 10),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: GoogleFonts.inter(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: _KasirPalette.deepBlack,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _KasirPalette.bgSoftWhite,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final bool isWide = constraints.maxWidth >= 780;
            final double hPad = isWide ? 28 : 16;

            return Column(
              children: [
                _buildTopBar(hPad: hPad),
                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 1040),
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(hPad, 16, hPad, 28),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              // ── 1. Compact Hero Search Card ──
                              _buildHeroSearchCard(isWide: isWide),
                              const SizedBox(height: 20),

                              // ── 2. Result Area / Empty State ──
                              if (_isSearching)
                                _buildLoadingState()
                              else if (_tagihanData != null &&
                                  _objekPajak != null)
                                isWide
                                    ? Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Expanded(
                                            flex: 11,
                                            child: _buildObjekInfoCard(),
                                          ),
                                          const SizedBox(width: 18),
                                          Expanded(
                                            flex: 10,
                                            child: _buildPaymentCard(),
                                          ),
                                        ],
                                      )
                                    : Column(
                                        children: [
                                          _buildObjekInfoCard(),
                                          const SizedBox(height: 16),
                                          _buildPaymentCard(),
                                        ],
                                      )
                              else
                                _buildEmptyState(),
                            ],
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
  // ── 1. Top Minimal Header ──
  // ══════════════════════════════════════════
  Widget _buildTopBar({required double hPad}) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: hPad, vertical: 12),
      decoration: const BoxDecoration(
        color: _KasirPalette.cardSurface,
        border: Border(
          bottom: BorderSide(color: _KasirPalette.platinum, width: 1),
        ),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1040),
          child: Row(
            children: [
              GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: _KasirPalette.tileSoft,
                    shape: BoxShape.circle,
                    border: Border.all(color: _KasirPalette.platinum),
                  ),
                  child: const Icon(
                    LucideIcons.arrowLeft,
                    size: 18,
                    color: _KasirPalette.oxfordNavy,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Kasir Loket PBB',
                      style: GoogleFonts.inter(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w700,
                        color: _KasirPalette.deepBlack,
                        letterSpacing: -0.2,
                      ),
                    ),
                    Text(
                      'Penerimaan pembayaran langsung BPKPAD',
                      style: GoogleFonts.inter(
                        fontSize: 11.5,
                        color: _KasirPalette.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              if (_tagihanData != null) ...[
                TextButton.icon(
                  onPressed: () {
                    setState(() {
                      _searchNopController.clear();
                      _tagihanData = null;
                      _objekPajak = null;
                      _lastNomorTransaksi = null;
                    });
                  },
                  icon: const Icon(
                    LucideIcons.rotateCcw,
                    size: 14,
                    color: _KasirPalette.oxfordNavy,
                  ),
                  label: Text(
                    'Reset',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: _KasirPalette.oxfordNavy,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
              ],
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: _KasirPalette.oxfordNavy,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      LucideIcons.wallet,
                      size: 13,
                      color: _KasirPalette.gold,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      'LOKET AKTIF',
                      style: GoogleFonts.inter(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: _KasirPalette.gold,
                        letterSpacing: 0.4,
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

  // ══════════════════════════════════════════
  // ── 2. Hero Search Card (Oxford Navy → Deep Black) ──
  // ══════════════════════════════════════════
  Widget _buildHeroSearchCard({required bool isWide}) {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            _KasirPalette.oxfordNavy,
            _KasirPalette.deepBlack,
          ],
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: _KasirPalette.deepBlack.withValues(alpha: 0.14),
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
              right: -30,
              top: -30,
              child: Container(
                width: 130,
                height: 130,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _KasirPalette.gold.withValues(alpha: 0.14),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.all(isWide ? 24 : 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: _KasirPalette.gold.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(11),
                          border: Border.all(
                            color: _KasirPalette.gold.withValues(alpha: 0.4),
                          ),
                        ),
                        child: const Icon(
                          LucideIcons.scanLine,
                          size: 19,
                          color: _KasirPalette.gold,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Cari Tagihan Objek Pajak',
                              style: GoogleFonts.inter(
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                                color: _KasirPalette.textOnDark,
                                letterSpacing: -0.2,
                              ),
                            ),
                            Text(
                              'Masukkan 18 digit NOP untuk cek ketetapan & proses pembayaran loket.',
                              style: GoogleFonts.inter(
                                fontSize: 11.5,
                                color: _KasirPalette.textOnDarkMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Search Field + Button
                  isWide
                      ? Row(
                          children: [
                            Expanded(child: _buildNopTextField()),
                            const SizedBox(width: 12),
                            _buildSearchButton(),
                          ],
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _buildNopTextField(),
                            const SizedBox(height: 10),
                            _buildSearchButton(),
                          ],
                        ),

                  if (_recentNops.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          'NOP Terdaftar:',
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            color: _KasirPalette.textOnDarkMuted,
                          ),
                        ),
                        ..._recentNops.map((nop) {
                          return GestureDetector(
                            onTap: () => _cariTagihan(nop),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: _KasirPalette.textOnDark
                                    .withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: _KasirPalette.gold
                                      .withValues(alpha: 0.3),
                                ),
                              ),
                              child: Text(
                                nop,
                                style: GoogleFonts.robotoMono(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w600,
                                  color: _KasirPalette.gold,
                                ),
                              ),
                            ),
                          );
                        }),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNopTextField() {
    return Container(
      height: 48,
      decoration: BoxDecoration(
        color: _KasirPalette.cardSurface,
        borderRadius: BorderRadius.circular(13),
      ),
      child: TextField(
        controller: _searchNopController,
        keyboardType: TextInputType.number,
        onSubmitted: (_) => _cariTagihan(),
        style: GoogleFonts.robotoMono(
          fontSize: 13.5,
          fontWeight: FontWeight.w600,
          color: _KasirPalette.deepBlack,
        ),
        decoration: InputDecoration(
          hintText: 'Contoh: 111701000100100120',
          hintStyle: GoogleFonts.inter(
            fontSize: 12.5,
            color: _KasirPalette.textMuted,
          ),
          prefixIcon: const Icon(
            LucideIcons.search,
            size: 18,
            color: _KasirPalette.oxfordNavy,
          ),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 14),
        ),
      ),
    );
  }

  Widget _buildSearchButton() {
    return SizedBox(
      height: 48,
      child: ElevatedButton.icon(
        onPressed: _isSearching ? null : () => _cariTagihan(),
        icon: _isSearching
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2.2,
                  color: _KasirPalette.deepBlack,
                ),
              )
            : const Icon(LucideIcons.search, size: 17),
        label: Text(_isSearching ? 'Mencari...' : 'Cari Tagihan'),
        style: ElevatedButton.styleFrom(
          backgroundColor: _KasirPalette.gold,
          foregroundColor: _KasirPalette.deepBlack,
          disabledBackgroundColor: _KasirPalette.gold.withValues(alpha: 0.6),
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 22),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(13),
          ),
          textStyle: GoogleFonts.inter(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  // ══════════════════════════════════════════
  // ── 3. Left Card: Informasi Objek Pajak ──
  // ══════════════════════════════════════════
  Widget _buildObjekInfoCard() {
    final nop = _formatNop((_objekPajak!['nop'] ?? '-').toString());
    final namaWp =
        (_objekPajak!['wajib_pajak']?['nama_lengkap'] ?? '-').toString();
    final alamatObjek = (_objekPajak!['alamat_objek'] ?? '-').toString();
    final alamatWp =
        (_objekPajak!['wajib_pajak']?['alamat_lengkap'] ?? '-').toString();
    final luasTanah = '${_objekPajak!['luas_tanah'] ?? 0} m²';
    final luasBangunan = '${_objekPajak!['luas_bangunan'] ?? 0} m²';

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _KasirPalette.cardSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _KasirPalette.platinum),
        boxShadow: [
          BoxShadow(
            color: _KasirPalette.deepBlack.withValues(alpha: 0.025),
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
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: _KasirPalette.oxfordNavy,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Icon(
                  LucideIcons.building2,
                  size: 18,
                  color: _KasirPalette.gold,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Informasi Objek Pajak',
                      style: GoogleFonts.inter(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: _KasirPalette.deepBlack,
                      ),
                    ),
                    Text(
                      nop,
                      style: GoogleFonts.robotoMono(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: _KasirPalette.goldDark,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 14),
            child: Divider(height: 1, color: _KasirPalette.platinum),
          ),
          _buildInfoRow('Nama Wajib Pajak', namaWp),
          _buildInfoRow('Alamat Objek Pajak', alamatObjek),
          _buildInfoRow('Alamat Wajib Pajak', alamatWp),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _buildStatMiniTile(
                  LucideIcons.maximize2,
                  'Luas Tanah',
                  luasTanah,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildStatMiniTile(
                  LucideIcons.home,
                  'Luas Bangunan',
                  luasBangunan,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: _KasirPalette.textMuted,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: GoogleFonts.inter(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: _KasirPalette.deepBlack,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatMiniTile(IconData icon, String label, String value) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: _KasirPalette.tileSoft,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _KasirPalette.platinum),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: _KasirPalette.oxfordNavy,
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(icon, size: 16, color: _KasirPalette.gold),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: GoogleFonts.inter(
                    fontSize: 10.5,
                    color: _KasirPalette.textMuted,
                  ),
                ),
                Text(
                  value,
                  style: GoogleFonts.inter(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: _KasirPalette.deepBlack,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════
  // ── 4. Right Card: Rincian & Proses Pembayaran ──
  // ══════════════════════════════════════════
  Widget _buildPaymentCard() {
    final bool isLunas = _tagihanData!['status'] == 'lunas';
    final num pokok =
        num.tryParse(_tagihanData!['pokok_pajak']?.toString() ?? '0') ?? 0;
    final num denda =
        num.tryParse(_tagihanData!['denda']?.toString() ?? '0') ?? 0;
    final num total = pokok + denda;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _KasirPalette.cardSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _KasirPalette.platinum),
        boxShadow: [
          BoxShadow(
            color: _KasirPalette.deepBlack.withValues(alpha: 0.025),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Rincian Pembayaran',
                    style: GoogleFonts.inter(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: _KasirPalette.deepBlack,
                    ),
                  ),
                  Text(
                    'Tahun Pajak ${_tagihanData!['tahun_pajak']}',
                    style: GoogleFonts.inter(
                      fontSize: 11.5,
                      color: _KasirPalette.textMuted,
                    ),
                  ),
                ],
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: isLunas
                      ? _KasirPalette.successSurface
                      : _KasirPalette.gold.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isLunas
                        ? _KasirPalette.success.withValues(alpha: 0.3)
                        : _KasirPalette.gold.withValues(alpha: 0.45),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isLunas
                          ? LucideIcons.checkCircle2
                          : LucideIcons.clock,
                      size: 13,
                      color: isLunas
                          ? _KasirPalette.success
                          : _KasirPalette.goldDark,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      isLunas ? 'LUNAS' : 'BELUM BAYAR',
                      style: GoogleFonts.inter(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: isLunas
                            ? _KasirPalette.success
                            : _KasirPalette.goldDark,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Rincian Nominal Box
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: _KasirPalette.tileSoft,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: _KasirPalette.platinum),
            ),
            child: Column(
              children: [
                _buildNominalRow('Pokok Pajak', _currencyFormat.format(pokok)),
                const SizedBox(height: 8),
                _buildNominalRow('Denda Keterlambatan',
                    _currencyFormat.format(denda)),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        _KasirPalette.oxfordNavy,
                        _KasirPalette.deepBlack,
                      ],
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
                          color: _KasirPalette.textOnDark,
                        ),
                      ),
                      Text(
                        _currencyFormat.format(total),
                        style: GoogleFonts.inter(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: _KasirPalette.gold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          if (!isLunas) ...[
            const SizedBox(height: 16),
            Text(
              'Metode Penerimaan Loket',
              style: GoogleFonts.inter(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: _KasirPalette.oxfordNavy,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: _metodeOptions.map((opt) {
                final bool isSelected = _selectedMetode == opt.$1;
                return Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(
                      right: opt == _metodeOptions.last ? 0 : 8,
                    ),
                    child: GestureDetector(
                      onTap: () => setState(() => _selectedMetode = opt.$1),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? _KasirPalette.oxfordNavy
                              : _KasirPalette.tileSoft,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isSelected
                                ? _KasirPalette.oxfordNavy
                                : _KasirPalette.platinum,
                          ),
                        ),
                        child: Column(
                          children: [
                            Icon(
                              opt.$3,
                              size: 16,
                              color: isSelected
                                  ? _KasirPalette.gold
                                  : _KasirPalette.oxfordNavy,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              opt.$2,
                              style: GoogleFonts.inter(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: isSelected
                                    ? _KasirPalette.textOnDark
                                    : _KasirPalette.oxfordNavy,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ],

          const SizedBox(height: 18),

          // Primary Action Button
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton.icon(
              onPressed: _isProcessing
                  ? null
                  : (isLunas
                      ? (_lastNomorTransaksi != null
                          ? () => _showReceiptDialog(
                                _lastNomorTransaksi!,
                                total,
                              )
                          : null)
                      : _prosesPembayaran),
              icon: _isProcessing
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.3,
                        color: _KasirPalette.deepBlack,
                      ),
                    )
                  : Icon(
                      isLunas
                          ? LucideIcons.checkCircle2
                          : LucideIcons.printer,
                      size: 18,
                    ),
              label: Text(
                isLunas
                    ? (_lastNomorTransaksi != null
                        ? 'Lihat Resi Transaksi'
                        : 'Tagihan Sudah Lunas')
                    : 'Terima Pembayaran & Terbitkan Resi',
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: isLunas
                    ? _KasirPalette.oxfordNavy
                    : _KasirPalette.gold,
                foregroundColor: isLunas
                    ? _KasirPalette.gold
                    : _KasirPalette.deepBlack,
                disabledBackgroundColor: _KasirPalette.tileSoft,
                disabledForegroundColor: _KasirPalette.textMuted,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                textStyle: GoogleFonts.inter(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNominalRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 12.5,
            color: _KasirPalette.textMuted,
          ),
        ),
        Text(
          value,
          style: GoogleFonts.inter(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: _KasirPalette.deepBlack,
          ),
        ),
      ],
    );
  }

  Widget _buildLoadingState() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 48),
      decoration: BoxDecoration(
        color: _KasirPalette.cardSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _KasirPalette.platinum),
      ),
      child: Column(
        children: [
          const CircularProgressIndicator(
            strokeWidth: 2.4,
            color: _KasirPalette.gold,
          ),
          const SizedBox(height: 14),
          Text(
            'Mencari data objek pajak & tagihan...',
            style: GoogleFonts.inter(
              fontSize: 13,
              color: _KasirPalette.textMuted,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
      decoration: BoxDecoration(
        color: _KasirPalette.cardSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _KasirPalette.platinum),
      ),
      child: Column(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: _KasirPalette.oxfordNavy,
              borderRadius: BorderRadius.circular(15),
            ),
            child: const Icon(
              LucideIcons.receipt,
              size: 24,
              color: _KasirPalette.gold,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Loket Siap Memproses Pembayaran',
            style: GoogleFonts.inter(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: _KasirPalette.deepBlack,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Masukkan 18 digit NOP di atas atau pilih salah satu NOP terdaftar untuk melihat tagihan.',
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              fontSize: 12,
              color: _KasirPalette.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}
