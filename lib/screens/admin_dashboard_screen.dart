import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:pbb_mobile/screens/admin_bantuan_layanan_screen.dart';
import 'package:pbb_mobile/screens/admin_cetak_esppt_screen.dart';
import 'package:pbb_mobile/screens/admin_detail_objek_pajak_screen.dart';
import 'package:pbb_mobile/screens/admin_kasir_screen.dart';
import 'package:pbb_mobile/screens/admin_mutasi_pbb_screen.dart';
import 'package:pbb_mobile/screens/admin_objek_pajak_screen.dart';
import 'package:pbb_mobile/screens/admin_pengajuan_objek_baru_screen.dart';
import 'package:pbb_mobile/screens/admin_profil_screen.dart';
import 'package:pbb_mobile/screens/admin_rekapitulasi_pendapatan_screen.dart';
import 'package:pbb_mobile/screens/admin_riwayat_pembayaran_screen.dart';
import 'package:pbb_mobile/screens/admin_tambah_objek_pajak_screen.dart';
import 'package:pbb_mobile/screens/admin_lokasi_bayar_screen.dart';
import 'package:pbb_mobile/widgets/app_logo.dart';

/// Palet "Black and Gold Elegance" selaras dengan DashboardScreen
/// (latar soft off-white, tanpa #FFFFFF murni).
class _AdminDashPalette {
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

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  int _selectedModuleCategory = 0; // 0=Semua, 1=Keuangan, 2=Objek, 3=Layanan

  static const List<String> _moduleCategories = [
    'Semua',
    'Keuangan & Kasir',
    'Objek & Mutasi',
    'Layanan & Admin',
  ];

  // Data dari Supabase
  int _totalObjekPajak = 0;
  int _objekAktif = 0;
  int _objekSengketa = 0;
  int _totalSpptLunas = 0;
  int _totalPengajuanMutasi = 0;
  int _totalPengajuanObjekBaru = 0;
  int _pendingPengajuanObjekBaru = 0;

  // Filter & Data Pendapatan Pajak (PAD)
  int? _selectedDashboardYear = 2026;
  List<int> _availableDashboardYears = [2026, 2025, 2024];
  double _totalPendapatanPajak = 0;
  double _totalTargetPajak = 0;
  int _countTagihanLunasTahun = 0;
  int _countTotalTagihanTahun = 0;
  List<Map<String, dynamic>> _allTagihanList = [];

  String _adminName = 'Ahmad Fauzi, S.STP';
  String _adminRole = 'Administrator Utama';
  String _adminEmail = 'admin@pbb.go.id';
  final String _adminNip = '19850314 201001 1 008';

  List<Map<String, dynamic>> _recentObjekPajak = [];
  List<Map<String, dynamic>> _recentTickets = [];
  int _pendingTicketsCount = 0;
  bool _isLoading = true;
  final _currencyFormat = NumberFormat('#,###', 'id_ID');

