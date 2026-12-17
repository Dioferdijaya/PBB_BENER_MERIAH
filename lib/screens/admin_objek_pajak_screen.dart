import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pbb_mobile/screens/admin_detail_objek_pajak_screen.dart';
import 'package:pbb_mobile/screens/admin_tambah_objek_pajak_screen.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _ObjekPajakPalette {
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

class AdminObjekPajakScreen extends StatefulWidget {
  const AdminObjekPajakScreen({super.key});

  @override
  State<AdminObjekPajakScreen> createState() => _AdminObjekPajakScreenState();
}

class _AdminObjekPajakScreenState extends State<AdminObjekPajakScreen> {
  final _supabase = Supabase.instance.client;
  final _searchController = TextEditingController();
  final _currencyFormat = NumberFormat('#,###', 'id_ID');

  List<Map<String, dynamic>> _allObjekPajak = [];
  bool _isLoading = true;
  String? _errorMessage;

  // 'semua', 'aktif', 'sengketa', 'tidak_aktif'
  String _selectedStatusFilter = 'semua';

  @override
  void initState() {
    super.initState();
    _fetchObjekPajak();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _fetchObjekPajak() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final res = await _supabase
          .from('objek_pajak')
          .select('''
            *,
            wajib_pajak:wajib_pajak_id(nama_lengkap, nik, no_hp, alamat_lengkap),
            kecamatan:kecamatan_id(nama, kode),
            desa:desa_id(nama, kode),
            kelas_tanah:kelas_tanah_id(kode, njop_per_m2),
            kelas_bangunan:kelas_bangunan_id(kode, njop_per_m2),
            tagihan_pajak(id, tahun_pajak, pokok_pajak, denda, status)
          ''')
          .order('created_at', ascending: false);

      if (mounted) {
        setState(() {
          _allObjekPajak = List<Map<String, dynamic>>.from(res);
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error fetching objek pajak admin: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = 'Gagal memuat data objek pajak: $e';
        });
      }
    }
  }

  double _computeTotalNjop(Map<String, dynamic> op) {
    final t =
        (num.tryParse(op['njop_tanah']?.toString() ?? '0') ?? 0).toDouble();
    final b =
        (num.tryParse(op['njop_bangunan']?.toString() ?? '0') ?? 0).toDouble();
    if (t + b > 0) return t + b;

    final lt =
        (num.tryParse(op['luas_tanah']?.toString() ?? '0') ?? 0).toDouble();
    final nt =
        (num.tryParse(op['njop_tanah_per_m2']?.toString() ?? '0') ?? 0)
            .toDouble();
    final lb =
        (num.tryParse(op['luas_bangunan']?.toString() ?? '0') ?? 0).toDouble();
    final nb =
        (num.tryParse(op['njop_bangunan_per_m2']?.toString() ?? '0') ?? 0)
            .toDouble();
    return (lt * nt) + (lb * nb);
  }

  List<Map<String, dynamic>> get _filteredObjekPajak {
    List<Map<String, dynamic>> list = List.from(_allObjekPajak);

    if (_selectedStatusFilter != 'semua') {
      list = list
          .where(
            (op) =>
                (op['status'] ?? '').toString().toLowerCase() ==
                _selectedStatusFilter,
          )
          .toList();
    }

    final query = _searchController.text.trim().toLowerCase();
    if (query.isNotEmpty) {
      final cleanQuery = query.replaceAll(RegExp(r'[^0-9a-zA-Z]'), '');
      list = list.where((op) {
        final rawNop = (op['nop'] ?? '').toString().toLowerCase();
        final formattedNop = _formatNop(op['nop']?.toString()).toLowerCase();
        final alamat = (op['alamat_objek'] ?? '').toString().toLowerCase();
        final wp = op['wajib_pajak'] as Map<String, dynamic>?;
        final namaWp = (wp?['nama_lengkap'] ?? '').toString().toLowerCase();
        final nikWp = (wp?['nik'] ?? '').toString().toLowerCase();
        final jenis = (op['jenis_bangunan'] ?? '').toString().toLowerCase();
        final kec =
            ((op['kecamatan'] as Map<String, dynamic>?)?['nama'] ?? '')
                .toString()
                .toLowerCase();
        final desa = ((op['desa'] as Map<String, dynamic>?)?['nama'] ?? '')
            .toString()
            .toLowerCase();

        return rawNop.contains(query) ||
            (cleanQuery.isNotEmpty && rawNop.contains(cleanQuery)) ||
            formattedNop.contains(query) ||
            alamat.contains(query) ||
            namaWp.contains(query) ||
            nikWp.contains(query) ||
            jenis.contains(query) ||
            kec.contains(query) ||
            desa.contains(query);
      }).toList();
    }

    return list;
  }

  String _formatNop(String? nop) {
    if (nop == null || nop.isEmpty) return '-';
    final clean = nop.replaceAll(RegExp(r'[^0-9]'), '');
    if (clean.length != 18) return nop;
    return '${clean.substring(0, 2)}.${clean.substring(2, 4)}.${clean.substring(4, 7)}.'
        '${clean.substring(7, 10)}.${clean.substring(10, 13)}-${clean.substring(13, 17)}.${clean.substring(17)}';
  }

  Future<void> _openTambahObjek() async {
    final res = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AdminTambahObjekPajakScreen()),
    );
    if (res == true) {
      _fetchObjekPajak();
    }
  }

  Future<void> _openDetailObjek(Map<String, dynamic> op) async {
    final res = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AdminDetailObjekPajakScreen(
          objekPajakId: op['id'].toString(),
          initialData: op,
        ),
      ),
    );
    if (res == true) {
      _fetchObjekPajak();
    }
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredObjekPajak;
    final totalAll = _allObjekPajak.length;
    final totalAktif = _allObjekPajak
        .where((o) => (o['status'] ?? '').toString().toLowerCase() == 'aktif')
        .length;
    final totalSengketa = _allObjekPajak
        .where(
          (o) => (o['status'] ?? '').toString().toLowerCase() == 'sengketa',
        )
        .length;
    final totalTidakAktif = _allObjekPajak
        .where(
          (o) =>
              (o['status'] ?? '').toString().toLowerCase() == 'tidak_aktif',
        )
        .length;

    double totalAkumulasiNjop = 0;
    for (final op in _allObjekPajak) {
      totalAkumulasiNjop += _computeTotalNjop(op);
    }

    return Scaffold(
      backgroundColor: _ObjekPajakPalette.bgSoftWhite,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final isDesktop = width >= 960;
            final isCompact = width < 600;
            final hPad = isDesktop ? 28.0 : (isCompact ? 16.0 : 22.0);

            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1180),
                child: Column(
                  children: [
                    _buildTopBar(hPad: hPad, isCompact: isCompact),
                    Expanded(
                      child: RefreshIndicator(
                        color: _ObjekPajakPalette.oxfordNavy,
                        backgroundColor: _ObjekPajakPalette.cardSurface,
                        onRefresh: _fetchObjekPajak,
                        child: SingleChildScrollView(
                          physics: const AlwaysScrollableScrollPhysics(
                            parent: BouncingScrollPhysics(),
                          ),
                          padding: EdgeInsets.fromLTRB(hPad, 4, hPad, 32),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildHeroSummary(
                                isCompact: isCompact,
                                totalAll: totalAll,
                                totalAktif: totalAktif,
                                totalSengketa: totalSengketa,
                                totalTidakAktif: totalTidakAktif,
                                totalNjop: totalAkumulasiNjop,
                              ),
                              const SizedBox(height: 18),
                              _buildSearchAndFilterCard(isCompact: isCompact),
                              const SizedBox(height: 18),
                              _buildDataSection(
                                list: filtered,
                                isDesktop: isDesktop,
                                isCompact: isCompact,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildTopBar({required double hPad, required bool isCompact}) {
    return Padding(
      padding: EdgeInsets.fromLTRB(hPad, 14, hPad, 12),
      child: Row(
        children: [
          InkWell(
            onTap: () => Navigator.pop(context),
            borderRadius: BorderRadius.circular(12),
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: _ObjekPajakPalette.cardSurface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _ObjekPajakPalette.platinum),
              ),
              child: const Icon(
                LucideIcons.arrowLeft,
                size: 18,
                color: _ObjekPajakPalette.oxfordNavy,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Manajemen Objek Pajak',
                  style: GoogleFonts.inter(
                    fontSize: isCompact ? 16 : 18,
                    fontWeight: FontWeight.w700,
                    color: _ObjekPajakPalette.deepBlack,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  'Basis data master PBB-P2 BPKPAD Bener Meriah',
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    color: _ObjekPajakPalette.textMuted,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Tooltip(
            message: 'Segarkan Data',
            child: InkWell(
              onTap: _fetchObjekPajak,
              borderRadius: BorderRadius.circular(12),
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: _ObjekPajakPalette.cardSurface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: _ObjekPajakPalette.platinum),
                ),
                child: const Icon(
                  LucideIcons.refreshCw,
                  size: 17,
                  color: _ObjekPajakPalette.oxfordNavy,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          ElevatedButton.icon(
            onPressed: _openTambahObjek,
            icon: const Icon(LucideIcons.plus, size: 17),
            label: Text(
              isCompact ? 'Tambah' : 'Tambah Objek',
              style: GoogleFonts.inter(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: _ObjekPajakPalette.gold,
              foregroundColor: _ObjekPajakPalette.deepBlack,
              elevation: 0,
              padding: EdgeInsets.symmetric(
                horizontal: isCompact ? 12 : 16,
                vertical: 11,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroSummary({
    required bool isCompact,
    required int totalAll,
    required int totalAktif,
    required int totalSengketa,
    required int totalTidakAktif,
    required double totalNjop,
  }) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(isCompact ? 18 : 22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            _ObjekPajakPalette.oxfordNavy,
            Color(0xFF0A1324),
            _ObjekPajakPalette.deepBlack,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: _ObjekPajakPalette.gold.withValues(alpha: 0.28),
        ),
        boxShadow: [
          BoxShadow(
            color: _ObjekPajakPalette.deepBlack.withValues(alpha: 0.14),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: _ObjekPajakPalette.oxfordNavy,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: _ObjekPajakPalette.gold.withValues(alpha: 0.65),
                  ),
                ),
                child: const Icon(
                  LucideIcons.building2,
                  color: _ObjekPajakPalette.gold,
                  size: 22,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'TOTAL AKUMULASI NJOP TERDAFTAR',
                      style: GoogleFonts.inter(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: _ObjekPajakPalette.textOnDarkMuted,
                        letterSpacing: 0.8,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _isLoading
                          ? 'Memuat...'
                          : 'Rp ${_currencyFormat.format(totalNjop.toInt())}',
                      style: GoogleFonts.inter(
                        fontSize: isCompact ? 22 : 28,
                        fontWeight: FontWeight.w800,
                        color: _ObjekPajakPalette.gold,
                        height: 1.15,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _isLoading
                          ? 'Mengambil data master objek pajak...'
                          : '$totalAll objek terdaftar • $totalAktif aktif siap ditetapkan SPPT',
                      style: GoogleFonts.inter(
                        fontSize: 12.5,
                        color: _ObjekPajakPalette.textOnDarkMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              _buildHeroStatPill(
                filterKey: 'semua',
                icon: LucideIcons.layers,
                label: 'Total Objek',
                value: _isLoading ? '...' : '$totalAll',
              ),
              _buildHeroStatPill(
                filterKey: 'aktif',
                icon: LucideIcons.checkCircle2,
                label: 'Aktif',
                value: _isLoading ? '...' : '$totalAktif',
                accentColor: const Color(0xFF4ADE80),
              ),
              _buildHeroStatPill(
                filterKey: 'sengketa',
                icon: LucideIcons.alertTriangle,
                label: 'Sengketa',
                value: _isLoading ? '...' : '$totalSengketa',
                accentColor: const Color(0xFFF87171),
              ),
              _buildHeroStatPill(
                filterKey: 'tidak_aktif',
                icon: LucideIcons.archive,
                label: 'Tidak Aktif',
                value: _isLoading ? '...' : '$totalTidakAktif',
                accentColor: _ObjekPajakPalette.textOnDarkMuted,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHeroStatPill({
    required String filterKey,
    required IconData icon,
    required String label,
    required String value,
    Color? accentColor,
  }) {
    final isSelected = _selectedStatusFilter == filterKey;
    final iconColor = accentColor ?? _ObjekPajakPalette.gold;

    return InkWell(
      onTap: () => setState(() => _selectedStatusFilter = filterKey),
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected
              ? _ObjekPajakPalette.gold.withValues(alpha: 0.16)
              : _ObjekPajakPalette.textOnDark.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected
                ? _ObjekPajakPalette.gold
                : _ObjekPajakPalette.textOnDark.withValues(alpha: 0.14),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: iconColor),
            const SizedBox(width: 8),
            Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: _ObjekPajakPalette.textOnDarkMuted,
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: isSelected
                    ? _ObjekPajakPalette.gold
                    : _ObjekPajakPalette.textOnDark.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                value,
                style: GoogleFonts.inter(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: isSelected
                      ? _ObjekPajakPalette.deepBlack
                      : _ObjekPajakPalette.textOnDark,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchAndFilterCard({required bool isCompact}) {
    final searchField = TextField(
      controller: _searchController,
      onChanged: (_) => setState(() {}),
      style: GoogleFonts.inter(
        fontSize: 13.5,
        color: _ObjekPajakPalette.deepBlack,
      ),
      decoration: InputDecoration(
        hintText: 'Cari NOP (18 digit), Nama WP, NIK, Alamat, Desa/Kecamatan...',
        hintStyle: GoogleFonts.inter(
          fontSize: 13,
          color: _ObjekPajakPalette.textMuted,
        ),
        prefixIcon: const Icon(
          LucideIcons.search,
          color: _ObjekPajakPalette.oxfordNavy,
          size: 18,
        ),
        suffixIcon: _searchController.text.isNotEmpty
            ? IconButton(
                icon: const Icon(
                  LucideIcons.x,
                  size: 18,
                  color: _ObjekPajakPalette.textMuted,
                ),
                onPressed: () {
                  _searchController.clear();
                  setState(() {});
                },
              )
            : null,
        filled: true,
        fillColor: _ObjekPajakPalette.tileSoft,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 13,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: _ObjekPajakPalette.platinum),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: _ObjekPajakPalette.platinum),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(
            color: _ObjekPajakPalette.oxfordNavy,
            width: 1.5,
          ),
        ),
      ),
    );

    final filterPills = SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _buildFilterPill('semua', 'Semua'),
          const SizedBox(width: 8),
          _buildFilterPill('aktif', 'Aktif'),
          const SizedBox(width: 8),
          _buildFilterPill('sengketa', 'Sengketa'),
          const SizedBox(width: 8),
          _buildFilterPill('tidak_aktif', 'Tidak Aktif'),
        ],
      ),
    );

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _ObjekPajakPalette.cardSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _ObjekPajakPalette.platinum),
        boxShadow: [
          BoxShadow(
            color: _ObjekPajakPalette.deepBlack.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: isCompact
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                searchField,
                const SizedBox(height: 12),
                filterPills,
              ],
            )
          : Row(
              children: [
                Expanded(child: searchField),
                const SizedBox(width: 14),
                filterPills,
              ],
            ),
    );
  }

  Widget _buildFilterPill(String key, String label) {
    final isSelected = _selectedStatusFilter == key;
    return InkWell(
      onTap: () => setState(() => _selectedStatusFilter = key),
      borderRadius: BorderRadius.circular(999),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected
              ? _ObjekPajakPalette.oxfordNavy
              : _ObjekPajakPalette.tileSoft,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: isSelected
                ? _ObjekPajakPalette.gold.withValues(alpha: 0.7)
                : _ObjekPajakPalette.platinum,
          ),
        ),
        child: Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 12.5,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
            color: isSelected
                ? _ObjekPajakPalette.gold
                : _ObjekPajakPalette.oxfordNavy,
          ),
        ),
      ),
    );
  }

  Widget _buildDataSection({
    required List<Map<String, dynamic>> list,
    required bool isDesktop,
    required bool isCompact,
  }) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: _ObjekPajakPalette.cardSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _ObjekPajakPalette.platinum),
        boxShadow: [
          BoxShadow(
            color: _ObjekPajakPalette.deepBlack.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: _ObjekPajakPalette.oxfordNavy,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    LucideIcons.database,
                    size: 17,
                    color: _ObjekPajakPalette.gold,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Daftar Master Objek Pajak',
                        style: GoogleFonts.inter(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: _ObjekPajakPalette.deepBlack,
                        ),
                      ),
                      Text(
                        '${list.length} dari ${_allObjekPajak.length} objek ditampilkan',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          color: _ObjekPajakPalette.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: _ObjekPajakPalette.platinum),
          if (_isLoading)
            const Padding(
              padding: EdgeInsets.all(52),
              child: Center(
                child: CircularProgressIndicator(
                  color: _ObjekPajakPalette.oxfordNavy,
                ),
              ),
            )
          else if (_errorMessage != null)
            Padding(
              padding: const EdgeInsets.all(36),
              child: Center(
                child: Column(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: _ObjekPajakPalette.dangerSurface,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        LucideIcons.alertCircle,
                        color: _ObjekPajakPalette.danger,
                        size: 24,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _errorMessage!,
                      style: GoogleFonts.inter(
                        color: _ObjekPajakPalette.danger,
                        fontSize: 13,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 14),
                    ElevatedButton.icon(
                      onPressed: _fetchObjekPajak,
                      icon: const Icon(LucideIcons.refreshCw, size: 15),
                      label: const Text('Coba Lagi'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _ObjekPajakPalette.oxfordNavy,
                        foregroundColor: _ObjekPajakPalette.gold,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            )
          else if (list.isEmpty)
            Padding(
              padding: const EdgeInsets.all(48),
              child: Center(
                child: Column(
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: _ObjekPajakPalette.oxfordNavy,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Icon(
                        LucideIcons.searchX,
                        size: 26,
                        color: _ObjekPajakPalette.gold,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Tidak ada data objek pajak yang cocok',
                      style: GoogleFonts.inter(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: _ObjekPajakPalette.deepBlack,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Coba ubah kata kunci pencarian atau pilih filter status lainnya.',
                      style: GoogleFonts.inter(
                        fontSize: 12.5,
                        color: _ObjekPajakPalette.textMuted,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            )
          else if (isDesktop)
            _buildDesktopTableList(list)
          else
            _buildMobileCardList(list, isCompact: isCompact),
        ],
      ),
    );
  }

  Widget _buildDesktopTableList(List<Map<String, dynamic>> list) {
    return Column(
      children: [
        // Table Header
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          color: _ObjekPajakPalette.bgSoftWhite,
          child: Row(
            children: [
              Expanded(flex: 32, child: _tableHeaderText('NOP & WAJIB PAJAK')),
              Expanded(flex: 26, child: _tableHeaderText('LOKASI OBJEK')),
              Expanded(flex: 14, child: _tableHeaderText('LUAS FISIK')),
              Expanded(flex: 14, child: _tableHeaderText('TOTAL NJOP')),
              Expanded(flex: 10, child: _tableHeaderText('STATUS')),
              const SizedBox(
                width: 88,
                child: Align(
                  alignment: Alignment.centerRight,
                  child: Text(''),
                ),
              ),
            ],
          ),
        ),
        const Divider(height: 1, color: _ObjekPajakPalette.platinum),
        ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: list.length,
          separatorBuilder: (_, _) =>
              const Divider(height: 1, color: _ObjekPajakPalette.platinum),
          itemBuilder: (context, index) => _buildDesktopRow(list[index]),
        ),
      ],
    );
  }

  Widget _tableHeaderText(String text) {
    return Text(
      text,
      style: GoogleFonts.inter(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        color: _ObjekPajakPalette.textMuted,
        letterSpacing: 0.5,
      ),
    );
  }

  Widget _buildDesktopRow(Map<String, dynamic> op) {
    final nopFormatted = _formatNop(op['nop']?.toString());
    final wp = op['wajib_pajak'] as Map<String, dynamic>?;
    final namaWp = wp?['nama_lengkap'] ?? '-';
    final nikWp = wp?['nik'] ?? '-';

    final kec = op['kecamatan'] as Map<String, dynamic>?;
    final desa = op['desa'] as Map<String, dynamic>?;
    final alamat = op['alamat_objek'] ?? '-';

    final luasTanah =
        (num.tryParse(op['luas_tanah']?.toString() ?? '0') ?? 0).toDouble();
    final luasBgn =
        (num.tryParse(op['luas_bangunan']?.toString() ?? '0') ?? 0).toDouble();
    final totalNjop = _computeTotalNjop(op);
    final status = (op['status'] ?? 'aktif').toString().toLowerCase();

    return InkWell(
      onTap: () => _openDetailObjek(op),
      hoverColor: _ObjekPajakPalette.bgSoftWhite,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        child: Row(
          children: [
            Expanded(
              flex: 32,
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: _ObjekPajakPalette.oxfordNavy,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      luasBgn > 0 ? LucideIcons.home : LucideIcons.mountain,
                      size: 17,
                      color: _ObjekPajakPalette.gold,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          nopFormatted,
                          style: GoogleFonts.inter(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: _ObjekPajakPalette.deepBlack,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '$namaWp • NIK $nikWp',
                          style: GoogleFonts.inter(
                            fontSize: 11.5,
                            color: _ObjekPajakPalette.textMuted,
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
            const SizedBox(width: 10),
            Expanded(
              flex: 26,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    alamat,
                    style: GoogleFonts.inter(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: _ObjekPajakPalette.oxfordNavy,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${desa?['nama'] ?? '-'}, Kec. ${kec?['nama'] ?? '-'}',
                    style: GoogleFonts.inter(
                      fontSize: 11.5,
                      color: _ObjekPajakPalette.textMuted,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 14,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Tanah ${_currencyFormat.format(luasTanah.toInt())} m²',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: _ObjekPajakPalette.deepBlack,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Bgn ${_currencyFormat.format(luasBgn.toInt())} m²',
                    style: GoogleFonts.inter(
                      fontSize: 11.5,
                      color: _ObjekPajakPalette.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 14,
              child: Text(
                'Rp ${_currencyFormat.format(totalNjop.toInt())}',
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: _ObjekPajakPalette.goldDark,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 10,
              child: Align(
                alignment: Alignment.centerLeft,
                child: _buildStatusBadge(status),
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              width: 88,
              child: OutlinedButton.icon(
                onPressed: () => _openDetailObjek(op),
                icon: const Icon(LucideIcons.eye, size: 14),
                label: Text(
                  'Detail',
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: _ObjekPajakPalette.oxfordNavy,
                  backgroundColor: _ObjekPajakPalette.bgSoftWhite,
                  side: const BorderSide(color: _ObjekPajakPalette.platinum),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 9,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMobileCardList(
    List<Map<String, dynamic>> list, {
    required bool isCompact,
  }) {
    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.all(isCompact ? 14 : 18),
      itemCount: list.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) => _buildMobileCard(list[index]),
    );
  }

  Widget _buildMobileCard(Map<String, dynamic> op) {
    final nopFormatted = _formatNop(op['nop']?.toString());
    final wp = op['wajib_pajak'] as Map<String, dynamic>?;
    final namaWp = wp?['nama_lengkap'] ?? '-';
    final nikWp = wp?['nik'] ?? '-';

    final kec = op['kecamatan'] as Map<String, dynamic>?;
    final desa = op['desa'] as Map<String, dynamic>?;
    final alamat = op['alamat_objek'] ?? '-';

    final luasTanah =
        (num.tryParse(op['luas_tanah']?.toString() ?? '0') ?? 0).toDouble();
    final luasBgn =
        (num.tryParse(op['luas_bangunan']?.toString() ?? '0') ?? 0).toDouble();
    final totalNjop = _computeTotalNjop(op);
    final status = (op['status'] ?? 'aktif').toString().toLowerCase();

    return InkWell(
      onTap: () => _openDetailObjek(op),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: _ObjekPajakPalette.bgSoftWhite,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _ObjekPajakPalette.platinum),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: _ObjekPajakPalette.oxfordNavy,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    luasBgn > 0 ? LucideIcons.home : LucideIcons.mountain,
                    size: 17,
                    color: _ObjekPajakPalette.gold,
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        nopFormatted,
                        style: GoogleFonts.inter(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: _ObjekPajakPalette.deepBlack,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '$namaWp (NIK: $nikWp)',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          color: _ObjekPajakPalette.textMuted,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                _buildStatusBadge(status),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(
                  LucideIcons.mapPin,
                  size: 13,
                  color: _ObjekPajakPalette.textMuted,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    '$alamat • ${desa?['nama'] ?? '-'}, ${kec?['nama'] ?? '-'}',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      color: _ObjekPajakPalette.oxfordNavy,
                      fontWeight: FontWeight.w500,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: _ObjekPajakPalette.cardSurface,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: _ObjekPajakPalette.platinum),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'LUAS TANAH / BGN',
                          style: GoogleFonts.inter(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                            color: _ObjekPajakPalette.textMuted,
                            letterSpacing: 0.4,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${_currencyFormat.format(luasTanah.toInt())} / ${_currencyFormat.format(luasBgn.toInt())} m²',
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: _ObjekPajakPalette.deepBlack,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'TOTAL NJOP',
                          style: GoogleFonts.inter(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                            color: _ObjekPajakPalette.textMuted,
                            letterSpacing: 0.4,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Rp ${_currencyFormat.format(totalNjop.toInt())}',
                          style: GoogleFonts.inter(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: _ObjekPajakPalette.goldDark,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: _ObjekPajakPalette.oxfordNavy,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Detail',
                          style: GoogleFonts.inter(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: _ObjekPajakPalette.gold,
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Icon(
                          LucideIcons.chevronRight,
                          size: 13,
                          color: _ObjekPajakPalette.gold,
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

  Widget _buildStatusBadge(String status) {
    Color bg;
    Color fg;
    String label;

    if (status == 'aktif') {
      bg = _ObjekPajakPalette.successSurface;
      fg = _ObjekPajakPalette.success;
      label = 'AKTIF';
    } else if (status == 'sengketa') {
      bg = _ObjekPajakPalette.dangerSurface;
      fg = _ObjekPajakPalette.danger;
      label = 'SENGKETA';
    } else {
      bg = _ObjekPajakPalette.tileSoft;
      fg = _ObjekPajakPalette.textMuted;
      label = status.replaceAll('_', ' ').toUpperCase();
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: fg.withValues(alpha: 0.25)),
      ),
      child: Text(
        label,
        style: GoogleFonts.inter(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: fg,
          letterSpacing: 0.4,
        ),
      ),
    );
  }
}
