import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Palet "Black and Gold Elegance" selaras dengan DashboardScreen
/// (latar belakang soft off-white, tanpa #FFFFFF murni).
class _RiwayatPalette {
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
}

class RiwayatScreen extends StatefulWidget {
  const RiwayatScreen({super.key});

  @override
  State<RiwayatScreen> createState() => _RiwayatScreenState();
}

class _RiwayatScreenState extends State<RiwayatScreen>
    with SingleTickerProviderStateMixin {
  // 0 = Menunggu / Lainnya (kiri), 1 = Pembayaran Lunas (kanan - aktif default seperti referensi)
  int _selectedTabIndex = 1;
  bool _showAllTransactions = false;
  bool _showSearchBar = false;

  final int _currentNavIndex = 2; // Riwayat tab

  List<Map<String, dynamic>> _riwayatList = [];
  bool _isLoading = true;
  final _currencyFormat = NumberFormat('#,###', 'id_ID');

  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  late final AnimationController _animController;
  late final Animation<Offset> _slideAnimation;
  late final Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _fetchRiwayat();
    _animController = AnimationController(
      duration: const Duration(milliseconds: 450),
      vsync: this,
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.08),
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

  Future<void> _fetchRiwayat() async {
    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user != null) {
        final userData = await Supabase.instance.client
            .from('users')
            .select('id')
            .or('auth_id.eq.${user.id},id.eq.${user.id}')
            .maybeSingle();

        if (userData != null) {
          final data = await Supabase.instance.client
              .from('transaksi_pembayaran')
              .select('*, tagihan:tagihan_id(*, objek_pajak(*))')
              .eq('wajib_pajak_id', userData['id'])
              .order('created_at', ascending: false);

          final parsed = List<Map<String, dynamic>>.from(data);
          if (mounted) {
            setState(() {
              _riwayatList = parsed;
              _isLoading = false;
              // Jika tidak ada transaksi lunas tapi ada yang menunggu, arahkan otomatis ke tab Menunggu
              if (_berhasilCount == 0 && _pendingGagalCount > 0) {
                _selectedTabIndex = 0;
              }
            });
          }
          return;
        }
      }
      if (mounted) setState(() => _isLoading = false);
    } catch (e) {
      debugPrint('Error fetch riwayat: $e');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  String _formatNop(String nop) {
    final clean = nop.replaceAll(RegExp(r'[^0-9]'), '');
    if (clean.length != 18) return nop;
    return '${clean.substring(0, 2)}.${clean.substring(2, 4)}.${clean.substring(4, 7)}.'
        '${clean.substring(7, 10)}.${clean.substring(10, 13)}-${clean.substring(13, 17)}.${clean.substring(17)}';
  }

  String _formatTanggal(dynamic tglRaw, {bool shortDateOnly = false}) {
    if (tglRaw == null) return '-';
    try {
      final dt = DateTime.parse(tglRaw.toString()).toLocal();
      const months = [
        'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
        'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'
      ];
      final d = dt.day.toString().padLeft(2, '0');
      final m = months[dt.month - 1];
      final y = dt.year;
      if (shortDateOnly) {
        return '$d $m $y';
      }
      final hh = dt.hour.toString().padLeft(2, '0');
      final mm = dt.minute.toString().padLeft(2, '0');
      return '$d $m $y, $hh:$mm';
    } catch (_) {
      return tglRaw.toString();
    }
  }

  String _formatMetodePembayaran(String metode) {
    switch (metode.toLowerCase()) {
      case 'qris':
        return 'QRIS';
      case 'bank_aceh':
      case 'bank_aceh_va':
        return 'Bank Aceh Syariah';
      case 'loket_tunai':
      case 'loket':
        return 'Loket BPKPAD';
      case 'bca_va':
        return 'BCA VA';
      case 'mandiri_va':
        return 'Mandiri VA';
      case 'bni_va':
        return 'BNI VA';
      case 'bri_va':
        return 'BRI VA';
      case 'gopay':
        return 'GoPay';
      case 'ovo':
        return 'OVO';
      case 'dana':
        return 'DANA';
      case 'shopeepay':
        return 'ShopeePay';
      default:
        if (metode.isEmpty) return 'Pembayaran PBB';
        return metode.replaceAll('_', ' ').toUpperCase();
    }
  }

  bool _isStatusSuccess(String? rawStatus) {
    final s = (rawStatus ?? '').toLowerCase();
    return s == 'berhasil' || s == 'lunas';
  }

  bool _isStatusPending(String? rawStatus) {
    final s = (rawStatus ?? '').toLowerCase();
    return s == 'pending' || s == 'menunggu' || s == 'menunggu_verifikasi';
  }

  String _statusLabel(String? rawStatus) {
    final s = (rawStatus ?? '').toLowerCase();
    if (s == 'berhasil' || s == 'lunas') return 'Lunas';
    if (s == 'menunggu_verifikasi') return 'Verifikasi';
    if (s == 'pending' || s == 'menunggu') return 'Pending';
    return 'Gagal';
  }

  int get _berhasilCount =>
      _riwayatList.where((item) => _isStatusSuccess(item['status']?.toString())).length;

  int get _pendingGagalCount => _riwayatList.length - _berhasilCount;

  num _sumNominal(List<Map<String, dynamic>> items) {
    num total = 0;
    for (final item in items) {
      final val = num.tryParse(
              (item['total_bayar'] ?? item['jumlah_dibayar'])?.toString() ?? '0') ??
          0;
      total += val;
    }
    return total;
  }

  List<Map<String, dynamic>> get _filteredRiwayat {
    var list = _riwayatList;
    if (!_showAllTransactions) {
      if (_selectedTabIndex == 1) {
        list = list
            .where((item) => _isStatusSuccess(item['status']?.toString()))
            .toList();
      } else {
        list = list
            .where((item) => !_isStatusSuccess(item['status']?.toString()))
            .toList();
      }
    }

    if (_searchQuery.trim().isNotEmpty) {
      final q = _searchQuery.trim().toLowerCase();
      list = list.where((item) {
        final tagihan = item['tagihan'] as Map<String, dynamic>?;
        final objek = tagihan?['objek_pajak'] as Map<String, dynamic>?;
        final nop = (objek?['nop'] ?? '').toString().toLowerCase();
        final tahun = (tagihan?['tahun_pajak'] ?? '').toString().toLowerCase();
        final noTrx = (item['nomor_transaksi'] ?? '').toString().toLowerCase();
        final jenis = (objek?['jenis_bangunan'] ?? '').toString().toLowerCase();
        return nop.contains(q) ||
            tahun.contains(q) ||
            noTrx.contains(q) ||
            jenis.contains(q);
      }).toList();
    }

    return list;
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
        return LucideIcons.receipt;
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredRiwayat;
    final totalDisplay = _sumNominal(filtered);

    return Scaffold(
      backgroundColor: _RiwayatPalette.bgSoftWhite,
      body: SafeArea(
        child: Column(
          children: [
            // ── Top Centered Title Header (Referensi: "Pennywise" di tengah) ──
            _buildTopHeader(),

            // ── Main Content ──
            Expanded(
              child: SlideTransition(
                position: _slideAnimation,
                child: FadeTransition(
                  opacity: _fadeAnimation,
                  child: RefreshIndicator(
                    color: _RiwayatPalette.gold,
                    backgroundColor: _RiwayatPalette.oxfordNavy,
                    onRefresh: _fetchRiwayat,
                    child: CustomScrollView(
                      physics: const AlwaysScrollableScrollPhysics(
                        parent: BouncingScrollPhysics(),
                      ),
                      slivers: [
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // ── 2-Segment Tab Switcher (Referensi: Budget | Expense) ──
                                _buildTwoTabSwitcher(),
                                const SizedBox(height: 18),

                                // ── Dark Total Summary Card (Referensi: Dark Blue-Black Card) ──
                                _buildTotalHeroCard(totalDisplay, filtered.length),
                                const SizedBox(height: 14),

                                // ── Optional Search Bar (Toggle dari ikon atas) ──
                                if (_showSearchBar) ...[
                                  _buildSearchBar(),
                                  const SizedBox(height: 14),
                                ],

                                // ── Section Row: Transaksi | Lihat semua ──
                                Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 6),
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        'Transaksi',
                                        style: GoogleFonts.inter(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w700,
                                          color: _RiwayatPalette.deepBlack,
                                        ),
                                      ),
                                      GestureDetector(
                                        onTap: () {
                                          setState(() {
                                            _showAllTransactions =
                                                !_showAllTransactions;
                                          });
                                        },
                                        child: Text(
                                          _showAllTransactions
                                              ? 'Tampilkan tab aktif'
                                              : 'Lihat semua',
                                          style: GoogleFonts.inter(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w500,
                                            color: _showAllTransactions
                                                ? _RiwayatPalette.goldDark
                                                : _RiwayatPalette.textMuted,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 6),
                              ],
                            ),
                          ),
                        ),

                        // ── Clean Flat Transaction List (Persis Referensi) ──
                        if (_isLoading)
                          const SliverFillRemaining(
                            hasScrollBody: false,
                            child: Center(
                              child: CircularProgressIndicator(
                                strokeWidth: 2.2,
                                color: _RiwayatPalette.gold,
                              ),
                            ),
                          )
                        else if (filtered.isEmpty)
                          SliverFillRemaining(
                            hasScrollBody: false,
                            child: _buildEmptyState(),
                          )
                        else
                          SliverPadding(
                            padding: const EdgeInsets.fromLTRB(20, 2, 20, 24),
                            sliver: SliverList.separated(
                              itemCount: filtered.length,
                              separatorBuilder: (_, _) => Divider(
                                height: 1,
                                thickness: 0.7,
                                color: _RiwayatPalette.platinum
                                    .withValues(alpha: 0.75),
                              ),
                              itemBuilder: (context, idx) {
                                return _buildTransactionRow(filtered[idx]);
                              },
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  // ══════════════════════════════════════════
  // ── 1. Top Header (Centered Title seperti Referensi) ──
  // ══════════════════════════════════════════
  Widget _buildTopHeader() {
    final canPop = Navigator.canPop(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
      child: Row(
        children: [
          SizedBox(
            width: 40,
            child: canPop
                ? IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(
                      LucideIcons.arrowLeft,
                      size: 20,
                      color: _RiwayatPalette.deepBlack,
                    ),
                    padding: EdgeInsets.zero,
                  )
                : const SizedBox.shrink(),
          ),
          Expanded(
            child: Text(
              'Riwayat Bayar',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: 19,
                fontWeight: FontWeight.w700,
                color: _RiwayatPalette.deepBlack,
                letterSpacing: -0.3,
              ),
            ),
          ),
          SizedBox(
            width: 40,
            child: IconButton(
              onPressed: () {
                setState(() {
                  _showSearchBar = !_showSearchBar;
                  if (!_showSearchBar) {
                    _searchController.clear();
                    _searchQuery = '';
                  }
                });
              },
              tooltip: 'Cari transaksi',
              icon: Icon(
                _showSearchBar ? LucideIcons.x : LucideIcons.search,
                size: 19,
                color: _RiwayatPalette.oxfordNavy,
              ),
              padding: EdgeInsets.zero,
            ),
          ),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════
  // ── 2. Two-Tab Switcher (Referensi: Budget | Expense) ──
  // ══════════════════════════════════════════
  Widget _buildTwoTabSwitcher() {
    return Row(
      children: [
        Expanded(
          child: _buildSegmentTab(
            label: 'Menunggu ($_pendingGagalCount)',
            isActive: !_showAllTransactions && _selectedTabIndex == 0,
            onTap: () {
              setState(() {
                _showAllTransactions = false;
                _selectedTabIndex = 0;
              });
            },
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _buildSegmentTab(
            label: 'Lunas ($_berhasilCount)',
            isActive: !_showAllTransactions && _selectedTabIndex == 1,
            onTap: () {
              setState(() {
                _showAllTransactions = false;
                _selectedTabIndex = 1;
              });
            },
          ),
        ),
      ],
    );
  }

  Widget _buildSegmentTab({
    required String label,
    required bool isActive,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        height: 44,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isActive
              ? _RiwayatPalette.gold.withValues(alpha: 0.24)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: isActive
              ? Border.all(
                  color: _RiwayatPalette.gold.withValues(alpha: 0.55),
                  width: 1,
                )
              : null,
        ),
        child: Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 13.5,
            fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
            color: isActive
                ? _RiwayatPalette.deepBlack
                : _RiwayatPalette.oxfordNavy,
          ),
        ),
      ),
    );
  }

  // ══════════════════════════════════════════
  // ── 3. Dark Total Summary Card (Referensi: "Total Expense" Dark Card) ──
  // ══════════════════════════════════════════
  Widget _buildTotalHeroCard(num totalNominal, int count) {
    final String label = _showAllTransactions
        ? 'Total Semua Transaksi'
        : (_selectedTabIndex == 1
            ? 'Total Pembayaran Lunas'
            : 'Total Menunggu Pembayaran');

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            _RiwayatPalette.oxfordNavy,
            Color(0xFF0A1222),
            _RiwayatPalette.deepBlack,
          ],
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: _RiwayatPalette.oxfordNavy.withValues(alpha: 0.25),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: GoogleFonts.inter(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w400,
                    color: _RiwayatPalette.textOnDarkMuted,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Rp ${_currencyFormat.format(totalNominal.toInt())}',
                  style: GoogleFonts.inter(
                    fontSize: 27,
                    fontWeight: FontWeight.w700,
                    color: _RiwayatPalette.textOnDark,
                    letterSpacing: -0.5,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
            decoration: BoxDecoration(
              color: _RiwayatPalette.gold.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: _RiwayatPalette.gold.withValues(alpha: 0.4),
              ),
            ),
            child: Text(
              '$count Trx',
              style: GoogleFonts.inter(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: _RiwayatPalette.gold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════
  // ── Optional Compact Search Bar ──
  // ══════════════════════════════════════════
  Widget _buildSearchBar() {
    return Container(
      height: 44,
      decoration: BoxDecoration(
        color: _RiwayatPalette.tileSoft,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _RiwayatPalette.platinum),
      ),
      child: TextField(
        controller: _searchController,
        onChanged: (val) => setState(() => _searchQuery = val),
        style: GoogleFonts.inter(
          fontSize: 13,
          color: _RiwayatPalette.deepBlack,
        ),
        decoration: InputDecoration(
          hintText: 'Cari NOP, tahun pajak, atau nomor transaksi...',
          hintStyle: GoogleFonts.inter(
            fontSize: 12.5,
            color: _RiwayatPalette.textMuted,
          ),
          prefixIcon: const Icon(
            LucideIcons.search,
            size: 17,
            color: _RiwayatPalette.oxfordNavy,
          ),
          suffixIcon: _searchQuery.isNotEmpty
              ? IconButton(
                  icon: const Icon(LucideIcons.x, size: 16),
                  onPressed: () {
                    _searchController.clear();
                    setState(() => _searchQuery = '');
                  },
                )
              : null,
          contentPadding: const EdgeInsets.symmetric(vertical: 11),
          border: InputBorder.none,
        ),
      ),
    );
  }

  // ══════════════════════════════════════════
  // ── 4. Clean Flat Transaction Row (Persis Referensi) ──
  // ══════════════════════════════════════════
  Widget _buildTransactionRow(Map<String, dynamic> trx) {
    final tagihan = trx['tagihan'] as Map<String, dynamic>?;
    final objek = tagihan?['objek_pajak'] as Map<String, dynamic>?;
    final tahunPajak = tagihan?['tahun_pajak']?.toString() ??
        DateTime.now().year.toString();
    final jenisRaw = objek?['jenis_bangunan']?.toString() ?? '';
    final jenisTitle = jenisRaw.isNotEmpty
        ? '${jenisRaw[0].toUpperCase()}${jenisRaw.substring(1)} • PBB $tahunPajak'
        : 'Pajak PBB $tahunPajak';

    final totalBayar = (num.tryParse(
                (trx['total_bayar'] ?? trx['jumlah_dibayar'])?.toString() ??
                    '0') ??
            0)
        .toDouble();

    final status = (trx['status']?.toString() ?? 'berhasil').toLowerCase();
    final isSuccess = _isStatusSuccess(status);
    final isPending = _isStatusPending(status);

    final tglRaw = trx['tanggal_pembayaran'] ?? trx['created_at'];
    final tglShort = _formatTanggal(tglRaw, shortDateOnly: true);
    final metodeDisplay =
        _formatMetodePembayaran(trx['metode_pembayaran']?.toString() ?? '');

    final Color circleBg = isSuccess
        ? _RiwayatPalette.gold.withValues(alpha: 0.18)
        : isPending
            ? _RiwayatPalette.oxfordNavy.withValues(alpha: 0.1)
            : _RiwayatPalette.platinum;

    final Color iconColor = isSuccess
        ? _RiwayatPalette.oxfordNavy
        : isPending
            ? _RiwayatPalette.goldDark
            : _RiwayatPalette.textMuted;

    return InkWell(
      onTap: () => _showDetailBottomSheet(trx),
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 13),
        child: Row(
          children: [
            // Circular Soft Icon (Persis Referensi)
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: circleBg,
                shape: BoxShape.circle,
              ),
              child: Icon(
                _getIconForJenis(jenisRaw),
                size: 20,
                color: iconColor,
              ),
            ),
            const SizedBox(width: 14),
            // Title + "Date • Method" Subtitle
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    jenisTitle,
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: _RiwayatPalette.deepBlack,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '$tglShort • $metodeDisplay',
                    style: GoogleFonts.inter(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w400,
                      color: _RiwayatPalette.textMuted,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            // Right Amount + Subtle Status Tag
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '-Rp ${_currencyFormat.format(totalBayar.toInt())}',
                  style: GoogleFonts.inter(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: isSuccess
                        ? _RiwayatPalette.oxfordNavy
                        : _RiwayatPalette.goldDark,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _statusLabel(status),
                  style: GoogleFonts.inter(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: isSuccess
                        ? _RiwayatPalette.goldDark
                        : _RiwayatPalette.textMuted,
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
  // ── 5. Detail Transaction Bottom Sheet (Black & Gold Elegance) ──
  // ══════════════════════════════════════════
  void _showDetailBottomSheet(Map<String, dynamic> trx) {
    final tagihan = trx['tagihan'] as Map<String, dynamic>?;
    final objek = tagihan?['objek_pajak'] as Map<String, dynamic>?;
    final tahunPajak = tagihan?['tahun_pajak']?.toString() ?? '-';
    final nopRaw = objek?['nop']?.toString() ?? '-';
    final nopDisplay = _formatNop(nopRaw);
    final totalBayar = (num.tryParse(
                (trx['total_bayar'] ?? trx['jumlah_dibayar'])?.toString() ??
                    '0') ??
            0)
        .toDouble();

    final status = (trx['status']?.toString() ?? 'berhasil').toLowerCase();
    final isSuccess = _isStatusSuccess(status);
    final tglRaw = trx['tanggal_pembayaran'] ?? trx['created_at'];
    final tglDisplay = _formatTanggal(tglRaw);
    final noTrx = trx['nomor_transaksi']?.toString() ?? '-';
    final metode =
        _formatMetodePembayaran(trx['metode_pembayaran']?.toString() ?? '');
    final alamatOp = objek?['alamat_objek']?.toString() ??
        objek?['alamat_op']?.toString() ??
        objek?['letak_objek_pajak']?.toString() ??
        '-';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          padding: const EdgeInsets.fromLTRB(22, 14, 22, 24),
          decoration: const BoxDecoration(
            color: _RiwayatPalette.cardSurface,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: _RiwayatPalette.platinum,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 18),
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: isSuccess
                        ? _RiwayatPalette.oxfordNavy
                        : _RiwayatPalette.tileSoft,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    isSuccess ? LucideIcons.checkCircle2 : LucideIcons.clock,
                    color: isSuccess
                        ? _RiwayatPalette.gold
                        : _RiwayatPalette.oxfordNavy,
                    size: 28,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  isSuccess
                      ? 'Pembayaran Berhasil'
                      : 'Status: ${_statusLabel(status)}',
                  style: GoogleFonts.inter(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: _RiwayatPalette.deepBlack,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Rp ${_currencyFormat.format(totalBayar.toInt())}',
                  style: GoogleFonts.inter(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    color: _RiwayatPalette.oxfordNavy,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: _RiwayatPalette.tileSoft,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: _RiwayatPalette.platinum),
                  ),
                  child: Column(
                    children: [
                      _buildDetailRow(
                        'No. Transaksi',
                        noTrx,
                        trailing: GestureDetector(
                          onTap: () {
                            Clipboard.setData(ClipboardData(text: noTrx));
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content:
                                    Text('Nomor transaksi berhasil disalin!'),
                                duration: Duration(seconds: 2),
                                behavior: SnackBarBehavior.floating,
                              ),
                            );
                          },
                          child: const Icon(
                            LucideIcons.copy,
                            size: 16,
                            color: _RiwayatPalette.oxfordNavy,
                          ),
                        ),
                      ),
                      const Divider(height: 18, color: _RiwayatPalette.platinum),
                      _buildDetailRow('Tahun Pajak', 'PBB $tahunPajak'),
                      const Divider(height: 18, color: _RiwayatPalette.platinum),
                      _buildDetailRow('NOP', nopDisplay),
                      if (alamatOp != '-') ...[
                        const Divider(
                            height: 18, color: _RiwayatPalette.platinum),
                        _buildDetailRow('Alamat Objek', alamatOp),
                      ],
                      const Divider(height: 18, color: _RiwayatPalette.platinum),
                      _buildDetailRow('Waktu Transaksi', tglDisplay),
                      if (metode.isNotEmpty) ...[
                        const Divider(
                            height: 18, color: _RiwayatPalette.platinum),
                        _buildDetailRow('Metode', metode),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(ctx),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          side: const BorderSide(
                              color: _RiwayatPalette.platinum),
                        ),
                        child: Text(
                          'Tutup',
                          style: GoogleFonts.inter(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: _RiwayatPalette.oxfordNavy,
                          ),
                        ),
                      ),
                    ),
                    if (isSuccess && nopRaw.isNotEmpty) ...[
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () {
                            Navigator.pop(ctx);
                            Navigator.pushNamed(context, '/cetak-esppt');
                          },
                          icon: const Icon(LucideIcons.printer, size: 17),
                          label: Text(
                            'Cetak e-SPPT',
                            style: GoogleFonts.inter(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _RiwayatPalette.gold,
                            foregroundColor: _RiwayatPalette.deepBlack,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildDetailRow(String label, String value, {Widget? trailing}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 112,
          child: Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: _RiwayatPalette.textMuted,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: GoogleFonts.inter(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: _RiwayatPalette.deepBlack,
            ),
          ),
        ),
        if (trailing != null) ...[
          const SizedBox(width: 8),
          trailing,
        ],
      ],
    );
  }

  // ══════════════════════════════════════════
  // ── Empty State ──
  // ══════════════════════════════════════════
  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: const BoxDecoration(
                color: _RiwayatPalette.tileSoft,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                LucideIcons.receipt,
                size: 40,
                color: _RiwayatPalette.oxfordNavy,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              _searchQuery.isNotEmpty
                  ? 'Transaksi tidak ditemukan'
                  : 'Belum ada transaksi di kategori ini',
              style: GoogleFonts.inter(
                fontSize: 14.5,
                fontWeight: FontWeight.w700,
                color: _RiwayatPalette.deepBlack,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              _searchQuery.isNotEmpty
                  ? 'Coba kata kunci NOP atau tahun pajak lain.'
                  : 'Semua riwayat pembayaran PBB Anda akan tercatat otomatis di sini.',
              style: GoogleFonts.inter(
                fontSize: 12,
                color: _RiwayatPalette.textMuted,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  // ══════════════════════════════════════════
  // ── 6. Bottom Navigation Bar (Selaras dengan Dashboard & Referensi) ──
  // ══════════════════════════════════════════
  Widget _buildBottomNav() {
    return Container(
      decoration: const BoxDecoration(
        color: _RiwayatPalette.cardSurface,
        border: Border(
          top: BorderSide(
            color: _RiwayatPalette.platinum,
            width: 1,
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
              _buildNavItem(0, LucideIcons.home, 'Beranda', () {
                if (Navigator.canPop(context)) {
                  Navigator.pop(context);
                } else {
                  Navigator.pushReplacementNamed(context, '/dashboard');
                }
              }),
              _buildNavItem(1, LucideIcons.receipt, 'Tagihan', () {
                Navigator.pushNamed(context, '/bayar');
              }),
              _buildNavItem(2, LucideIcons.wallet, 'Riwayat', () {}),
              _buildNavItem(3, LucideIcons.user, 'Akun', () {
                Navigator.pushNamed(context, '/profil');
              }),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(
    int index,
    IconData icon,
    String label,
    VoidCallback onTap,
  ) {
    final bool isActive = _currentNavIndex == index;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
        decoration: BoxDecoration(
          color: isActive ? _RiwayatPalette.oxfordNavy : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 19,
              color: isActive
                  ? _RiwayatPalette.gold
                  : _RiwayatPalette.textMuted,
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 10.5,
                fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                color: isActive
                    ? _RiwayatPalette.textOnDark
                    : _RiwayatPalette.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
