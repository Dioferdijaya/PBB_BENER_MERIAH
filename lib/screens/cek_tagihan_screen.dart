import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:pbb_mobile/screens/bayar_screen.dart';
import 'package:pbb_mobile/screens/cetak_esppt_screen.dart';
import 'package:pbb_mobile/screens/metode_pembayaran_screen.dart';
import 'package:pbb_mobile/screens/profil_user_screen.dart';

/// Palet "Black and Gold Elegance" selaras dengan DashboardScreen
/// (menggunakan latar soft off-white, tanpa #FFFFFF murni).
class _CekTagihanPalette {
  static const Color bgSoftWhite = Color(0xFFF6F7F6);
  static const Color cardSurface = Color(0xFFFAFAFA);
  static const Color platinum = Color(0xFFE5E5E5);
  static const Color tileSoft = Color(0xFFECECEC);
  static const Color gold = Color(0xFFFCA311);
  static const Color oxfordNavy = Color(0xFF14213D);
  static const Color deepBlack = Color(0xFF000000);
  static const Color textMuted = Color(0xFF6B7280);
  static const Color textOnDark = Color(0xFFF2F2F2);
  static const Color textOnDarkMuted = Color(0xFFB8C0CC);
}

class CekTagihanScreen extends StatefulWidget {
  const CekTagihanScreen({super.key});

  @override
  State<CekTagihanScreen> createState() => _CekTagihanScreenState();
}