  @override
  void initState() {
    super.initState();
    _fetchDashboardData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _fetchDashboardData() async {
    try {
      final supabase = Supabase.instance.client;

      // 1. Hitung total objek pajak
      final allObjek = await supabase
          .from('objek_pajak')
          .select(
              'id, status, njop_tanah, njop_bangunan, nop, alamat_objek, luas_tanah, luas_bangunan, njop_tanah_per_m2, njop_bangunan_per_m2, created_at, wajib_pajak_id');

      _totalObjekPajak = allObjek.length;
      _objekAktif = allObjek.where((o) => o['status'] == 'aktif').length;
      _objekSengketa = allObjek.where((o) => o['status'] == 'sengketa').length;

      // 2. Ambil 5 objek pajak terbaru beserta data wajib pajak
      final recentData = await supabase
          .from('objek_pajak')
          .select('*, wajib_pajak:wajib_pajak_id(nama_lengkap)')
          .order('created_at', ascending: false)
          .limit(5);

      // 3. Ambil pengaduan masalah user terbaru
      final ticketData = await supabase
          .from('laporan_masalah')
          .select('*, wajib_pajak:wajib_pajak_id(nama_lengkap)')
          .order('created_at', ascending: false)
          .limit(4);

      // 4. Ambil seluruh data tagihan pajak
      final tagihanData = await supabase
          .from('tagihan_pajak')
          .select('id, tahun_pajak, total_tagihan, status');

      final tagihanList = List<Map<String, dynamic>>.from(tagihanData);

      final Set<int> yearSet = {2026, 2025, 2024};
      for (final t in tagihanList) {
        final yr = num.tryParse(t['tahun_pajak']?.toString() ?? '')?.toInt();
        if (yr != null) yearSet.add(yr);
      }
      final sortedYears = yearSet.toList()..sort((a, b) => b.compareTo(a));

      // 5. Hitung total pengajuan mutasi & pengajuan objek baru
      final mutasiData =
          await supabase.from('pengajuan_mutasi').select('id');

      int countObjekBaru = 0;
      int countPendingObjekBaru = 0;
      try {
        final pData =
            await supabase.from('pengajuan_objek_baru').select('id, status');
        final pList = List<Map<String, dynamic>>.from(pData);
        countObjekBaru = pList.length;
        countPendingObjekBaru = pList
            .where((p) => (p['status'] ?? '')
                .toString()
                .toLowerCase()
                .contains('menunggu'))
            .length;
      } catch (_) {
        countObjekBaru = 4;
        countPendingObjekBaru = 2;
      }

      // 6. Ambil profil user admin saat ini
      final user = supabase.auth.currentUser;
      if (user != null) {
        _adminEmail = user.email ?? _adminEmail;
        final profile = await supabase
            .from('users')
            .select('nama_lengkap, role, no_hp')
            .or('auth_id.eq.${user.id},id.eq.${user.id}')
            .maybeSingle();
        if (profile != null) {
          if (profile['nama_lengkap'] != null &&
              profile['nama_lengkap'].toString().isNotEmpty) {
            _adminName = profile['nama_lengkap'].toString();
          }
          if (profile['role'] == 'admin') {
            _adminRole = 'Administrator BPKPAD';
          }
        }
      }

      if (mounted) {
        setState(() {
          _allTagihanList = tagihanList;
          _availableDashboardYears = sortedYears;
          _recentObjekPajak = List<Map<String, dynamic>>.from(recentData);
          _recentTickets = List<Map<String, dynamic>>.from(ticketData);
          _pendingTicketsCount = _recentTickets
              .where((t) => t['status'] == 'Dalam Proses')
              .length;
          _totalPengajuanMutasi = (mutasiData as List).length;
          _totalPengajuanObjekBaru = countObjekBaru;
          _pendingPengajuanObjekBaru = countPendingObjekBaru;
          _totalSpptLunas = tagihanList
              .where((t) => t['status']?.toString().toLowerCase() == 'lunas')
              .length;
          _applyYearFilterRevenue();
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error fetching admin dashboard data: $e');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _applyYearFilterRevenue() {
    double totalMasuk = 0;
    double totalTarget = 0;
    int lunasCount = 0;
    int totalCount = 0;

    for (final t in _allTagihanList) {
      final yr = num.tryParse(t['tahun_pajak']?.toString() ?? '')?.toInt();
      if (_selectedDashboardYear == null || yr == _selectedDashboardYear) {
        final amt =
            (num.tryParse(t['total_tagihan']?.toString() ?? '0') ?? 0)
                .toDouble();
        totalTarget += amt;
        totalCount++;
        if (t['status']?.toString().toLowerCase() == 'lunas') {
          totalMasuk += amt;
          lunasCount++;
        }
      }
    }

    _totalPendapatanPajak = totalMasuk;
    _totalTargetPajak = totalTarget;
    _countTagihanLunasTahun = lunasCount;
    _countTotalTagihanTahun = totalCount;
  }

  void _onDashboardYearChanged(int? newYear) {
    setState(() {
      _selectedDashboardYear = newYear;
      _applyYearFilterRevenue();
    });
  }

  String _formatNop(String nop) {
    if (nop.length != 18) return nop;
    return '${nop.substring(0, 2)}.${nop.substring(2, 4)}.${nop.substring(4, 7)}.'
        '${nop.substring(7, 10)}.${nop.substring(10, 13)}-${nop.substring(13, 17)}.${nop.substring(17)}';
  }

  String get _adminInitials {
    final parts = _adminName
        .trim()
        .split(RegExp(r'\s+'))
        .where((e) => e.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'AD';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }

  List<_AdminModuleItem> _buildAllModules() {
    return [
      _AdminModuleItem(
        categoryIndex: 1,
        icon: LucideIcons.creditCard,
        title: 'Kasir Loket PBB',
        subtitle: 'Terima pembayaran tunai, EDC & QRIS',
        badge: 'Kasir',
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const AdminKasirScreen()),
        ).then((_) => _fetchDashboardData()),
      ),
      _AdminModuleItem(
        categoryIndex: 1,
        icon: LucideIcons.history,
        title: 'Riwayat Pembayaran',
        subtitle: 'Audit jurnal transaksi seluruh kanal',
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => const AdminRiwayatPembayaranScreen(),
          ),
        ),
      ),
      _AdminModuleItem(
        categoryIndex: 1,
        icon: LucideIcons.barChart3,
        title: 'Rekapitulasi PAD',
        subtitle: 'Realisasi penerimaan per kecamatan & desa',
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => AdminRekapitulasiPendapatanScreen(
              initialYear: _selectedDashboardYear,
            ),
          ),
        ).then((_) => _fetchDashboardData()),
      ),
      _AdminModuleItem(
        categoryIndex: 1,
        icon: LucideIcons.printer,
        title: 'Cetak e-SPPT Resmi',
        subtitle: 'Terbitkan dokumen PDF ber-QR TTE BSrE',
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => const AdminCetakEspptScreen(),
          ),
        ),
      ),
      _AdminModuleItem(
        categoryIndex: 2,
        icon: LucideIcons.clipboardCheck,
        title: 'Verifikasi Objek Baru',
        subtitle: 'Review permohonan pendaftaran warga',
        badge: _pendingPengajuanObjekBaru > 0
            ? '$_pendingPengajuanObjekBaru Baru'
            : (_totalPengajuanObjekBaru > 0
                ? '$_totalPengajuanObjekBaru Berkas'
                : null),
        isUrgentBadge: _pendingPengajuanObjekBaru > 0,
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => const AdminPengajuanObjekBaruScreen(),
          ),
        ).then((_) => _fetchDashboardData()),
      ),
      _AdminModuleItem(
        categoryIndex: 2,
        icon: LucideIcons.filePlus,
        title: 'Tambah Objek PBB',
        subtitle: 'Alokasi NOP 18-digit & hitung NJOP',
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => const AdminTambahObjekPajakScreen(),
          ),
        ).then((_) => _fetchDashboardData()),
      ),
      _AdminModuleItem(
        categoryIndex: 2,
        icon: LucideIcons.search,
        title: 'Database & Tunggakan',
        subtitle: 'Cek NOP, histori tagihan & denda',
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => const AdminObjekPajakScreen(),
          ),
        ).then((_) => _fetchDashboardData()),
      ),
      _AdminModuleItem(
        categoryIndex: 2,
        icon: LucideIcons.arrowLeftRight,
        title: 'Layanan Mutasi PBB',
        subtitle: 'Balik nama, pecah & gabung SPPT',
        badge: _totalPengajuanMutasi > 0
            ? '$_totalPengajuanMutasi Berkas'
            : null,
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => const AdminMutasiPbbScreen(),
          ),
        ).then((_) => _fetchDashboardData()),
      ),
      _AdminModuleItem(
        categoryIndex: 3,
        icon: LucideIcons.lifeBuoy,
        title: 'Laporan Masalah User',
        subtitle: 'Tindak lanjuti tiket pengaduan warga',
        badge: _pendingTicketsCount > 0 ? '$_pendingTicketsCount Tiket' : null,
        isUrgentBadge: _pendingTicketsCount > 0,
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) =>
                const AdminBantuanLayananScreen(initialTab: 0),
          ),
        ).then((_) => _fetchDashboardData()),
      ),
      _AdminModuleItem(
        categoryIndex: 3,
        icon: LucideIcons.bookOpen,
        title: 'Kelola Bantuan & FAQ',
        subtitle: 'Sunting panduan & konten edukasi mobile',
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) =>
                const AdminBantuanLayananScreen(initialTab: 1),
          ),
        ).then((_) => _fetchDashboardData()),
      ),
      _AdminModuleItem(
        categoryIndex: 3,
        icon: LucideIcons.mapPin,
        title: 'Kelola Lokasi Bayar',
        subtitle: 'Atur titik loket resmi & kasda untuk user',
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => const AdminLokasiBayarScreen(),
          ),
        ),
      ),
      _AdminModuleItem(
        categoryIndex: 3,
        icon: LucideIcons.shieldCheck,
        title: 'Profil & Keamanan',
        subtitle: 'Akun kedinasan, NIP & kata sandi admin',
        onTap: _showAdminProfileDialog,
      ),
    ];
  }

  List<_AdminModuleItem> get _filteredModules {
    return _buildAllModules().where((m) {
      if (_selectedModuleCategory != 0 &&
          m.categoryIndex != _selectedModuleCategory) {
        return false;
      }
      if (_searchQuery.isEmpty) return true;
      return m.title.toLowerCase().contains(_searchQuery) ||
          m.subtitle.toLowerCase().contains(_searchQuery);
    }).toList();
  }

  List<Map<String, dynamic>> get _filteredRecentObjek {
    if (_searchQuery.isEmpty) return _recentObjekPajak;
    return _recentObjekPajak.where((o) {
      final nop = (o['nop'] ?? '').toString().toLowerCase();
      final nama = (o['wajib_pajak']?['nama_lengkap'] ?? '')
          .toString()
          .toLowerCase();
      return nop.contains(_searchQuery) || nama.contains(_searchQuery);
    }).toList();
  }

  List<Map<String, dynamic>> get _filteredRecentTickets {
    if (_searchQuery.isEmpty) return _recentTickets;
    return _recentTickets.where((t) {
      final nomor = (t['nomor_tiket'] ?? '').toString().toLowerCase();
      final desk = (t['deskripsi'] ?? '').toString().toLowerCase();
      final nama = (t['wajib_pajak']?['nama_lengkap'] ?? '')
          .toString()
          .toLowerCase();
      return nomor.contains(_searchQuery) ||
          desk.contains(_searchQuery) ||
          nama.contains(_searchQuery);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _AdminDashPalette.bgSoftWhite,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final bool isDesktop = width >= 960;
            final bool isTablet = width >= 640 && width < 960;
            final double hPad = isDesktop ? 32 : 16;

            return Column(
              children: [
                _buildTopBar(isDesktop: isDesktop, hPad: hPad),
                Expanded(
                  child: RefreshIndicator(
                    color: _AdminDashPalette.gold,
                    backgroundColor: _AdminDashPalette.oxfordNavy,
                    onRefresh: _fetchDashboardData,
                    child: SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(
                        parent: BouncingScrollPhysics(),
                      ),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 1280),
                          child: Padding(
                            padding: EdgeInsets.fromLTRB(hPad, 16, hPad, 28),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (!isDesktop) ...[
                                  _buildSearchBar(),
                                  const SizedBox(height: 14),
                                ],

                                // ── 1. Hero Banner + Ringkasan PAD ──
                                _buildHeroBanner(isDesktop: isDesktop),
                                const SizedBox(height: 18),

                                // ── 2. 3 Kartu KPI Ringkas ──
                                _buildKpiRow(
                                  isDesktop: isDesktop,
                                  isTablet: isTablet,
                                ),
                                const SizedBox(height: 24),

                                // ── 3. Menu Operasional Admin ──
                                _buildModuleSection(
                                  crossAxisCount:
                                      isDesktop ? 4 : (isTablet ? 3 : 2),
                                ),
                                const SizedBox(height: 24),

                                // ── 4. Data Terbaru (Objek Pajak & Tiket) ──
                                if (isDesktop)
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                        flex: 7,
                                        child: _buildRecentObjekCard(
                                          isCompact: false,
                                        ),
                                      ),
                                      const SizedBox(width: 20),
                                      Expanded(
                                        flex: 4,
                                        child: _buildRecentTicketsCard(),
                                      ),
                                    ],
                                  )
                                else ...[
                                  _buildRecentObjekCard(isCompact: true),
                                  const SizedBox(height: 18),
                                  _buildRecentTicketsCard(),
                                ],

                                const SizedBox(height: 24),
                                _buildFooter(),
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
  Widget _buildTopBar({required bool isDesktop, required double hPad}) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: hPad, vertical: 12),
      decoration: const BoxDecoration(
        color: _AdminDashPalette.cardSurface,
        border: Border(
          bottom: BorderSide(color: _AdminDashPalette.platinum, width: 1),
        ),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1280),
          child: Row(
            children: [
              // Brand
              Container(
                width: 40,
                height: 40,
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: _AdminDashPalette.tileSoft,
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(color: _AdminDashPalette.platinum),
                ),
                child: LogoBenerMeriah(
                  width: 32,
                  height: 32,
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: isDesktop ? 0 : 1,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                            'BPKPAD Bener Meriah',
                            style: GoogleFonts.inter(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: _AdminDashPalette.deepBlack,
                              letterSpacing: -0.2,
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
                            color: _AdminDashPalette.oxfordNavy,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            'ADMIN',
                            style: GoogleFonts.inter(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w700,
                              color: _AdminDashPalette.gold,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                    Text(
                      DateFormat('EEEE, dd MMM yyyy', 'id_ID')
                          .format(DateTime.now()),
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        color: _AdminDashPalette.textMuted,
                      ),
                    ),
                  ],
                ),
              ),

              if (isDesktop) ...[
                const SizedBox(width: 28),
                Expanded(child: _buildSearchBar()),
                const SizedBox(width: 24),
              ],

              // Refresh Button
              Tooltip(
                message: 'Muat ulang data',
                child: GestureDetector(
                  onTap: () {
                    setState(() => _isLoading = true);
                    _fetchDashboardData();
                  },
                  child: Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: _AdminDashPalette.tileSoft,
                      shape: BoxShape.circle,
                      border: Border.all(color: _AdminDashPalette.platinum),
                    ),
                    child: const Icon(
                      LucideIcons.refreshCw,
                      size: 16,
                      color: _AdminDashPalette.oxfordNavy,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),

              // Account Menu Pill
              PopupMenuButton<String>(
                tooltip: 'Menu Akun Admin',
                color: _AdminDashPalette.cardSurface,
                offset: const Offset(0, 46),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: const BorderSide(color: _AdminDashPalette.platinum),
                ),
                onSelected: (value) async {
                  if (value == 'profile') {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const AdminProfilScreen(),
                      ),
                    ).then((_) => _fetchDashboardData());
                  } else if (value == 'logout') {
                    final nav = Navigator.of(context);
                    await Supabase.instance.client.auth.signOut();
                    if (!mounted) return;
                    nav.pushNamedAndRemoveUntil(
                      '/admin-login',
                      (route) => false,
                    );
                  }
                },
                itemBuilder: (context) => [
                  PopupMenuItem(
                    value: 'profile',
                    child: Row(
                      children: [
                        const Icon(
                          LucideIcons.user,
                          color: _AdminDashPalette.oxfordNavy,
                          size: 16,
                        ),
                        const SizedBox(width: 10),
                        Text(
                          'Profil & Keamanan Admin',
                          style: GoogleFonts.inter(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: _AdminDashPalette.deepBlack,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const PopupMenuDivider(),
                  PopupMenuItem(
                    value: 'logout',
                    child: Row(
                      children: [
                        const Icon(
                          LucideIcons.logOut,
                          color: _AdminDashPalette.danger,
                          size: 16,
                        ),
                        const SizedBox(width: 10),
                        Text(
                          'Keluar (Logout)',
                          style: GoogleFonts.inter(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: _AdminDashPalette.danger,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: isDesktop ? 10 : 4,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: _AdminDashPalette.tileSoft,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: _AdminDashPalette.platinum),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 30,
                        height: 30,
                        decoration: const BoxDecoration(
                          color: _AdminDashPalette.oxfordNavy,
                          shape: BoxShape.circle,
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          _adminInitials,
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: _AdminDashPalette.gold,
                          ),
                        ),
                      ),
                      if (isDesktop) ...[
                        const SizedBox(width: 8),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _adminName,
                              style: GoogleFonts.inter(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: _AdminDashPalette.deepBlack,
                              ),
                            ),
                            Text(
                              _adminRole,
                              style: GoogleFonts.inter(
                                fontSize: 10,
                                color: _AdminDashPalette.textMuted,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(width: 6),
                        const Icon(
                          LucideIcons.chevronDown,
                          size: 14,
                          color: _AdminDashPalette.oxfordNavy,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSearchBar() {
    return Container(
      height: 42,
      decoration: BoxDecoration(
        color: _AdminDashPalette.tileSoft,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: _AdminDashPalette.platinum),
      ),
      child: TextField(
        controller: _searchController,
        onChanged: (val) =>
            setState(() => _searchQuery = val.trim().toLowerCase()),
        style: GoogleFonts.inter(
          fontSize: 13,
          color: _AdminDashPalette.deepBlack,
        ),
        decoration: InputDecoration(
          isDense: true,
          hintText: 'Cari modul, NOP, nama wajib pajak, atau tiket...',
          hintStyle: GoogleFonts.inter(
            fontSize: 12.5,
            color: _AdminDashPalette.textMuted,
          ),
          prefixIcon: const Icon(
            LucideIcons.search,
            size: 16,
            color: _AdminDashPalette.textMuted,
          ),
          suffixIcon: _searchQuery.isNotEmpty
              ? IconButton(
                  icon: const Icon(
                    LucideIcons.x,
                    size: 15,
                    color: _AdminDashPalette.textMuted,
                  ),
                  onPressed: () {
                    _searchController.clear();
                    setState(() => _searchQuery = '');
                  },
                )
              : null,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 11),
        ),
      ),
    );
  }

  // ══════════════════════════════════════════
  // ── 2. Hero Banner + Realisasi PAD (Oxford Navy → Deep Black) ──
  // ══════════════════════════════════════════
  Widget _buildHeroBanner({required bool isDesktop}) {
    final double pct = _totalTargetPajak > 0
        ? (_totalPendapatanPajak / _totalTargetPajak * 100).clamp(0, 100)
        : 0;

    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            _AdminDashPalette.oxfordNavy,
            _AdminDashPalette.deepBlack,
          ],
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: _AdminDashPalette.deepBlack.withValues(alpha: 0.14),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Stack(
          children: [
            Positioned(
              right: -36,
              top: -36,
              child: Container(
                width: 156,
                height: 156,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _AdminDashPalette.gold.withValues(alpha: 0.14),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.all(isDesktop ? 26 : 18),
              child: isDesktop
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(flex: 6, child: _buildHeroLeft()),
                        const SizedBox(width: 24),
                        Expanded(
                          flex: 5,
                          child: _buildHeroRevenuePanel(pct),
                        ),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildHeroLeft(),
                        const SizedBox(height: 18),
                        _buildHeroRevenuePanel(pct),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeroLeft() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: _AdminDashPalette.gold.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: _AdminDashPalette.gold.withValues(alpha: 0.4),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                LucideIcons.shieldCheck,
                size: 13,
                color: _AdminDashPalette.gold,
              ),
              const SizedBox(width: 6),
              Text(
                'PORTAL OPERASIONAL BPKPAD',
                style: GoogleFonts.inter(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w700,
                  color: _AdminDashPalette.gold,
                  letterSpacing: 0.6,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Halo, $_adminName',
          style: GoogleFonts.inter(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: _AdminDashPalette.textOnDark,
            letterSpacing: -0.3,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          'Kendali layanan PBB-P2, loket kasir, verifikasi berkas, dan pengaduan wajib pajak.',
          style: GoogleFonts.inter(
            fontSize: 12.5,
            color: _AdminDashPalette.textOnDarkMuted,
            height: 1.45,
          ),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            ElevatedButton.icon(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const AdminKasirScreen(),
                ),
              ).then((_) => _fetchDashboardData()),
              icon: const Icon(LucideIcons.creditCard, size: 15),
              label: const Text('Buka Kasir Loket'),
              style: ElevatedButton.styleFrom(
                backgroundColor: _AdminDashPalette.gold,
                foregroundColor: _AdminDashPalette.deepBlack,
                elevation: 0,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                textStyle: GoogleFonts.inter(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            OutlinedButton.icon(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) =>
                      const AdminBantuanLayananScreen(initialTab: 0),
                ),
              ).then((_) => _fetchDashboardData()),
              icon: const Icon(
                LucideIcons.messageSquare,
                size: 15,
                color: _AdminDashPalette.gold,
              ),
              label: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Tiket Masuk'),
                  if (_pendingTicketsCount > 0) ...[
                    const SizedBox(width: 7),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 1.5,
                      ),
                      decoration: BoxDecoration(
                        color: _AdminDashPalette.gold,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '$_pendingTicketsCount',
                        style: GoogleFonts.inter(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: _AdminDashPalette.deepBlack,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: _AdminDashPalette.textOnDark,
                side: BorderSide(
                  color: _AdminDashPalette.gold.withValues(alpha: 0.35),
                ),
                backgroundColor:
                    _AdminDashPalette.textOnDark.withValues(alpha: 0.06),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                textStyle: GoogleFonts.inter(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildHeroRevenuePanel(double pct) {
    return InkWell(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => AdminRekapitulasiPendapatanScreen(
            initialYear: _selectedDashboardYear,
          ),
        ),
      ).then((_) => _fetchDashboardData()),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: _AdminDashPalette.textOnDark.withValues(alpha: 0.07),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: _AdminDashPalette.gold.withValues(alpha: 0.25),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'REALISASI PENDAPATAN PAJAK',
                  style: GoogleFonts.inter(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: _AdminDashPalette.textOnDarkMuted,
                    letterSpacing: 0.5,
                  ),
                ),
                PopupMenuButton<int?>(
                  tooltip: 'Ganti Tahun Pajak',
                  color: _AdminDashPalette.cardSurface,
                  initialValue: _selectedDashboardYear,
                  onSelected: _onDashboardYearChanged,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  itemBuilder: (context) => [
                    PopupMenuItem<int?>(
                      value: null,
                      child: Text(
                        'Semua Tahun',
                        style: GoogleFonts.inter(
                          fontSize: 12.5,
                          fontWeight: _selectedDashboardYear == null
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: _AdminDashPalette.deepBlack,
                        ),
                      ),
                    ),
                    ..._availableDashboardYears.map(
                      (yr) => PopupMenuItem<int?>(
                        value: yr,
                        child: Text(
                          'Tahun $yr',
                          style: GoogleFonts.inter(
                            fontSize: 12.5,
                            fontWeight: _selectedDashboardYear == yr
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: _AdminDashPalette.deepBlack,
                          ),
                        ),
                      ),
                    ),
                  ],
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: _AdminDashPalette.gold.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _selectedDashboardYear != null
                              ? 'Thn $_selectedDashboardYear'
                              : 'Semua',
                          style: GoogleFonts.inter(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: _AdminDashPalette.gold,
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Icon(
                          LucideIcons.chevronDown,
                          size: 13,
                          color: _AdminDashPalette.gold,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              _isLoading
                  ? '...'
                  : 'Rp ${_currencyFormat.format(_totalPendapatanPajak.toInt())}',
              style: GoogleFonts.inter(
                fontSize: 24,
                fontWeight: FontWeight.w700,
                color: _AdminDashPalette.gold,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: pct / 100,
                minHeight: 6,
                backgroundColor:
                    _AdminDashPalette.textOnDark.withValues(alpha: 0.12),
                valueColor: const AlwaysStoppedAnimation<Color>(
                  _AdminDashPalette.gold,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '$_countTagihanLunasTahun / $_countTotalTagihanTahun SPPT Lunas',
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    color: _AdminDashPalette.textOnDarkMuted,
                  ),
                ),
                Text(
                  '${pct.toStringAsFixed(1)}%',
                  style: GoogleFonts.inter(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: _AdminDashPalette.textOnDark,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ══════════════════════════════════════════
  // ── 3. 3 Kartu KPI Ringkas (Tidak Penuh) ──
  // ══════════════════════════════════════════
  Widget _buildKpiRow({required bool isDesktop, required bool isTablet}) {
    final cards = [
      _buildKpiCard(
        icon: LucideIcons.building,
        label: 'Total Objek Pajak',
        value: _isLoading ? '...' : '$_totalObjekPajak',
        subtitle: '$_objekAktif Aktif • $_objekSengketa Sengketa',
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => const AdminObjekPajakScreen(),
          ),
        ).then((_) => _fetchDashboardData()),
      ),
      _buildKpiCard(
        icon: LucideIcons.receipt,
        label: 'e-SPPT Terbayar Lunas',
        value: _isLoading ? '...' : '$_totalSpptLunas',
        subtitle: 'Terverifikasi lunas di sistem',
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) =>
                const AdminCetakEspptScreen(initialFilterStatus: 'lunas'),
          ),
        ),
      ),
      _buildKpiCard(
        icon: LucideIcons.clipboardCheck,
        label: 'Antrean Verifikasi & Tiket',
        value: _isLoading
            ? '...'
            : '${_pendingPengajuanObjekBaru + _pendingTicketsCount}',
        subtitle:
            '$_pendingPengajuanObjekBaru Objek Baru • $_pendingTicketsCount Tiket',
        isHighlight: (_pendingPengajuanObjekBaru + _pendingTicketsCount) > 0,
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => const AdminPengajuanObjekBaruScreen(),
          ),
        ).then((_) => _fetchDashboardData()),
      ),
    ];

    if (isDesktop || isTablet) {
      return Row(
        children: [
          for (int i = 0; i < cards.length; i++) ...[
            Expanded(child: cards[i]),
            if (i < cards.length - 1) const SizedBox(width: 14),
          ],
        ],
      );
    }

    return Column(
      children: [
        for (int i = 0; i < cards.length; i++) ...[
          cards[i],
          if (i < cards.length - 1) const SizedBox(height: 12),
        ],
      ],
    );
  }

  Widget _buildKpiCard({
    required IconData icon,
    required String label,
    required String value,
    required String subtitle,
    required VoidCallback onTap,
    bool isHighlight = false,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: _AdminDashPalette.cardSurface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: isHighlight
                  ? _AdminDashPalette.gold.withValues(alpha: 0.55)
                  : _AdminDashPalette.platinum,
            ),
            boxShadow: [
              BoxShadow(
                color: _AdminDashPalette.deepBlack.withValues(alpha: 0.025),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              // Ikon biru gelap garis kuning emas
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: _AdminDashPalette.oxfordNavy,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, size: 20, color: _AdminDashPalette.gold),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: GoogleFonts.inter(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: _AdminDashPalette.textMuted,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      value,
                      style: GoogleFonts.inter(
                        fontSize: 21,
                        fontWeight: FontWeight.w700,
                        color: _AdminDashPalette.deepBlack,
                        letterSpacing: -0.4,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        color: isHighlight
                            ? _AdminDashPalette.goldDark
                            : _AdminDashPalette.textMuted,
                        fontWeight:
                            isHighlight ? FontWeight.w600 : FontWeight.w400,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const Icon(
                LucideIcons.chevronRight,
                size: 16,
                color: _AdminDashPalette.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ══════════════════════════════════════════
  // ── 4. Modul Operasional (Bersih, Rapi, Filterable) ──
  // ══════════════════════════════════════════
  Widget _buildModuleSection({required int crossAxisCount}) {
    final modules = _filteredModules;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Container(
                  width: 4,
                  height: 18,
                  decoration: BoxDecoration(
                    color: _AdminDashPalette.gold,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'Menu Operasional Admin',
                  style: GoogleFonts.inter(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: _AdminDashPalette.deepBlack,
                    letterSpacing: -0.2,
                  ),
                ),
              ],
            ),
            Text(
              '${modules.length} Modul',
              style: GoogleFonts.inter(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: _AdminDashPalette.textMuted,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Category Filter Pills
        SizedBox(
          height: 36,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: _moduleCategories.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final isActive = _selectedModuleCategory == index;
              return GestureDetector(
                onTap: () => setState(() => _selectedModuleCategory = index),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(horizontal: 15),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: isActive
                        ? _AdminDashPalette.oxfordNavy
                        : _AdminDashPalette.tileSoft,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: isActive
                          ? _AdminDashPalette.oxfordNavy
                          : _AdminDashPalette.platinum,
                    ),
                  ),
                  child: Text(
                    _moduleCategories[index],
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight:
                          isActive ? FontWeight.w700 : FontWeight.w600,
                      color: isActive
                          ? _AdminDashPalette.gold
                          : _AdminDashPalette.oxfordNavy,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 14),

        if (modules.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: _AdminDashPalette.cardSurface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: _AdminDashPalette.platinum),
            ),
            child: Text(
              'Tidak ada modul yang cocok dengan "$_searchQuery".',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: 12.5,
                color: _AdminDashPalette.textMuted,
              ),
            ),
          )
        else
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: modules.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: crossAxisCount,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              mainAxisExtent: 124,
            ),
            itemBuilder: (context, index) => _buildModuleCard(modules[index]),
          ),
      ],
    );
  }

  Widget _buildModuleCard(_AdminModuleItem item) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: item.onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: _AdminDashPalette.cardSurface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _AdminDashPalette.platinum),
            boxShadow: [
              BoxShadow(
                color: _AdminDashPalette.deepBlack.withValues(alpha: 0.025),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Ikon biru gelap garis kuning emas
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: _AdminDashPalette.oxfordNavy,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Icon(
                      item.icon,
                      size: 18,
                      color: _AdminDashPalette.gold,
                    ),
                  ),
                  if (item.badge != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: item.isUrgentBadge
                            ? _AdminDashPalette.dangerSurface
                            : _AdminDashPalette.gold.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: item.isUrgentBadge
                              ? _AdminDashPalette.danger.withValues(alpha: 0.3)
                              : _AdminDashPalette.gold.withValues(alpha: 0.45),
                        ),
                      ),
                      child: Text(
                        item.badge!,
                        style: GoogleFonts.inter(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                          color: item.isUrgentBadge
                              ? _AdminDashPalette.danger
                              : _AdminDashPalette.goldDark,
                        ),
                      ),
                    )
                  else
                    Container(
                      width: 24,
                      height: 24,
                      decoration: const BoxDecoration(
                        color: _AdminDashPalette.tileSoft,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        LucideIcons.arrowUpRight,
                        size: 13,
                        color: _AdminDashPalette.oxfordNavy,
                      ),
                    ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: _AdminDashPalette.deepBlack,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    item.subtitle,
                    style: GoogleFonts.inter(
                      fontSize: 10.5,
                      color: _AdminDashPalette.textMuted,
                      height: 1.25,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ══════════════════════════════════════════
  // ── 5. Objek Pajak Terbaru (Tabel Bersih / List Mobile) ──
  // ══════════════════════════════════════════
  Widget _buildRecentObjekCard({required bool isCompact}) {
    final items = _filteredRecentObjek;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _AdminDashPalette.cardSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _AdminDashPalette.platinum),
        boxShadow: [
          BoxShadow(
            color: _AdminDashPalette.deepBlack.withValues(alpha: 0.025),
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
                  color: _AdminDashPalette.gold,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Objek Pajak Terbaru',
                      style: GoogleFonts.inter(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: _AdminDashPalette.deepBlack,
                      ),
                    ),
                    Text(
                      '5 pendaftaran terbaru di sistem BPKPAD',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        color: _AdminDashPalette.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const AdminObjekPajakScreen(),
                  ),
                ).then((_) => _fetchDashboardData()),
                child: Text(
                  'Lihat Semua',
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: _AdminDashPalette.oxfordNavy,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              ElevatedButton.icon(
                onPressed: () async {
                  final result = await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) =>
                          const AdminTambahObjekPajakScreen(),
                    ),
                  );
                  if (result == true) {
                    setState(() => _isLoading = true);
                    _fetchDashboardData();
                  }
                },
                icon: const Icon(LucideIcons.plus, size: 15),
                label: Text(isCompact ? 'Tambah' : 'Tambah Objek'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _AdminDashPalette.gold,
                  foregroundColor: _AdminDashPalette.deepBlack,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  textStyle: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (_isLoading)
            const Padding(
              padding: EdgeInsets.all(28),
              child: Center(
                child: CircularProgressIndicator(
                  strokeWidth: 2.2,
                  color: _AdminDashPalette.gold,
                ),
              ),
            )
          else if (items.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: Text(
                  'Belum ada data objek pajak.',
                  style: GoogleFonts.inter(
                    fontSize: 12.5,
                    color: _AdminDashPalette.textMuted,
                  ),
                ),
              ),
            )
          else
            Column(
              children: List.generate(items.length, (idx) {
                final objek = items[idx];
                final nop = _formatNop((objek['nop'] ?? '-').toString());
                final nama =
                    (objek['wajib_pajak']?['nama_lengkap'] ?? '-').toString();
                final njopTanah =
                    (num.tryParse(objek['njop_tanah']?.toString() ?? '0') ?? 0)
                        .toDouble();
                final njopBangunan =
                    (num.tryParse(objek['njop_bangunan']?.toString() ?? '0') ??
                            0)
                        .toDouble();
                final totalNjop =
                    'Rp ${_currencyFormat.format((njopTanah + njopBangunan).toInt())}';
                final status = (objek['status'] ?? 'aktif').toString();
                final isAktif = status == 'aktif';

                return Container(
                  margin: EdgeInsets.only(
                    bottom: idx < items.length - 1 ? 10 : 0,
                  ),
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(
                    color: _AdminDashPalette.tileSoft,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: _AdminDashPalette.platinum),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    nop,
                                    style: GoogleFonts.robotoMono(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: _AdminDashPalette.deepBlack,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isAktif
                                        ? _AdminDashPalette.successSurface
                                        : _AdminDashPalette.gold
                                            .withValues(alpha: 0.16),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    status.toUpperCase(),
                                    style: GoogleFonts.inter(
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w700,
                                      color: isAktif
                                          ? _AdminDashPalette.success
                                          : _AdminDashPalette.goldDark,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '$nama • NJOP $totalNjop',
                              style: GoogleFonts.inter(
                                fontSize: 11.5,
                                color: _AdminDashPalette.textMuted,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      GestureDetector(
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => AdminDetailObjekPajakScreen(
                              objekPajakId: objek['id'].toString(),
                              initialData: objek,
                            ),
                          ),
                        ).then((_) => _fetchDashboardData()),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: _AdminDashPalette.oxfordNavy,
                            borderRadius: BorderRadius.circular(9),
                          ),
                          child: Text(
                            'Detail',
                            style: GoogleFonts.inter(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: _AdminDashPalette.gold,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════
  // ── 6. Tiket Masalah User Terbaru ──
  // ══════════════════════════════════════════
  Widget _buildRecentTicketsCard() {
    final tickets = _filteredRecentTickets;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _AdminDashPalette.cardSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _AdminDashPalette.platinum),
        boxShadow: [
          BoxShadow(
            color: _AdminDashPalette.deepBlack.withValues(alpha: 0.025),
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
                  color: _AdminDashPalette.gold,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Tiket Masalah User',
                  style: GoogleFonts.inter(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: _AdminDashPalette.deepBlack,
                  ),
                ),
              ),
              if (_pendingTicketsCount > 0)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: _AdminDashPalette.dangerSurface,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '$_pendingTicketsCount Baru',
                    style: GoogleFonts.inter(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: _AdminDashPalette.danger,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          if (tickets.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: Text(
                  'Belum ada tiket pengaduan masuk.',
                  style: GoogleFonts.inter(
                    fontSize: 12.5,
                    color: _AdminDashPalette.textMuted,
                  ),
                ),
              ),
            )
          else
            Column(
              children: List.generate(tickets.length, (index) {
                final t = tickets[index];
                final nama =
                    (t['wajib_pajak']?['nama_lengkap'] ?? 'Wajib Pajak')
                        .toString();
                final timeStr = t['created_at'] != null
                    ? DateFormat('dd MMM, HH:mm').format(
                        DateTime.parse(t['created_at'].toString()).toLocal(),
                      )
                    : '-';

                return GestureDetector(
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) =>
                          const AdminBantuanLayananScreen(initialTab: 0),
                    ),
                  ).then((_) => _fetchDashboardData()),
                  child: Container(
                    margin: EdgeInsets.only(
                      bottom: index < tickets.length - 1 ? 10 : 0,
                    ),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: _AdminDashPalette.tileSoft,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: _AdminDashPalette.platinum),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2.5,
                              ),
                              decoration: BoxDecoration(
                                color: _AdminDashPalette.oxfordNavy,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                (t['nomor_tiket'] ?? '-').toString(),
                                style: GoogleFonts.robotoMono(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: _AdminDashPalette.gold,
                                ),
                              ),
                            ),
                            Text(
                              timeStr,
                              style: GoogleFonts.inter(
                                fontSize: 10.5,
                                color: _AdminDashPalette.textMuted,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          (t['deskripsi'] ?? '-').toString(),
                          style: GoogleFonts.inter(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: _AdminDashPalette.deepBlack,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Pelapor: $nama',
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            color: _AdminDashPalette.textMuted,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) =>
                      const AdminBantuanLayananScreen(initialTab: 0),
                ),
              ).then((_) => _fetchDashboardData()),
              icon: const Icon(
                LucideIcons.lifeBuoy,
                size: 15,
                color: _AdminDashPalette.gold,
              ),
              label: Text(
                'Buka Semua Pengaduan (${_recentTickets.length})',
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: _AdminDashPalette.oxfordNavy,
                foregroundColor: _AdminDashPalette.textOnDark,
                elevation: 0,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                textStyle: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════
  // ── 7. Admin Profile Dialog & Footer ──
  // ══════════════════════════════════════════
  void _showAdminProfileDialog() {
    showDialog(
      context: context,
      builder: (dialogCtx) {
        return AlertDialog(
          backgroundColor: _AdminDashPalette.cardSurface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: _AdminDashPalette.oxfordNavy,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Icon(
                  LucideIcons.shieldCheck,
                  color: _AdminDashPalette.gold,
                  size: 19,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Profil Petugas BPKPAD',
                      style: GoogleFonts.inter(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        color: _AdminDashPalette.deepBlack,
                      ),
                    ),
                    Text(
                      'Informasi akun kedinasan & hak akses',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        color: _AdminDashPalette.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          content: SizedBox(
            width: 440,
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: _AdminDashPalette.tileSoft,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: _AdminDashPalette.platinum),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: const BoxDecoration(
                          color: _AdminDashPalette.oxfordNavy,
                          shape: BoxShape.circle,
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          _adminInitials,
                          style: GoogleFonts.inter(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: _AdminDashPalette.gold,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _adminName,
                              style: GoogleFonts.inter(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: _AdminDashPalette.deepBlack,
                              ),
                            ),
                            Text(
                              _adminRole,
                              style: GoogleFonts.inter(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: _AdminDashPalette.goldDark,
                              ),
                            ),
                            Text(
                              _adminEmail,
                              style: GoogleFonts.inter(
                                fontSize: 11,
                                color: _AdminDashPalette.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Divider(
                      height: 1,
                      color: _AdminDashPalette.platinum,
                    ),
                  ),
                  _buildProfileRow('NIP Pegawai', _adminNip),
                  _buildProfileRow('Instansi', 'BPKPAD Kab. Bener Meriah'),
                  _buildProfileRow('Hak Akses', 'Administrator Penuh'),
                  _buildProfileRow('Status Server', 'Online • Supabase'),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () async {
                final nav = Navigator.of(dialogCtx);
                final rootNav = Navigator.of(context);
                nav.pop();
                await Supabase.instance.client.auth.signOut();
                rootNav.pushNamedAndRemoveUntil(
                  '/admin-login',
                  (route) => false,
                );
              },
              child: Text(
                'Keluar',
                style: GoogleFonts.inter(
                  fontWeight: FontWeight.w700,
                  color: _AdminDashPalette.danger,
                ),
              ),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(dialogCtx);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const AdminProfilScreen(),
                  ),
                ).then((_) => _fetchDashboardData());
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: _AdminDashPalette.gold,
                foregroundColor: _AdminDashPalette.deepBlack,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: Text(
                'Kelola Profil',
                style: GoogleFonts.inter(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildProfileRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 11.5,
              color: _AdminDashPalette.textMuted,
            ),
          ),
          Text(
            value,
            style: GoogleFonts.inter(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: _AdminDashPalette.deepBlack,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFooter() {
    return Center(
      child: Text(
        '© 2026 BPKPAD Kabupaten Bener Meriah • Portal Admin PBB-P2',
        textAlign: TextAlign.center,
        style: GoogleFonts.inter(
          fontSize: 11,
          color: _AdminDashPalette.textMuted,
        ),
      ),
    );
  }
}

class _AdminModuleItem {
  final int categoryIndex;
  final IconData icon;
  final String title;
  final String subtitle;
  final String? badge;
  final bool isUrgentBadge;
  final VoidCallback onTap;

  const _AdminModuleItem({
    required this.categoryIndex,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.badge,
    this.isUrgentBadge = false,
  });
}
