import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Palet "Black and Gold Elegance" selaras dengan DashboardScreen
/// (latar soft off-white, tanpa #FFFFFF murni).
class _DaftarPalette {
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
  static const Color success = Color(0xFF15803D);
  static const Color danger = Color(0xFFB91C1C);
}

class DaftarScreen extends StatefulWidget {
  const DaftarScreen({super.key});

  @override
  State<DaftarScreen> createState() => _DaftarScreenState();
}

class _DaftarScreenState extends State<DaftarScreen> {
  final _step1FormKey = GlobalKey<FormState>();
  final _step2FormKey = GlobalKey<FormState>();
  final _scrollController = ScrollController();

  // 0 = Identitas & Domisili, 1 = Kontak & Keamanan
  int _currentStep = 0;

  // Controllers
  final _namaController = TextEditingController();
  final _nikController = TextEditingController();
  final _alamatController = TextEditingController();
  final _noHpController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  String? _selectedKecamatan;
  String? _selectedDesa;

  // Data dari Supabase
  List<Map<String, dynamic>> _kecamatanList = [];
  List<Map<String, dynamic>> _desaList = [];
  bool _isLoadingKecamatan = true;
  bool _isLoadingDesa = false;

  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _agreeTerms = false;
  bool _isLoading = false;
  int _nikLength = 0;

  @override
  void initState() {
    super.initState();
    _loadKecamatan();
    _nikController.addListener(() {
      if (mounted) {
        setState(() => _nikLength = _nikController.text.length);
      }
    });
  }

