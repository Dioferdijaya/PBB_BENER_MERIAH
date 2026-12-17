import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Palet "Black and Gold Elegance" selaras dengan DashboardScreen
/// (latar soft off-white, tanpa #FFFFFF murni).
class _ProfilPalette {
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

class ProfilUserScreen extends StatefulWidget {
  final bool isTabView;
  final VoidCallback? onBackToHome;

  const ProfilUserScreen({
    super.key,
    this.isTabView = false,
    this.onBackToHome,
  });

  @override
  State<ProfilUserScreen> createState() => _ProfilUserScreenState();
}

class _ProfilUserScreenState extends State<ProfilUserScreen> {
  bool _isLoading = true;
  bool _isNikObscured = true;
  bool _isReminderActive = true;

  // Data User
  Map<String, dynamic>? _userData;
  List<Map<String, dynamic>> _objekPajakList = [];

  // Default fallback values
  String _namaLengkap = 'Wajib Pajak';
  String _nik = '-';
  String _noHp = '-';
  String _email = '-';
  String _alamat = 'Kab. Bener Meriah, Aceh';

  @override
  void initState() {
    super.initState();
    _fetchUserData();
  }

  Future<void> _fetchUserData() async {
    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user != null) {
        final data = await Supabase.instance.client
            .from('users')
            .select()
            .or('auth_id.eq.${user.id},id.eq.${user.id}')
            .maybeSingle();

        if (data != null) {
          _userData = data;
          _namaLengkap = (data['nama_lengkap'] ?? _namaLengkap).toString();
          _nik = (data['nik'] ?? _nik).toString();
          _noHp = (data['no_hp'] ?? _noHp).toString();
          _email = (data['email'] ?? user.email ?? _email).toString();
          _alamat = (data['alamat_lengkap'] ?? _alamat).toString();

          final objekData = await Supabase.instance.client
              .from('objek_pajak')
              .select('*, tagihan_pajak(*)')
              .eq('wajib_pajak_id', data['id'])
              .order('created_at', ascending: false);

          _objekPajakList = List<Map<String, dynamic>>.from(objekData);
        }
      }
    } catch (e) {
      debugPrint('Error fetching profile data: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  String _formatNop(String nop) {
    final clean = nop.replaceAll(RegExp(r'[^0-9]'), '');
    if (clean.length != 18) return nop;
    return '${clean.substring(0, 2)}.${clean.substring(2, 4)}.${clean.substring(4, 7)}.'
        '${clean.substring(7, 10)}.${clean.substring(10, 13)}-${clean.substring(13, 17)}.${clean.substring(17)}';
  }

  String get _maskedNik {
    if (_nik.length < 8) return _nik;
    return '${_nik.substring(0, 4)}••••••••${_nik.substring(_nik.length - 4)}';
  }

  String get _initials {
    final parts = _namaLengkap
        .trim()
        .split(RegExp(r'\s+'))
        .where((e) => e.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'WP';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }

  bool _isObjekLunasTahunIni(Map<String, dynamic> op) {
    final tagihanList = op['tagihan_pajak'] as List<dynamic>?;
    if (tagihanList == null || tagihanList.isEmpty) return false;
    final tahunIni = DateTime.now().year;
    for (final t in tagihanList) {
      if (t['tahun_pajak'] == tahunIni) {
        return t['status'] == 'lunas';
      }
    }
    return false;
  }

  int get _lunasCount =>
      _objekPajakList.where((op) => _isObjekLunasTahunIni(op)).length;

  void _showSnack(String message, {bool isSuccess = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: GoogleFonts.inter(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: _ProfilPalette.textOnDark,
          ),
        ),
        backgroundColor:
            isSuccess ? _ProfilPalette.oxfordNavy : _ProfilPalette.deepBlack,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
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
                      color: _ProfilPalette.gold,
                    ),
                  )
                : RefreshIndicator(
                    color: _ProfilPalette.gold,
                    backgroundColor: _ProfilPalette.oxfordNavy,
                    onRefresh: _fetchUserData,
                    child: SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(
                        parent: BouncingScrollPhysics(),
                      ),
                      padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildHeroIdentityCard(),
                          const SizedBox(height: 16),
                          _buildContactCard(),
                          const SizedBox(height: 18),
                          _buildObjekPajakCard(),
                          const SizedBox(height: 22),
                          _buildSectionHeader('Pengaturan & Keamanan'),
                          const SizedBox(height: 10),
                          _buildSettingsGroup(),
                          const SizedBox(height: 22),
                          _buildSectionHeader('Pusat Dukungan & Informasi'),
                          const SizedBox(height: 10),
                          _buildSupportGroup(),
                          const SizedBox(height: 20),
                          _buildLogoutButton(),
                          const SizedBox(height: 16),
                          Center(
                            child: Text(
                              'BPKPAD Kabupaten Bener Meriah • PBB-P2 Digital',
                              style: GoogleFonts.inter(
                                fontSize: 11,
                                color: _ProfilPalette.textMuted,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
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
        color: _ProfilPalette.bgSoftWhite,
        child: content,
      );
    }

    return Scaffold(
      backgroundColor: _ProfilPalette.bgSoftWhite,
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
                color: _ProfilPalette.cardSurface,
                shape: BoxShape.circle,
                border: Border.all(color: _ProfilPalette.platinum, width: 1),
              ),
              child: const Icon(
                LucideIcons.arrowLeft,
                size: 18,
                color: _ProfilPalette.oxfordNavy,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Profil Saya',
                  style: GoogleFonts.inter(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: _ProfilPalette.deepBlack,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  'Akun Wajib Pajak • Bener Meriah',
                  style: GoogleFonts.inter(
                    fontSize: 11.5,
                    color: _ProfilPalette.textMuted,
                  ),
                ),
              ],
            ),
          ),
          Tooltip(
            message: 'Ubah Profil',
            child: GestureDetector(
              onTap: _showEditProfileBottomSheet,
              child: Container(
                width: 40,
                height: 40,
                decoration: const BoxDecoration(
                  color: _ProfilPalette.oxfordNavy,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  LucideIcons.pencil,
                  size: 17,
                  color: _ProfilPalette.gold,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════
  // ── 2. Hero Profile Identity Card (Oxford Navy → Deep Black) ──
  // ══════════════════════════════════════════
  Widget _buildHeroIdentityCard() {
    final tahunIni = DateTime.now().year.toString();

    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            _ProfilPalette.oxfordNavy,
            _ProfilPalette.deepBlack,
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: _ProfilPalette.deepBlack.withValues(alpha: 0.14),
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
              right: -32,
              top: -32,
              child: Container(
                width: 136,
                height: 136,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _ProfilPalette.gold.withValues(alpha: 0.14),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      // Avatar + Camera Badge
                      Stack(
                        children: [
                          Container(
                            width: 66,
                            height: 66,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color:
                                  _ProfilPalette.gold.withValues(alpha: 0.18),
                              border: Border.all(
                                color: _ProfilPalette.gold,
                                width: 2,
                              ),
                            ),
                            child: Center(
                              child: Text(
                                _initials,
                                style: GoogleFonts.inter(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w700,
                                  color: _ProfilPalette.gold,
                                ),
                              ),
                            ),
                          ),
                          Positioned(
                            right: 0,
                            bottom: 0,
                            child: GestureDetector(
                              onTap: () => _showSnack(
                                'Pilih foto profil dari galeri / kamera',
                              ),
                              child: Container(
                                width: 24,
                                height: 24,
                                decoration: BoxDecoration(
                                  color: _ProfilPalette.gold,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: _ProfilPalette.oxfordNavy,
                                    width: 2,
                                  ),
                                ),
                                child: const Icon(
                                  LucideIcons.camera,
                                  size: 12,
                                  color: _ProfilPalette.deepBlack,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color:
                                    _ProfilPalette.gold.withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: _ProfilPalette.gold
                                      .withValues(alpha: 0.4),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    LucideIcons.badgeCheck,
                                    size: 12,
                                    color: _ProfilPalette.gold,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    'TERVERIFIKASI DUKCAPIL',
                                    style: GoogleFonts.inter(
                                      fontSize: 9,
                                      fontWeight: FontWeight.w700,
                                      color: _ProfilPalette.gold,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              _namaLengkap,
                              style: GoogleFonts.inter(
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                                color: _ProfilPalette.textOnDark,
                                letterSpacing: -0.2,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                Text(
                                  'NIK: ',
                                  style: GoogleFonts.inter(
                                    fontSize: 11.5,
                                    color: _ProfilPalette.textOnDarkMuted,
                                  ),
                                ),
                                Expanded(
                                  child: Text(
                                    _isNikObscured ? _maskedNik : _nik,
                                    style: GoogleFonts.robotoMono(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: _ProfilPalette.textOnDark,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                GestureDetector(
                                  onTap: () => setState(
                                    () => _isNikObscured = !_isNikObscured,
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.only(left: 6),
                                    child: Icon(
                                      _isNikObscured
                                          ? LucideIcons.eyeOff
                                          : LucideIcons.eye,
                                      size: 16,
                                      color: _ProfilPalette.gold,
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
                  const SizedBox(height: 16),

                  // Compact 3-Stat Strip
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 11,
                    ),
                    decoration: BoxDecoration(
                      color:
                          _ProfilPalette.textOnDark.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: _ProfilPalette.gold.withValues(alpha: 0.25),
                      ),
                    ),
                    child: Row(
                      children: [
                        _buildHeroStat(
                          '${_objekPajakList.length}',
                          'Objek Pajak',
                        ),
                        Container(
                          width: 1,
                          height: 26,
                          color: _ProfilPalette.textOnDark
                              .withValues(alpha: 0.14),
                        ),
                        _buildHeroStat(
                          '$_lunasCount / ${_objekPajakList.length}',
                          'Lunas $tahunIni',
                        ),
                        Container(
                          width: 1,
                          height: 26,
                          color: _ProfilPalette.textOnDark
                              .withValues(alpha: 0.14),
                        ),
                        _buildHeroStat(
                          _isReminderActive ? 'Aktif' : 'Nonaktif',
                          'Pengingat',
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

  Widget _buildHeroStat(String value, String label) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: GoogleFonts.inter(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: _ProfilPalette.gold,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 10,
              color: _ProfilPalette.textOnDarkMuted,
            ),
          ),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════
  // ── 3. Informasi Kontak & Alamat Card ──
  // ══════════════════════════════════════════
  Widget _buildContactCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _ProfilPalette.cardSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _ProfilPalette.platinum),
        boxShadow: [
          BoxShadow(
            color: _ProfilPalette.deepBlack.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          _buildContactRow(
            icon: LucideIcons.smartphone,
            label: 'Nomor HP / WhatsApp',
            value: _noHp,
            badgeText: 'Utama',
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 10),
            child: Divider(height: 1, color: _ProfilPalette.platinum),
          ),
          _buildContactRow(
            icon: LucideIcons.mail,
            label: 'Email Terdaftar',
            value: _email,
            trailingIcon: LucideIcons.checkCircle2,
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 10),
            child: Divider(height: 1, color: _ProfilPalette.platinum),
          ),
          _buildContactRow(
            icon: LucideIcons.mapPin,
            label: 'Alamat Korespondensi',
            value: _alamat,
          ),
        ],
      ),
    );
  }

  Widget _buildContactRow({
    required IconData icon,
    required String label,
    required String value,
    String? badgeText,
    IconData? trailingIcon,
  }) {
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: _ProfilPalette.oxfordNavy,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 17, color: _ProfilPalette.gold),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: GoogleFonts.inter(
                  fontSize: 10.5,
                  color: _ProfilPalette.textMuted,
                ),
              ),
              const SizedBox(height: 1),
              Text(
                value,
                style: GoogleFonts.inter(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: _ProfilPalette.deepBlack,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
        if (badgeText != null)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: _ProfilPalette.gold.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: _ProfilPalette.gold.withValues(alpha: 0.4),
              ),
            ),
            child: Text(
              badgeText,
              style: GoogleFonts.inter(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: _ProfilPalette.goldDark,
              ),
            ),
          )
        else if (trailingIcon != null)
          Icon(trailingIcon, size: 17, color: _ProfilPalette.success),
      ],
    );
  }

  // ══════════════════════════════════════════
  // ── 4. Objek Pajak Terdaftar Card ──
  // ══════════════════════════════════════════
  Widget _buildObjekPajakCard() {
    final tahunIni = DateTime.now().year.toString();
    final hasObjek = _objekPajakList.isNotEmpty;
    final first = hasObjek ? _objekPajakList.first : null;

    final mainNop = first != null
        ? _formatNop((first['nop'] ?? '-').toString())
        : 'Belum ada NOP terdaftar';
    final jenis = first != null
        ? (first['jenis_bangunan'] ?? 'Objek Pajak').toString()
        : 'Daftarkan objek pajak Anda';
    final alamatOp = first != null
        ? (first['alamat_objek'] ??
                first['letak_objek_pajak'] ??
                'Kab. Bener Meriah')
            .toString()
        : 'Pantau jatuh tempo & bayar PBB lebih mudah';
    final isFirstLunas = first != null && _isObjekLunasTahunIni(first);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _ProfilPalette.cardSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _ProfilPalette.platinum),
        boxShadow: [
          BoxShadow(
            color: _ProfilPalette.deepBlack.withValues(alpha: 0.03),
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
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: _ProfilPalette.oxfordNavy,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Icon(
                  LucideIcons.building,
                  color: _ProfilPalette.gold,
                  size: 19,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Objek Pajak Terdaftar',
                      style: GoogleFonts.inter(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: _ProfilPalette.deepBlack,
                      ),
                    ),
                    Text(
                      '${_objekPajakList.length} NOP tertaut pada akun ini',
                      style: GoogleFonts.inter(
                        fontSize: 11.5,
                        color: _ProfilPalette.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              GestureDetector(
                onTap: _showKelolaNopBottomSheet,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: _ProfilPalette.oxfordNavy,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    'Kelola NOP',
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: _ProfilPalette.gold,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Property Preview Card
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: _ProfilPalette.tileSoft,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: _ProfilPalette.platinum),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        mainNop,
                        style: GoogleFonts.robotoMono(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: _ProfilPalette.deepBlack,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (hasObjek) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: isFirstLunas
                              ? _ProfilPalette.successSurface
                              : _ProfilPalette.gold.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: isFirstLunas
                                ? _ProfilPalette.success.withValues(alpha: 0.3)
                                : _ProfilPalette.gold.withValues(alpha: 0.45),
                          ),
                        ),
                        child: Text(
                          isFirstLunas ? 'Lunas $tahunIni' : 'Belum Lunas',
                          style: GoogleFonts.inter(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: isFirstLunas
                                ? _ProfilPalette.success
                                : _ProfilPalette.goldDark,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  jenis[0].toUpperCase() + jenis.substring(1),
                  style: GoogleFonts.inter(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: _ProfilPalette.oxfordNavy,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  alamatOp,
                  style: GoogleFonts.inter(
                    fontSize: 11.5,
                    color: _ProfilPalette.textMuted,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Add NOP CTA Button (Gold)
          GestureDetector(
            onTap: _showTambahNopDialog,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: _ProfilPalette.gold,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    LucideIcons.plusCircle,
                    size: 17,
                    color: _ProfilPalette.deepBlack,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Tambah Objek Pajak (NOP Baru)',
                    style: GoogleFonts.inter(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: _ProfilPalette.deepBlack,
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

  // ══════════════════════════════════════════
  // ── 5. Section Header & Menu Groups ──
  // ══════════════════════════════════════════
  Widget _buildSectionHeader(String title) {
    return Row(
      children: [
        Container(
          width: 4,
          height: 16,
          decoration: BoxDecoration(
            color: _ProfilPalette.gold,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          title,
          style: GoogleFonts.inter(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: _ProfilPalette.deepBlack,
            letterSpacing: -0.2,
          ),
        ),
      ],
    );
  }

  Widget _buildSettingsGroup() {
    return Container(
      decoration: BoxDecoration(
        color: _ProfilPalette.cardSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _ProfilPalette.platinum),
        boxShadow: [
          BoxShadow(
            color: _ProfilPalette.deepBlack.withValues(alpha: 0.025),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          _buildMenuRow(
            icon: LucideIcons.idCard,
            title: 'Ubah Profil',
            subtitle: 'Perbarui nama, kontak, dan alamat korespondensi',
            onTap: _showEditProfileBottomSheet,
          ),
          const Divider(height: 1, indent: 64, color: _ProfilPalette.platinum),
          _buildMenuRow(
            icon: LucideIcons.shieldCheck,
            title: 'Keamanan & Kata Sandi',
            subtitle: 'Ubah kata sandi akun PBB Mobile Anda',
            onTap: _showChangePasswordDialog,
          ),
          const Divider(height: 1, indent: 64, color: _ProfilPalette.platinum),
          _buildMenuRow(
            icon: LucideIcons.wallet,
            title: 'Metode Pembayaran Tersimpan',
            subtitle: 'Bank Aceh Syariah, QRIS Dinamis & E-Wallet',
            onTap: _showSavedPaymentMethodsBottomSheet,
          ),
          const Divider(height: 1, indent: 64, color: _ProfilPalette.platinum),
          _buildMenuRow(
            icon: LucideIcons.bell,
            title: 'Pengingat Jatuh Tempo',
            subtitle: 'Push notifikasi & WhatsApp SPPT PBB',
            trailing: Switch.adaptive(
              value: _isReminderActive,
              activeThumbColor: _ProfilPalette.gold,
              activeTrackColor: _ProfilPalette.oxfordNavy,
              onChanged: (val) {
                setState(() => _isReminderActive = val);
                _showSnack(
                  val
                      ? 'Pengingat jatuh tempo diaktifkan.'
                      : 'Pengingat jatuh tempo dinonaktifkan.',
                  isSuccess: val,
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSupportGroup() {
    return Container(
      decoration: BoxDecoration(
        color: _ProfilPalette.cardSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _ProfilPalette.platinum),
        boxShadow: [
          BoxShadow(
            color: _ProfilPalette.deepBlack.withValues(alpha: 0.025),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          _buildMenuRow(
            icon: LucideIcons.lifeBuoy,
            title: 'Pusat Bantuan & FAQ',
            subtitle: 'Tutorial, Qanun PBB & Helpdesk BPKPAD',
            onTap: () => Navigator.pushNamed(context, '/bantuan-layanan'),
          ),
          const Divider(height: 1, indent: 64, color: _ProfilPalette.platinum),
          _buildMenuRow(
            icon: LucideIcons.lock,
            title: 'Kebijakan Privasi & Keamanan Data',
            onTap: () => _showTextDialog(
              title: 'Kebijakan Privasi & Keamanan Data',
              content:
                  'Aplikasi PBB Mobile Pemerintah Kabupaten Bener Meriah menjamin perlindungan seluruh data pribadi dan objek pajak Anda sesuai amanat UU Perlindungan Data Pribadi (UU PDP). Seluruh data transaksi dilindungi enkripsi standar perbankan serta diautentikasi oleh Balai Sertifikasi Elektronik (BSrE) BSSN.',
            ),
          ),
          const Divider(height: 1, indent: 64, color: _ProfilPalette.platinum),
          _buildMenuRow(
            icon: LucideIcons.fileText,
            title: 'Syarat & Ketentuan Layanan',
            onTap: () => _showTextDialog(
              title: 'Syarat & Ketentuan Layanan',
              content:
                  'Dengan menggunakan aplikasi PBB Mobile Bener Meriah, Anda menyetujui ketentuan penerbitan E-SPPT sah secara elektronik, tata cara pembayaran melalui loket resmi dan kanal perbankan mitra, serta keabsahan Surat Tanda Terima Setoran (STTS) elektronik.',
            ),
          ),
          const Divider(height: 1, indent: 64, color: _ProfilPalette.platinum),
          _buildMenuRow(
            icon: LucideIcons.info,
            title: 'Versi Aplikasi',
            trailing: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: _ProfilPalette.tileSoft,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: _ProfilPalette.platinum),
              ),
              child: Text(
                'v2.4.1',
                style: GoogleFonts.inter(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: _ProfilPalette.oxfordNavy,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMenuRow({
    required IconData icon,
    required String title,
    String? subtitle,
    Widget? trailing,
    VoidCallback? onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          child: Row(
            children: [
              // Ikon biru gelap garis kuning emas
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: _ProfilPalette.oxfordNavy,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(icon, size: 18, color: _ProfilPalette.gold),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: GoogleFonts.inter(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: _ProfilPalette.deepBlack,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          color: _ProfilPalette.textMuted,
                          height: 1.25,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              trailing ??
                  Container(
                    width: 26,
                    height: 26,
                    decoration: const BoxDecoration(
                      color: _ProfilPalette.tileSoft,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      LucideIcons.chevronRight,
                      size: 14,
                      color: _ProfilPalette.oxfordNavy,
                    ),
                  ),
            ],
          ),
        ),
      ),
    );
  }

  // ══════════════════════════════════════════
  // ── 6. Logout Button ──
  // ══════════════════════════════════════════
  Widget _buildLogoutButton() {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: _showLogoutConfirmation,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: _ProfilPalette.dangerSurface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: _ProfilPalette.danger.withValues(alpha: 0.25),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                LucideIcons.logOut,
                size: 18,
                color: _ProfilPalette.danger,
              ),
              const SizedBox(width: 8),
              Text(
                'Keluar dari Akun',
                style: GoogleFonts.inter(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: _ProfilPalette.danger,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ══════════════════════════════════════════
  // ── 7. Bottom Navigation Bar (Active Pill Style - Dashboard) ──
  // ══════════════════════════════════════════
  Widget _buildBottomNav() {
    return Container(
      decoration: const BoxDecoration(
        color: _ProfilPalette.cardSurface,
        border: Border(
          top: BorderSide(color: _ProfilPalette.platinum, width: 1.0),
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
                Navigator.pushReplacementNamed(context, '/bayar');
              }),
              _buildNavItem(2, LucideIcons.headphones, 'Bantuan', () {
                Navigator.pushReplacementNamed(context, '/bantuan-layanan');
              }),
              _buildNavItem(3, LucideIcons.user, 'Akun', () {}),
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
    final bool isActive = index == 3;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
        decoration: BoxDecoration(
          color: isActive ? _ProfilPalette.oxfordNavy : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 19,
              color: isActive ? _ProfilPalette.gold : _ProfilPalette.textMuted,
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 10.5,
                fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                color: isActive
                    ? _ProfilPalette.textOnDark
                    : _ProfilPalette.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ══════════════════════════════════════════
  // ── 8. Modals & Dialogs (Black & Gold) ──
  // ══════════════════════════════════════════

  InputDecoration _buildSheetInputDecoration({
    required String label,
    required IconData icon,
    String? hint,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      labelStyle: GoogleFonts.inter(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: _ProfilPalette.oxfordNavy,
      ),
      hintStyle: GoogleFonts.inter(
        fontSize: 12.5,
        color: _ProfilPalette.textMuted,
      ),
      prefixIcon: Icon(icon, size: 18, color: _ProfilPalette.oxfordNavy),
      filled: true,
      fillColor: _ProfilPalette.tileSoft,
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _ProfilPalette.platinum),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(
          color: _ProfilPalette.oxfordNavy,
          width: 1.4,
        ),
      ),
    );
  }

  // 1. Ubah Profil Bottom Sheet
  void _showEditProfileBottomSheet() {
    final namaCtrl = TextEditingController(text: _namaLengkap);
    final hpCtrl = TextEditingController(text: _noHp);
    final alamatCtrl = TextEditingController(text: _alamat);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          padding: EdgeInsets.fromLTRB(
            20,
            14,
            20,
            MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          decoration: const BoxDecoration(
            color: _ProfilPalette.cardSurface,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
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
                      color: _ProfilPalette.platinum,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: _ProfilPalette.oxfordNavy,
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: const Icon(
                        LucideIcons.idCard,
                        size: 18,
                        color: _ProfilPalette.gold,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      'Ubah Data Profil',
                      style: GoogleFonts.inter(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: _ProfilPalette.deepBlack,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                TextField(
                  controller: namaCtrl,
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: _ProfilPalette.deepBlack,
                  ),
                  decoration: _buildSheetInputDecoration(
                    label: 'Nama Lengkap (sesuai KTP)',
                    icon: LucideIcons.user,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: hpCtrl,
                  keyboardType: TextInputType.phone,
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: _ProfilPalette.deepBlack,
                  ),
                  decoration: _buildSheetInputDecoration(
                    label: 'Nomor WhatsApp / HP',
                    icon: LucideIcons.phone,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: alamatCtrl,
                  maxLines: 2,
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: _ProfilPalette.deepBlack,
                  ),
                  decoration: _buildSheetInputDecoration(
                    label: 'Alamat Korespondensi',
                    icon: LucideIcons.home,
                  ),
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: () async {
                    final newNama = namaCtrl.text.trim();
                    final newHp = hpCtrl.text.trim();
                    final newAlamat = alamatCtrl.text.trim();

                    if (newNama.isEmpty) return;

                    try {
                      final user = Supabase.instance.client.auth.currentUser;
                      final profileId = _userData?['id'];
                      if (profileId != null) {
                        await Supabase.instance.client.from('users').update({
                          'nama_lengkap': newNama,
                          'no_hp': newHp,
                          'alamat_lengkap': newAlamat,
                        }).eq('id', profileId);
                      } else if (user != null) {
                        await Supabase.instance.client.from('users').update({
                          'nama_lengkap': newNama,
                          'no_hp': newHp,
                          'alamat_lengkap': newAlamat,
                        }).eq('auth_id', user.id);
                      }
                    } catch (e) {
                      debugPrint('Update profile error: $e');
                    }

                    if (mounted) {
                      setState(() {
                        _namaLengkap = newNama;
                        _noHp = newHp;
                        _alamat = newAlamat;
                      });
                    }

                    if (ctx.mounted) Navigator.pop(ctx);
                    _showSnack('Profil berhasil diperbarui!', isSuccess: true);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _ProfilPalette.gold,
                    foregroundColor: _ProfilPalette.deepBlack,
                    elevation: 0,
                    minimumSize: const Size(double.infinity, 48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(
                    'Simpan Perubahan',
                    style: GoogleFonts.inter(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    ).whenComplete(() {
      Future<void>.delayed(const Duration(milliseconds: 500), () {
        namaCtrl.dispose();
        hpCtrl.dispose();
        alamatCtrl.dispose();
      });
    });
  }

  // 2. Tambah NOP Baru Modal
  Future<void> _showTambahNopDialog() async {
    final nopCtrl = TextEditingController();

    final action = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          padding: EdgeInsets.fromLTRB(
            20,
            14,
            20,
            MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          decoration: const BoxDecoration(
            color: _ProfilPalette.cardSurface,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: _ProfilPalette.platinum,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: _ProfilPalette.oxfordNavy,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: const Icon(
                      LucideIcons.mapPin,
                      size: 18,
                      color: _ProfilPalette.gold,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Tambah Objek Pajak (NOP)',
                      style: GoogleFonts.inter(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: _ProfilPalette.deepBlack,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Masukkan 18 digit Nomor Objek Pajak yang tertera pada SPPT PBB Anda.',
                style: GoogleFonts.inter(
                  fontSize: 12,
                  color: _ProfilPalette.textMuted,
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: nopCtrl,
                keyboardType: TextInputType.number,
                maxLength: 18,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                style: GoogleFonts.robotoMono(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: _ProfilPalette.deepBlack,
                ),
                decoration: _buildSheetInputDecoration(
                  label: 'Nomor Objek Pajak (18 Digit)',
                  hint: '111701000100100120',
                  icon: LucideIcons.hash,
                ),
              ),
              const SizedBox(height: 14),
              ElevatedButton(
                onPressed: () {
                  final raw = nopCtrl.text.replaceAll(RegExp(r'[^0-9]'), '');
                  if (raw.length != 18) {
                    _showSnack('NOP harus terdiri dari 18 digit angka');
                    return;
                  }
                  Navigator.pop(ctx, 'tautkan:$raw');
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: _ProfilPalette.gold,
                  foregroundColor: _ProfilPalette.deepBlack,
                  elevation: 0,
                  minimumSize: const Size(double.infinity, 48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: Text(
                  'Tautkan NOP',
                  style: GoogleFonts.inter(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: TextButton(
                  onPressed: () => Navigator.pop(ctx, 'pengajuan'),
                  child: Text(
                    'Belum punya NOP? Ajukan Pendaftaran Objek Baru',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: _ProfilPalette.oxfordNavy,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );

    Future<void>.delayed(const Duration(milliseconds: 500), nopCtrl.dispose);

    if (!mounted || action == null) return;
    if (action == 'pengajuan') {
      await Navigator.pushNamed(context, '/pengajuan-objek-baru');
      if (mounted) _fetchUserData();
    } else if (action.startsWith('tautkan:')) {
      final raw = action.substring('tautkan:'.length);
      _showSnack(
        'NOP ${_formatNop(raw)} berhasil ditautkan!',
        isSuccess: true,
      );
    }
  }

  // 3. Kelola NOP Bottom Sheet (Menampilkan data nyata dari Supabase)
  void _showKelolaNopBottomSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(ctx).size.height * 0.72,
          ),
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
          decoration: const BoxDecoration(
            color: _ProfilPalette.cardSurface,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: _ProfilPalette.platinum,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: _ProfilPalette.oxfordNavy,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: const Icon(
                      LucideIcons.building,
                      size: 18,
                      color: _ProfilPalette.gold,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Daftar Objek Pajak Tertaut',
                      style: GoogleFonts.inter(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: _ProfilPalette.deepBlack,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (_objekPajakList.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: _ProfilPalette.tileSoft,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: _ProfilPalette.platinum),
                  ),
                  child: Text(
                    'Belum ada objek pajak tertaut pada akun ini.',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.inter(
                      fontSize: 12.5,
                      color: _ProfilPalette.textMuted,
                    ),
                  ),
                )
              else
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: _objekPajakList.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final op = _objekPajakList[index];
                      final nopStr = _formatNop((op['nop'] ?? '-').toString());
                      final jenis =
                          (op['jenis_bangunan'] ?? 'Objek Pajak').toString();
                      final alamat = (op['alamat_objek'] ??
                              op['letak_objek_pajak'] ??
                              'Kab. Bener Meriah')
                          .toString();
                      final isUtama = index == 0;

                      return Container(
                        padding: const EdgeInsets.all(13),
                        decoration: BoxDecoration(
                          color: _ProfilPalette.tileSoft,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: isUtama
                                ? _ProfilPalette.oxfordNavy
                                    .withValues(alpha: 0.25)
                                : _ProfilPalette.platinum,
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                color: _ProfilPalette.oxfordNavy,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(
                                isUtama
                                    ? LucideIcons.checkCircle2
                                    : LucideIcons.building2,
                                color: _ProfilPalette.gold,
                                size: 16,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    nopStr,
                                    style: GoogleFonts.robotoMono(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: _ProfilPalette.deepBlack,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${jenis[0].toUpperCase()}${jenis.substring(1)} • $alamat',
                                    style: GoogleFonts.inter(
                                      fontSize: 11,
                                      color: _ProfilPalette.textMuted,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                            if (isUtama) ...[
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: _ProfilPalette.oxfordNavy,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  'Utama',
                                  style: GoogleFonts.inter(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: _ProfilPalette.gold,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      );
                    },
                  ),
                ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(ctx),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _ProfilPalette.oxfordNavy,
                    foregroundColor: _ProfilPalette.gold,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(
                    'Tutup',
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // 4. Ubah Password Dialog
  void _showChangePasswordDialog() {
    final passCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: _ProfilPalette.cardSurface,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          title: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: _ProfilPalette.oxfordNavy,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  LucideIcons.lock,
                  size: 16,
                  color: _ProfilPalette.gold,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Keamanan & Kata Sandi',
                  style: GoogleFonts.inter(
                    fontWeight: FontWeight.w700,
                    fontSize: 15.5,
                    color: _ProfilPalette.deepBlack,
                  ),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Masukkan kata sandi baru untuk mengamankan akun PBB Mobile Anda.',
                style: GoogleFonts.inter(
                  fontSize: 12.5,
                  color: _ProfilPalette.textMuted,
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: passCtrl,
                obscureText: true,
                style: GoogleFonts.inter(
                  fontSize: 13,
                  color: _ProfilPalette.deepBlack,
                ),
                decoration: _buildSheetInputDecoration(
                  label: 'Kata Sandi Baru (min. 6 karakter)',
                  icon: LucideIcons.keyRound,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(
                'Batal',
                style: GoogleFonts.inter(
                  fontWeight: FontWeight.w600,
                  color: _ProfilPalette.textMuted,
                ),
              ),
            ),
            ElevatedButton(
              onPressed: () async {
                final newPass = passCtrl.text.trim();
                if (newPass.length < 6) {
                  _showSnack('Kata sandi minimal 6 karakter');
                  return;
                }

                try {
                  await Supabase.instance.client.auth.updateUser(
                    UserAttributes(password: newPass),
                  );
                  if (ctx.mounted) Navigator.pop(ctx);
                  _showSnack(
                    'Kata sandi berhasil diperbarui!',
                    isSuccess: true,
                  );
                } catch (e) {
                  _showSnack('Gagal memperbarui sandi: $e');
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: _ProfilPalette.gold,
                foregroundColor: _ProfilPalette.deepBlack,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: Text(
                'Simpan',
                style: GoogleFonts.inter(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        );
      },
    ).whenComplete(() {
      Future<void>.delayed(const Duration(milliseconds: 500), passCtrl.dispose);
    });
  }

  // 5. Metode Pembayaran Tersimpan
  void _showSavedPaymentMethodsBottomSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
          decoration: const BoxDecoration(
            color: _ProfilPalette.cardSurface,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: _ProfilPalette.platinum,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Metode Pembayaran Tersimpan',
                style: GoogleFonts.inter(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: _ProfilPalette.deepBlack,
                ),
              ),
              const SizedBox(height: 14),
              _buildSavedMethodTile(
                icon: LucideIcons.landmark,
                title: 'Bank Aceh Syariah',
                subtitle: 'Virtual Account Otomatis',
              ),
              const SizedBox(height: 10),
              _buildSavedMethodTile(
                icon: LucideIcons.qrCode,
                title: 'QRIS Dinamis',
                subtitle: 'BSI, BCA, GoPay, OVO, ShopeePay',
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(ctx),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _ProfilPalette.oxfordNavy,
                    foregroundColor: _ProfilPalette.gold,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(
                    'Tutup',
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSavedMethodTile({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: _ProfilPalette.tileSoft,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _ProfilPalette.platinum),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: _ProfilPalette.oxfordNavy,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, size: 18, color: _ProfilPalette.gold),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: _ProfilPalette.deepBlack,
                  ),
                ),
                Text(
                  subtitle,
                  style: GoogleFonts.inter(
                    fontSize: 11.5,
                    color: _ProfilPalette.textMuted,
                  ),
                ),
              ],
            ),
          ),
          const Icon(
            LucideIcons.checkCircle2,
            size: 18,
            color: _ProfilPalette.success,
          ),
        ],
      ),
    );
  }

  // 6. Generic Text Dialog (Syarat & Ketentuan / Privasi)
  void _showTextDialog({required String title, required String content}) {
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: _ProfilPalette.cardSurface,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          title: Text(
            title,
            style: GoogleFonts.inter(
              fontSize: 15.5,
              fontWeight: FontWeight.w700,
              color: _ProfilPalette.deepBlack,
            ),
          ),
          content: Text(
            content,
            style: GoogleFonts.inter(
              fontSize: 12.5,
              color: _ProfilPalette.textMuted,
              height: 1.5,
            ),
          ),
          actions: [
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx),
              style: ElevatedButton.styleFrom(
                backgroundColor: _ProfilPalette.gold,
                foregroundColor: _ProfilPalette.deepBlack,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: Text(
                'Saya Mengerti',
                style: GoogleFonts.inter(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        );
      },
    );
  }

  // 7. Konfirmasi Keluar dari Akun
  void _showLogoutConfirmation() {
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: _ProfilPalette.cardSurface,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          title: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: _ProfilPalette.dangerSurface,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  LucideIcons.logOut,
                  size: 17,
                  color: _ProfilPalette.danger,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                'Keluar dari Akun?',
                style: GoogleFonts.inter(
                  fontWeight: FontWeight.w700,
                  fontSize: 15.5,
                  color: _ProfilPalette.deepBlack,
                ),
              ),
            ],
          ),
          content: Text(
            'Apakah Anda yakin ingin keluar dari akun PBB Mobile ini?',
            style: GoogleFonts.inter(
              fontSize: 13,
              color: _ProfilPalette.textMuted,
              height: 1.4,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(
                'Batal',
                style: GoogleFonts.inter(
                  fontWeight: FontWeight.w600,
                  color: _ProfilPalette.textMuted,
                ),
              ),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.pop(ctx);
                try {
                  await Supabase.instance.client.auth.signOut();
                } catch (_) {}

                if (mounted) {
                  Navigator.pushNamedAndRemoveUntil(
                    context,
                    '/login',
                    (route) => false,
                  );
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: _ProfilPalette.danger,
                foregroundColor: _ProfilPalette.textOnDark,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: Text(
                'Keluar',
                style: GoogleFonts.inter(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        );
      },
    );
  }
}
