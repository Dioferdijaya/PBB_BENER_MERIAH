import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pbb_mobile/screens/admin_dashboard_screen.dart';
import 'package:pbb_mobile/widgets/app_logo.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _AdminLoginPalette {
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
  static const Color danger = Color(0xFFB91C1C);
}

class AdminLoginScreen extends StatefulWidget {
  const AdminLoginScreen({super.key});

  @override
  State<AdminLoginScreen> createState() => _AdminLoginScreenState();
}

class _AdminLoginScreenState extends State<AdminLoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _obscurePassword = true;
  bool _isLoading = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    if (!_formKey.currentState!.validate()) return;

    final email = _emailController.text.trim();
    final password = _passwordController.text;

    if (email.isEmpty || password.isEmpty) {
      _showSnackBar('Email dan Kata Sandi tidak boleh kosong.', isError: true);
      return;
    }

    setState(() => _isLoading = true);

    try {
      final authResponse =
          await Supabase.instance.client.auth.signInWithPassword(
        email: email,
        password: password,
      );

      final user = authResponse.user;
      if (user != null) {
        final userData = await Supabase.instance.client
            .from('users')
            .select('role, nama_lengkap')
            .or('auth_id.eq.${user.id},id.eq.${user.id}')
            .maybeSingle();

        final role = userData?['role']?.toString().toLowerCase();
        if (role == 'admin' || role == 'super_admin') {
          if (!mounted) return;
          setState(() => _isLoading = false);

          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const AdminDashboardScreen()),
          );
        } else {
          await Supabase.instance.client.auth.signOut();
          if (!mounted) return;
          setState(() => _isLoading = false);
          _showSnackBar(
            'Akses Ditolak. Akun Anda bukan akun Administrator.',
            isError: true,
          );
        }
      }
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      _showSnackBar('Kredensial salah: ${e.message}', isError: true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      _showSnackBar('Terjadi kesalahan sistem: $e', isError: true);
    }
  }

  void _showForgotPasswordDialog() {
    final resetEmailCtrl = TextEditingController(
      text: _emailController.text.trim(),
    );

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _AdminLoginPalette.cardSurface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: _AdminLoginPalette.oxfordNavy,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                LucideIcons.keyRound,
                size: 16,
                color: _AdminLoginPalette.gold,
              ),
            ),
            const SizedBox(width: 10),
            Text(
              'Reset Sandi Admin',
              style: GoogleFonts.inter(
                fontSize: 15.5,
                fontWeight: FontWeight.w700,
                color: _AdminLoginPalette.deepBlack,
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Masukkan email kedinasan Anda untuk menerima tautan pengaturan ulang kata sandi.',
              style: GoogleFonts.inter(
                fontSize: 12.5,
                color: _AdminLoginPalette.textMuted,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: resetEmailCtrl,
              keyboardType: TextInputType.emailAddress,
              style: GoogleFonts.inter(
                fontSize: 13,
                color: _AdminLoginPalette.deepBlack,
              ),
              decoration: _inputDecoration(
                hint: 'admin@bpkpad.bener-meriah.go.id',
                icon: LucideIcons.mail,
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
                color: _AdminLoginPalette.textMuted,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              final email = resetEmailCtrl.text.trim();
              if (email.isEmpty || !email.contains('@')) {
                _showSnackBar(
                  'Masukkan alamat email kedinasan yang valid.',
                  isError: true,
                );
                return;
              }
              Navigator.pop(ctx);
              try {
                await Supabase.instance.client.auth.resetPasswordForEmail(
                  email,
                );
                _showSnackBar('Tautan reset kata sandi dikirim ke $email.');
              } catch (e) {
                _showSnackBar('Gagal mengirim reset: $e', isError: true);
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: _AdminLoginPalette.gold,
              foregroundColor: _AdminLoginPalette.deepBlack,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: Text(
              'Kirim Tautan',
              style: GoogleFonts.inter(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    ).whenComplete(() {
      Future<void>.delayed(
        const Duration(milliseconds: 500),
        resetEmailCtrl.dispose,
      );
    });
  }

  void _showSnackBar(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              isError ? LucideIcons.alertTriangle : LucideIcons.checkCircle2,
              color: isError
                  ? _AdminLoginPalette.textOnDark
                  : _AdminLoginPalette.gold,
              size: 18,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: GoogleFonts.inter(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                  color: _AdminLoginPalette.textOnDark,
                ),
              ),
            ),
          ],
        ),
        backgroundColor: isError
            ? _AdminLoginPalette.danger
            : _AdminLoginPalette.oxfordNavy,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  InputDecoration _inputDecoration({
    required String hint,
    required IconData icon,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: GoogleFonts.inter(
        fontSize: 13.5,
        color: _AdminLoginPalette.textMuted,
      ),
      prefixIcon: Icon(icon, size: 18, color: _AdminLoginPalette.oxfordNavy),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: _AdminLoginPalette.tileSoft,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _AdminLoginPalette.platinum),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(
          color: _AdminLoginPalette.oxfordNavy,
          width: 1.5,
        ),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _AdminLoginPalette.danger),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(
          color: _AdminLoginPalette.danger,
          width: 1.5,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _AdminLoginPalette.bgSoftWhite,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isDesktopSplit = constraints.maxWidth >= 860;

          if (isDesktopSplit) {
            return Row(
              children: [
                Expanded(flex: 5, child: _buildLeftBrandingPanel()),
                Expanded(flex: 4, child: _buildRightLoginPanel()),
              ],
            );
          }

          return SafeArea(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.all(20),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: Column(
                    children: [
                      _buildCompactMobileHeader(),
                      const SizedBox(height: 18),
                      _buildLoginFormCard(),
                      const SizedBox(height: 16),
                      _buildFooterLinks(),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  // KIRI: Panel Branding Desktop (Black & Gold Elegance)
  Widget _buildLeftBrandingPanel() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [
            _AdminLoginPalette.oxfordNavy,
            Color(0xFF0A1324),
            _AdminLoginPalette.deepBlack,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Stack(
        children: [
          // Subtle Gold Decorative Glow
          Positioned(
            top: -120,
            right: -100,
            child: Container(
              width: 340,
              height: 340,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    _AdminLoginPalette.gold.withValues(alpha: 0.14),
                    _AdminLoginPalette.gold.withValues(alpha: 0.0),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            bottom: -140,
            left: -80,
            child: Container(
              width: 320,
              height: 320,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    _AdminLoginPalette.gold.withValues(alpha: 0.09),
                    _AdminLoginPalette.gold.withValues(alpha: 0.0),
                  ],
                ),
              ),
            ),
          ),

          // Main Branding Content
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 56, vertical: 48),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Agency Brand
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(5),
                      decoration: BoxDecoration(
                        color: _AdminLoginPalette.cardSurface,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: LogoBenerMeriah(
                        width: 44,
                        height: 44,
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'BPKPAD',
                          style: GoogleFonts.inter(
                            color: _AdminLoginPalette.textOnDark,
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.4,
                          ),
                        ),
                        Text(
                          'Kabupaten Bener Meriah',
                          style: GoogleFonts.inter(
                            color: _AdminLoginPalette.textOnDarkMuted,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),

                const Spacer(),

                // Gold Pill Badge
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: _AdminLoginPalette.gold.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: _AdminLoginPalette.gold.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        LucideIcons.shieldCheck,
                        size: 14,
                        color: _AdminLoginPalette.gold,
                      ),
                      const SizedBox(width: 7),
                      Text(
                        'PORTAL ADMINISTRATOR RESMI',
                        style: GoogleFonts.inter(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          color: _AdminLoginPalette.gold,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),

                // Headline
                RichText(
                  text: TextSpan(
                    style: GoogleFonts.inter(
                      color: _AdminLoginPalette.textOnDark,
                      fontSize: 40,
                      fontWeight: FontWeight.w800,
                      height: 1.18,
                      letterSpacing: -0.8,
                    ),
                    children: const [
                      TextSpan(text: 'Sistem Informasi\nPengelolaan '),
                      TextSpan(
                        text: 'PBB-P2\n',
                        style: TextStyle(color: _AdminLoginPalette.gold),
                      ),
                      TextSpan(text: 'Terintegrasi'),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 460),
                  child: Text(
                    'Portal kedinasan bagi petugas kasir loket, verifikator mutasi, dan pengelola PAD BPKPAD untuk melayani wajib pajak secara digital, transparan, dan akurat.',
                    style: GoogleFonts.inter(
                      color: _AdminLoginPalette.textOnDarkMuted,
                      fontSize: 14.5,
                      height: 1.6,
                    ),
                  ),
                ),
                const SizedBox(height: 28),

                // Clean Minimal Feature Pills
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    _buildBrandFeaturePill(
                      LucideIcons.wallet,
                      'Kasir & Rekap PAD',
                    ),
                    _buildBrandFeaturePill(
                      LucideIcons.arrowLeftRight,
                      'Verifikasi Mutasi',
                    ),
                    _buildBrandFeaturePill(
                      LucideIcons.printer,
                      'Penerbitan E-SPPT',
                    ),
                  ],
                ),

                const Spacer(),

                Text(
                  'Pemerintah Kabupaten Bener Meriah • Provinsi Aceh',
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    color: _AdminLoginPalette.textOnDarkMuted.withValues(
                      alpha: 0.75,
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

  Widget _buildBrandFeaturePill(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
      decoration: BoxDecoration(
        color: _AdminLoginPalette.textOnDark.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: _AdminLoginPalette.gold.withValues(alpha: 0.25),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: _AdminLoginPalette.gold),
          const SizedBox(width: 8),
          Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: _AdminLoginPalette.textOnDark,
            ),
          ),
        ],
      ),
    );
  }

  // KANAN: Panel Form Login Desktop (Soft Off-White + Clean Single Card)
  Widget _buildRightLoginPanel() {
    return Container(
      color: _AdminLoginPalette.bgSoftWhite,
      padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 32),
      child: Center(
        child: SingleChildScrollView(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildLoginFormCard(),
                const SizedBox(height: 20),
                _buildFooterLinks(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCompactMobileHeader() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            _AdminLoginPalette.oxfordNavy,
            Color(0xFF0A1324),
            _AdminLoginPalette.deepBlack,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: _AdminLoginPalette.gold.withValues(alpha: 0.35),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: _AdminLoginPalette.cardSurface,
              borderRadius: BorderRadius.circular(12),
            ),
            child: LogoBenerMeriah(
              width: 40,
              height: 40,
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'PORTAL ADMIN PBB-P2',
                  style: GoogleFonts.inter(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: _AdminLoginPalette.gold,
                    letterSpacing: 0.7,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'BPKPAD Bener Meriah',
                  style: GoogleFonts.inter(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: _AdminLoginPalette.textOnDark,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoginFormCard() {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: _AdminLoginPalette.cardSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _AdminLoginPalette.platinum),
        boxShadow: [
          BoxShadow(
            color: _AdminLoginPalette.deepBlack.withValues(alpha: 0.04),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: _AdminLoginPalette.oxfordNavy,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'ADMIN PORTAL',
                style: GoogleFonts.inter(
                  color: _AdminLoginPalette.gold,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.7,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Selamat Datang',
              style: GoogleFonts.inter(
                fontSize: 26,
                fontWeight: FontWeight.w800,
                color: _AdminLoginPalette.deepBlack,
                letterSpacing: -0.4,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Silakan masuk menggunakan kredensial kedinasan Anda.',
              style: GoogleFonts.inter(
                fontSize: 13,
                color: _AdminLoginPalette.textMuted,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 26),

            // Email / NIP
            Text(
              'Email Kedinasan / NIP',
              style: GoogleFonts.inter(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: _AdminLoginPalette.oxfordNavy,
              ),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              style: GoogleFonts.inter(
                fontSize: 13.5,
                color: _AdminLoginPalette.deepBlack,
              ),
              decoration: _inputDecoration(
                hint: 'Masukkan email kedinasan',
                icon: LucideIcons.user,
              ),
              validator: (v) =>
                  v == null || v.trim().isEmpty ? 'Email wajib diisi' : null,
            ),
            const SizedBox(height: 18),

            // Kata Sandi
            Text(
              'Kata Sandi',
              style: GoogleFonts.inter(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: _AdminLoginPalette.oxfordNavy,
              ),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _passwordController,
              obscureText: _obscurePassword,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _handleLogin(),
              style: GoogleFonts.inter(
                fontSize: 13.5,
                color: _AdminLoginPalette.deepBlack,
              ),
              decoration: _inputDecoration(
                hint: 'Masukkan kata sandi',
                icon: LucideIcons.lock,
                suffixIcon: IconButton(
                  icon: Icon(
                    _obscurePassword ? LucideIcons.eyeOff : LucideIcons.eye,
                    size: 18,
                    color: _AdminLoginPalette.textMuted,
                  ),
                  onPressed: () =>
                      setState(() => _obscurePassword = !_obscurePassword),
                ),
              ),
              validator: (v) =>
                  v == null || v.isEmpty ? 'Kata sandi wajib diisi' : null,
            ),
            const SizedBox(height: 10),

            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: _showForgotPasswordDialog,
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 4,
                  ),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text(
                  'Lupa Kata Sandi?',
                  style: GoogleFonts.inter(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: _AdminLoginPalette.goldDark,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 22),

            // Tombol Login Emas
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton.icon(
                onPressed: _isLoading ? null : _handleLogin,
                icon: _isLoading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          color: _AdminLoginPalette.deepBlack,
                          strokeWidth: 2.2,
                        ),
                      )
                    : const Icon(LucideIcons.shieldCheck, size: 18),
                label: Text(
                  _isLoading ? 'Memverifikasi...' : 'Masuk ke Sistem',
                  style: GoogleFonts.inter(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _AdminLoginPalette.gold,
                  foregroundColor: _AdminLoginPalette.deepBlack,
                  disabledBackgroundColor:
                      _AdminLoginPalette.gold.withValues(alpha: 0.55),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFooterLinks() {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'Bukan petugas? ',
              style: GoogleFonts.inter(
                fontSize: 12.5,
                color: _AdminLoginPalette.textMuted,
              ),
            ),
            GestureDetector(
              onTap: () => Navigator.pushReplacementNamed(context, '/login'),
              child: Text(
                'Masuk sebagai Wajib Pajak',
                style: GoogleFonts.inter(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: _AdminLoginPalette.oxfordNavy,
                  decoration: TextDecoration.underline,
                ),
              ),
            ),
          ],
        ),
        if (kIsWeb) ...[
          const SizedBox(height: 8),
          GestureDetector(
            onTap: () => Navigator.pushReplacementNamed(context, '/'),
            child: Text(
              'Kembali ke Halaman Utama',
              style: GoogleFonts.inter(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: _AdminLoginPalette.textMuted,
                decoration: TextDecoration.underline,
              ),
            ),
          ),
        ],
        const SizedBox(height: 12),
        Text(
          '© 2026 BPKPAD Kabupaten Bener Meriah • Versi 1.0.0',
          textAlign: TextAlign.center,
          style: GoogleFonts.inter(
            color: _AdminLoginPalette.textMuted,
            fontSize: 11.5,
          ),
        ),
      ],
    );
  }
}