class _CekTagihanScreenState extends State<CekTagihanScreen>
    with SingleTickerProviderStateMixin {
  final _nopController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  final _currencyFormat = NumberFormat('#,###', 'id_ID');

  bool _isSearching = false;
  bool _isLoadingMine = true;

  // Data objek pajak milik user (default list agar layar langsung informatif)
  List<Map<String, dynamic>> _myObjekList = [];

  // Hasil pencarian NOP spesifik
  Map<String, dynamic>? _hasilObjekPajak;
  bool _sudahCari = false;
  String? _pesanError;

  // Favorit / tandai lokal untuk tombol ikon lingkaran pertama
  final Set<String> _bookmarkedIds = {};

  late final AnimationController _animController;
  late final Animation<Offset> _slideAnimation;
  late final Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _fetchMyObjekPajak();

    _animController = AnimationController(
      duration: const Duration(milliseconds: 450),
      vsync: this,
    );
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.1),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOutCubic,
    ));
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeOut),
    );
    _animController.forward();
  }

  @override
  void dispose() {
    _nopController.dispose();
    _animController.dispose();
    super.dispose();
  }

  Future<void> _fetchMyObjekPajak() async {
    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user == null) {
        if (mounted) setState(() => _isLoadingMine = false);
        return;
      }

      final userData = await Supabase.instance.client
          .from('users')
          .select('id')
          .or('auth_id.eq.${user.id},id.eq.${user.id}')
          .maybeSingle();

      if (userData == null) {
        if (mounted) setState(() => _isLoadingMine = false);
        return;
      }

      final data = await Supabase.instance.client
          .from('objek_pajak')
          .select(
              '*, kecamatan:kecamatan_id(nama), desa:desa_id(nama), wajib_pajak:wajib_pajak_id(nama_lengkap), tagihan_pajak(*)')
          .eq('wajib_pajak_id', userData['id'])
          .order('created_at', ascending: false);

      if (mounted) {
        setState(() {
          _myObjekList = List<Map<String, dynamic>>.from(data);
          _isLoadingMine = false;
        });
      }
    } catch (e) {
      debugPrint('Error fetch objek pajak di CekTagihanScreen: $e');
      if (mounted) setState(() => _isLoadingMine = false);
    }
  }

  Future<void> _cariTagihan() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSearching = true;
      _hasilObjekPajak = null;
      _sudahCari = false;
      _pesanError = null;
    });

    try {
      final nopInput = _nopController.text.trim();

      final result = await Supabase.instance.client
          .from('objek_pajak')
          .select(
              '*, kecamatan:kecamatan_id(nama), desa:desa_id(nama), wajib_pajak:wajib_pajak_id(nama_lengkap), tagihan_pajak(*)')
          .eq('nop', nopInput)
          .maybeSingle();

      if (!mounted) return;
      setState(() {
        _isSearching = false;
        _sudahCari = true;
        _hasilObjekPajak = result;
        if (result == null) {
          _pesanError =
              'Objek pajak dengan NOP "$nopInput" tidak ditemukan.';
        }
      });
    } catch (e) {
      debugPrint('Error cari tagihan: $e');
      if (!mounted) return;
      setState(() {
        _isSearching = false;
        _sudahCari = true;
        _pesanError =
            'Terjadi kesalahan saat mencari data. Silakan coba lagi.';
      });
    }
  }

  String _formatNop(String nop) {
    final clean = nop.replaceAll(RegExp(r'[^0-9]'), '');
    if (clean.length != 18) return nop;
    return '${clean.substring(0, 2)}.${clean.substring(2, 4)}.${clean.substring(4, 7)}.'
        '${clean.substring(7, 10)}.${clean.substring(10, 13)}-${clean.substring(13, 17)}.${clean.substring(17)}';
  }

  Map<String, dynamic>? _getTagihanTahunIni(Map<String, dynamic> op) {
    final tahunIni = DateTime.now().year;
    final tagihanList = op['tagihan_pajak'] as List<dynamic>?;
    if (tagihanList != null) {
      for (final t in tagihanList) {
        if (t['tahun_pajak'] == tahunIni) {
          return Map<String, dynamic>.from(t as Map);
        }
      }
    }
    return null;
  }

  bool _isLunas(Map<String, dynamic> op) {
    final t = _getTagihanTahunIni(op);
    return t != null && t['status'] == 'lunas';
  }

  double _getPokok(Map<String, dynamic> op) {
    final t = _getTagihanTahunIni(op);
    if (t != null) {
      return (t['pokok_pajak'] ?? 0).toDouble();
    }
    final njopTanah =
        (num.tryParse(op['njop_tanah']?.toString() ?? '0') ?? 0).toDouble();
    final njopBangunan =
        (num.tryParse(op['njop_bangunan']?.toString() ?? '0') ?? 0).toDouble();
    return njopTanah + njopBangunan;
  }

  double _getDenda(Map<String, dynamic> op) {
    final t = _getTagihanTahunIni(op);
    if (t != null) {
      return (t['denda'] ?? 0).toDouble();
    }
    return 0;
  }

  double get _totalTunggakanSaya {
    double total = 0;
    for (final op in _myObjekList) {
      if ((op['status'] ?? 'aktif') == 'aktif' && !_isLunas(op)) {
        total += _getPokok(op) + _getDenda(op);
      }
    }
    return total;
  }

  int get _unpaidCountSaya {
    return _myObjekList
        .where((op) => (op['status'] ?? 'aktif') == 'aktif' && !_isLunas(op))
        .length;
  }

  Future<void> _openAndRefresh(Widget screen) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => screen),
    );
    if (mounted) {
      await _fetchMyObjekPajak();
      if (_sudahCari && _nopController.text.trim().length == 18) {
        await _cariTagihan();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final displayedList = _sudahCari
        ? (_hasilObjekPajak != null ? [_hasilObjekPajak!] : <Map<String, dynamic>>[])
        : _myObjekList;

    return Scaffold(
      backgroundColor: _CekTagihanPalette.bgSoftWhite,
      body: SafeArea(
        child: Column(
          children: [
            // ── Top App Bar (Referensi: ikon kiri, judul bold, ikon kanan + avatar) ──
            _buildTopBar(),
            // ── Body ──
            Expanded(
              child: RefreshIndicator(
                color: _CekTagihanPalette.gold,
                backgroundColor: _CekTagihanPalette.oxfordNavy,
                onRefresh: _fetchMyObjekPajak,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(
                    parent: BouncingScrollPhysics(),
                  ),
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                  child: SlideTransition(
                    position: _slideAnimation,
                    child: FadeTransition(
                      opacity: _fadeAnimation,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // ── Hero Banner Card (Referensi: Dark banner + mini phone preview) ──
                          _buildHeroBanner(),
                          const SizedBox(height: 16),

                          // ── Pencarian NOP 18 Digit ──
                          _buildNopSearchBar(),
                          const SizedBox(height: 22),

                          // ── Section Header ("Tagihan PBB-P2" / "Hasil Pencarian") ──
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                _sudahCari
                                    ? 'Hasil Pencarian NOP'
                                    : 'Tagihan PBB-P2',
                                style: GoogleFonts.inter(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                  color: _CekTagihanPalette.deepBlack,
                                  letterSpacing: -0.3,
                                ),
                              ),
                              if (_sudahCari)
                                GestureDetector(
                                  onTap: () {
                                    _nopController.clear();
                                    setState(() {
                                      _sudahCari = false;
                                      _hasilObjekPajak = null;
                                      _pesanError = null;
                                    });
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 10, vertical: 5),
                                    decoration: BoxDecoration(
                                      color: _CekTagihanPalette.tileSoft,
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      'Lihat Semua',
                                      style: GoogleFonts.inter(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w600,
                                        color: _CekTagihanPalette.oxfordNavy,
                                      ),
                                    ),
                                  ),
                                )
                              else
                                Text(
                                  '${displayedList.length} Objek',
                                  style: GoogleFonts.inter(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: _CekTagihanPalette.textMuted,
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 14),

                          // ── Daftar Kartu Tagihan (Tata Letak Referensi) ──
                          if (_isSearching || (!_sudahCari && _isLoadingMine))
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 40),
                              child: Center(
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.2,
                                  color: _CekTagihanPalette.gold,
                                ),
                              ),
                            )
                          else if (_sudahCari && _hasilObjekPajak == null)
                            _buildNotFoundCard()
                          else if (displayedList.isEmpty)
                            _buildEmptyMineCard()
                          else
                            ...displayedList.asMap().entries.map((entry) {
                              return Padding(
                                padding: EdgeInsets.only(
                                  bottom: entry.key < displayedList.length - 1
                                      ? 14
                                      : 0,
                                ),
                                child: _buildTagihanDealCard(entry.value),
                              );
                            }),
                        ],
                      ),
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

  // ══════════════════════════════════════════
  // ── 1. Top Bar (Referensi: Menu/Back + Title + Bag/Bill + Avatar) ──
  // ══════════════════════════════════════════
  Widget _buildTopBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 8, 16, 8),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.maybePop(context),
            icon: const Icon(
              LucideIcons.arrowLeft,
              size: 21,
              color: _CekTagihanPalette.deepBlack,
            ),
          ),
          const SizedBox(width: 4),
          Text(
            'Cek Tagihan',
            style: GoogleFonts.inter(
              fontSize: 19,
              fontWeight: FontWeight.w800,
              color: _CekTagihanPalette.deepBlack,
              letterSpacing: -0.3,
            ),
          ),
          const Spacer(),
          GestureDetector(
            onTap: () => _openAndRefresh(const BayarScreen()),
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: _CekTagihanPalette.tileSoft,
                shape: BoxShape.circle,
                border: Border.all(color: _CekTagihanPalette.platinum),
              ),
              child: Stack(
                alignment: Alignment.center,
                clipBehavior: Clip.none,
                children: [
                  const Icon(
                    LucideIcons.receipt,
                    size: 18,
                    color: _CekTagihanPalette.oxfordNavy,
                  ),
                  if (_unpaidCountSaya > 0)
                    Positioned(
                      top: -2,
                      right: -2,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 5, vertical: 1),
                        decoration: BoxDecoration(
                          color: _CekTagihanPalette.gold,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: _CekTagihanPalette.bgSoftWhite,
                            width: 1.2,
                          ),
                        ),
                        child: Text(
                          '$_unpaidCountSaya',
                          style: GoogleFonts.inter(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                            color: _CekTagihanPalette.deepBlack,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 10),
          GestureDetector(
            onTap: () => _openAndRefresh(const ProfilUserScreen()),
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: _CekTagihanPalette.oxfordNavy,
                shape: BoxShape.circle,
                border: Border.all(
                  color: _CekTagihanPalette.gold,
                  width: 1.5,
                ),
              ),
              child: const Icon(
                LucideIcons.user,
                size: 18,
                color: _CekTagihanPalette.gold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════
  // ── 2. Hero Banner (Referensi: Dark card + floating mini dashboard preview) ──
  // ══════════════════════════════════════════
  Widget _buildHeroBanner() {
    final tahunIni = DateTime.now().year;
    final totalStr = _currencyFormat.format(_totalTunggakanSaya.toInt());

    return Container(
      height: 168,
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            _CekTagihanPalette.oxfordNavy,
            Color(0xFF0C1427),
            _CekTagihanPalette.deepBlack,
          ],
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: _CekTagihanPalette.oxfordNavy.withValues(alpha: 0.22),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Stack(
          children: [
            // Soft curved gold glow wave
            Positioned(
              left: -30,
              bottom: -45,
              child: Container(
                width: 180,
                height: 140,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      _CekTagihanPalette.gold.withValues(alpha: 0.16),
                      _CekTagihanPalette.gold.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              right: -20,
              top: -20,
              child: Container(
                width: 150,
                height: 150,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      _CekTagihanPalette.gold.withValues(alpha: 0.2),
                      _CekTagihanPalette.gold.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
            ),
            // Konten kiri + mini card preview di kanan (seperti referensi)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 16, 18),
              child: Row(
                children: [
                  Expanded(
                    flex: 11,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'Cara Cepat Cek\nTagihan PBB-P2',
                          style: GoogleFonts.inter(
                            fontSize: 19,
                            fontWeight: FontWeight.w700,
                            color: _CekTagihanPalette.textOnDark,
                            height: 1.2,
                            letterSpacing: -0.4,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'SPPT DIGITAL $tahunIni',
                          style: GoogleFonts.inter(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: _CekTagihanPalette.gold,
                            letterSpacing: 1.1,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Cari dengan 18 digit NOP atau pantau langsung tagihan terdaftar Anda.',
                          style: GoogleFonts.inter(
                            fontSize: 10.5,
                            color: _CekTagihanPalette.textOnDarkMuted,
                            height: 1.35,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  // Mini floating preview card di kanan (mengadaptasi mini phone di referensi)
                  Container(
                    width: 122,
                    padding: const EdgeInsets.all(11),
                    decoration: BoxDecoration(
                      color: _CekTagihanPalette.cardSurface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: _CekTagihanPalette.gold.withValues(alpha: 0.45),
                        width: 1,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: _CekTagihanPalette.deepBlack
                              .withValues(alpha: 0.35),
                          blurRadius: 12,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: _CekTagihanPalette.oxfordNavy,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                'AKTIF',
                                style: GoogleFonts.inter(
                                  fontSize: 8,
                                  fontWeight: FontWeight.w700,
                                  color: _CekTagihanPalette.gold,
                                ),
                              ),
                            ),
                            const Icon(
                              LucideIcons.shieldCheck,
                              size: 13,
                              color: _CekTagihanPalette.oxfordNavy,
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Tunggakan',
                          style: GoogleFonts.inter(
                            fontSize: 9.5,
                            color: _CekTagihanPalette.textMuted,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Rp $totalStr',
                          style: GoogleFonts.inter(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            color: _CekTagihanPalette.deepBlack,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 8),
                        // Mini progress indicator
                        Row(
                          children: [
                            Expanded(
                              child: Container(
                                height: 5,
                                decoration: BoxDecoration(
                                  color: _CekTagihanPalette.gold,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                            ),
                            const SizedBox(width: 3),
                            Expanded(
                              child: Container(
                                height: 5,
                                decoration: BoxDecoration(
                                  color: _unpaidCountSaya == 0
                                      ? _CekTagihanPalette.gold
                                      : _CekTagihanPalette.platinum,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${_myObjekList.length} NOP • $_unpaidCountSaya Belum',
                          style: GoogleFonts.inter(
                            fontSize: 9,
                            fontWeight: FontWeight.w600,
                            color: _CekTagihanPalette.oxfordNavy,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ══════════════════════════════════════════
  // ── 3. Pencarian NOP 18 Digit ──
  // ══════════════════════════════════════════
  Widget _buildNopSearchBar() {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TextFormField(
                  controller: _nopController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(18),
                  ],
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: _CekTagihanPalette.deepBlack,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Masukkan 18 digit NOP...',
                    hintStyle: GoogleFonts.inter(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w400,
                      color: _CekTagihanPalette.textMuted,
                    ),
                    prefixIcon: const Icon(
                      LucideIcons.hash,
                      size: 17,
                      color: _CekTagihanPalette.oxfordNavy,
                    ),
                    suffixIcon: _nopController.text.isNotEmpty
                        ? GestureDetector(
                            onTap: () {
                              _nopController.clear();
                              setState(() {
                                _sudahCari = false;
                                _hasilObjekPajak = null;
                                _pesanError = null;
                              });
                            },
                            child: const Icon(
                              LucideIcons.x,
                              size: 16,
                              color: _CekTagihanPalette.textMuted,
                            ),
                          )
                        : null,
                    filled: true,
                    fillColor: _CekTagihanPalette.tileSoft,
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 13),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide:
                          const BorderSide(color: _CekTagihanPalette.platinum),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide:
                          const BorderSide(color: _CekTagihanPalette.platinum),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(
                        color: _CekTagihanPalette.oxfordNavy,
                        width: 1.4,
                      ),
                    ),
                    errorBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(
                        color: _CekTagihanPalette.gold,
                        width: 1.4,
                      ),
                    ),
                  ),
                  onChanged: (_) => setState(() {}),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'NOP wajib diisi';
                    }
                    if (value.length < 18) {
                      return 'NOP harus 18 digit angka';
                    }
                    return null;
                  },
                ),
              ),
              const SizedBox(width: 10),
              SizedBox(
                height: 48,
                child: ElevatedButton(
                  onPressed: _isSearching ? null : _cariTagihan,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _CekTagihanPalette.gold,
                    foregroundColor: _CekTagihanPalette.deepBlack,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: _isSearching
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: _CekTagihanPalette.deepBlack,
                          ),
                        )
                      : Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(LucideIcons.search, size: 16),
                            const SizedBox(width: 6),
                            Text(
                              'Cari',
                              style: GoogleFonts.inter(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════
  // ── 4. Kartu Tagihan (Tata Letak Persis Referensi "Long-term earning") ──
  // ══════════════════════════════════════════
  Widget _buildTagihanDealCard(Map<String, dynamic> op) {
    final tahunIni = DateTime.now().year;
    final idKey = op['id']?.toString() ?? op['nop']?.toString() ?? '';
    final nop = (op['nop'] ?? '-').toString();
    final statusObjek = (op['status'] ?? 'aktif').toString();
    final isAktif = statusObjek == 'aktif';
    final isLunas = _isLunas(op);
    final rawJenis = (op['jenis_bangunan'] ?? 'Objek Pajak').toString();
    final jenisLabel = rawJenis.isNotEmpty
        ? rawJenis[0].toUpperCase() + rawJenis.substring(1)
        : 'Objek Pajak';
    final namaKec = op['kecamatan']?['nama']?.toString() ?? '';
    final namaDesa = op['desa']?['nama']?.toString() ?? '';
    final wilayahLabel = [namaDesa, namaKec].where((s) => s.isNotEmpty).join(', ');

    final pokok = _getPokok(op);
    final denda = _getDenda(op);
    final total = pokok + denda;
    final tagihan = _getTagihanTahunIni(op);

    final jatuhTempo = DateTime(tahunIni, 8, 31);
    final sisaHari = jatuhTempo.difference(DateTime.now()).inDays;
    final lewatTempo = sisaHari < 0;
    final isBookmarked = _bookmarkedIds.contains(idKey);

    // 3-segment progress bar logic (referensi: 3 bar horizontal tebal)
    // Lunas = 3 segmen emas, Belum bayar belum tempo = 2 segmen emas,
    // Lewat tempo = 1 segmen navy + 1 segmen emas, Non-aktif = 1 segmen navy
    final List<Color> segmentColors;
    if (!isAktif) {
      segmentColors = const [
        _CekTagihanPalette.oxfordNavy,
        _CekTagihanPalette.platinum,
        _CekTagihanPalette.platinum,
      ];
    } else if (isLunas) {
      segmentColors = const [
        _CekTagihanPalette.gold,
        _CekTagihanPalette.gold,
        _CekTagihanPalette.gold,
      ];
    } else if (lewatTempo) {
      segmentColors = const [
        _CekTagihanPalette.oxfordNavy,
        _CekTagihanPalette.gold,
        _CekTagihanPalette.platinum,
      ];
    } else {
      segmentColors = const [
        _CekTagihanPalette.gold,
        _CekTagihanPalette.gold,
        _CekTagihanPalette.platinum,
      ];
    }

    return GestureDetector(
      onTap: () => _showDetailBottomSheet(op),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: _CekTagihanPalette.cardSurface,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: _CekTagihanPalette.platinum,
            width: 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: _CekTagihanPalette.deepBlack.withValues(alpha: 0.03),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Row 1: Title + Subtitle + 2 Circular Buttons (Persis Referensi)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        wilayahLabel.isNotEmpty
                            ? '$jenisLabel • $wilayahLabel'
                            : '$jenisLabel PBB-P2',
                        style: GoogleFonts.inter(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                          color: _CekTagihanPalette.deepBlack,
                          letterSpacing: -0.2,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${_formatNop(nop)} • SPPT $tahunIni',
                        style: GoogleFonts.inter(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w400,
                          color: _CekTagihanPalette.textMuted,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                // Circle Button 1 (Bookmark / Tandai)
                GestureDetector(
                  onTap: () {
                    setState(() {
                      if (isBookmarked) {
                        _bookmarkedIds.remove(idKey);
                      } else {
                        _bookmarkedIds.add(idKey);
                      }
                    });
                  },
                  child: Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: isBookmarked
                          ? _CekTagihanPalette.gold.withValues(alpha: 0.16)
                          : _CekTagihanPalette.cardSurface,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isBookmarked
                            ? _CekTagihanPalette.gold
                            : _CekTagihanPalette.platinum,
                        width: 1.2,
                      ),
                    ),
                    child: Icon(
                      LucideIcons.bookmark,
                      size: 16,
                      color: isBookmarked
                          ? _CekTagihanPalette.gold
                          : _CekTagihanPalette.oxfordNavy,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                // Circle Button 2 (Arrow Up Right -> Bayar / Cetak e-SPPT)
                GestureDetector(
                  onTap: () {
                    if (!isAktif) {
                      _showDetailBottomSheet(op);
                    } else if (isLunas) {
                      _openAndRefresh(const CetakEspptScreen());
                    } else {
                      _openAndRefresh(
                        MetodePembayaranScreen(
                          objekPajak: op,
                          tagihan: tagihan,
                          totalNominal: total,
                        ),
                      );
                    }
                  },
                  child: Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: isAktif && !isLunas
                          ? _CekTagihanPalette.oxfordNavy
                          : _CekTagihanPalette.cardSurface,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isAktif && !isLunas
                            ? _CekTagihanPalette.oxfordNavy
                            : _CekTagihanPalette.platinum,
                        width: 1.2,
                      ),
                    ),
                    child: Icon(
                      LucideIcons.arrowUpRight,
                      size: 17,
                      color: isAktif && !isLunas
                          ? _CekTagihanPalette.gold
                          : _CekTagihanPalette.oxfordNavy,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Row 2: 3-Column Metrics (Referensi: Amount | Monthly payment | Duration)
            Row(
              children: [
                Expanded(
                  child: _buildMetricColumn(
                    'Total Tagihan',
                    'Rp ${_currencyFormat.format(total.toInt())}',
                  ),
                ),
                Expanded(
                  child: _buildMetricColumn(
                    'Pokok Pajak',
                    'Rp ${_currencyFormat.format(pokok.toInt())}',
                  ),
                ),
                Expanded(
                  child: _buildMetricColumn(
                    'Status',
                    !isAktif
                        ? statusObjek.toUpperCase()
                        : (isLunas ? 'Lunas' : 'Belum Lunas'),
                    alignEnd: true,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Row 3: 3-Segment Progress Bar (Persis Referensi!)
            Row(
              children: [
                Expanded(
                  child: Container(
                    height: 9,
                    decoration: BoxDecoration(
                      color: segmentColors[0],
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Container(
                    height: 9,
                    decoration: BoxDecoration(
                      color: segmentColors[1],
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Container(
                    height: 9,
                    decoration: BoxDecoration(
                      color: segmentColors[2],
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Row 4: Footer Meta + Dark Pill Badge di Tengah (Referensi: Last 4w | Fees [$25] | Since Mar 25)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  isLunas
                      ? 'Terverifikasi'
                      : (lewatTempo
                          ? 'Lewat ${sisaHari.abs()} hr'
                          : 'Sisa $sisaHari hr'),
                  style: GoogleFonts.inter(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                    color: _CekTagihanPalette.textMuted,
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Denda',
                      style: GoogleFonts.inter(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                        color: _CekTagihanPalette.textMuted,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: _CekTagihanPalette.oxfordNavy,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        denda > 0
                            ? 'Rp ${_currencyFormat.format(denda.toInt())}'
                            : 'Rp 0',
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: denda > 0
                              ? _CekTagihanPalette.gold
                              : _CekTagihanPalette.textOnDark,
                        ),
                      ),
                    ),
                  ],
                ),
                Text(
                  'Tempo 31 Agt',
                  style: GoogleFonts.inter(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                    color: _CekTagihanPalette.textMuted,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetricColumn(
    String label,
    String value, {
    bool alignEnd = false,
  }) {
    return Column(
      crossAxisAlignment:
          alignEnd ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 11,
            fontWeight: FontWeight.w400,
            color: _CekTagihanPalette.textMuted,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 3),
        Text(
          value,
          style: GoogleFonts.inter(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: _CekTagihanPalette.deepBlack,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }

  // ══════════════════════════════════════════
  // ── 5. Bottom Sheet Detail NJOP & Bayar ──
  // ══════════════════════════════════════════
  void _showDetailBottomSheet(Map<String, dynamic> op) {
    final nop = (op['nop'] ?? '-').toString();
    final alamat = (op['alamat_objek'] ?? '-').toString();
    final status = (op['status'] ?? 'aktif').toString();
    final isAktif = status == 'aktif';
    final isLunas = _isLunas(op);
    final rawJenis = (op['jenis_bangunan'] ?? '-').toString();
    final jenisLabel = rawJenis.isNotEmpty
        ? rawJenis[0].toUpperCase() + rawJenis.substring(1)
        : '-';
    final namaWP = op['wajib_pajak']?['nama_lengkap']?.toString() ?? '-';
    final namaKec = op['kecamatan']?['nama']?.toString() ?? '-';
    final namaDesa = op['desa']?['nama']?.toString() ?? '-';

    final luasTanah =
        (num.tryParse(op['luas_tanah']?.toString() ?? '0') ?? 0).toDouble();
    final luasBangunan =
        (num.tryParse(op['luas_bangunan']?.toString() ?? '0') ?? 0).toDouble();
    final njopTanahM2 =
        (num.tryParse(op['njop_tanah_per_m2']?.toString() ?? '0') ?? 0)
            .toDouble();
    final njopBangunanM2 =
        (num.tryParse(op['njop_bangunan_per_m2']?.toString() ?? '0') ?? 0)
            .toDouble();
    final njopTanah =
        (num.tryParse(op['njop_tanah']?.toString() ?? '0') ?? 0).toDouble();
    final njopBangunan =
        (num.tryParse(op['njop_bangunan']?.toString() ?? '0') ?? 0).toDouble();

    final pokok = _getPokok(op);
    final denda = _getDenda(op);
    final total = pokok + denda;
    final tagihan = _getTagihanTahunIni(op);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: _CekTagihanPalette.cardSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 26),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: _CekTagihanPalette.platinum,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Rincian Objek & Tagihan',
                          style: GoogleFonts.inter(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: _CekTagihanPalette.deepBlack,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _formatNop(nop),
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            color: _CekTagihanPalette.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: isLunas
                          ? _CekTagihanPalette.oxfordNavy
                          : _CekTagihanPalette.gold,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      !isAktif
                          ? status.toUpperCase()
                          : (isLunas ? 'LUNAS' : 'BELUM BAYAR'),
                      style: GoogleFonts.inter(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: isLunas
                            ? _CekTagihanPalette.gold
                            : _CekTagihanPalette.deepBlack,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Container(height: 1, color: _CekTagihanPalette.platinum),
              const SizedBox(height: 14),
              _buildSheetRow('Wajib Pajak', namaWP),
              _buildSheetRow('Alamat Objek', alamat),
              _buildSheetRow('Kecamatan / Desa', '$namaKec, $namaDesa'),
              _buildSheetRow('Jenis Bangunan', jenisLabel),
              const SizedBox(height: 8),
              Container(height: 1, color: _CekTagihanPalette.platinum),
              const SizedBox(height: 12),
              Text(
                'Rincian NJOP',
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: _CekTagihanPalette.deepBlack,
                ),
              ),
              const SizedBox(height: 8),
              _buildSheetRow(
                'Tanah (${_currencyFormat.format(luasTanah.toInt())} m² × Rp ${_currencyFormat.format(njopTanahM2.toInt())})',
                'Rp ${_currencyFormat.format(njopTanah.toInt())}',
              ),
              _buildSheetRow(
                'Bangunan (${_currencyFormat.format(luasBangunan.toInt())} m² × Rp ${_currencyFormat.format(njopBangunanM2.toInt())})',
                'Rp ${_currencyFormat.format(njopBangunan.toInt())}',
              ),
              const SizedBox(height: 8),
              Container(height: 1, color: _CekTagihanPalette.platinum),
              const SizedBox(height: 12),
              _buildSheetRow(
                  'Pokok Pajak', 'Rp ${_currencyFormat.format(pokok.toInt())}'),
              _buildSheetRow(
                  'Denda', 'Rp ${_currencyFormat.format(denda.toInt())}'),
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Total Tagihan',
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: _CekTagihanPalette.deepBlack,
                    ),
                  ),
                  Text(
                    'Rp ${_currencyFormat.format(total.toInt())}',
                    style: GoogleFonts.inter(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: _CekTagihanPalette.oxfordNavy,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              if (isAktif)
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      if (isLunas) {
                        _openAndRefresh(const CetakEspptScreen());
                      } else {
                        _openAndRefresh(
                          MetodePembayaranScreen(
                            objekPajak: op,
                            tagihan: tagihan,
                            totalNominal: total,
                          ),
                        );
                      }
                    },
                    icon: Icon(
                      isLunas ? LucideIcons.printer : LucideIcons.creditCard,
                      size: 17,
                    ),
                    label: Text(
                      isLunas ? 'Cetak e-SPPT' : 'Bayar Sekarang',
                      style: GoogleFonts.inter(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isLunas
                          ? _CekTagihanPalette.oxfordNavy
                          : _CekTagihanPalette.gold,
                      foregroundColor: isLunas
                          ? _CekTagihanPalette.textOnDark
                          : _CekTagihanPalette.deepBlack,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSheetRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 12,
                color: _CekTagihanPalette.textMuted,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: GoogleFonts.inter(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: _CekTagihanPalette.deepBlack,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNotFoundCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: _CekTagihanPalette.cardSurface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _CekTagihanPalette.platinum, width: 1.2),
      ),
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: const BoxDecoration(
              color: _CekTagihanPalette.tileSoft,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              LucideIcons.searchX,
              color: _CekTagihanPalette.oxfordNavy,
              size: 26,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Data Tidak Ditemukan',
            style: GoogleFonts.inter(
              fontSize: 15.5,
              fontWeight: FontWeight.w700,
              color: _CekTagihanPalette.deepBlack,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            _pesanError ?? 'Objek pajak tidak ditemukan.',
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              fontSize: 12.5,
              color: _CekTagihanPalette.textMuted,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyMineCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: _CekTagihanPalette.cardSurface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _CekTagihanPalette.platinum, width: 1.2),
      ),
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: const BoxDecoration(
              color: _CekTagihanPalette.tileSoft,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              LucideIcons.fileSearch,
              color: _CekTagihanPalette.oxfordNavy,
              size: 26,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Belum Ada Tagihan Terdaftar',
            style: GoogleFonts.inter(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: _CekTagihanPalette.deepBlack,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Masukkan 18 digit NOP pada kolom pencarian di atas untuk memeriksa tagihan PBB-P2.',
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              fontSize: 12.5,
              color: _CekTagihanPalette.textMuted,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}