  Future<void> _loadKecamatan() async {
    try {
      final response = await Supabase.instance.client
          .from('kecamatan')
          .select('id, nama')
          .order('nama');
      if (mounted) {
        setState(() {
          _kecamatanList = List<Map<String, dynamic>>.from(response);
          _isLoadingKecamatan = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _isLoadingKecamatan = false);
      }
    }
  }

  Future<void> _loadDesa(String kecamatanId) async {
    setState(() => _isLoadingDesa = true);
    try {
      final response = await Supabase.instance.client
          .from('desa')
          .select('id, nama')
          .eq('kecamatan_id', kecamatanId)
          .order('nama');
      if (mounted) {
        setState(() {
          _desaList = List<Map<String, dynamic>>.from(response);
          _isLoadingDesa = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _isLoadingDesa = false);
      }
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _namaController.dispose();
    _nikController.dispose();
    _alamatController.dispose();
    _noHpController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Color get _nikCounterColor {
    if (_nikLength == 16) return _DaftarPalette.success;
    if (_nikLength > 0) return _DaftarPalette.goldDark;
    return _DaftarPalette.textMuted;
  }

  void _goToStep2() {
    if (!_step1FormKey.currentState!.validate()) return;
    setState(() => _currentStep = 1);
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOut,
      );
    }
  }

  void _handleBack() {
    if (_currentStep == 1) {
      setState(() => _currentStep = 0);
    } else if (Navigator.canPop(context)) {
      Navigator.pop(context);
    } else {
      Navigator.pushReplacementNamed(context, '/login');
    }
  }

  Future<void> _submitForm() async {
    if (!_step2FormKey.currentState!.validate()) return;
    if (!_agreeTerms) {
      _showSnackBar('Harap setujui Syarat & Ketentuan terlebih dahulu',
          isError: true);
      return;
    }

    setState(() => _isLoading = true);

    try {
      final authResponse = await Supabase.instance.client.auth.signUp(
        email: _emailController.text.trim(),
        password: _passwordController.text,
        data: {
          'full_name': _namaController.text.trim(),
        },
      );

      final user = authResponse.user;
      if (user != null) {
        await Supabase.instance.client.from('users').insert({
          'id': user.id,
          'auth_id': user.id,
          'email': _emailController.text.trim(),
          'nama_lengkap': _namaController.text.trim(),
          'nik': _nikController.text.trim(),
          'kecamatan_id': _selectedKecamatan,
          'desa_id': _selectedDesa,
          'alamat_lengkap': _alamatController.text.trim(),
          'no_hp': _noHpController.text.trim(),
          'role': 'user',
        });
      }

      if (!mounted) return;
      setState(() => _isLoading = false);

      _showSnackBar('Pendaftaran berhasil! Silakan masuk dengan akun Anda.');

      Future.delayed(const Duration(seconds: 2), () {
        if (mounted) {
          Navigator.pushReplacementNamed(context, '/login');
        }
      });
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      _showSnackBar('Gagal mendaftar: ${e.message}', isError: true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      debugPrint('Error register: $e');
      _showSnackBar('Gagal mendaftar: $e', isError: true);
    }
  }

  void _showSnackBar(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              isError ? LucideIcons.alertTriangle : LucideIcons.checkCircle2,
              color:
                  isError ? _DaftarPalette.textOnDark : _DaftarPalette.gold,
              size: 18,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: GoogleFonts.inter(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                  color: _DaftarPalette.textOnDark,
                ),
              ),
            ),
          ],
        ),
        backgroundColor:
            isError ? _DaftarPalette.danger : _DaftarPalette.oxfordNavy,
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
    String? helperText,
  }) {
    return InputDecoration(
      hintText: hint,
      helperText: helperText,
      helperStyle: GoogleFonts.inter(
        fontSize: 11,
        color: _DaftarPalette.textMuted,
      ),
      hintStyle: GoogleFonts.inter(
        fontSize: 13,
        color: _DaftarPalette.textMuted,
      ),
      prefixIcon: Icon(icon, size: 18, color: _DaftarPalette.oxfordNavy),
      suffixIcon: suffixIcon,
      counterText: '',
      filled: true,
      fillColor: _DaftarPalette.tileSoft,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(color: _DaftarPalette.platinum),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(
          color: _DaftarPalette.oxfordNavy,
          width: 1.5,
        ),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(color: _DaftarPalette.danger),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(color: _DaftarPalette.danger, width: 1.5),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _DaftarPalette.bgSoftWhite,
      body: SafeArea(
        child: Column(
          children: [
            _buildTopHeader(),
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  controller: _scrollController,
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 440),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildStepIndicator(),
                        const SizedBox(height: 18),

                        // Single Clean Card (Tidak menumpuk)
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: _DaftarPalette.cardSurface,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: _DaftarPalette.platinum),
                            boxShadow: [
                              BoxShadow(
                                color: _DaftarPalette.deepBlack
                                    .withValues(alpha: 0.035),
                                blurRadius: 14,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 220),
                            child: _currentStep == 0
                                ? _buildStep1IdentitasDomisili()
                                : _buildStep2KontakKeamanan(),
                          ),
                        ),
                        const SizedBox(height: 20),

                        // Login link
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              'Sudah punya akun PBB? ',
                              style: GoogleFonts.inter(
                                fontSize: 13,
                                color: _DaftarPalette.textMuted,
                              ),
                            ),
                            GestureDetector(
                              onTap: () => Navigator.pushReplacementNamed(
                                context,
                                '/login',
                              ),
                              child: Text(
                                'Masuk di sini',
                                style: GoogleFonts.inter(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: _DaftarPalette.goldDark,
                                ),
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
          ],
        ),
      ),
    );
  }

  // ══════════════════════════════════════════
  // ── 1. Top Minimal Header ──
  // ══════════════════════════════════════════
  Widget _buildTopHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
      child: Row(
        children: [
          GestureDetector(
            onTap: _handleBack,
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: _DaftarPalette.cardSurface,
                shape: BoxShape.circle,
                border: Border.all(color: _DaftarPalette.platinum),
              ),
              child: const Icon(
                LucideIcons.arrowLeft,
                size: 18,
                color: _DaftarPalette.oxfordNavy,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Daftar Akun Baru',
                  style: GoogleFonts.inter(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: _DaftarPalette.deepBlack,
                    letterSpacing: -0.3,
                  ),
                ),
                Text(
                  'PBB-P2 Digital • Kab. Bener Meriah',
                  style: GoogleFonts.inter(
                    fontSize: 11.5,
                    color: _DaftarPalette.textMuted,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: _DaftarPalette.oxfordNavy,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              'Langkah ${_currentStep + 1}/2',
              style: GoogleFonts.inter(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: _DaftarPalette.gold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════
  // ── 2. Compact 2-Step Progress Indicator ──
  // ══════════════════════════════════════════
  Widget _buildStepIndicator() {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                height: 4,
                decoration: BoxDecoration(
                  color: _DaftarPalette.oxfordNavy,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '1. Identitas & Domisili',
                style: GoogleFonts.inter(
                  fontSize: 11.5,
                  fontWeight:
                      _currentStep == 0 ? FontWeight.w700 : FontWeight.w500,
                  color: _currentStep == 0
                      ? _DaftarPalette.deepBlack
                      : _DaftarPalette.textMuted,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                height: 4,
                decoration: BoxDecoration(
                  color: _currentStep == 1
                      ? _DaftarPalette.gold
                      : _DaftarPalette.platinum,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '2. Kontak & Keamanan',
                style: GoogleFonts.inter(
                  fontSize: 11.5,
                  fontWeight:
                      _currentStep == 1 ? FontWeight.w700 : FontWeight.w500,
                  color: _currentStep == 1
                      ? _DaftarPalette.deepBlack
                      : _DaftarPalette.textMuted,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ══════════════════════════════════════════
  // ── STEP 1: IDENTITAS & DOMISILI ──
  // ══════════════════════════════════════════
  Widget _buildStep1IdentitasDomisili() {
    return Form(
      key: _step1FormKey,
      child: Column(
        key: const ValueKey('step-1'),
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildCardHeader(
            icon: LucideIcons.userCheck,
            title: 'Data Diri & Domisili',
            subtitle: 'Isi sesuai KTP untuk sinkronisasi objek pajak.',
          ),
          const SizedBox(height: 18),

          // Nama Lengkap
          _buildFieldLabel('Nama Lengkap'),
          const SizedBox(height: 6),
          TextFormField(
            controller: _namaController,
            textInputAction: TextInputAction.next,
            style: GoogleFonts.inter(
              fontSize: 13.5,
              color: _DaftarPalette.deepBlack,
            ),
            decoration: _inputDecoration(
              hint: 'Nama lengkap sesuai KTP',
              icon: LucideIcons.user,
            ),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Nama lengkap wajib diisi';
              }
              return null;
            },
          ),
          const SizedBox(height: 14),

          // NIK 16 Digit
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildFieldLabel('NIK (16 Digit)'),
              Text(
                '$_nikLength/16',
                style: GoogleFonts.inter(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: _nikCounterColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          TextFormField(
            controller: _nikController,
            keyboardType: TextInputType.number,
            maxLength: 16,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            textInputAction: TextInputAction.next,
            style: GoogleFonts.robotoMono(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: _DaftarPalette.deepBlack,
            ),
            decoration: _inputDecoration(
              hint: 'Masukkan 16 digit NIK',
              icon: LucideIcons.idCard,
            ),
            validator: (value) {
              if (value == null || value.length != 16) {
                return 'NIK harus terdiri dari 16 digit';
              }
              return null;
            },
          ),
          const SizedBox(height: 14),

          // Kecamatan Dropdown
          _buildFieldLabel('Kecamatan'),
          const SizedBox(height: 6),
          DropdownButtonFormField<String>(
            initialValue: _selectedKecamatan,
            isExpanded: true,
            dropdownColor: _DaftarPalette.cardSurface,
            icon: const Icon(
              LucideIcons.chevronDown,
              size: 18,
              color: _DaftarPalette.oxfordNavy,
            ),
            style: GoogleFonts.inter(
              fontSize: 13.5,
              color: _DaftarPalette.deepBlack,
            ),
            decoration: _inputDecoration(
              hint: _isLoadingKecamatan
                  ? 'Memuat kecamatan...'
                  : 'Pilih Kecamatan',
              icon: LucideIcons.map,
            ),
            items: _kecamatanList
                .map((kec) => DropdownMenuItem<String>(
                      value: kec['id'] as String,
                      child: Text(
                        kec['nama'] as String,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ))
                .toList(),
            onChanged: (value) {
              setState(() {
                _selectedKecamatan = value;
                _selectedDesa = null;
                _desaList = [];
              });
              if (value != null) _loadDesa(value);
            },
            validator: (value) => value == null ? 'Pilih kecamatan' : null,
          ),
          const SizedBox(height: 14),

          // Desa Dropdown
          _buildFieldLabel('Desa / Kampung'),
          const SizedBox(height: 6),
          DropdownButtonFormField<String>(
            initialValue: _selectedDesa,
            isExpanded: true,
            dropdownColor: _DaftarPalette.cardSurface,
            icon: const Icon(
              LucideIcons.chevronDown,
              size: 18,
              color: _DaftarPalette.oxfordNavy,
            ),
            style: GoogleFonts.inter(
              fontSize: 13.5,
              color: _DaftarPalette.deepBlack,
            ),
            decoration: _inputDecoration(
              hint: _selectedKecamatan == null
                  ? 'Pilih kecamatan terlebih dahulu'
                  : (_isLoadingDesa ? 'Memuat desa...' : 'Pilih Desa'),
              icon: LucideIcons.mapPin,
            ),
            items: _desaList
                .map((desa) => DropdownMenuItem<String>(
                      value: desa['id'] as String,
                      child: Text(
                        desa['nama'] as String,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ))
                .toList(),
            onChanged: (value) => setState(() => _selectedDesa = value),
            validator: (value) => value == null ? 'Pilih desa' : null,
          ),
          const SizedBox(height: 14),

          // Alamat Lengkap
          _buildFieldLabel('Alamat Lengkap KTP'),
          const SizedBox(height: 6),
          TextFormField(
            controller: _alamatController,
            maxLines: 2,
            style: GoogleFonts.inter(
              fontSize: 13.5,
              color: _DaftarPalette.deepBlack,
            ),
            decoration: _inputDecoration(
              hint: 'Jl. Nama Jalan, No. Rumah, Dusun/RT',
              icon: LucideIcons.home,
            ),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Alamat lengkap wajib diisi';
              }
              return null;
            },
          ),
          const SizedBox(height: 22),

          // Lanjut ke Langkah 2 (Gold)
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              onPressed: _goToStep2,
              style: ElevatedButton.styleFrom(
                backgroundColor: _DaftarPalette.gold,
                foregroundColor: _DaftarPalette.deepBlack,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'Lanjut ke Kontak & Sandi',
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(LucideIcons.arrowRight, size: 17),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════
  // ── STEP 2: KONTAK & KEAMANAN ──
  // ══════════════════════════════════════════
  Widget _buildStep2KontakKeamanan() {
    return Form(
      key: _step2FormKey,
      child: Column(
        key: const ValueKey('step-2'),
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildCardHeader(
            icon: LucideIcons.shieldCheck,
            title: 'Kontak & Keamanan Akun',
            subtitle: 'Digunakan untuk masuk aplikasi & notifikasi SPPT.',
          ),
          const SizedBox(height: 18),

          // Nomor HP / WA
          _buildFieldLabel('Nomor HP / WhatsApp'),
          const SizedBox(height: 6),
          TextFormField(
            controller: _noHpController,
            keyboardType: TextInputType.phone,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            textInputAction: TextInputAction.next,
            style: GoogleFonts.inter(
              fontSize: 13.5,
              color: _DaftarPalette.deepBlack,
            ),
            decoration: _inputDecoration(
              hint: '08xxxxxxxxxx',
              icon: LucideIcons.smartphone,
            ),
            validator: (value) {
              if (value == null || value.length < 10) {
                return 'Nomor HP minimal 10 digit';
              }
              return null;
            },
          ),
          const SizedBox(height: 14),

          // Email
          _buildFieldLabel('Email Aktif'),
          const SizedBox(height: 6),
          TextFormField(
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            style: GoogleFonts.inter(
              fontSize: 13.5,
              color: _DaftarPalette.deepBlack,
            ),
            decoration: _inputDecoration(
              hint: 'nama@email.com',
              icon: LucideIcons.mail,
            ),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Email wajib diisi';
              }
              final regex = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
              if (!regex.hasMatch(value.trim())) {
                return 'Format email tidak valid';
              }
              return null;
            },
          ),
          const SizedBox(height: 14),

          // Kata Sandi
          _buildFieldLabel('Kata Sandi'),
          const SizedBox(height: 6),
          TextFormField(
            controller: _passwordController,
            obscureText: _obscurePassword,
            textInputAction: TextInputAction.next,
            style: GoogleFonts.inter(
              fontSize: 13.5,
              color: _DaftarPalette.deepBlack,
            ),
            decoration: _inputDecoration(
              hint: 'Minimal 8 karakter',
              helperText: 'Kombinasi huruf & angka (min. 8 karakter)',
              icon: LucideIcons.lock,
              suffixIcon: IconButton(
                onPressed: () =>
                    setState(() => _obscurePassword = !_obscurePassword),
                icon: Icon(
                  _obscurePassword ? LucideIcons.eye : LucideIcons.eyeOff,
                  size: 18,
                  color: _DaftarPalette.textMuted,
                ),
              ),
            ),
            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'Kata sandi wajib diisi';
              }
              final regex = RegExp(r'^(?=.*[a-zA-Z])(?=.*\d).{8,}$');
              if (!regex.hasMatch(value)) {
                return 'Min. 8 karakter, kombinasi huruf & angka';
              }
              return null;
            },
          ),
          const SizedBox(height: 14),

          // Konfirmasi Kata Sandi
          _buildFieldLabel('Konfirmasi Kata Sandi'),
          const SizedBox(height: 6),
          TextFormField(
            controller: _confirmPasswordController,
            obscureText: _obscureConfirmPassword,
            textInputAction: TextInputAction.done,
            style: GoogleFonts.inter(
              fontSize: 13.5,
              color: _DaftarPalette.deepBlack,
            ),
            decoration: _inputDecoration(
              hint: 'Ulangi kata sandi',
              icon: LucideIcons.keyRound,
              suffixIcon: IconButton(
                onPressed: () => setState(
                  () => _obscureConfirmPassword = !_obscureConfirmPassword,
                ),
                icon: Icon(
                  _obscureConfirmPassword
                      ? LucideIcons.eye
                      : LucideIcons.eyeOff,
                  size: 18,
                  color: _DaftarPalette.textMuted,
                ),
              ),
            ),
            validator: (value) {
              if (value != _passwordController.text) {
                return 'Kata sandi tidak cocok';
              }
              return null;
            },
          ),
          const SizedBox(height: 16),

          // Checkbox Syarat & Ketentuan
          GestureDetector(
            onTap: () => setState(() => _agreeTerms = !_agreeTerms),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  width: 20,
                  height: 20,
                  margin: const EdgeInsets.only(top: 1),
                  decoration: BoxDecoration(
                    color: _agreeTerms
                        ? _DaftarPalette.oxfordNavy
                        : _DaftarPalette.tileSoft,
                    borderRadius: BorderRadius.circular(5),
                    border: Border.all(
                      color: _agreeTerms
                          ? _DaftarPalette.oxfordNavy
                          : _DaftarPalette.platinum,
                      width: 1.5,
                    ),
                  ),
                  child: _agreeTerms
                      ? const Icon(
                          LucideIcons.check,
                          size: 13,
                          color: _DaftarPalette.gold,
                        )
                      : null,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        color: _DaftarPalette.textMuted,
                        height: 1.45,
                      ),
                      children: [
                        const TextSpan(text: 'Saya menyetujui '),
                        TextSpan(
                          text: 'Syarat & Ketentuan',
                          style: GoogleFonts.inter(
                            fontWeight: FontWeight.w700,
                            color: _DaftarPalette.oxfordNavy,
                          ),
                        ),
                        const TextSpan(text: ' serta '),
                        TextSpan(
                          text: 'Kebijakan Privasi',
                          style: GoogleFonts.inter(
                            fontWeight: FontWeight.w700,
                            color: _DaftarPalette.oxfordNavy,
                          ),
                        ),
                        const TextSpan(text: ' layanan PBB-P2.'),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),

          // Action Row: Kembali + Daftar Akun
          Row(
            children: [
              Expanded(
                flex: 4,
                child: SizedBox(
                  height: 48,
                  child: OutlinedButton(
                    onPressed: _isLoading
                        ? null
                        : () => setState(() => _currentStep = 0),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: _DaftarPalette.oxfordNavy,
                      side: const BorderSide(color: _DaftarPalette.platinum),
                      backgroundColor: _DaftarPalette.tileSoft,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: Text(
                      'Kembali',
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 7,
                child: SizedBox(
                  height: 48,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _submitForm,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _DaftarPalette.gold,
                      foregroundColor: _DaftarPalette.deepBlack,
                      disabledBackgroundColor:
                          _DaftarPalette.gold.withValues(alpha: 0.6),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: _isLoading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: _DaftarPalette.deepBlack,
                            ),
                          )
                        : Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                'Daftar Akun',
                                style: GoogleFonts.inter(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(width: 6),
                              const Icon(LucideIcons.arrowRight, size: 17),
                            ],
                          ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCardHeader({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: _DaftarPalette.oxfordNavy,
            borderRadius: BorderRadius.circular(11),
          ),
          child: Icon(icon, size: 19, color: _DaftarPalette.gold),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: GoogleFonts.inter(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w700,
                  color: _DaftarPalette.deepBlack,
                ),
              ),
              Text(
                subtitle,
                style: GoogleFonts.inter(
                  fontSize: 11.5,
                  color: _DaftarPalette.textMuted,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildFieldLabel(String text) {
    return Text(
      text,
      style: GoogleFonts.inter(
        fontSize: 12.5,
        fontWeight: FontWeight.w600,
        color: _DaftarPalette.oxfordNavy,
      ),
    );
  }
}
