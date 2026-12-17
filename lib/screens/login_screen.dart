import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:pbb_mobile/screens/cetak_esppt_screen.dart';
import 'package:pbb_mobile/services/esppt_offline_cache_service.dart';
import 'package:pbb_mobile/widgets/app_logo.dart';

/// Palet "Black and Gold Elegance" selaras dengan DashboardScreen
/// (latar soft off-white, tanpa #FFFFFF murni).
class _AuthPalette {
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

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();

  final _emailOrPhoneController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _obscurePassword = true;
  bool _rememberMe = false;
  bool _isLoading = false;
  EspptOfflineCacheSnapshot? _offlineEspptCache;

  late final AnimationController _animController;
  late final Animation<double> _fadeAnim;
  late final Animation<Offset> _slideAnim;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      duration: const Duration(milliseconds: 480),
      vsync: this,
    );
    _fadeAnim = CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOut,
    );
    _slideAnim = Tween<Offset>(
      begin: const Offset(0, 0.06),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeOutCubic),
    );
    _animController.forward();
    _loadOfflineEspptCache();
  }

  Future<void> _loadOfflineEspptCache() async {
    final snapshot = await EspptOfflineCacheService.instance.loadCache();
    if (!mounted) return;
    setState(() => _offlineEspptCache = snapshot);
  }

  @override
  void dispose() {
    _emailOrPhoneController.dispose();
    _passwordController.dispose();
    _animController.dispose();
    super.dispose();
  }

  Future<void> _submitLogin() async {
    if (!_formKey.currentState!.validate()) return;

    final email = _emailOrPhoneController.text.trim();
    final password = _passwordController.text;

    if (email.isEmpty || password.isEmpty) {
      _showSnackBar('Email dan Kata Sandi tidak boleh kosong', isError: true);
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
        if (!mounted) return;
        setState(() => _isLoading = false);

        _showSnackBar('Login berhasil! Selamat datang kembali.');
        Navigator.pushReplacementNamed(context, '/dashboard');
      }
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      _showSnackBar('Gagal masuk: ${e.message}', isError: true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      _showSnackBar('Terjadi kesalahan: $e', isError: true);
    }
  }

  void _showForgotPasswordDialog() {
    final resetEmailCtrl =
        TextEditingController(text: _emailOrPhoneController.text.trim());

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _AuthPalette.cardSurface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: _AuthPalette.oxfordNavy,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                LucideIcons.keyRound,
                size: 16,
                color: _AuthPalette.gold,
              ),
            ),
            const SizedBox(width: 10),
            Text(
              'Reset Kata Sandi',
              style: GoogleFonts.inter(
                fontSize: 15.5,
                fontWeight: FontWeight.w700,
                color: _AuthPalette.deepBlack,
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Masukkan email akun Anda untuk menerima tautan pengaturan ulang kata sandi.',
              style: GoogleFonts.inter(
                fontSize: 12.5,
                color: _AuthPalette.textMuted,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: resetEmailCtrl,
              keyboardType: TextInputType.emailAddress,
              style: GoogleFonts.inter(
                fontSize: 13,
                color: _AuthPalette.deepBlack,
              ),
              decoration: _inputDecoration(
                hint: 'nama@email.com',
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
                color: _AuthPalette.textMuted,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              final email = resetEmailCtrl.text.trim();
              if (email.isEmpty || !email.contains('@')) {
                _showSnackBar('Masukkan alamat email yang valid',
                    isError: true);
                return;
              }
              Navigator.pop(ctx);
              try {
                await Supabase.instance.client.auth.resetPasswordForEmail(email);
                _showSnackBar(
                  'Tautan reset kata sandi telah dikirim ke $email',
                );
              } catch (e) {
                _showSnackBar('Gagal mengirim reset: $e', isError: true);
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: _AuthPalette.gold,
              foregroundColor: _AuthPalette.deepBlack,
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
              color: isError ? _AuthPalette.textOnDark : _AuthPalette.gold,
              size: 18,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: GoogleFonts.inter(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                  color: _AuthPalette.textOnDark,
                ),
              ),
            ),
          ],
        ),
        backgroundColor:
            isError ? _AuthPalette.danger : _AuthPalette.oxfordNavy,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
        duration: const Duration(seconds: 3),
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
        fontSize: 13,
        color: _AuthPalette.textMuted,
      ),
      prefixIcon: Icon(icon, size: 18, color: _AuthPalette.oxfordNavy),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: _AuthPalette.tileSoft,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(color: _AuthPalette.platinum),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(
          color: _AuthPalette.oxfordNavy,
          width: 1.5,
        ),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(color: _AuthPalette.danger),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(color: _AuthPalette.danger, width: 1.5),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _AuthPalette.bgSoftWhite,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: FadeTransition(
                opacity: _fadeAnim,
                child: SlideTransition(
                  position: _slideAnim,
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // ── 1. Compact Dark Brand Banner (Selaras Dashboard) ──
                        _buildBrandHero(),
                        const SizedBox(height: 22),

                        // ── 2. Clean Single Login Card ──
                        Container(
                          padding: const EdgeInsets.all(22),
                          decoration: BoxDecoration(
                            color: _AuthPalette.cardSurface,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: _AuthPalette.platinum),
                            boxShadow: [
                              BoxShadow(
                                color: _AuthPalette.deepBlack
                                    .withValues(alpha: 0.035),
                                blurRadius: 14,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Masuk Akun',
                                style: GoogleFonts.inter(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                  color: _AuthPalette.deepBlack,
                                  letterSpacing: -0.3,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Gunakan email terdaftar untuk mengakses layanan PBB.',
                                style: GoogleFonts.inter(
                                  fontSize: 12.5,
                                  color: _AuthPalette.textMuted,
                                ),
                              ),
                              const SizedBox(height: 22),

                              // Email Field
                              _buildLabel('Email'),
                              const SizedBox(height: 7),
                              TextFormField(
                                controller: _emailOrPhoneController,
                                keyboardType: TextInputType.emailAddress,
                                textInputAction: TextInputAction.next,
                                style: GoogleFonts.inter(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w500,
                                  color: _AuthPalette.deepBlack,
                                ),
                                decoration: _inputDecoration(
                                  hint: 'nama@email.com',
                                  icon: LucideIcons.mail,
                                ),
                                validator: (value) {
                                  if (value == null || value.trim().isEmpty) {
                                    return 'Email wajib diisi';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 16),

                              // Password Field
                              _buildLabel('Kata Sandi'),
                              const SizedBox(height: 7),
                              TextFormField(
                                controller: _passwordController,
                                obscureText: _obscurePassword,
                                textInputAction: TextInputAction.done,
                                onFieldSubmitted: (_) {
                                  if (!_isLoading) _submitLogin();
                                },
                                style: GoogleFonts.inter(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w500,
                                  color: _AuthPalette.deepBlack,
                                ),
                                decoration: _inputDecoration(
                                  hint: 'Masukkan kata sandi',
                                  icon: LucideIcons.lock,
                                  suffixIcon: IconButton(
                                    onPressed: () => setState(
                                      () =>
                                          _obscurePassword = !_obscurePassword,
                                    ),
                                    icon: Icon(
                                      _obscurePassword
                                          ? LucideIcons.eye
                                          : LucideIcons.eyeOff,
                                      size: 18,
                                      color: _AuthPalette.textMuted,
                                    ),
                                  ),
                                ),
                                validator: (value) {
                                  if (value == null || value.isEmpty) {
                                    return 'Kata sandi wajib diisi';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 14),

                              // Remember Me + Forgot Password (1 baris rapi)
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  GestureDetector(
                                    onTap: () => setState(
                                      () => _rememberMe = !_rememberMe,
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        AnimatedContainer(
                                          duration:
                                              const Duration(milliseconds: 180),
                                          width: 19,
                                          height: 19,
                                          decoration: BoxDecoration(
                                            color: _rememberMe
                                                ? _AuthPalette.oxfordNavy
                                                : _AuthPalette.tileSoft,
                                            borderRadius:
                                                BorderRadius.circular(5),
                                            border: Border.all(
                                              color: _rememberMe
                                                  ? _AuthPalette.oxfordNavy
                                                  : _AuthPalette.platinum,
                                              width: 1.5,
                                            ),
                                          ),
                                          child: _rememberMe
                                              ? const Icon(
                                                  LucideIcons.check,
                                                  size: 13,
                                                  color: _AuthPalette.gold,
                                                )
                                              : null,
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          'Ingat saya',
                                          style: GoogleFonts.inter(
                                            fontSize: 12.5,
                                            color: _AuthPalette.textMuted,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  GestureDetector(
                                    onTap: _showForgotPasswordDialog,
                                    child: Text(
                                      'Lupa sandi?',
                                      style: GoogleFonts.inter(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w700,
                                        color: _AuthPalette.oxfordNavy,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 22),

                              // Primary Login Button (Gold)
                              SizedBox(
                                width: double.infinity,
                                height: 50,
                                child: ElevatedButton(
                                  onPressed: _isLoading ? null : _submitLogin,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: _AuthPalette.gold,
                                    foregroundColor: _AuthPalette.deepBlack,
                                    disabledBackgroundColor: _AuthPalette.gold
                                        .withValues(alpha: 0.6),
                                    elevation: 0,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                  ),
                                  child: _isLoading
                                      ? const SizedBox(
                                          width: 22,
                                          height: 22,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2.5,
                                            color: _AuthPalette.deepBlack,
                                          ),
                                        )
                                      : Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            Text(
                                              'Masuk Akun',
                                              style: GoogleFonts.inter(
                                                fontSize: 14.5,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            const Icon(
                                              LucideIcons.arrowRight,
                                              size: 18,
                                            ),
                                          ],
                                        ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 22),

                        // ── 3. Register Link ──
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              'Belum punya akun PBB? ',
                              style: GoogleFonts.inter(
                                fontSize: 13,
                                color: _AuthPalette.textMuted,
                              ),
                            ),
                            GestureDetector(
                              onTap: () =>
                                  Navigator.pushNamed(context, '/daftar'),
                              child: Text(
                                'Daftar Sekarang',
                                style: GoogleFonts.inter(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: _AuthPalette.goldDark,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),

                        // ── 3b. Akses Cetak e-SPPT Offline (Khusus User & Terbatas Cetak e-SPPT) ──
                        if (_offlineEspptCache != null) ...[
                          _buildOfflineEspptCard(_offlineEspptCache!),
                          const SizedBox(height: 18),
                        ],

                        // ── 4. Subtle Footer Caption ──
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              LucideIcons.shieldCheck,
                              size: 14,
                              color: _AuthPalette.textMuted,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'Layanan Resmi BPKPAD Kab. Bener Meriah',
                              style: GoogleFonts.inter(
                                fontSize: 11,
                                color: _AuthPalette.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBrandHero() {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            _AuthPalette.oxfordNavy,
            _AuthPalette.deepBlack,
          ],
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: _AuthPalette.deepBlack.withValues(alpha: 0.14),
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
              right: -26,
              top: -26,
              child: Container(
                width: 115,
                height: 115,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _AuthPalette.gold.withValues(alpha: 0.14),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  Container(
                    width: 50,
                    height: 50,
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      color: _AuthPalette.cardSurface,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: LogoBenerMeriah(
                      width: 40,
                      height: 40,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'PBB MOBILE • BENER MERIAH',
                          style: GoogleFonts.inter(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                            color: _AuthPalette.gold,
                            letterSpacing: 0.8,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Selamat Datang',
                          style: GoogleFonts.inter(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: _AuthPalette.textOnDark,
                            letterSpacing: -0.3,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Kelola tagihan, bayar online & cetak e-SPPT.',
                          style: GoogleFonts.inter(
                            fontSize: 11.5,
                            color: _AuthPalette.textOnDarkMuted,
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

  Widget _buildOfflineEspptCard(EspptOfflineCacheSnapshot cache) {
    return InkWell(
      onTap: () async {
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => const CetakEspptScreen(offlineOnly: true),
          ),
        );
        _loadOfflineEspptCache();
      },
      borderRadius: BorderRadius.circular(18),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: _AuthPalette.cardSurface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: _AuthPalette.gold.withValues(alpha: 0.65),
            width: 1.2,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: _AuthPalette.oxfordNavy,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                LucideIcons.printer,
                size: 18,
                color: _AuthPalette.gold,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          'Cetak e-SPPT Offline',
                          style: GoogleFonts.inter(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: _AuthPalette.deepBlack,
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
                          color: _AuthPalette.oxfordNavy,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          '${cache.count} Objek',
                          style: GoogleFonts.inter(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: _AuthPalette.gold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Akses cache lokal tanpa internet • Khusus cetak e-SPPT',
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      color: _AuthPalette.textMuted,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            const Icon(
              LucideIcons.chevronRight,
              size: 18,
              color: _AuthPalette.oxfordNavy,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Text(
      text,
      style: GoogleFonts.inter(
        fontSize: 12.5,
        fontWeight: FontWeight.w600,
        color: _AuthPalette.oxfordNavy,
      ),
    );
  }
}
