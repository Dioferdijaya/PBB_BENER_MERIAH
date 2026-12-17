import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pbb_mobile/screens/cek_tagihan_screen.dart';
import 'package:pbb_mobile/screens/riwayat_screen.dart';
import 'package:pbb_mobile/screens/cetak_esppt_screen.dart';
import 'package:pbb_mobile/screens/mutasi_screen.dart';
import 'package:pbb_mobile/screens/bantuan_layanan_screen.dart';
import 'package:pbb_mobile/screens/lokasi_bayar_screen.dart';
import 'package:pbb_mobile/screens/lapor_masalah_screen.dart';
import 'package:pbb_mobile/screens/bayar_screen.dart';
import 'package:pbb_mobile/screens/metode_pembayaran_screen.dart';
import 'package:pbb_mobile/screens/profil_user_screen.dart';
import 'package:pbb_mobile/screens/pengajuan_objek_baru_screen.dart';
import 'package:pbb_mobile/screens/layanan_hub_screen.dart';
import 'package:pbb_mobile/services/esppt_offline_cache_service.dart';
import 'package:pbb_mobile/services/info_edukasi_service.dart';
import 'package:pbb_mobile/services/midtrans_service.dart';

/// Palet "Black and Gold Elegance" dengan latar belakang soft off-white dari referensi
/// (tanpa menggunakan #FFFFFF murni).
class _DashboardPalette {
  static const Color bgSoftWhite = Color(0xFFF6F7F6); // Latar belakang soft off-white (referensi atas)
  static const Color cardSurface = Color(0xFFFAFAFA); // Permukaan kartu terang lembut (bukan #FFFFFF)
  static const Color platinum = Color(0xFFE5E5E5); // #E5E5E5 dari palet gambar 2
  static const Color tileSoft = Color(0xFFECECEC); // Turunan lembut #E5E5E5 untuk tile layanan & search
  static const Color gold = Color(0xFFFCA311); // #FCA311 dari palet gambar 2
  static const Color oxfordNavy = Color(0xFF14213D); // #14213D dari palet gambar 2
  static const Color deepBlack = Color(0xFF000000); // #000000 dari palet gambar 2
  static const Color textMuted = Color(0xFF5C6473);
  static const Color textOnDark = Color(0xFFF2F2F2);
  static const Color textOnDarkMuted = Color(0xFFB8C0CC);
}

