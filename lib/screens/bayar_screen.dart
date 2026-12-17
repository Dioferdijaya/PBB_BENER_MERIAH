import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:pbb_mobile/screens/metode_pembayaran_screen.dart';
import 'package:pbb_mobile/screens/rincian_denda_screen.dart';
import 'package:pbb_mobile/services/midtrans_service.dart';

/// Palet "Black and Gold Elegance" selaras dengan DashboardScreen
/// (latar soft off-white, tanpa #FFFFFF murni).
class _BayarPalette {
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
  static const Color dangerSurface = Color(0xFFFDF2F2);
}

class BayarScreen extends StatefulWidget {
  final bool isTabView;
  final VoidCallback? onBackToHome;

  const BayarScreen({
    super.key,
    this.isTabView = false,
    this.onBackToHome,
  });

  @override
  State<BayarScreen> createState() => _BayarScreenState();
}

class _BayarScreenState extends State<BayarScreen>
    with TickerProviderStateMixin {
  final TextEditingController _searchController = TextEditingController();
  int _selectedCategoryIndex = 0; // 0 = Semua, 1 = Belum Bayar, 2 = Sengketa / Nonaktif
  int _currentNavIndex = 1; // Tab "Tagihan" aktif

  final _currencyFormat = NumberFormat('#,###', 'id_ID');

  // Data dari Supabase
  List<Map<String, dynamic>> _allObjekPajak = [];
  bool _isLoading = true;
  String _errorMessage = '';

  late final List<AnimationController> _sectionAnimControllers;
  late final List<Animation<Offset>> _slideAnimations;
  late final List<Animation<double>> _fadeAnimations;

  @override
  void initState() {
    super.initState();
    _fetchData();

    _sectionAnimControllers = List.generate(
      7,
      (index) => AnimationController(
        duration: const Duration(milliseconds: 460),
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

    if (widget.isTabView) {
      for (final c in _sectionAnimControllers) {
        c.value = 1.0;
      }
    } else {
      _startStaggeredAnimations();
    }
  }

  Future<void> _fetchData() async {
    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user == null) {
        if (mounted) {
          setState(() {
            _isLoading = false;
            _errorMessage = 'Silakan login terlebih dahulu';
          });
        }
        return;
      }

      // Ambil user ID dari tabel users (fallback auth_id / id)
      final userData = await Supabase.instance.client
          .from('users')
          .select('id')
          .or('auth_id.eq.${user.id},id.eq.${user.id}')
          .maybeSingle();

      if (userData == null) {
        if (mounted) {
          setState(() {
            _isLoading = false;
            _errorMessage = 'Data user tidak ditemukan';
          });
        }
        return;
      }

      // Ambil semua objek pajak milik user beserta relasi
      final objekData = await Supabase.instance.client
          .from('objek_pajak')
          .select(
              '*, kecamatan:kecamatan_id(nama), desa:desa_id(nama), tagihan_pajak(*)')
          .eq('wajib_pajak_id', userData['id'])
          .order('created_at', ascending: false);

      if (mounted) {
        setState(() {
          _allObjekPajak = List<Map<String, dynamic>>.from(objekData);
          _isLoading = false;
          _errorMessage = '';
        });
      }
    } catch (e) {
      debugPrint('Error fetching data: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = 'Gagal memuat data: $e';
        });
      }
    }
  }

  /// Filter objek pajak berdasarkan kategori dan pencarian
  List<Map<String, dynamic>> get _filteredObjekPajak {
    List<Map<String, dynamic>> filtered = List.from(_allObjekPajak);

    if (_selectedCategoryIndex == 1) {
      filtered = filtered.where((op) => _isBelumBayar(op)).toList();
    } else if (_selectedCategoryIndex == 2) {
      filtered = filtered
          .where((op) =>
              op['status'] == 'sengketa' || op['status'] == 'tidak_aktif')
          .toList();
    }

    final query = _searchController.text.toLowerCase().trim();
    if (query.isNotEmpty) {
      filtered = filtered.where((op) {
        final nop = (op['nop'] ?? '').toString().toLowerCase();
        final alamat = (op['alamat_objek'] ?? '').toString().toLowerCase();
        final jenis = (op['jenis_bangunan'] ?? '').toString().toLowerCase();
        return nop.contains(query) ||
            alamat.contains(query) ||
            jenis.contains(query);
      }).toList();
    }

    return filtered;
  }

  /// Mengecek apakah objek pajak belum lunas (ada tagihan aktif/belum bayar)
  bool _isBelumBayar(Map<String, dynamic> op) {
    if (op['status'] != 'aktif') return false;
    final tagihanList = op['tagihan_pajak'] as List<dynamic>?;
    if (tagihanList == null || tagihanList.isEmpty) return true;

    final tahunIni = DateTime.now().year;
    for (var t in tagihanList) {
      if (t['tahun_pajak'] == tahunIni) {
        return t['status'] != 'lunas';
      }
    }
    return true;
  }

  Map<String, dynamic>? _getTagihanTahunIni(Map<String, dynamic> op) {
    final tagihanList = op['tagihan_pajak'] as List<dynamic>?;
    if (tagihanList == null) return null;
    final tahunIni = DateTime.now().year;
    for (final t in tagihanList) {
      if (t['tahun_pajak'] == tahunIni) {
        return Map<String, dynamic>.from(t as Map);
      }
    }
    return null;
  }

  double _getTagihanPokok(Map<String, dynamic> op) {
    final tagihanList = op['tagihan_pajak'] as List<dynamic>?;
    if (tagihanList != null) {
      final tahunIni = DateTime.now().year;
      for (var t in tagihanList) {
        if (t['tahun_pajak'] == tahunIni) {
          return (t['pokok_pajak'] ?? 0).toDouble();
        }
      }
    }
    final njopTanah =
        (num.tryParse(op['njop_tanah']?.toString() ?? '0') ?? 0).toDouble();
    final njopBangunan =
        (num.tryParse(op['njop_bangunan']?.toString() ?? '0') ?? 0).toDouble();
    return njopTanah + njopBangunan;
  }

  double _getTagihanDenda(Map<String, dynamic> op) {
    final tagihanList = op['tagihan_pajak'] as List<dynamic>?;
    if (tagihanList != null) {
      final tahunIni = DateTime.now().year;
      for (var t in tagihanList) {
        if (t['tahun_pajak'] == tahunIni) {
          return (t['denda'] ?? 0).toDouble();
        }
      }
    }
    return 0;
  }

  /// Hitung total tunggakan dari objek pajak aktif yang belum lunas
  double get _totalTunggakan {
    double total = 0;
    for (final op in _allObjekPajak) {
      if (_isBelumBayar(op)) {
        total += _getTagihanPokok(op) + _getTagihanDenda(op);
      }
    }
    return total;
  }

  /// Jumlah objek pajak yang belum lunas
  int get _belumBayarCount {
    return _allObjekPajak.where((op) => _isBelumBayar(op)).length;
  }

  /// Daftar seluruh objek pajak & tagihan tahun berjalan untuk "Bayar Semua Sekaligus"
  List<BulkTagihanItem> get _unpaidBulkItems {
    final items = <BulkTagihanItem>[];
    for (final op in _allObjekPajak) {
      if (!_isBelumBayar(op)) continue;
      items.add(
        BulkTagihanItem(
          objekPajak: op,
          tagihan: _getTagihanTahunIni(op),
          pokokPajak: _getTagihanPokok(op),
          denda: _getTagihanDenda(op),
        ),
      );
    }
    return items;
  }

  String _formatNop(String nop) {
    if (nop.length != 18) return nop;
    return '${nop.substring(0, 2)}.${nop.substring(2, 4)}.${nop.substring(4, 7)}.'
        '${nop.substring(7, 10)}.${nop.substring(10, 13)}-${nop.substring(13, 17)}.${nop.substring(17)}';
  }

  String _getLabelBangunan(Map<String, dynamic> op) {
    final jenis = op['jenis_bangunan']?.toString() ?? '';
    if (jenis.isNotEmpty) {
      return jenis[0].toUpperCase() + jenis.substring(1);
    }
    return 'Objek Pajak';
  }

  IconData _getIconForJenis(String? jenis) {
    switch (jenis?.toLowerCase()) {
      case 'rumah':
        return LucideIcons.home;
      case 'ruko':
        return LucideIcons.store;
      case 'gedung':
        return LucideIcons.building2;
      case 'tanah':
        return LucideIcons.mountain;
      default:
        return LucideIcons.building;
    }
  }

  Future<void> _startStaggeredAnimations() async {
    for (int i = 0; i < _sectionAnimControllers.length; i++) {
      await Future.delayed(const Duration(milliseconds: 55));
      if (mounted) _sectionAnimControllers[i].forward();
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    for (final c in _sectionAnimControllers) {
      c.dispose();
    }
    super.dispose();
  }

  Widget _buildAnimatedSection(int index, Widget child) {
    final safeIndex = index >= _sectionAnimControllers.length
        ? _sectionAnimControllers.length - 1
        : index;
    return SlideTransition(
      position: _slideAnimations[safeIndex],
      child: FadeTransition(
        opacity: _fadeAnimations[safeIndex],
        child: child,
      ),
    );
  }

  void _showPaymentInfoSheet() {
    final tahunIni = DateTime.now().year;
    showModalBottomSheet(
      context: context,
      backgroundColor: _BayarPalette.cardSurface,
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
                  color: _BayarPalette.platinum,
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
                    color: _BayarPalette.oxfordNavy,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: const Icon(
                    LucideIcons.info,
                    size: 19,
                    color: _BayarPalette.gold,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Informasi Pembayaran PBB-P2',
                        style: GoogleFonts.inter(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: _BayarPalette.deepBlack,
                        ),
                      ),
                      Text(
                        'Ketentuan Tahun Pajak $tahunIni',
                        style: GoogleFonts.inter(
                          fontSize: 11.5,
                          color: _BayarPalette.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: _BayarPalette.tileSoft,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: _BayarPalette.platinum),
              ),
              child: Column(
                children: [
                  _buildSheetInfoBullet(
                    LucideIcons.calendarClock,
                    'Jatuh tempo pembayaran PBB-P2 tahun $tahunIni adalah 30 September $tahunIni.',
                  ),
                  const SizedBox(height: 10),
                  _buildSheetInfoBullet(
                    LucideIcons.layers,
                    'Fitur "Bayar Semua Sekaligus" melunasi seluruh objek pajak aktif dalam satu transaksi.',
                  ),
                  const SizedBox(height: 10),
                  _buildSheetInfoBullet(
                    LucideIcons.shieldCheck,
                    'Status pelunasan otomatis tercatat real-time di sistem BPKPAD Kab. Bener Meriah.',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(ctx),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _BayarPalette.gold,
                  foregroundColor: _BayarPalette.deepBlack,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: Text(
                  'Mengerti',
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

  Widget _buildSheetInfoBullet(IconData icon, String text) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: _BayarPalette.oxfordNavy),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: GoogleFonts.inter(
              fontSize: 12,
              color: _BayarPalette.deepBlack,
              height: 1.4,
            ),
          ),
        ),
      ],
    );
  }

  void _showObjekDetailSheet(Map<String, dynamic> op) {
    final nop = (op['nop'] ?? '-').toString();
    final alamat = (op['alamat_objek'] ?? '-').toString();
    final label = _getLabelBangunan(op);
    final status = (op['status'] ?? 'aktif').toString();
    final isAktif = status == 'aktif';
    final isLunas = isAktif && !_isBelumBayar(op);
    final luasTanah =
        (num.tryParse(op['luas_tanah']?.toString() ?? '0') ?? 0).toInt();
    final luasBangunan =
        (num.tryParse(op['luas_bangunan']?.toString() ?? '0') ?? 0).toInt();
    final njopTanah =
        (num.tryParse(op['njop_tanah']?.toString() ?? '0') ?? 0).toInt();
    final njopBangunan =
        (num.tryParse(op['njop_bangunan']?.toString() ?? '0') ?? 0).toInt();
    final pokok = _getTagihanPokok(op);
    final denda = _getTagihanDenda(op);
    final total = pokok + denda;
    final tagihanTahunIni = _getTagihanTahunIni(op);

    showModalBottomSheet(
      context: context,
      backgroundColor: _BayarPalette.cardSurface,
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
                  color: _BayarPalette.platinum,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: _BayarPalette.oxfordNavy,
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: Icon(
                          _getIconForJenis(op['jenis_bangunan']?.toString()),
                          size: 19,
                          color: _BayarPalette.gold,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              label,
                              style: GoogleFonts.inter(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w700,
                                color: _BayarPalette.deepBlack,
                              ),
                            ),
                            Text(
                              _formatNop(nop),
                              style: GoogleFonts.inter(
                                fontSize: 11,
                                color: _BayarPalette.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: isLunas
                        ? _BayarPalette.oxfordNavy
                        : _BayarPalette.gold,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    isLunas
                        ? 'LUNAS'
                        : isAktif
                            ? 'BELUM LUNAS'
                            : status.toUpperCase().replaceAll('_', ' '),
                    style: GoogleFonts.inter(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: isLunas
                          ? _BayarPalette.gold
                          : _BayarPalette.deepBlack,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Container(height: 1, color: _BayarPalette.platinum),
            const SizedBox(height: 14),
            _buildDetailRow('Alamat Objek', alamat),
            const SizedBox(height: 8),
            _buildDetailRow(
              'Luas Tanah',
              '${_currencyFormat.format(luasTanah)} m²',
            ),
            const SizedBox(height: 8),
            _buildDetailRow(
              'Luas Bangunan',
              '${_currencyFormat.format(luasBangunan)} m²',
            ),
            const SizedBox(height: 8),
            _buildDetailRow(
              'NJOP Tanah',
              'Rp ${_currencyFormat.format(njopTanah)}',
            ),
            const SizedBox(height: 8),
            _buildDetailRow(
              'NJOP Bangunan',
              'Rp ${_currencyFormat.format(njopBangunan)}',
            ),
            const SizedBox(height: 18),
            if (isAktif)
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () async {
                    Navigator.pop(ctx);
                    if (isLunas) {
                      Navigator.pushNamed(context, '/cetak-esppt');
                    } else {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => MetodePembayaranScreen(
                            objekPajak: op,
                            tagihan: tagihanTahunIni,
                            totalNominal: total,
                          ),
                        ),
                      );
                      if (mounted) _fetchData();
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isLunas
                        ? _BayarPalette.oxfordNavy
                        : _BayarPalette.gold,
                    foregroundColor: isLunas
                        ? _BayarPalette.textOnDark
                        : _BayarPalette.deepBlack,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(
                    isLunas
                        ? 'Cetak e-SPPT Resmi'
                        : 'Bayar Sekarang • Rp ${_currencyFormat.format(total.toInt())}',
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

  @override
  Widget build(BuildContext context) {
    final content = SafeArea(
      child: Column(
        children: [
          _buildTopHeader(),
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(
                      strokeWidth: 2.4,
                      color: _BayarPalette.gold,
                    ),
                  )
                : _errorMessage.isNotEmpty
                    ? _buildErrorState()
                    : RefreshIndicator(
                        color: _BayarPalette.gold,
                        backgroundColor: _BayarPalette.oxfordNavy,
                        onRefresh: _fetchData,
                        child: SingleChildScrollView(
                          physics: const AlwaysScrollableScrollPhysics(
                            parent: BouncingScrollPhysics(),
                          ),
                          padding: const EdgeInsets.only(bottom: 24),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 6),
                              _buildAnimatedSection(0, _buildSearchBar()),
                              const SizedBox(height: 14),
                              _buildAnimatedSection(1, _buildSummaryCard()),
                              const SizedBox(height: 14),
                              _buildAnimatedSection(2, _buildDueDateBanner()),
                              const SizedBox(height: 18),
                              _buildAnimatedSection(3, _buildCategoryTabs()),
                              const SizedBox(height: 18),
                              _buildAnimatedSection(4, _buildListTitle()),
                              const SizedBox(height: 12),
                              _buildAnimatedSection(5, _buildListItems()),
                              const SizedBox(height: 18),
                              _buildAnimatedSection(6, _buildAddNewBanner()),
                            ],
                          ),
                        ),
                      ),
          ),
        ],
      ),
    );

    if (widget.isTabView) {
      return ColoredBox(
        color: _BayarPalette.bgSoftWhite,
        child: content,
      );
    }

    return Scaffold(
      backgroundColor: _BayarPalette.bgSoftWhite,
      body: content,
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  // ══════════════════════════════════════════
  // ── 1. Top Minimal Header (Gaya Dashboard) ──
  // ══════════════════════════════════════════
  Widget _buildTopHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Row(
        children: [
          GestureDetector(
            onTap: () {
              if (widget.isTabView && widget.onBackToHome != null) {
                widget.onBackToHome!();
              } else if (Navigator.canPop(context)) {
                Navigator.pop(context);
              } else {
                Navigator.pushReplacementNamed(context, '/dashboard');
              }
            },
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: _BayarPalette.cardSurface,
                shape: BoxShape.circle,
                border: Border.all(color: _BayarPalette.platinum, width: 1),
              ),
              child: const Icon(
                LucideIcons.arrowLeft,
                size: 18,
                color: _BayarPalette.oxfordNavy,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Tagihan PBB-P2',
                  style: GoogleFonts.inter(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: _BayarPalette.deepBlack,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  'Kab. Bener Meriah • Pembayaran Pajak',
                  style: GoogleFonts.inter(
                    fontSize: 11.5,
                    color: _BayarPalette.textMuted,
                  ),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: () => Navigator.pushNamed(context, '/pengajuan-objek-baru'),
            child: Container(
              height: 38,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: _BayarPalette.oxfordNavy,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    LucideIcons.plus,
                    size: 15,
                    color: _BayarPalette.gold,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    'NOP',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: _BayarPalette.textOnDark,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: _BayarPalette.cardSurface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: _BayarPalette.platinum),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: _BayarPalette.oxfordNavy,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  LucideIcons.alertCircle,
                  size: 24,
                  color: _BayarPalette.gold,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                _errorMessage,
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(
                  fontSize: 13.5,
                  color: _BayarPalette.deepBlack,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 16),
              GestureDetector(
                onTap: () {
                  setState(() {
                    _isLoading = true;
                    _errorMessage = '';
                  });
                  _fetchData();
                },
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 22, vertical: 11),
                  decoration: BoxDecoration(
                    color: _BayarPalette.gold,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'Coba Lagi',
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: _BayarPalette.deepBlack,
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

  // ══════════════════════════════════════════
  // ── 2. Search Bar (Gaya Pill Dashboard) ──
  // ══════════════════════════════════════════
  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        height: 46,
        decoration: BoxDecoration(
          color: _BayarPalette.cardSurface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _BayarPalette.platinum, width: 1),
        ),
        child: TextField(
          controller: _searchController,
          onChanged: (_) => setState(() {}),
          style: GoogleFonts.inter(
            fontSize: 13,
            color: _BayarPalette.deepBlack,
          ),
          decoration: InputDecoration(
            isDense: true,
            hintText: 'Cari NOP, alamat, atau jenis bangunan...',
            hintStyle: GoogleFonts.inter(
              fontSize: 12.5,
              color: _BayarPalette.textMuted,
            ),
            prefixIcon: const Icon(
              LucideIcons.search,
              color: _BayarPalette.textMuted,
              size: 17,
            ),
            suffixIcon: _searchController.text.isNotEmpty
                ? IconButton(
                    icon: const Icon(
                      LucideIcons.x,
                      color: _BayarPalette.textMuted,
                      size: 16,
                    ),
                    onPressed: () {
                      _searchController.clear();
                      setState(() {});
                    },
                  )
                : null,
            border: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(vertical: 13),
          ),
        ),
      ),
    );
  }

  // ══════════════════════════════════════════
  // ── 3. Hero Summary Card (Oxford Navy → Deep Black) ──
  // ══════════════════════════════════════════
  Widget _buildSummaryCard() {
    final totalStr = _currencyFormat.format(_totalTunggakan.toInt());
    final tahunPajak = DateTime.now().year.toString();
    final hasUnpaid = _belumBayarCount > 0;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              _BayarPalette.oxfordNavy,
              _BayarPalette.deepBlack,
            ],
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: _BayarPalette.deepBlack.withValues(alpha: 0.14),
              blurRadius: 16,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Stack(
            children: [
              Positioned(
                right: -34,
                top: -34,
                child: Container(
                  width: 140,
                  height: 140,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _BayarPalette.gold.withValues(alpha: 0.14),
                  ),
                ),
              ),
              Positioned(
                right: 16,
                top: 22,
                child: Icon(
                  LucideIcons.receipt,
                  size: 56,
                  color: _BayarPalette.gold.withValues(alpha: 0.13),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Top Row Badges
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: _BayarPalette.gold.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: _BayarPalette.gold.withValues(alpha: 0.4),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                hasUnpaid
                                    ? LucideIcons.bellRing
                                    : LucideIcons.checkCircle2,
                                color: _BayarPalette.gold,
                                size: 13,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                hasUnpaid
                                    ? 'PERLU SEGERA DIBAYAR'
                                    : 'SEMUA LUNAS',
                                style: GoogleFonts.inter(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w700,
                                  color: _BayarPalette.gold,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: _BayarPalette.textOnDark
                                .withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            '${_allObjekPajak.length} Objek Pajak',
                            style: GoogleFonts.inter(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                              color: _BayarPalette.textOnDark,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Total Amount Info
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Total Tunggakan Aktif',
                                style: GoogleFonts.inter(
                                  fontSize: 11.5,
                                  color: _BayarPalette.textOnDarkMuted,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.baseline,
                                textBaseline: TextBaseline.alphabetic,
                                children: [
                                  Text(
                                    'Rp ',
                                    style: GoogleFonts.inter(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                      color: _BayarPalette.gold,
                                    ),
                                  ),
                                  Flexible(
                                    child: Text(
                                      totalStr,
                                      style: GoogleFonts.inter(
                                        fontSize: 28,
                                        fontWeight: FontWeight.w700,
                                        color: _BayarPalette.textOnDark,
                                        letterSpacing: -0.6,
                                        height: 1.1,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              'Tahun Pajak',
                              style: GoogleFonts.inter(
                                fontSize: 10.5,
                                color: _BayarPalette.textOnDarkMuted,
                              ),
                            ),
                            Text(
                              tahunPajak,
                              style: GoogleFonts.inter(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: _BayarPalette.gold,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),

                    // Action Buttons
                    Row(
                      children: [
                        Expanded(
                          child: GestureDetector(
                            onTap: hasUnpaid
                                ? () async {
                                    final items = _unpaidBulkItems;
                                    if (items.isEmpty) return;
                                    await Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) =>
                                            MetodePembayaranScreen(
                                          bulkItems: items,
                                          objekPajak: items.length == 1
                                              ? items.first.objekPajak
                                              : null,
                                          tagihan: items.length == 1
                                              ? items.first.tagihan
                                              : null,
                                          totalNominal: _totalTunggakan,
                                        ),
                                      ),
                                    );
                                    if (mounted) {
                                      _fetchData();
                                    }
                                  }
                                : null,
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              decoration: BoxDecoration(
                                color: hasUnpaid
                                    ? _BayarPalette.gold
                                    : _BayarPalette.textOnDark
                                        .withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    hasUnpaid
                                        ? LucideIcons.creditCard
                                        : LucideIcons.checkCircle2,
                                    color: hasUnpaid
                                        ? _BayarPalette.deepBlack
                                        : _BayarPalette.textOnDarkMuted,
                                    size: 16,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    hasUnpaid
                                        ? 'Bayar Semua Sekaligus'
                                        : 'Semua Tagihan Lunas',
                                    style: GoogleFonts.inter(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      color: hasUnpaid
                                          ? _BayarPalette.deepBlack
                                          : _BayarPalette.textOnDarkMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        GestureDetector(
                          onTap: _showPaymentInfoSheet,
                          child: Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: _BayarPalette.textOnDark
                                  .withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color:
                                    _BayarPalette.gold.withValues(alpha: 0.35),
                              ),
                            ),
                            child: const Icon(
                              LucideIcons.info,
                              color: _BayarPalette.gold,
                              size: 19,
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
      ),
    );
  }

  // ══════════════════════════════════════════
  // ── 4. Info Jatuh Tempo Banner ──
  // ══════════════════════════════════════════
  Widget _buildDueDateBanner() {
    final tahunPajak = DateTime.now().year.toString();
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _BayarPalette.tileSoft,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _BayarPalette.platinum, width: 1),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: _BayarPalette.oxfordNavy,
              borderRadius: BorderRadius.circular(11),
            ),
            child: const Icon(
              LucideIcons.calendarClock,
              color: _BayarPalette.gold,
              size: 18,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Jatuh Tempo PBB $tahunPajak',
                  style: GoogleFonts.inter(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: _BayarPalette.deepBlack,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Lunasi sebelum 30 September $tahunPajak untuk menghindari denda keterlambatan 1%/bulan.',
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    color: _BayarPalette.textMuted,
                    height: 1.3,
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
  // ── 5. Category Filter Pills ──
  // ══════════════════════════════════════════
  Widget _buildCategoryTabs() {
    final labels = [
      'Semua (${_allObjekPajak.length})',
      'Belum Bayar',
      'Sengketa / Nonaktif',
    ];

    return SizedBox(
      height: 36,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        scrollDirection: Axis.horizontal,
        itemCount: labels.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final isSelected = index == _selectedCategoryIndex;

          return GestureDetector(
            onTap: () => setState(() => _selectedCategoryIndex = index),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(horizontal: 15),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: isSelected
                    ? _BayarPalette.oxfordNavy
                    : _BayarPalette.tileSoft,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isSelected
                      ? _BayarPalette.oxfordNavy
                      : _BayarPalette.platinum,
                  width: 1,
                ),
              ),
              child: index == 1
                  ? Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          labels[index],
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            fontWeight:
                                isSelected ? FontWeight.w700 : FontWeight.w600,
                            color: isSelected
                                ? _BayarPalette.gold
                                : _BayarPalette.oxfordNavy,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 1.5,
                          ),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? _BayarPalette.gold
                                : _BayarPalette.oxfordNavy,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            '$_belumBayarCount',
                            style: GoogleFonts.inter(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: isSelected
                                  ? _BayarPalette.deepBlack
                                  : _BayarPalette.gold,
                            ),
                          ),
                        ),
                      ],
                    )
                  : Text(
                      labels[index],
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight:
                            isSelected ? FontWeight.w700 : FontWeight.w600,
                        color: isSelected
                            ? _BayarPalette.gold
                            : _BayarPalette.oxfordNavy,
                      ),
                    ),
            ),
          );
        },
      ),
    );
  }

  // ══════════════════════════════════════════
  // ── 6. List Title & Daftar Objek Pajak ──
  // ══════════════════════════════════════════
  Widget _buildListTitle() {
    final filtered = _filteredObjekPajak;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                width: 4,
                height: 16,
                decoration: BoxDecoration(
                  color: _BayarPalette.gold,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'Daftar Objek Pajak (${filtered.length})',
                style: GoogleFonts.inter(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: _BayarPalette.deepBlack,
                  letterSpacing: -0.2,
                ),
              ),
            ],
          ),
          Text(
            'Terbaru',
            style: GoogleFonts.inter(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: _BayarPalette.textMuted,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildListItems() {
    final filtered = _filteredObjekPajak;

    if (filtered.isEmpty) {
      final hasQuery = _searchController.text.trim().isNotEmpty;
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 30),
          decoration: BoxDecoration(
            color: _BayarPalette.cardSurface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _BayarPalette.platinum),
          ),
          child: Column(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: _BayarPalette.oxfordNavy,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  hasQuery ? LucideIcons.searchX : LucideIcons.inbox,
                  size: 22,
                  color: _BayarPalette.gold,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                hasQuery
                    ? 'Objek pajak tidak ditemukan'
                    : _selectedCategoryIndex == 1
                        ? 'Tidak ada tagihan belum bayar'
                        : 'Belum ada objek pajak',
                style: GoogleFonts.inter(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: _BayarPalette.deepBlack,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                hasQuery
                    ? 'Coba kata kunci lain atau hapus pencarian.'
                    : _selectedCategoryIndex == 1
                        ? 'Semua objek pajak aktif Anda untuk tahun ini sudah lunas.'
                        : 'Daftarkan objek pajak baru atau hubungi kantor BPKPAD.',
                style: GoogleFonts.inter(
                  fontSize: 12,
                  color: _BayarPalette.textMuted,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      children: filtered.asMap().entries.map((entry) {
        final index = entry.key;
        final op = entry.value;
        return Column(
          children: [
            _buildObjekPajakCard(op),
            if (index < filtered.length - 1) const SizedBox(height: 14),
          ],
        );
      }).toList(),
    );
  }

  Widget _buildObjekPajakCard(Map<String, dynamic> op) {
    final nop = (op['nop'] ?? '-').toString();
    final alamat = (op['alamat_objek'] ?? '-').toString();
    final status = (op['status'] ?? 'aktif').toString();
    final jenisBangunan = op['jenis_bangunan']?.toString();
    final tahunPajak = DateTime.now().year.toString();

    final njopTanah =
        (num.tryParse(op['njop_tanah']?.toString() ?? '0') ?? 0).toDouble();
    final njopBangunan =
        (num.tryParse(op['njop_bangunan']?.toString() ?? '0') ?? 0).toDouble();
    final totalNjop = njopTanah + njopBangunan;

    final label = _getLabelBangunan(op);
    final icon = _getIconForJenis(jenisBangunan);

    final isAktif = status == 'aktif';
    final isSengketa = status == 'sengketa';
    final isLunas = isAktif && !_isBelumBayar(op);

    final jatuhTempo = DateTime(DateTime.now().year, 8, 31);
    final sisaHari = jatuhTempo.difference(DateTime.now()).inDays;
    final lewatTempo = sisaHari < 0;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _BayarPalette.cardSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isAktif && !isLunas
              ? _BayarPalette.oxfordNavy.withValues(alpha: 0.2)
              : _BayarPalette.platinum,
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: _BayarPalette.deepBlack.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Card
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Ikon berlatar biru gelap + garis kuning emas
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: isAktif
                      ? _BayarPalette.oxfordNavy
                      : _BayarPalette.tileSoft,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(
                  icon,
                  color: isAktif
                      ? _BayarPalette.gold
                      : _BayarPalette.textMuted,
                  size: 19,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: _BayarPalette.deepBlack,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'NOP: ${_formatNop(nop)}',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        color: _BayarPalette.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              _buildStatusBadge(
                isAktif: isAktif,
                isLunas: isLunas,
                isSengketa: isSengketa,
                lewatTempo: lewatTempo,
                sisaHari: sisaHari,
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Alamat
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.only(top: 1),
                child: Icon(
                  LucideIcons.mapPin,
                  size: 14,
                  color: _BayarPalette.textMuted,
                ),
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  alamat,
                  style: GoogleFonts.inter(
                    fontSize: 11.5,
                    color: _BayarPalette.textMuted,
                    height: 1.3,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          if (isAktif) ...[
            Builder(builder: (context) {
              final double pokokPajak = _getTagihanPokok(op);
              final double denda = _getTagihanDenda(op);
              final double totalTunggakan = pokokPajak + denda;
              final tagihanTahunIni = _getTagihanTahunIni(op);

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Breakdown Box
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: _BayarPalette.tileSoft,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: _BayarPalette.platinum),
                    ),
                    child: Column(
                      children: [
                        _buildDetailRow(
                          'Tahun Pajak',
                          '$tahunPajak (SPPT Pokok)',
                        ),
                        const SizedBox(height: 6),
                        _buildDetailRow(
                          'Jatuh Tempo',
                          '30 September $tahunPajak',
                          valColor: (lewatTempo && !isLunas)
                              ? _BayarPalette.danger
                              : null,
                        ),
                        const SizedBox(height: 6),
                        _buildDetailRow(
                          'Pokok Pajak',
                          'Rp ${_currencyFormat.format(pokokPajak.toInt())}',
                        ),
                        const SizedBox(height: 6),
                        _buildDetailRow(
                          'Denda Keterlambatan',
                          'Rp ${_currencyFormat.format(denda.toInt())}',
                          valColor: denda > 0 ? _BayarPalette.danger : null,
                        ),
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 9),
                          child: Divider(
                            color: _BayarPalette.platinum,
                            height: 1,
                          ),
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Total Tagihan',
                              style: GoogleFonts.inter(
                                color: _BayarPalette.oxfordNavy,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              'Rp ${_currencyFormat.format(totalTunggakan.toInt())}',
                              style: GoogleFonts.inter(
                                color: isLunas
                                    ? _BayarPalette.success
                                    : _BayarPalette.deepBlack,
                                fontWeight: FontWeight.w700,
                                fontSize: 15.5,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Action Buttons Row
                  Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          onTap: () {
                            if (denda > 0 && !isLunas) {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => RincianDendaScreen(
                                    objekPajak: op,
                                    tagihan: tagihanTahunIni,
                                  ),
                                ),
                              );
                            } else {
                              _showObjekDetailSheet(op);
                            }
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 11,
                            ),
                            decoration: BoxDecoration(
                              color: _BayarPalette.tileSoft,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: _BayarPalette.platinum,
                              ),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              (denda > 0 && !isLunas)
                                  ? 'Rincian Denda'
                                  : 'Lihat Detail',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.inter(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: _BayarPalette.oxfordNavy,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: GestureDetector(
                          onTap: isLunas
                              ? () =>
                                  Navigator.pushNamed(context, '/cetak-esppt')
                              : () async {
                                  await Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) =>
                                          MetodePembayaranScreen(
                                        objekPajak: op,
                                        tagihan: tagihanTahunIni,
                                        totalNominal: totalTunggakan,
                                      ),
                                    ),
                                  );
                                  if (mounted) {
                                    _fetchData();
                                  }
                                },
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 11),
                            decoration: BoxDecoration(
                              color: isLunas
                                  ? _BayarPalette.oxfordNavy
                                  : _BayarPalette.gold,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            alignment: Alignment.center,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  isLunas
                                      ? LucideIcons.printer
                                      : LucideIcons.wallet,
                                  size: 14,
                                  color: isLunas
                                      ? _BayarPalette.gold
                                      : _BayarPalette.deepBlack,
                                ),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    isLunas ? 'Cetak e-SPPT' : 'Bayar Sekarang',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.inter(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      color: isLunas
                                          ? _BayarPalette.textOnDark
                                          : _BayarPalette.deepBlack,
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
            }),
          ] else ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _BayarPalette.tileSoft,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: _BayarPalette.platinum),
              ),
              child: Column(
                children: [
                  _buildDetailRow(
                    'Status',
                    status.toUpperCase().replaceAll('_', ' '),
                  ),
                  const SizedBox(height: 6),
                  _buildDetailRow(
                    'NJOP Total',
                    'Rp ${_currencyFormat.format(totalNjop.toInt())}',
                  ),
                  if (op['catatan'] != null &&
                      op['catatan'].toString().isNotEmpty) ...[
                    const SizedBox(height: 6),
                    _buildDetailRow('Catatan', op['catatan'].toString()),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildStatusBadge({
    required bool isAktif,
    required bool isLunas,
    required bool isSengketa,
    required bool lewatTempo,
    required int sisaHari,
  }) {
    if (isLunas) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(
          color: _BayarPalette.successSurface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: _BayarPalette.success.withValues(alpha: 0.25),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              LucideIcons.checkCircle2,
              color: _BayarPalette.success,
              size: 13,
            ),
            const SizedBox(width: 4),
            Text(
              'LUNAS',
              style: GoogleFonts.inter(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: _BayarPalette.success,
              ),
            ),
          ],
        ),
      );
    }

    if (isAktif && lewatTempo) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(
          color: _BayarPalette.dangerSurface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: _BayarPalette.danger.withValues(alpha: 0.3),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              LucideIcons.alertTriangle,
              color: _BayarPalette.danger,
              size: 13,
            ),
            const SizedBox(width: 4),
            Text(
              'Lewat Tempo',
              style: GoogleFonts.inter(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: _BayarPalette.danger,
              ),
            ),
          ],
        ),
      );
    }

    if (isAktif) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(
          color: _BayarPalette.gold.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: _BayarPalette.gold.withValues(alpha: 0.45),
          ),
        ),
        child: Text(
          'Sisa $sisaHari Hari',
          style: GoogleFonts.inter(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            color: _BayarPalette.goldDark,
          ),
        ),
      );
    }

    if (isSengketa) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(
          color: _BayarPalette.gold.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: _BayarPalette.gold.withValues(alpha: 0.45),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              LucideIcons.scale,
              color: _BayarPalette.goldDark,
              size: 13,
            ),
            const SizedBox(width: 4),
            Text(
              'Sengketa',
              style: GoogleFonts.inter(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: _BayarPalette.goldDark,
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: _BayarPalette.tileSoft,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _BayarPalette.platinum),
      ),
      child: Text(
        'Nonaktif',
        style: GoogleFonts.inter(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: _BayarPalette.textMuted,
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value, {Color? valColor}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 11.5,
            color: _BayarPalette.textMuted,
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            style: GoogleFonts.inter(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: valColor ?? _BayarPalette.deepBlack,
            ),
            textAlign: TextAlign.right,
          ),
        ),
      ],
    );
  }

  // ══════════════════════════════════════════
  // ── 7. Add New NOP Banner ──
  // ══════════════════════════════════════════
  Widget _buildAddNewBanner() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _BayarPalette.cardSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _BayarPalette.platinum, width: 1),
        boxShadow: [
          BoxShadow(
            color: _BayarPalette.deepBlack.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: _BayarPalette.oxfordNavy,
              borderRadius: BorderRadius.circular(11),
            ),
            child: const Icon(
              LucideIcons.building2,
              color: _BayarPalette.gold,
              size: 19,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Punya Rumah atau Tanah Lain?',
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: _BayarPalette.deepBlack,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Daftarkan NOP baru untuk pantau jatuh tempo otomatis.',
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    color: _BayarPalette.textMuted,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          GestureDetector(
            onTap: () => Navigator.pushNamed(context, '/pengajuan-objek-baru'),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              decoration: BoxDecoration(
                color: _BayarPalette.oxfordNavy,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                'Daftar',
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: _BayarPalette.gold,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════
  // ── 8. Bottom Navigation Bar (Active Pill Style - Dashboard) ──
  // ══════════════════════════════════════════
  Widget _buildBottomNav() {
    return Container(
      decoration: const BoxDecoration(
        color: _BayarPalette.cardSurface,
        border: Border(
          top: BorderSide(color: _BayarPalette.platinum, width: 1.0),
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
      onTap: () {
        if (index == 0) {
          if (Navigator.canPop(context)) {
            Navigator.pop(context);
          } else {
            Navigator.pushReplacementNamed(context, '/dashboard');
          }
        } else if (index == 1) {
          setState(() => _currentNavIndex = index);
        } else if (index == 2) {
          Navigator.pushReplacementNamed(context, '/bantuan-layanan');
        } else if (index == 3) {
          Navigator.pushReplacementNamed(context, '/profil');
        }
      },
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
        decoration: BoxDecoration(
          color: isActive ? _BayarPalette.oxfordNavy : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 19,
              color: isActive ? _BayarPalette.gold : _BayarPalette.textMuted,
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 10.5,
                fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                color: isActive
                    ? _BayarPalette.textOnDark
                    : _BayarPalette.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
