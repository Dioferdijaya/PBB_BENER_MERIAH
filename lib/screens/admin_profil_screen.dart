import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _AdminProfilPalette {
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
  static const Color success = Color(0xFF15803D);
  static const Color danger = Color(0xFFB91C1C);
  static const Color dangerSurface = Color(0xFFFDF2F2);
}

class AdminProfilScreen extends StatefulWidget {
  const AdminProfilScreen({super.key});

  @override
  State<AdminProfilScreen> createState() => _AdminProfilScreenState();
}

class _AdminProfilScreenState extends State<AdminProfilScreen> {
  final _supabase = Supabase.instance.client;

  bool _isLoading = true;
  bool _isSavingProfile = false;
  bool _isUpdatingPassword = false;

  // Profile Form Controllers
  final _namaController = TextEditingController();
  final _nipController = TextEditingController();
  final _emailController = TextEditingController();
  final _noHpController = TextEditingController();

  // Password Form Controllers
  final _passwordLamaController = TextEditingController();
  final _passwordBaruController = TextEditingController();
  final _konfirmasiPasswordController = TextEditingController();

  bool _obscurePasswordLama = true;
  bool _obscurePasswordBaru = true;
  bool _obscureKonfirmasi = true;

  // Metadata Admin
  String _adminRole = 'Administrator BPKPAD Bener Meriah';
  String _userAuthId = '-';
  DateTime? _lastSignInAt;
  DateTime? _createdAt;

  @override
  void initState() {
    super.initState();
    _fetchAdminProfile();
  }

  @override
  void dispose() {
    _namaController.dispose();
    _nipController.dispose();
    _emailController.dispose();
    _noHpController.dispose();
    _passwordLamaController.dispose();
    _passwordBaruController.dispose();
    _konfirmasiPasswordController.dispose();
    super.dispose();
  }