class DashboardScreen extends StatefulWidget {
  final int initialTab;
  const DashboardScreen({super.key, this.initialTab = 0});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen>
    with TickerProviderStateMixin {
  int _currentNavIndex = 0;
  final Map<int, Widget> _loadedTabs = {};
  int _currentBannerPage = 0;
  final PageController _bannerController = PageController();
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  // Animation controllers
  late final List<AnimationController> _sectionAnimControllers;
  late final List<Animation<Offset>> _slideAnimations;
  late final List<Animation<double>> _fadeAnimations;
  String _namaLengkap = 'Wajib Pajak';

  // Data objek pajak dari Supabase
  List<Map<String, dynamic>> _objekPajakList = [];
  bool _isLoadingObjekPajak = true;
  final _currencyFormat = NumberFormat('#,###', 'id_ID');

  @override
  void initState() {
    super.initState();
    _currentNavIndex = widget.initialTab.clamp(0, 3);
    if (_currentNavIndex != 0) {
      _ensureTabLoaded(_currentNavIndex);
    }
    _fetchUserName();
    _fetchObjekPajak();

    // Dengarkan perubahan data Info & Edukasi dari Admin/Cloud
    InfoEdukasiService.instance.addListener(_onInfoEdukasiChanged);
    InfoEdukasiService.instance.loadFromSupabase();

    _sectionAnimControllers = List.generate(
      7,
      (index) => AnimationController(
        duration: const Duration(milliseconds: 450),
        vsync: this,
      ),
    );

    _slideAnimations = _sectionAnimControllers.map((controller) {
      return Tween<Offset>(
        begin: const Offset(0, 0.12),
        end: Offset.zero,
      ).animate(CurvedAnimation(
        parent: controller,
        curve: Curves.easeOutCubic,
      ));
    }).toList();

    _fadeAnimations = _sectionAnimControllers.map((controller) {
      return Tween<double>(begin: 0.0, end: 1.0).animate(CurvedAnimation(
        parent: controller,
        curve: Curves.easeOut,
      ));
    }).toList();

    _startStaggeredAnimations();
  }

  Future<void> _fetchUserName() async {
    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user != null) {
        final data = await Supabase.instance.client
            .from('users')
            .select('nama_lengkap')
            .or('auth_id.eq.${user.id},id.eq.${user.id}')
            .maybeSingle();
        if (data != null && mounted) {
          setState(() {
            _namaLengkap = data['nama_lengkap'] ?? 'Wajib Pajak';
          });
        }
      }
    } catch (e) {
      debugPrint('Error fetching user name: $e');
    }
  }

  Future<void> _fetchObjekPajak() async {
    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user != null) {
        final userData = await Supabase.instance.client
            .from('users')
            .select('id, nama_lengkap, role')
            .or('auth_id.eq.${user.id},id.eq.${user.id}')
            .maybeSingle();

        if (userData != null) {
          final objekData = await Supabase.instance.client
              .from('objek_pajak')
              .select(
                  '*, wajib_pajak:wajib_pajak_id(nama_lengkap, nik, no_hp, alamat_lengkap), kecamatan:kecamatan_id(nama, kode), desa:desa_id(nama, kode), kelas_tanah:kelas_tanah_id(*), kelas_bangunan:kelas_bangunan_id(*), tagihan_pajak(*)')
              .eq('wajib_pajak_id', userData['id'])
              .eq('status', 'aktif')
              .order('created_at', ascending: false);

          final list = List<Map<String, dynamic>>.from(objekData);

          // Simpan cache offline khusus user & terbatas hanya untuk cetak e-SPPT
          await EspptOfflineCacheService.instance.saveUserEspptCache(
            userId: userData['id']?.toString() ?? user.id,
            userName: userData['nama_lengkap']?.toString() ?? _namaLengkap,
            userRole: userData['role']?.toString(),
            properties: list,
          );

          if (mounted) {
            setState(() {
              _objekPajakList = list;
              _isLoadingObjekPajak = false;
            });
          }
        } else {
          if (mounted) setState(() => _isLoadingObjekPajak = false);
        }
      } else {
        if (mounted) setState(() => _isLoadingObjekPajak = false);
      }
    } catch (e) {
      debugPrint('Error fetching objek pajak: $e');
      if (mounted) setState(() => _isLoadingObjekPajak = false);
    }
  }

  Future<void> _refreshAll() async {
    await Future.wait([
      _fetchUserName(),
      _fetchObjekPajak(),
      InfoEdukasiService.instance.loadFromSupabase(),
    ]);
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

  bool _isObjekLunas(Map<String, dynamic> op) {
    final tagihan = _getTagihanTahunIni(op);
    return tagihan != null && tagihan['status'] == 'lunas';
  }

  double _getPokokObjek(Map<String, dynamic> op) {
    final tagihan = _getTagihanTahunIni(op);
    if (tagihan != null) {
      return (tagihan['pokok_pajak'] ?? 0).toDouble();
    }
    final njopTanah =
        (num.tryParse(op['njop_tanah']?.toString() ?? '0') ?? 0).toDouble();
    final njopBangunan =
        (num.tryParse(op['njop_bangunan']?.toString() ?? '0') ?? 0).toDouble();
    return njopTanah + njopBangunan;
  }

  double _getDendaObjek(Map<String, dynamic> op) {
    final tagihan = _getTagihanTahunIni(op);
    if (tagihan != null) {
      return (tagihan['denda'] ?? 0).toDouble();
    }
    return 0;
  }

  double get _totalTunggakan {
    double total = 0;
    for (final op in _objekPajakList) {
      if (!_isObjekLunas(op)) {
        total += _getPokokObjek(op) + _getDendaObjek(op);
      }
    }
    return total;
  }

  int get _belumLunasCount {
    return _objekPajakList.where((op) => !_isObjekLunas(op)).length;
  }

  List<BulkTagihanItem> get _unpaidBulkItems {
    final items = <BulkTagihanItem>[];
    for (final op in _objekPajakList) {
      if (_isObjekLunas(op)) continue;
      items.add(
        BulkTagihanItem(
          objekPajak: op,
          tagihan: _getTagihanTahunIni(op),
          pokokPajak: _getPokokObjek(op),
          denda: _getDendaObjek(op),
        ),
      );
    }
    return items;
  }

  Future<void> _startStaggeredAnimations() async {
    for (int i = 0; i < _sectionAnimControllers.length; i++) {
      await Future.delayed(const Duration(milliseconds: 65));
      if (mounted) _sectionAnimControllers[i].forward();
    }
  }

  @override
  void dispose() {
    InfoEdukasiService.instance.removeListener(_onInfoEdukasiChanged);
    _bannerController.dispose();
    _searchController.dispose();
    for (final c in _sectionAnimControllers) {
      c.dispose();
    }
    super.dispose();
  }

  void _onInfoEdukasiChanged() {
    if (mounted) setState(() {});
  }

  Widget _buildAnimatedSection(int index, Widget child) {
    if (index >= _sectionAnimControllers.length) {
      index = _sectionAnimControllers.length - 1;
    }
    return SlideTransition(
      position: _slideAnimations[index],
      child: FadeTransition(
        opacity: _fadeAnimations[index],
        child: child,
      ),
    );
  }

  Future<void> _openAndRefresh(Widget screen) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => screen),
    );
    if (mounted) {
      _fetchObjekPajak();
    }
  }

  void _ensureTabLoaded(int index) {
    if (index == 0 || _loadedTabs.containsKey(index)) return;
    if (index == 1) {
      _loadedTabs[1] = BayarScreen(
        isTabView: true,
        onBackToHome: () => _switchNavTab(0),
      );
    } else if (index == 2) {
      _loadedTabs[2] = BantuanLayananScreen(
        isTabView: true,
        onBackToHome: () => _switchNavTab(0),
      );
    } else if (index == 3) {
      _loadedTabs[3] = ProfilUserScreen(
        isTabView: true,
        onBackToHome: () => _switchNavTab(0),
      );
    }
  }

  void _switchNavTab(int index) {
    if (_currentNavIndex == index) return;
    setState(() {
      _currentNavIndex = index;
      _ensureTabLoaded(index);
    });
    if (index == 0) {
      _fetchObjekPajak();
      _fetchUserName();
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _currentNavIndex == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _currentNavIndex != 0) {
          _switchNavTab(0);
        }
      },
      child: Scaffold(
        backgroundColor: _DashboardPalette.bgSoftWhite,
        body: IndexedStack(
          index: _currentNavIndex,
          children: [
            _buildBerandaBody(),
            _loadedTabs[1] ?? const SizedBox.shrink(),
            _loadedTabs[2] ?? const SizedBox.shrink(),
            _loadedTabs[3] ?? const SizedBox.shrink(),
          ],
        ),
        bottomNavigationBar: _buildBottomNav(),
      ),
    );
  }

  Widget _buildBerandaBody() {
    return SafeArea(
      child: RefreshIndicator(
        color: _DashboardPalette.gold,
        backgroundColor: _DashboardPalette.oxfordNavy,
        onRefresh: _refreshAll,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Top Location & Actions Header (Referensi Gambar 1) ──
              _buildAnimatedSection(0, _buildTopHeader()),

              // ── Search Bar ──
              _buildAnimatedSection(1, _buildSearchBar()),
              const SizedBox(height: 14),

              // ── Hero Banner Carousel + Dots ──
              _buildAnimatedSection(2, _buildHeroBannerCarousel()),
              const SizedBox(height: 22),

              // ── Layanan Utama (Grid 4x2) ──
              _buildAnimatedSection(3, _buildPopularServicesGrid()),
              const SizedBox(height: 24),

              // ── Objek Pajak & Tagihan Anda (Horizontal Cards) ──
              _buildAnimatedSection(4, _buildObjekPajakCarousel()),
              const SizedBox(height: 22),

              // ── Info & Edukasi Pajak ──
              _buildAnimatedSection(5, _buildInfoEdukasi()),

              // ── 4-Column Trust Feature Strip ──
              _buildAnimatedSection(6, _buildTrustFeatureStrip()),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  // ══════════════════════════════════════════
  // ── 1. Top Header (Location + Bell + Quick Bill) ──
  // ══════════════════════════════════════════
  Widget _buildTopHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              onTap: () => _openAndRefresh(const ProfilUserScreen()),
              behavior: HitTestBehavior.opaque,
              child: Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: _DashboardPalette.oxfordNavy,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      LucideIcons.mapPin,
                      size: 17,
                      color: _DashboardPalette.gold,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: Text(
                                'Kab. Bener Meriah, Aceh',
                                style: GoogleFonts.inter(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: _DashboardPalette.deepBlack,
                                  letterSpacing: -0.2,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 4),
                            const Icon(
                              LucideIcons.chevronDown,
                              size: 15,
                              color: _DashboardPalette.oxfordNavy,
                            ),
                          ],
                        ),
                        const SizedBox(height: 1),
                        Text(
                          'Halo, $_namaLengkap',
                          style: GoogleFonts.inter(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w400,
                            color: _DashboardPalette.textMuted,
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
          ),
          const SizedBox(width: 10),
          // Tombol Notifikasi
          _buildCircularHeaderIcon(
            icon: LucideIcons.bell,
            showDot: _belumLunasCount > 0,
            onTap: _showNotificationSheet,
          ),
          const SizedBox(width: 8),
          // Tombol Cepat Tagihan / Keranjang Pajak
          _buildCircularHeaderIcon(
            icon: LucideIcons.receipt,
            badgeCount: _belumLunasCount,
            onTap: () => _openAndRefresh(const BayarScreen()),
          ),
        ],
      ),
    );
  }

  Widget _buildCircularHeaderIcon({
    required IconData icon,
    bool showDot = false,
    int badgeCount = 0,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: _DashboardPalette.tileSoft,
          shape: BoxShape.circle,
          border: Border.all(
            color: _DashboardPalette.platinum,
            width: 1,
          ),
        ),
        child: Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: [
            Icon(
              icon,
              size: 18,
              color: _DashboardPalette.oxfordNavy,
            ),
            if (showDot && badgeCount == 0)
              Positioned(
                top: 8,
                right: 9,
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: _DashboardPalette.gold,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: _DashboardPalette.bgSoftWhite,
                      width: 1.5,
                    ),
                  ),
                ),
              ),
            if (badgeCount > 0)
              Positioned(
                top: -2,
                right: -2,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                  decoration: BoxDecoration(
                    color: _DashboardPalette.gold,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: _DashboardPalette.bgSoftWhite,
                      width: 1.2,
                    ),
                  ),
                  child: Text(
                    '$badgeCount',
                    style: GoogleFonts.inter(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w700,
                      color: _DashboardPalette.deepBlack,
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
  // ── 2. Search Bar (Referensi Gambar 1) ──
  // ══════════════════════════════════════════
  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        height: 46,
        decoration: BoxDecoration(
          color: _DashboardPalette.tileSoft,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _DashboardPalette.platinum, width: 1),
        ),
        child: Row(
          children: [
            const SizedBox(width: 14),
            const Icon(
              LucideIcons.search,
              size: 18,
              color: _DashboardPalette.textMuted,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                controller: _searchController,
                onChanged: (val) =>
                    setState(() => _searchQuery = val.trim().toLowerCase()),
                style: GoogleFonts.inter(
                  fontSize: 13,
                  color: _DashboardPalette.deepBlack,
                ),
                decoration: InputDecoration(
                  hintText: 'Cari layanan PBB, NOP, atau alamat...',
                  hintStyle: GoogleFonts.inter(
                    fontSize: 13,
                    color: _DashboardPalette.textMuted,
                  ),
                  border: InputBorder.none,
                  isDense: true,
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ),
            if (_searchQuery.isNotEmpty)
              GestureDetector(
                onTap: () {
                  _searchController.clear();
                  setState(() => _searchQuery = '');
                },
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 10),
                  child: Icon(
                    LucideIcons.x,
                    size: 16,
                    color: _DashboardPalette.oxfordNavy,
                  ),
                ),
              )
            else
              GestureDetector(
                onTap: () => _openAndRefresh(const CekTagihanScreen()),
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 12),
                  child: Icon(
                    LucideIcons.slidersHorizontal,
                    size: 17,
                    color: _DashboardPalette.oxfordNavy,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ══════════════════════════════════════════
  // ── 3. Hero Banner Carousel (Black & Gold Elegance) ──
  // ══════════════════════════════════════════
  Widget _buildHeroBannerCarousel() {
    final tahunIni = DateTime.now().year;
    final bool isSemuaLunas =
        _objekPajakList.isNotEmpty && _belumLunasCount == 0;
    final String totalFormatted = _currencyFormat.format(_totalTunggakan.toInt());

    final slides = [
      _HeroSlideData(
        eyebrow: _objekPajakList.isEmpty
            ? 'PBB-P2 Kab. Bener Meriah'
            : (isSemuaLunas
                ? 'Status PBB-P2 Tahun $tahunIni'
                : 'Total Tunggakan PBB $tahunIni'),
        headline: _isLoadingObjekPajak
            ? 'Memuat data...'
            : (_objekPajakList.isEmpty
                ? 'Belum Ada Objek'
                : (isSemuaLunas ? 'Semua Lunas!' : 'Rp $totalFormatted')),
        bullet1Icon: LucideIcons.zap,
        bullet1Text: _objekPajakList.isEmpty
            ? 'Ajukan pendaftaran NOP secara online'
            : (isSemuaLunas
                ? '${_objekPajakList.length} Objek Pajak aktif telah lunas'
                : '$_belumLunasCount dari ${_objekPajakList.length} Objek Pajak belum dibayar'),
        bullet2Icon: LucideIcons.shieldCheck,
        bullet2Text: 'Jatuh tempo 31 Agt $tahunIni • Bebas biaya admin',
        primaryLabel: _belumLunasCount > 1
            ? 'Bayar Semua'
            : (_belumLunasCount == 1 ? 'Bayar Sekarang' : 'Lihat Tagihan'),
        primaryIcon: LucideIcons.zap,
        onPrimaryTap: () {
          if (_belumLunasCount > 1) {
            final items = _unpaidBulkItems;
            _openAndRefresh(
              MetodePembayaranScreen(
                bulkItems: items,
                totalNominal: _totalTunggakan,
              ),
            );
          } else {
            _openAndRefresh(const BayarScreen());
          }
        },
        secondaryLabel: 'Cek Tagihan',
        secondaryIcon: LucideIcons.calendar,
        onSecondaryTap: () => _openAndRefresh(const CekTagihanScreen()),
        accentIcon: LucideIcons.landmark,
      ),
      _HeroSlideData(
        eyebrow: 'Pembayaran Digital Resmi',
        headline: 'QRIS & Bank Aceh',
        bullet1Icon: LucideIcons.qrCode,
        bullet1Text: 'Scan QRIS dinamis langsung masuk Kasda',
        bullet2Icon: LucideIcons.badgeCheck,
        bullet2Text: 'Terverifikasi otomatis • Bebas biaya admin',
        primaryLabel: 'Bayar PBB',
        primaryIcon: LucideIcons.creditCard,
        onPrimaryTap: () => _openAndRefresh(const BayarScreen()),
        secondaryLabel: 'Lokasi Bayar',
        secondaryIcon: LucideIcons.mapPin,
        onSecondaryTap: () => _openAndRefresh(const LokasiBayarScreen()),
        accentIcon: LucideIcons.qrCode,
      ),
      _HeroSlideData(
        eyebrow: 'Layanan Dokumen Mandiri',
        headline: 'Cetak e-SPPT Resmi',
        bullet1Icon: LucideIcons.fileCheck2,
        bullet1Text: 'Unduh SPPT & bukti SSPD format PDF',
        bullet2Icon: LucideIcons.clock,
        bullet2Text: 'Akses 24 jam tanpa antre di kantor BPKPAD',
        primaryLabel: 'Cetak e-SPPT',
        primaryIcon: LucideIcons.printer,
        onPrimaryTap: () => _openAndRefresh(const CetakEspptScreen()),
        secondaryLabel: 'Riwayat',
        secondaryIcon: LucideIcons.history,
        onSecondaryTap: () => _openAndRefresh(const RiwayatScreen()),
        accentIcon: LucideIcons.fileText,
      ),
    ];

    return Column(
      children: [
        SizedBox(
          height: 196,
          child: PageView.builder(
            controller: _bannerController,
            itemCount: slides.length,
            onPageChanged: (index) =>
                setState(() => _currentBannerPage = index),
            itemBuilder: (context, index) {
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: _buildHeroCard(slides[index]),
              );
            },
          ),
        ),
        const SizedBox(height: 10),
        // Pagination dots (referensi gambar 1)
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(slides.length, (i) {
            final isActive = i == _currentBannerPage;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width: isActive ? 18 : 6,
              height: 6,
              decoration: BoxDecoration(
                color: isActive
                    ? _DashboardPalette.gold
                    : _DashboardPalette.platinum,
                borderRadius: BorderRadius.circular(6),
              ),
            );
          }),
        ),
      ],
    );
  }

  Widget _buildHeroCard(_HeroSlideData slide) {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            _DashboardPalette.oxfordNavy,
            Color(0xFF0B1325),
            _DashboardPalette.deepBlack,
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: _DashboardPalette.oxfordNavy.withValues(alpha: 0.24),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Stack(
          children: [
            // Dekorasi aksen emas lembut di sisi kanan (menggantikan foto hero referensi)
            Positioned(
              right: -24,
              top: -24,
              child: Container(
                width: 132,
                height: 132,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      _DashboardPalette.gold.withValues(alpha: 0.26),
                      _DashboardPalette.gold.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              right: 16,
              top: 22,
              child: Container(
                width: 68,
                height: 68,
                decoration: BoxDecoration(
                  color: _DashboardPalette.gold.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: _DashboardPalette.gold.withValues(alpha: 0.28),
                    width: 1,
                  ),
                ),
                child: Icon(
                  slide.accentIcon,
                  size: 32,
                  color: _DashboardPalette.gold.withValues(alpha: 0.9),
                ),
              ),
            ),
            // Konten utama
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(right: 78),
                    child: Text(
                      slide.eyebrow,
                      style: GoogleFonts.inter(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        color: _DashboardPalette.textOnDarkMuted,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Padding(
                    padding: const EdgeInsets.only(right: 78),
                    child: Text(
                      slide.headline,
                      style: GoogleFonts.inter(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: _DashboardPalette.textOnDark,
                        letterSpacing: -0.5,
                        height: 1.15,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Icon(
                        slide.bullet1Icon,
                        size: 13,
                        color: _DashboardPalette.gold,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          slide.bullet1Text,
                          style: GoogleFonts.inter(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w400,
                            color: _DashboardPalette.textOnDark,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(
                        slide.bullet2Icon,
                        size: 13,
                        color: _DashboardPalette.gold,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          slide.bullet2Text,
                          style: GoogleFonts.inter(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w400,
                            color: _DashboardPalette.textOnDarkMuted,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  // Dua tombol pill sejajar (referensi gambar 1)
                  Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          onTap: slide.onPrimaryTap,
                          child: Container(
                            height: 38,
                            decoration: BoxDecoration(
                              color: _DashboardPalette.gold,
                              borderRadius: BorderRadius.circular(24),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  slide.primaryIcon,
                                  size: 14,
                                  color: _DashboardPalette.deepBlack,
                                ),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    slide.primaryLabel,
                                    style: GoogleFonts.inter(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: _DashboardPalette.deepBlack,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: GestureDetector(
                          onTap: slide.onSecondaryTap,
                          child: Container(
                            height: 38,
                            decoration: BoxDecoration(
                              color: _DashboardPalette.platinum
                                  .withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(
                                color: _DashboardPalette.platinum
                                    .withValues(alpha: 0.35),
                                width: 1,
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  slide.secondaryIcon,
                                  size: 14,
                                  color: _DashboardPalette.textOnDark,
                                ),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    slide.secondaryLabel,
                                    style: GoogleFonts.inter(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: _DashboardPalette.textOnDark,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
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
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ══════════════════════════════════════════
  // ── 4. Layanan Utama (Popular Services 4x2 Grid) ──
  // ══════════════════════════════════════════
  Widget _buildPopularServicesGrid() {
    final allServices = [
      _ServiceGridItem(
        icon: LucideIcons.receipt,
        label: 'Cek\nTagihan',
        onTap: () => _openAndRefresh(const CekTagihanScreen()),
      ),
      _ServiceGridItem(
        icon: LucideIcons.history,
        label: 'Riwayat\nBayar',
        onTap: () => _openAndRefresh(const RiwayatScreen()),
      ),
      _ServiceGridItem(
        icon: LucideIcons.printer,
        label: 'Cetak\ne-SPPT',
        onTap: () => _openAndRefresh(const CetakEspptScreen()),
      ),
      _ServiceGridItem(
        icon: LucideIcons.arrowLeftRight,
        label: 'Mutasi\nPBB',
        onTap: () => _openAndRefresh(const MutasiScreen()),
      ),
      _ServiceGridItem(
        icon: LucideIcons.filePlus,
        label: 'Daftar\nObjek Baru',
        onTap: () => _openAndRefresh(const PengajuanObjekBaruScreen()),
      ),
      _ServiceGridItem(
        icon: LucideIcons.mapPin,
        label: 'Lokasi\nBayar',
        onTap: () => _openAndRefresh(const LokasiBayarScreen()),
      ),
      _ServiceGridItem(
        icon: LucideIcons.alertCircle,
        label: 'Lapor\nMasalah',
        onTap: () => _openAndRefresh(const LaporMasalahScreen()),
      ),
      _ServiceGridItem(
        icon: LucideIcons.layoutGrid,
        label: 'Layanan\nLainnya',
        isMoreTile: true,
        onTap: () => _openAndRefresh(const LayananHubScreen()),
      ),
    ];

    final services = _searchQuery.isEmpty
        ? allServices
        : allServices
            .where((s) => s.label
                .replaceAll('\n', ' ')
                .toLowerCase()
                .contains(_searchQuery))
            .toList();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Layanan Utama',
                style: GoogleFonts.inter(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: _DashboardPalette.deepBlack,
                  letterSpacing: -0.2,
                ),
              ),
              GestureDetector(
                onTap: () => _openAndRefresh(const LayananHubScreen()),
                child: Row(
                  children: [
                    Text(
                      'Lihat semua',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: _DashboardPalette.oxfordNavy,
                      ),
                    ),
                    const SizedBox(width: 2),
                    const Icon(
                      LucideIcons.chevronRight,
                      size: 15,
                      color: _DashboardPalette.oxfordNavy,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (services.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: _DashboardPalette.tileSoft,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                'Layanan tidak ditemukan untuk "$_searchQuery".',
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(
                  fontSize: 12,
                  color: _DashboardPalette.textMuted,
                ),
              ),
            )
          else
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: services.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 4,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: 0.88,
              ),
              itemBuilder: (context, index) {
                final item = services[index];
                return GestureDetector(
                  onTap: item.onTap,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
                    decoration: BoxDecoration(
                      color: item.isMoreTile
                          ? _DashboardPalette.oxfordNavy
                          : _DashboardPalette.tileSoft,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: item.isMoreTile
                            ? _DashboardPalette.oxfordNavy
                            : _DashboardPalette.platinum,
                        width: 1,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: item.isMoreTile
                                ? _DashboardPalette.gold.withValues(alpha: 0.16)
                                : _DashboardPalette.oxfordNavy,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            item.icon,
                            size: 19,
                            color: _DashboardPalette.gold,
                          ),
                        ),
                        const SizedBox(height: 7),
                        Text(
                          item.label,
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.inter(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            color: item.isMoreTile
                                ? _DashboardPalette.textOnDark
                                : _DashboardPalette.oxfordNavy,
                            height: 1.2,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════
  // ── 5. Objek Pajak & Tagihan Anda (Recommended Horizontal Cards) ──
  // ══════════════════════════════════════════
  Widget _buildObjekPajakCarousel() {
    final filteredObjek = _searchQuery.isEmpty
        ? _objekPajakList
        : _objekPajakList.where((op) {
            final nop = (op['nop'] ?? '').toString().toLowerCase();
            final alamat = (op['alamat_objek'] ?? '').toString().toLowerCase();
            final jenis = (op['jenis_bangunan'] ?? '').toString().toLowerCase();
            return nop.contains(_searchQuery) ||
                alamat.contains(_searchQuery) ||
                jenis.contains(_searchQuery);
          }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Objek Pajak Anda',
                style: GoogleFonts.inter(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: _DashboardPalette.deepBlack,
                  letterSpacing: -0.2,
                ),
              ),
              GestureDetector(
                onTap: () => _openAndRefresh(const BayarScreen()),
                child: Row(
                  children: [
                    Text(
                      'Lihat semua',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: _DashboardPalette.oxfordNavy,
                      ),
                    ),
                    const SizedBox(width: 2),
                    const Icon(
                      LucideIcons.chevronRight,
                      size: 15,
                      color: _DashboardPalette.oxfordNavy,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (_isLoadingObjekPajak)
          const SizedBox(
            height: 180,
            child: Center(
              child: CircularProgressIndicator(
                strokeWidth: 2.2,
                color: _DashboardPalette.gold,
              ),
            ),
          )
        else if (filteredObjek.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: _DashboardPalette.cardSurface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: _DashboardPalette.platinum),
              ),
              child: Column(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: _DashboardPalette.tileSoft,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      LucideIcons.building2,
                      size: 22,
                      color: _DashboardPalette.oxfordNavy,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    _searchQuery.isNotEmpty
                        ? 'Objek pajak tidak ditemukan'
                        : 'Belum ada objek pajak terdaftar',
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: _DashboardPalette.deepBlack,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _searchQuery.isNotEmpty
                        ? 'Coba kata kunci NOP atau alamat lain.'
                        : 'Ajukan pendaftaran objek pajak mandiri secara online melalui aplikasi.',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      color: _DashboardPalette.textMuted,
                    ),
                  ),
                  if (_searchQuery.isEmpty) ...[
                    const SizedBox(height: 14),
                    ElevatedButton.icon(
                      onPressed: () =>
                          _openAndRefresh(const PengajuanObjekBaruScreen()),
                      icon: const Icon(LucideIcons.filePlus, size: 15),
                      label: Text(
                        'Daftar Objek Baru',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _DashboardPalette.gold,
                        foregroundColor: _DashboardPalette.deepBlack,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 18, vertical: 10),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          )
        else
          SizedBox(
            height: 238,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: filteredObjek.length,
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemBuilder: (context, index) {
                return _buildObjekCard(filteredObjek[index]);
              },
            ),
          ),
      ],
    );
  }

  Widget _buildObjekCard(Map<String, dynamic> op) {
    final tahunIni = DateTime.now().year;
    final bool isLunas = _isObjekLunas(op);
    final double pokok = _getPokokObjek(op);
    final double denda = _getDendaObjek(op);
    final double total = pokok + denda;
    final tagihan = _getTagihanTahunIni(op);

    final rawJenis = (op['jenis_bangunan'] ?? 'Objek Pajak').toString();
    final jenisLabel = rawJenis.isNotEmpty
        ? rawJenis[0].toUpperCase() + rawJenis.substring(1)
        : 'Objek Pajak';
    final alamat = (op['alamat_objek'] ?? 'Kab. Bener Meriah').toString();
    final nop = (op['nop'] ?? '-').toString();
    final luasTanah =
        num.tryParse(op['luas_tanah']?.toString() ?? '0') ?? 0;

    IconData jenisIcon;
    switch (rawJenis.toLowerCase()) {
      case 'rumah':
        jenisIcon = LucideIcons.home;
        break;
      case 'ruko':
        jenisIcon = LucideIcons.store;
        break;
      case 'gedung':
        jenisIcon = LucideIcons.building2;
        break;
      case 'tanah':
        jenisIcon = LucideIcons.mountain;
        break;
      default:
        jenisIcon = LucideIcons.building;
    }

    return GestureDetector(
      onTap: () => _showObjekDetailSheet(op),
      child: Container(
        width: 222,
        decoration: BoxDecoration(
          color: _DashboardPalette.cardSurface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: _DashboardPalette.platinum, width: 1),
          boxShadow: [
            BoxShadow(
              color: _DashboardPalette.deepBlack.withValues(alpha: 0.04),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Visual Header (Referensi Gambar 1: Banner atas + Badge top-left)
            Container(
              height: 86,
              width: double.infinity,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: isLunas
                      ? const [
                          _DashboardPalette.oxfordNavy,
                          Color(0xFF1D2F54),
                        ]
                      : const [
                          _DashboardPalette.oxfordNavy,
                          _DashboardPalette.deepBlack,
                        ],
                ),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(17),
                  topRight: Radius.circular(17),
                ),
              ),
              child: Stack(
                children: [
                  Positioned(
                    right: -10,
                    bottom: -10,
                    child: Icon(
                      jenisIcon,
                      size: 74,
                      color: _DashboardPalette.gold.withValues(alpha: 0.14),
                    ),
                  ),
                  Positioned(
                    top: 10,
                    left: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 9, vertical: 4),
                      decoration: BoxDecoration(
                        color: isLunas
                            ? _DashboardPalette.platinum
                            : _DashboardPalette.gold,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        isLunas ? 'Lunas $tahunIni' : 'Perlu Dibayar',
                        style: GoogleFonts.inter(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                          color: _DashboardPalette.deepBlack,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: 10,
                    left: 10,
                    right: 10,
                    child: Text(
                      _formatNop(nop),
                      style: GoogleFonts.inter(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w500,
                        color: _DashboardPalette.textOnDarkMuted,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
            // Body Card
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      jenisLabel,
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: _DashboardPalette.deepBlack,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(
                          LucideIcons.mapPin,
                          size: 12,
                          color: _DashboardPalette.gold,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            alamat,
                            style: GoogleFonts.inter(
                              fontSize: 11,
                              color: _DashboardPalette.textMuted,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    // Verified pill (Referensi: "Verified Professional")
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 7, vertical: 3),
                      decoration: BoxDecoration(
                        color: _DashboardPalette.tileSoft,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            LucideIcons.badgeCheck,
                            size: 12,
                            color: _DashboardPalette.oxfordNavy,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'Luas ${_currencyFormat.format(luasTanah)} m² • SPPT $tahunIni',
                            style: GoogleFonts.inter(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: _DashboardPalette.oxfordNavy,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    // Price + CTA Button (Referensi: "₹799 [Book Now]")
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            'Rp ${_currencyFormat.format(total.toInt())}',
                            style: GoogleFonts.inter(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: _DashboardPalette.deepBlack,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 6),
                        GestureDetector(
                          onTap: () {
                            if (isLunas) {
                              _showObjekDetailSheet(op);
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
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 7),
                            decoration: BoxDecoration(
                              color: isLunas
                                  ? _DashboardPalette.oxfordNavy
                                  : _DashboardPalette.gold,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              isLunas ? 'Detail' : 'Bayar',
                              style: GoogleFonts.inter(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: isLunas
                                    ? _DashboardPalette.textOnDark
                                    : _DashboardPalette.deepBlack,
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
          ],
        ),
      ),
    );
  }

  void _showObjekDetailSheet(Map<String, dynamic> op) {
    final nopDisplay = _formatNop(op['nop']?.toString() ?? '-');
    final luasTanah =
        num.tryParse(op['luas_tanah']?.toString() ?? '0') ?? 0;
    final luasBangunan =
        num.tryParse(op['luas_bangunan']?.toString() ?? '0') ?? 0;
    final njopTanahM2 =
        num.tryParse(op['njop_tanah_per_m2']?.toString() ?? '0') ?? 0;
    final njopBangunanM2 =
        num.tryParse(op['njop_bangunan_per_m2']?.toString() ?? '0') ?? 0;
    final alamat = op['alamat_objek']?.toString() ?? '-';
    final status = (op['status'] ?? 'aktif').toString().toUpperCase();
    final isLunas = _isObjekLunas(op);
    final total = _getPokokObjek(op) + _getDendaObjek(op);
    final tagihan = _getTagihanTahunIni(op);

    showModalBottomSheet(
      context: context,
      backgroundColor: _DashboardPalette.cardSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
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
                  color: _DashboardPalette.platinum,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Detail Objek Pajak',
                  style: GoogleFonts.inter(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: _DashboardPalette.deepBlack,
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: isLunas
                        ? _DashboardPalette.oxfordNavy
                        : _DashboardPalette.gold,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    isLunas ? 'LUNAS' : 'BELUM LUNAS',
                    style: GoogleFonts.inter(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: isLunas
                          ? _DashboardPalette.textOnDark
                          : _DashboardPalette.deepBlack,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Container(height: 1, color: _DashboardPalette.platinum),
            const SizedBox(height: 14),
            _buildDetailSheetRow('NOP', nopDisplay),
            _buildDetailSheetRow('Alamat', alamat),
            _buildDetailSheetRow(
                'Luas Tanah', '${_currencyFormat.format(luasTanah)} m²'),
            _buildDetailSheetRow(
                'Luas Bangunan', '${_currencyFormat.format(luasBangunan)} m²'),
            _buildDetailSheetRow(
                'NJOP Tanah', 'Rp ${_currencyFormat.format(njopTanahM2)} / m²'),
            _buildDetailSheetRow('NJOP Bangunan',
                'Rp ${_currencyFormat.format(njopBangunanM2)} / m²'),
            _buildDetailSheetRow('Status Objek', status),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  if (!isLunas) {
                    _openAndRefresh(
                      MetodePembayaranScreen(
                        objekPajak: op,
                        tagihan: tagihan,
                        totalNominal: total,
                      ),
                    );
                  } else {
                    _openAndRefresh(const CetakEspptScreen());
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: isLunas
                      ? _DashboardPalette.oxfordNavy
                      : _DashboardPalette.gold,
                  foregroundColor: isLunas
                      ? _DashboardPalette.textOnDark
                      : _DashboardPalette.deepBlack,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: Text(
                  isLunas
                      ? 'Cetak e-SPPT'
                      : 'Bayar Tagihan • Rp ${_currencyFormat.format(total.toInt())}',
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailSheetRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 12,
              color: _DashboardPalette.textMuted,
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
                color: _DashboardPalette.deepBlack,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════
  // ── 6. Info & Edukasi Pajak (Dinamis dari Admin) ──
  // ══════════════════════════════════════════
  Widget _buildInfoEdukasi() {
    final allItems = InfoEdukasiService.instance.activeItems;
    final items = _searchQuery.isEmpty
        ? allItems
        : allItems
            .where((item) =>
                item.title.toLowerCase().contains(_searchQuery) ||
                item.tag.toLowerCase().contains(_searchQuery))
            .toList();

    if (items.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Info & Edukasi Pajak',
                style: GoogleFonts.inter(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: _DashboardPalette.deepBlack,
                  letterSpacing: -0.2,
                ),
              ),
              Text(
                '${items.length} Artikel',
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: _DashboardPalette.textMuted,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 152,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(width: 12),
            itemBuilder: (context, index) => _buildEdukasiCard(items[index]),
          ),
        ),
        const SizedBox(height: 22),
      ],
    );
  }

  Widget _buildEdukasiCard(InfoEdukasiModel item) {
    return GestureDetector(
      onTap: () => _showEdukasiDetailDialog(context, item),
      child: Container(
        width: 228,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: _DashboardPalette.cardSurface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _DashboardPalette.platinum, width: 1),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: _DashboardPalette.oxfordNavy,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    item.tag.toUpperCase(),
                    style: GoogleFonts.inter(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w700,
                      color: _DashboardPalette.gold,
                      letterSpacing: 0.4,
                    ),
                  ),
                ),
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: _DashboardPalette.tileSoft,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    item.iconData,
                    size: 15,
                    color: _DashboardPalette.oxfordNavy,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Expanded(
              child: Text(
                item.title,
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: _DashboardPalette.deepBlack,
                  height: 1.3,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Row(
              children: [
                Text(
                  'Baca selengkapnya',
                  style: GoogleFonts.inter(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: _DashboardPalette.oxfordNavy,
                  ),
                ),
                const SizedBox(width: 4),
                const Icon(
                  LucideIcons.arrowRight,
                  size: 14,
                  color: _DashboardPalette.gold,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showEdukasiDetailDialog(BuildContext context, InfoEdukasiModel item) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: _DashboardPalette.cardSurface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 540, maxHeight: 600),
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: _DashboardPalette.oxfordNavy,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      item.tag.toUpperCase(),
                      style: GoogleFonts.inter(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: _DashboardPalette.gold,
                      ),
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(LucideIcons.x,
                        size: 20, color: _DashboardPalette.oxfordNavy),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: _DashboardPalette.tileSoft,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      item.iconData,
                      color: _DashboardPalette.oxfordNavy,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      item.title.replaceAll('\n', ' '),
                      style: GoogleFonts.inter(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        color: _DashboardPalette.deepBlack,
                        height: 1.3,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (item.ringkasan.isNotEmpty) ...[
                Text(
                  item.ringkasan,
                  style: GoogleFonts.inter(
                    fontSize: 12.5,
                    color: _DashboardPalette.textMuted,
                    fontStyle: FontStyle.italic,
                    height: 1.4,
                  ),
                ),
                const Divider(height: 22, color: _DashboardPalette.platinum),
              ],
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  child: Text(
                    item.kontenLengkap.isNotEmpty
                        ? item.kontenLengkap
                        : item.ringkasan,
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      color: _DashboardPalette.oxfordNavy,
                      height: 1.6,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(ctx),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _DashboardPalette.oxfordNavy,
                    foregroundColor: _DashboardPalette.gold,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(
                    'Tutup',
                    style: GoogleFonts.inter(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showNotificationSheet() {
    final tahunIni = DateTime.now().year;
    showModalBottomSheet(
      context: context,
      backgroundColor: _DashboardPalette.cardSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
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
                  color: _DashboardPalette.platinum,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Notifikasi Pajak',
              style: GoogleFonts.inter(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: _DashboardPalette.deepBlack,
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: _DashboardPalette.tileSoft,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: _DashboardPalette.oxfordNavy,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      _belumLunasCount > 0
                          ? LucideIcons.bellRing
                          : LucideIcons.checkCircle2,
                      color: _DashboardPalette.gold,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _belumLunasCount > 0
                              ? '$_belumLunasCount Tagihan Belum Lunas'
                              : 'Semua Tagihan PBB $tahunIni Lunas',
                          style: GoogleFonts.inter(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: _DashboardPalette.deepBlack,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _belumLunasCount > 0
                              ? 'Total tunggakan Rp ${_currencyFormat.format(_totalTunggakan.toInt())}. Bayar sebelum 30 September $tahunIni.'
                              : 'Terima kasih telah berpartisipasi membangun Kab. Bener Meriah.',
                          style: GoogleFonts.inter(
                            fontSize: 11.5,
                            color: _DashboardPalette.textMuted,
                          ),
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
  // ── 7. 4-Column Trust Feature Strip (Referensi Gambar 1) ──
  // ══════════════════════════════════════════
  Widget _buildTrustFeatureStrip() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
      decoration: BoxDecoration(
        color: _DashboardPalette.tileSoft,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _DashboardPalette.platinum, width: 1),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildTrustItem(LucideIcons.shieldCheck, 'Resmi\nBPKPAD'),
          _buildTrustItem(LucideIcons.badgePercent, 'Bebas Biaya\nAdmin'),
          _buildTrustItem(LucideIcons.fileCheck2, 'e-SPPT\nDigital Sah'),
          _buildTrustItem(LucideIcons.mapPin, 'Pantau\nReal-Time'),
        ],
      ),
    );
  }

  Widget _buildTrustItem(IconData icon, String label) {
    return Expanded(
      child: Column(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: _DashboardPalette.cardSurface,
              shape: BoxShape.circle,
              border: Border.all(
                color: _DashboardPalette.oxfordNavy.withValues(alpha: 0.14),
                width: 1,
              ),
            ),
            child: Icon(
              icon,
              size: 16,
              color: _DashboardPalette.oxfordNavy,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: _DashboardPalette.oxfordNavy,
              height: 1.25,
            ),
          ),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════
  // ── 8. Bottom Navigation Bar (Active Pill Style - Referensi Gambar 1) ──
  // ══════════════════════════════════════════
  Widget _buildBottomNav() {
    return Container(
      decoration: const BoxDecoration(
        color: _DashboardPalette.cardSurface,
        border: Border(
          top: BorderSide(
            color: _DashboardPalette.platinum,
            width: 1.0,
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildNavItem(0, LucideIcons.home, 'Beranda'),
              _buildNavItem(1, LucideIcons.receipt, 'Tagihan'),
              _buildNavItem(2, LucideIcons.headphones, 'Bantuan'),
              _buildNavItem(3, LucideIcons.user, 'Akun'),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(int index, IconData icon, String label) {
    final bool isActive = _currentNavIndex == index;

    return GestureDetector(
      onTap: () => _switchNavTab(index),
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
        decoration: BoxDecoration(
          color: isActive
              ? _DashboardPalette.oxfordNavy
              : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 19,
              color: isActive
                  ? _DashboardPalette.gold
                  : _DashboardPalette.textMuted,
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 10.5,
                fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                color: isActive
                    ? _DashboardPalette.textOnDark
                    : _DashboardPalette.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeroSlideData {
  final String eyebrow;
  final String headline;
  final IconData bullet1Icon;
  final String bullet1Text;
  final IconData bullet2Icon;
  final String bullet2Text;
  final String primaryLabel;
  final IconData primaryIcon;
  final VoidCallback onPrimaryTap;
  final String secondaryLabel;
  final IconData secondaryIcon;
  final VoidCallback onSecondaryTap;
  final IconData accentIcon;

  const _HeroSlideData({
    required this.eyebrow,
    required this.headline,
    required this.bullet1Icon,
    required this.bullet1Text,
    required this.bullet2Icon,
    required this.bullet2Text,
    required this.primaryLabel,
    required this.primaryIcon,
    required this.onPrimaryTap,
    required this.secondaryLabel,
    required this.secondaryIcon,
    required this.onSecondaryTap,
    required this.accentIcon,
  });
}

class _ServiceGridItem {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool isMoreTile;

  const _ServiceGridItem({
    required this.icon,
    required this.label,
    required this.onTap,
    this.isMoreTile = false,
  });
}