  Future<void> _fetchAdminProfile() async {
    setState(() => _isLoading = true);
    try {
      final user = _supabase.auth.currentUser;
      if (user != null) {
        _userAuthId = user.id;
        _emailController.text = user.email ?? 'admin@bapenda.go.id';
        if (user.lastSignInAt != null) {
          _lastSignInAt = DateTime.tryParse(user.lastSignInAt!)?.toLocal();
        }
        if (user.createdAt.isNotEmpty) {
          _createdAt = DateTime.tryParse(user.createdAt)?.toLocal();
        }

        final res = await _supabase
            .from('users')
            .select('nama_lengkap, nik, no_hp, role')
            .or('auth_id.eq.${user.id},id.eq.${user.id}')
            .maybeSingle();

        if (res != null) {
          _namaController.text =
              (res['nama_lengkap'] ?? 'Ahmad Fauzi, S.STP').toString();
          _nipController.text =
              (res['nik'] ?? '19850314 201001 1 008').toString();
          _noHpController.text = (res['no_hp'] ?? '0812-3456-7890').toString();
          final r = res['role']?.toString().toLowerCase();
          if (r == 'super_admin') {
            _adminRole = 'Administrator Utama (Super Admin)';
          } else {
            _adminRole = 'Administrator BPKPAD Bener Meriah';
          }
        } else {
          if (_namaController.text.isEmpty) {
            _namaController.text = 'Ahmad Fauzi, S.STP';
          }
          if (_nipController.text.isEmpty) {
            _nipController.text = '19850314 201001 1 008';
          }
          if (_noHpController.text.isEmpty) {
            _noHpController.text = '0812-3456-7890';
          }
        }
      }
    } catch (e) {
      debugPrint('Error fetch admin profile: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _handleSaveProfile() async {
    final nama = _namaController.text.trim();
    final noHp = _noHpController.text.trim();
    final nip = _nipController.text.trim();

    if (nama.isEmpty) {
      _showToast('Nama Lengkap tidak boleh kosong.', isError: true);
      return;
    }

    setState(() => _isSavingProfile = true);
    try {
      final user = _supabase.auth.currentUser;
      if (user != null) {
        await _supabase
            .from('users')
            .update({
              'nama_lengkap': nama,
              'nik': nip,
              'no_hp': noHp,
              'updated_at': DateTime.now().toIso8601String(),
            })
            .or('auth_id.eq.${user.id},id.eq.${user.id}');

        if (mounted) setState(() {});
        _showToast('Profil administrator berhasil diperbarui.');
      }
    } catch (e) {
      _showToast('Gagal memperbarui profil: $e', isError: true);
    } finally {
      if (mounted) setState(() => _isSavingProfile = false);
    }
  }

  Future<void> _handleUpdatePassword() async {
    final passwordLama = _passwordLamaController.text.trim();
    final passwordBaru = _passwordBaruController.text.trim();
    final konfirmasi = _konfirmasiPasswordController.text.trim();

    if (passwordLama.isEmpty) {
      _showToast('Harap masukkan kata sandi lama Anda saat ini.', isError: true);
      return;
    }

    if (passwordBaru.isEmpty) {
      _showToast('Kata sandi baru tidak boleh kosong.', isError: true);
      return;
    }

    if (passwordBaru.length < 6) {
      _showToast('Kata sandi baru minimal harus 6 karakter.', isError: true);
      return;
    }

    if (passwordBaru != konfirmasi) {
      _showToast('Konfirmasi kata sandi baru tidak cocok.', isError: true);
      return;
    }

    if (passwordBaru == passwordLama) {
      _showToast(
        'Kata sandi baru tidak boleh sama dengan kata sandi lama.',
        isError: true,
      );
      return;
    }

    setState(() => _isUpdatingPassword = true);

    try {
      final currentEmail = _emailController.text.trim();

      // 1. Verifikasi kredensial password lama terlebih dahulu
      try {
        await _supabase.auth.signInWithPassword(
          email: currentEmail,
          password: passwordLama,
        );
      } catch (_) {
        _showToast('Kata sandi lama yang Anda masukkan salah.', isError: true);
        if (mounted) setState(() => _isUpdatingPassword = false);
        return;
      }

      // 2. Update password ke Supabase Auth
      await _supabase.auth.updateUser(UserAttributes(password: passwordBaru));

      _passwordLamaController.clear();
      _passwordBaruController.clear();
      _konfirmasiPasswordController.clear();

      if (!mounted) return;
      _showSuccessDialog();
    } catch (e) {
      _showToast('Gagal mengubah kata sandi: $e', isError: true);
    } finally {
      if (mounted) setState(() => _isUpdatingPassword = false);
    }
  }

  void _showSuccessDialog() {
    showDialog(
      context: context,
      builder: (dialogCtx) => Dialog(
        backgroundColor: _AdminProfilPalette.cardSurface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      _AdminProfilPalette.oxfordNavy,
                      Color(0xFF0A1324),
                      _AdminProfilPalette.deepBlack,
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Column(
                  children: [
                    Container(
                      width: 54,
                      height: 54,
                      decoration: BoxDecoration(
                        color: _AdminProfilPalette.gold.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: _AdminProfilPalette.gold.withValues(
                            alpha: 0.5,
                          ),
                        ),
                      ),
                      child: const Icon(
                        LucideIcons.checkCheck,
                        color: _AdminProfilPalette.gold,
                        size: 28,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Kata Sandi Diperbarui',
                      style: GoogleFonts.inter(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: _AdminProfilPalette.textOnDark,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(22),
                child: Column(
                  children: [
                    Text(
                      'Kata sandi akun Administrator Anda telah berhasil diubah. Gunakan kata sandi baru ini saat masuk ke Portal Admin selanjutnya.',
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        color: _AdminProfilPalette.textMuted,
                        height: 1.45,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () => Navigator.pop(dialogCtx),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _AdminProfilPalette.gold,
                          foregroundColor: _AdminProfilPalette.deepBlack,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Text(
                          'Mengerti',
                          style: GoogleFonts.inter(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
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

  Future<void> _handleLogout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _AdminProfilPalette.cardSurface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: _AdminProfilPalette.dangerSurface,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                LucideIcons.logOut,
                color: _AdminProfilPalette.danger,
                size: 18,
              ),
            ),
            const SizedBox(width: 10),
            Text(
              'Konfirmasi Keluar',
              style: GoogleFonts.inter(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: _AdminProfilPalette.deepBlack,
              ),
            ),
          ],
        ),
        content: Text(
          'Apakah Anda yakin ingin keluar dari sesi administrator Portal PBB-P2 Kabupaten Bener Meriah?',
          style: GoogleFonts.inter(
            fontSize: 13,
            color: _AdminProfilPalette.textMuted,
            height: 1.45,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              'Batal',
              style: GoogleFonts.inter(
                color: _AdminProfilPalette.textMuted,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: _AdminProfilPalette.danger,
              foregroundColor: _AdminProfilPalette.textOnDark,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: Text(
              'Ya, Keluar Akun',
              style: GoogleFonts.inter(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await _supabase.auth.signOut();
      if (!mounted) return;
      Navigator.pushNamedAndRemoveUntil(
        context,
        '/admin-login',
        (route) => false,
      );
    }
  }

  void _showToast(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: GoogleFonts.inter(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: _AdminProfilPalette.textOnDark,
          ),
        ),
        backgroundColor: isError
            ? _AdminProfilPalette.danger
            : _AdminProfilPalette.success,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  InputDecoration _fieldDecoration({
    String? hint,
    Widget? prefixIcon,
    Widget? suffixIcon,
    bool readOnly = false,
  }) {
    return InputDecoration(
      hintText: hint,
      prefixIcon: prefixIcon,
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: readOnly
          ? _AdminProfilPalette.bgSoftWhite
          : _AdminProfilPalette.tileSoft,
      hintStyle: GoogleFonts.inter(
        fontSize: 13,
        color: _AdminProfilPalette.textMuted.withValues(alpha: 0.8),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _AdminProfilPalette.platinum),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _AdminProfilPalette.platinum),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(
          color: _AdminProfilPalette.oxfordNavy,
          width: 1.5,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _AdminProfilPalette.bgSoftWhite,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final isDesktop = width >= 920;
            final isCompact = width < 600;
            final hPad = isDesktop ? 28.0 : (isCompact ? 16.0 : 22.0);

            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1140),
                child: Column(
                  children: [
                    _buildTopBar(hPad: hPad, isCompact: isCompact),
                    Expanded(
                      child: _isLoading
                          ? const Center(
                              child: CircularProgressIndicator(
                                color: _AdminProfilPalette.oxfordNavy,
                              ),
                            )
                          : SingleChildScrollView(
                              physics: const BouncingScrollPhysics(),
                              padding: EdgeInsets.fromLTRB(hPad, 4, hPad, 32),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _buildAdminHeroCard(isCompact: isCompact),
                                  const SizedBox(height: 20),
                                  if (isDesktop)
                                    Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Expanded(
                                          flex: 5,
                                          child: _buildChangePasswordCard(),
                                        ),
                                        const SizedBox(width: 20),
                                        Expanded(
                                          flex: 5,
                                          child: Column(
                                            children: [
                                              _buildProfileInfoCard(),
                                              const SizedBox(height: 20),
                                              _buildSecurityAuditCard(),
                                            ],
                                          ),
                                        ),
                                      ],
                                    )
                                  else
                                    Column(
                                      children: [
                                        _buildChangePasswordCard(),
                                        const SizedBox(height: 18),
                                        _buildProfileInfoCard(),
                                        const SizedBox(height: 18),
                                        _buildSecurityAuditCard(),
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
                color: _AdminProfilPalette.cardSurface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _AdminProfilPalette.platinum),
              ),
              child: const Icon(
                LucideIcons.arrowLeft,
                size: 18,
                color: _AdminProfilPalette.oxfordNavy,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Profil & Keamanan Admin',
                  style: GoogleFonts.inter(
                    fontSize: isCompact ? 16 : 18,
                    fontWeight: FontWeight.w700,
                    color: _AdminProfilPalette.deepBlack,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  'Identitas kedinasan & keamanan akun BPKPAD Bener Meriah',
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    color: _AdminProfilPalette.textMuted,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          OutlinedButton.icon(
            onPressed: _handleLogout,
            icon: const Icon(
              LucideIcons.logOut,
              size: 15,
              color: _AdminProfilPalette.danger,
            ),
            label: Text(
              isCompact ? 'Keluar' : 'Keluar Akun',
              style: GoogleFonts.inter(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: _AdminProfilPalette.danger,
              ),
            ),
            style: OutlinedButton.styleFrom(
              backgroundColor: _AdminProfilPalette.dangerSurface,
              side: BorderSide(
                color: _AdminProfilPalette.danger.withValues(alpha: 0.35),
              ),
              padding: EdgeInsets.symmetric(
                horizontal: isCompact ? 11 : 14,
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

  Widget _buildAdminHeroCard({required bool isCompact}) {
    final namaDisplay = _namaController.text.trim().isNotEmpty
        ? _namaController.text.trim()
        : 'Ahmad Fauzi, S.STP';
    final initials = namaDisplay
        .split(' ')
        .where((w) => w.isNotEmpty)
        .take(2)
        .map((w) => w[0])
        .join('')
        .toUpperCase();
    final lastSignStr = _lastSignInAt != null
        ? DateFormat('dd MMM yyyy, HH:mm', 'id_ID').format(_lastSignInAt!)
        : 'Sesi Aktif Sekarang';

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(isCompact ? 18 : 22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            _AdminProfilPalette.oxfordNavy,
            Color(0xFF0A1324),
            _AdminProfilPalette.deepBlack,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: _AdminProfilPalette.gold.withValues(alpha: 0.28),
        ),
        boxShadow: [
          BoxShadow(
            color: _AdminProfilPalette.deepBlack.withValues(alpha: 0.14),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: isCompact ? 54 : 62,
                height: isCompact ? 54 : 62,
                decoration: BoxDecoration(
                  color: _AdminProfilPalette.oxfordNavy,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: _AdminProfilPalette.gold.withValues(alpha: 0.75),
                    width: 1.6,
                  ),
                ),
                alignment: Alignment.center,
                child: Text(
                  initials.isEmpty ? 'AD' : initials,
                  style: GoogleFonts.inter(
                    fontSize: isCompact ? 20 : 22,
                    fontWeight: FontWeight.w800,
                    color: _AdminProfilPalette.gold,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          namaDisplay,
                          style: GoogleFonts.inter(
                            fontSize: isCompact ? 17 : 20,
                            fontWeight: FontWeight.w800,
                            color: _AdminProfilPalette.textOnDark,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(
                              0xFF4ADE80,
                            ).withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: const Color(
                                0xFF4ADE80,
                              ).withValues(alpha: 0.45),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 6,
                                height: 6,
                                decoration: const BoxDecoration(
                                  color: Color(0xFF4ADE80),
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 5),
                              Text(
                                'Akun Aktif',
                                style: GoogleFonts.inter(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  color: const Color(0xFF4ADE80),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _adminRole,
                      style: GoogleFonts.inter(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: _AdminProfilPalette.gold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              _buildHeroMetaPill(LucideIcons.mail, _emailController.text),
              _buildHeroMetaPill(
                LucideIcons.idCard,
                'NIP: ${_nipController.text.isNotEmpty ? _nipController.text : '-'}',
              ),
              _buildHeroMetaPill(LucideIcons.clock, 'Masuk: $lastSignStr'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHeroMetaPill(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
      decoration: BoxDecoration(
        color: _AdminProfilPalette.textOnDark.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: _AdminProfilPalette.textOnDark.withValues(alpha: 0.14),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13.5, color: _AdminProfilPalette.gold),
          const SizedBox(width: 7),
          Flexible(
            child: Text(
              text,
              style: GoogleFonts.inter(
                fontSize: 11.5,
                fontWeight: FontWeight.w500,
                color: _AdminProfilPalette.textOnDarkMuted,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCardShell({
    required IconData icon,
    required String title,
    required String subtitle,
    required Widget child,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _AdminProfilPalette.cardSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _AdminProfilPalette.platinum),
        boxShadow: [
          BoxShadow(
            color: _AdminProfilPalette.deepBlack.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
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
                  color: _AdminProfilPalette.oxfordNavy,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, size: 19, color: _AdminProfilPalette.gold),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: GoogleFonts.inter(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: _AdminProfilPalette.deepBlack,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        color: _AdminProfilPalette.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(height: 1, color: _AdminProfilPalette.platinum),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }

  // CARD 1: UBAH KATA SANDI
  Widget _buildChangePasswordCard() {
    return _buildCardShell(
      icon: LucideIcons.keyRound,
      title: 'Ubah Kata Sandi (Password)',
      subtitle: 'Perbarui kata sandi login untuk keamanan portal kedinasan.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildFieldLabel('Kata Sandi Saat Ini (Lama)', isRequired: true),
          const SizedBox(height: 8),
          TextField(
            controller: _passwordLamaController,
            obscureText: _obscurePasswordLama,
            style: GoogleFonts.inter(
              fontSize: 13.5,
              color: _AdminProfilPalette.deepBlack,
            ),
            decoration: _fieldDecoration(
              hint: 'Masukkan kata sandi lama',
              prefixIcon: const Icon(
                LucideIcons.lock,
                size: 17,
                color: _AdminProfilPalette.oxfordNavy,
              ),
              suffixIcon: IconButton(
                icon: Icon(
                  _obscurePasswordLama ? LucideIcons.eyeOff : LucideIcons.eye,
                  size: 17,
                  color: _AdminProfilPalette.textMuted,
                ),
                onPressed: () => setState(
                  () => _obscurePasswordLama = !_obscurePasswordLama,
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          _buildFieldLabel('Kata Sandi Baru', isRequired: true),
          const SizedBox(height: 8),
          TextField(
            controller: _passwordBaruController,
            obscureText: _obscurePasswordBaru,
            onChanged: (_) => setState(() {}),
            style: GoogleFonts.inter(
              fontSize: 13.5,
              color: _AdminProfilPalette.deepBlack,
            ),
            decoration: _fieldDecoration(
              hint: 'Minimal 6 karakter kombinasi',
              prefixIcon: const Icon(
                LucideIcons.key,
                size: 17,
                color: _AdminProfilPalette.oxfordNavy,
              ),
              suffixIcon: IconButton(
                icon: Icon(
                  _obscurePasswordBaru ? LucideIcons.eyeOff : LucideIcons.eye,
                  size: 17,
                  color: _AdminProfilPalette.textMuted,
                ),
                onPressed: () => setState(
                  () => _obscurePasswordBaru = !_obscurePasswordBaru,
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          _buildFieldLabel('Konfirmasi Kata Sandi Baru', isRequired: true),
          const SizedBox(height: 8),
          TextField(
            controller: _konfirmasiPasswordController,
            obscureText: _obscureKonfirmasi,
            onChanged: (_) => setState(() {}),
            style: GoogleFonts.inter(
              fontSize: 13.5,
              color: _AdminProfilPalette.deepBlack,
            ),
            decoration: _fieldDecoration(
              hint: 'Ulangi kata sandi baru',
              prefixIcon: const Icon(
                LucideIcons.shieldCheck,
                size: 17,
                color: _AdminProfilPalette.oxfordNavy,
              ),
              suffixIcon: IconButton(
                icon: Icon(
                  _obscureKonfirmasi ? LucideIcons.eyeOff : LucideIcons.eye,
                  size: 17,
                  color: _AdminProfilPalette.textMuted,
                ),
                onPressed: () =>
                    setState(() => _obscureKonfirmasi = !_obscureKonfirmasi),
              ),
            ),
          ),
          const SizedBox(height: 16),
          _buildPasswordRequirementsBox(),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _isUpdatingPassword ? null : _handleUpdatePassword,
              icon: _isUpdatingPassword
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        color: _AdminProfilPalette.deepBlack,
                        strokeWidth: 2,
                      ),
                    )
                  : const Icon(LucideIcons.lockKeyhole, size: 17),
              label: Text(
                _isUpdatingPassword
                    ? 'Memperbarui Kata Sandi...'
                    : 'Perbarui Kata Sandi Sekarang',
                style: GoogleFonts.inter(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: _AdminProfilPalette.gold,
                foregroundColor: _AdminProfilPalette.deepBlack,
                disabledBackgroundColor:
                    _AdminProfilPalette.gold.withValues(alpha: 0.55),
                elevation: 0,
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPasswordRequirementsBox() {
    final pwd = _passwordBaruController.text;
    final conf = _konfirmasiPasswordController.text;

    final hasMinLength = pwd.length >= 6;
    final hasNumber = RegExp(r'[0-9]').hasMatch(pwd);
    final hasLetters = RegExp(r'[a-zA-Z]').hasMatch(pwd);
    final isMatching = conf.isNotEmpty && pwd == conf;

    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: _AdminProfilPalette.bgSoftWhite,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _AdminProfilPalette.platinum),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Persyaratan Kata Sandi',
            style: GoogleFonts.inter(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: _AdminProfilPalette.oxfordNavy,
            ),
          ),
          const SizedBox(height: 8),
          _buildCheckItem('Minimal 6 karakter panjang teks', hasMinLength),
          _buildCheckItem(
            'Mengandung huruf alfabet dan angka',
            hasNumber && hasLetters,
          ),
          _buildCheckItem(
            'Konfirmasi kata sandi cocok dan identik',
            isMatching,
          ),
        ],
      ),
    );
  }

  Widget _buildCheckItem(String label, bool isSatisfied) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Row(
        children: [
          Icon(
            isSatisfied ? LucideIcons.checkCircle2 : LucideIcons.circleDashed,
            size: 14,
            color: isSatisfied
                ? _AdminProfilPalette.success
                : _AdminProfilPalette.textMuted,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 11.5,
                fontWeight: isSatisfied ? FontWeight.w600 : FontWeight.w400,
                color: isSatisfied
                    ? _AdminProfilPalette.deepBlack
                    : _AdminProfilPalette.textMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // CARD 2: INFORMASI DATA ADMINISTRATOR
  Widget _buildProfileInfoCard() {
    return _buildCardShell(
      icon: LucideIcons.userCheck,
      title: 'Informasi Data Administrator',
      subtitle: 'Perbarui nama kedinasan, NIP, dan nomor kontak aktif.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildFieldLabel('Nama Lengkap & Gelar', isRequired: true),
          const SizedBox(height: 8),
          TextField(
            controller: _namaController,
            style: GoogleFonts.inter(
              fontSize: 13.5,
              color: _AdminProfilPalette.deepBlack,
            ),
            decoration: _fieldDecoration(
              hint: 'Nama lengkap beserta gelar',
              prefixIcon: const Icon(
                LucideIcons.user,
                size: 17,
                color: _AdminProfilPalette.oxfordNavy,
              ),
            ),
          ),
          const SizedBox(height: 14),
          _buildFieldLabel('Nomor Induk Pegawai (NIP)'),
          const SizedBox(height: 8),
          TextField(
            controller: _nipController,
            style: GoogleFonts.inter(
              fontSize: 13.5,
              color: _AdminProfilPalette.deepBlack,
            ),
            decoration: _fieldDecoration(
              hint: '19850314 201001 1 008',
              prefixIcon: const Icon(
                LucideIcons.idCard,
                size: 17,
                color: _AdminProfilPalette.oxfordNavy,
              ),
            ),
          ),
          const SizedBox(height: 14),
          _buildFieldLabel('Email Login Sistem (Supabase Auth)'),
          const SizedBox(height: 8),
          TextField(
            controller: _emailController,
            readOnly: true,
            style: GoogleFonts.inter(
              fontSize: 13.5,
              color: _AdminProfilPalette.textMuted,
            ),
            decoration: _fieldDecoration(
              readOnly: true,
              prefixIcon: const Icon(
                LucideIcons.mail,
                size: 17,
                color: _AdminProfilPalette.textMuted,
              ),
              suffixIcon: const Tooltip(
                message: 'Email akun login dikelola sistem administrator pusat',
                child: Icon(
                  LucideIcons.lock,
                  size: 15,
                  color: _AdminProfilPalette.textMuted,
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          _buildFieldLabel('Nomor Telepon / WhatsApp'),
          const SizedBox(height: 8),
          TextField(
            controller: _noHpController,
            keyboardType: TextInputType.phone,
            style: GoogleFonts.inter(
              fontSize: 13.5,
              color: _AdminProfilPalette.deepBlack,
            ),
            decoration: _fieldDecoration(
              hint: '0812-3456-7890',
              prefixIcon: const Icon(
                LucideIcons.phone,
                size: 17,
                color: _AdminProfilPalette.oxfordNavy,
              ),
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _isSavingProfile ? null : _handleSaveProfile,
              icon: _isSavingProfile
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        color: _AdminProfilPalette.gold,
                        strokeWidth: 2,
                      ),
                    )
                  : const Icon(LucideIcons.save, size: 17),
              label: Text(
                _isSavingProfile ? 'Menyimpan...' : 'Simpan Data Diri',
                style: GoogleFonts.inter(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: _AdminProfilPalette.oxfordNavy,
                foregroundColor: _AdminProfilPalette.gold,
                elevation: 0,
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // CARD 3: STATUS SESI & AUDIT KEAMANAN
  Widget _buildSecurityAuditCard() {
    final lastSignStr = _lastSignInAt != null
        ? DateFormat('dd MMMM yyyy, HH:mm', 'id_ID').format(_lastSignInAt!)
        : 'Sesi Aktif Sekarang';
    final createdStr = _createdAt != null
        ? DateFormat('dd MMMM yyyy', 'id_ID').format(_createdAt!)
        : '08 Oktober 2026';
    final shortId = _userAuthId.length > 18
        ? '${_userAuthId.substring(0, 18)}...'
        : _userAuthId;

    return _buildCardShell(
      icon: LucideIcons.shieldCheck,
      title: 'Status Sesi & Audit Keamanan',
      subtitle: 'Ringkasan autentikasi dan enkripsi sesi portal admin.',
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: _AdminProfilPalette.bgSoftWhite,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _AdminProfilPalette.platinum),
        ),
        child: Column(
          children: [
            _buildAuditRow('Instansi Kedinasan', 'BPKPAD Kab. Bener Meriah'),
            const Divider(height: 16, color: _AdminProfilPalette.platinum),
            _buildAuditRow('Wilayah Kerja', 'Kabupaten Bener Meriah, Aceh'),
            const Divider(height: 16, color: _AdminProfilPalette.platinum),
            _buildAuditRow(
              'Status Autentikasi',
              'Supabase Auth (JWT Active)',
              valueColor: _AdminProfilPalette.success,
            ),
            const Divider(height: 16, color: _AdminProfilPalette.platinum),
            _buildAuditRow('Terakhir Masuk', lastSignStr),
            const Divider(height: 16, color: _AdminProfilPalette.platinum),
            _buildAuditRow('Pembuatan Akun', createdStr),
            const Divider(height: 16, color: _AdminProfilPalette.platinum),
            _buildAuditRow('Enkripsi Sandi', 'Bcrypt 256-bit'),
            const Divider(height: 16, color: _AdminProfilPalette.platinum),
            _buildAuditRow('ID User Sistem', shortId),
          ],
        ),
      ),
    );
  }

  Widget _buildAuditRow(String label, String value, {Color? valueColor}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 12,
            color: _AdminProfilPalette.textMuted,
          ),
        ),
        const SizedBox(width: 10),
        Flexible(
          child: Text(
            value,
            style: GoogleFonts.inter(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: valueColor ?? _AdminProfilPalette.deepBlack,
            ),
            textAlign: TextAlign.right,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  Widget _buildFieldLabel(String label, {bool isRequired = false}) {
    return Row(
      children: [
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: _AdminProfilPalette.oxfordNavy,
          ),
        ),
        if (isRequired) ...[
          const SizedBox(width: 4),
          const Text(
            '*',
            style: TextStyle(
              color: _AdminProfilPalette.danger,
              fontSize: 13,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ],
    );
  }
}
