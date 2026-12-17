import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _FormMutasiPalette {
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
  static const Color danger = Color(0xFFB91C1C);
  static const Color warning = Color(0xFFB45309);
}

class AdminFormMutasiPbbScreen extends StatefulWidget {
  const AdminFormMutasiPbbScreen({super.key});

  @override
  State<AdminFormMutasiPbbScreen> createState() =>
      _AdminFormMutasiPbbScreenState();
}

class _AdminFormMutasiPbbScreenState extends State<AdminFormMutasiPbbScreen> {
  final _formKey = GlobalKey<FormState>();
  final _supabase = Supabase.instance.client;
  final _currencyFormat = NumberFormat('#,###', 'id_ID');

  bool _isSearching = false;
  bool _isSearchingNik = false;
  bool _isSubmitting = false;

  // Pencarian NOP & Quick Chips
  final _searchNopController = TextEditingController();
  Map<String, dynamic>? _objekPajakLama;
  List<Map<String, dynamic>> _quickNops = [];

  // Jenis Mutasi
  String? _selectedJenisMutasi;
  static const List<String> _jenisMutasiOptions = [
    'Balik Nama (Perubahan Kepemilikan)',
    'Pemecahan Objek (Pisah NOP/Luas)',
    'Penyatuan Objek (Gabung NOP)',
    'Ubah Ukuran (Koreksi Luas/Fisik)',
  ];

  // Form Data Baru - Subjek Pajak Baru (Wajib Pajak)
  final _nikWpBaruController = TextEditingController();
  final _namaWpBaruController = TextEditingController();
  final _noHpWpBaruController = TextEditingController();
  final _alamatWpBaruController = TextEditingController();

  // Form Data Baru - Objek Pajak
  final _alamatObjekController = TextEditingController();
  final _rtController = TextEditingController();
  final _rwController = TextEditingController();
  final _luasTanahController = TextEditingController(text: '0');
  final _luasBangunanController = TextEditingController(text: '0');
  final _njopTanahController = TextEditingController(text: '0');
  final _njopBangunanController = TextEditingController(text: '0');

  @override
  void initState() {
    super.initState();
    _loadQuickNops();
    _luasTanahController.addListener(_onLiveCalcChanged);
    _luasBangunanController.addListener(_onLiveCalcChanged);
    _njopTanahController.addListener(_onLiveCalcChanged);
    _njopBangunanController.addListener(_onLiveCalcChanged);
    _namaWpBaruController.addListener(_onLiveCalcChanged);
  }

  @override
  void dispose() {
    _searchNopController.dispose();
    _nikWpBaruController.dispose();
    _namaWpBaruController.dispose();
    _noHpWpBaruController.dispose();
    _alamatWpBaruController.dispose();
    _alamatObjekController.dispose();
    _rtController.dispose();
    _rwController.dispose();
    _luasTanahController.dispose();
    _luasBangunanController.dispose();
    _njopTanahController.dispose();
    _njopBangunanController.dispose();
    super.dispose();
  }

  void _onLiveCalcChanged() {
    if (mounted) setState(() {});
  }

  double _parseNum(String text) =>
      double.tryParse(text.trim().replaceAll(',', '.')) ?? 0;

  double get _njopBaruTotal {
    final lt = _parseNum(_luasTanahController.text);
    final nt = _parseNum(_njopTanahController.text);
    final lb = _parseNum(_luasBangunanController.text);
    final nb = _parseNum(_njopBangunanController.text);
    return (lt * nt) + (lb * nb);
  }

  double get _njopLamaTotal {
    if (_objekPajakLama == null) return 0;
    final lt =
        (num.tryParse(_objekPajakLama!['luas_tanah']?.toString() ?? '0') ?? 0)
            .toDouble();
    final nt =
        (num.tryParse(
                  _objekPajakLama!['njop_tanah_per_m2']?.toString() ?? '0',
                ) ??
                0)
            .toDouble();
    final lb =
        (num.tryParse(_objekPajakLama!['luas_bangunan']?.toString() ?? '0') ??
                0)
            .toDouble();
    final nb =
        (num.tryParse(
                  _objekPajakLama!['njop_bangunan_per_m2']?.toString() ?? '0',
                ) ??
                0)
            .toDouble();
    return (lt * nt) + (lb * nb);
  }

  String _formatNop(String? nop) {
    if (nop == null || nop.isEmpty) return '-';
    final clean = nop.replaceAll(RegExp(r'[^0-9]'), '');
    if (clean.length != 18) return nop;
    return '${clean.substring(0, 2)}.${clean.substring(2, 4)}.${clean.substring(4, 7)}.'
        '${clean.substring(7, 10)}.${clean.substring(10, 13)}-${clean.substring(13, 17)}.${clean.substring(17)}';
  }

  void _showSnack(String message, {Color? backgroundColor}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: GoogleFonts.inter(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: _FormMutasiPalette.textOnDark,
          ),
        ),
        backgroundColor: backgroundColor ?? _FormMutasiPalette.oxfordNavy,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Future<void> _loadQuickNops() async {
    try {
      final res = await _supabase
          .from('objek_pajak')
          .select('nop, wajib_pajak:wajib_pajak_id(nama_lengkap)')
          .order('created_at', ascending: false)
          .limit(5);
      if (mounted) {
        setState(() {
          _quickNops = List<Map<String, dynamic>>.from(res);
        });
      }
    } catch (e) {
      debugPrint('Error loading quick NOPs: $e');
    }
  }

  Future<void> _cariObjekPajakLama({String? overrideNop}) async {
    final source = overrideNop ?? _searchNopController.text;
    final nop = source.trim().replaceAll(RegExp(r'[^0-9]'), '');
    if (nop.isEmpty) {
      _showSnack(
        'Masukkan 18 digit NOP terlebih dahulu.',
        backgroundColor: _FormMutasiPalette.warning,
      );
      return;
    }

    if (overrideNop != null) {
      _searchNopController.text = nop;
    }

    setState(() {
      _isSearching = true;
      _objekPajakLama = null;
    });

    try {
      final response = await _supabase
          .from('objek_pajak')
          .select(
            '*, wajib_pajak:wajib_pajak_id(nik, nama_lengkap, no_hp, alamat_lengkap)',
          )
          .eq('nop', nop)
          .maybeSingle();

      if (mounted) {
        if (response != null) {
          final wp = response['wajib_pajak'] as Map<String, dynamic>?;
          setState(() {
            _objekPajakLama = response;
            _selectedJenisMutasi ??= _jenisMutasiOptions.first;

            _alamatObjekController.text =
                (response['alamat_objek'] ?? '').toString();
            _rtController.text = (response['rt'] ?? '').toString();
            _rwController.text = (response['rw'] ?? '').toString();
            _luasTanahController.text =
                (response['luas_tanah'] ?? 0).toString();
            _luasBangunanController.text =
                (response['luas_bangunan'] ?? 0).toString();
            _njopTanahController.text =
                (response['njop_tanah_per_m2'] ?? 0).toString();
            _njopBangunanController.text =
                (response['njop_bangunan_per_m2'] ?? 0).toString();

            _nikWpBaruController.text = (wp?['nik'] ?? '').toString();
            _namaWpBaruController.text = (wp?['nama_lengkap'] ?? '').toString();
            _noHpWpBaruController.text = (wp?['no_hp'] ?? '').toString();
            _alamatWpBaruController.text =
                (wp?['alamat_lengkap'] ?? '').toString();
          });
          _showSnack(
            'Objek Pajak ditemukan. Silakan sesuaikan data yang dimutasi.',
            backgroundColor: _FormMutasiPalette.success,
          );
        } else {
          _showSnack(
            'Objek Pajak dengan NOP tersebut tidak ditemukan.',
            backgroundColor: _FormMutasiPalette.warning,
          );
        }
      }
    } catch (e) {
      debugPrint('Error cari NOP: $e');
      _showSnack(
        'Terjadi kesalahan saat mencari NOP: $e',
        backgroundColor: _FormMutasiPalette.danger,
      );
    } finally {
      if (mounted) setState(() => _isSearching = false);
    }
  }

  Future<void> _checkNikBaruAndFill(String nik) async {
    final cleanNik = nik.trim();
    if (cleanNik.isEmpty) return;

    setState(() => _isSearchingNik = true);
    try {
      final user = await _supabase
          .from('users')
          .select('nama_lengkap, no_hp, alamat_lengkap')
          .eq('nik', cleanNik)
          .maybeSingle();

      if (mounted) {
        if (user != null) {
          setState(() {
            _namaWpBaruController.text = (user['nama_lengkap'] ?? '').toString();
            _noHpWpBaruController.text = (user['no_hp'] ?? '').toString();
            _alamatWpBaruController.text =
                (user['alamat_lengkap'] ?? '').toString();
          });
          _showSnack(
            'Data Wajib Pajak ditemukan & diisi otomatis.',
            backgroundColor: _FormMutasiPalette.success,
          );
        } else {
          _showSnack(
            'NIK belum terdaftar. Sistem akan membuat akun Wajib Pajak baru saat disimpan.',
            backgroundColor: _FormMutasiPalette.oxfordNavy,
          );
        }
      }
    } catch (e) {
      debugPrint('Error checking NIK: $e');
    } finally {
      if (mounted) setState(() => _isSearchingNik = false);
    }
  }

  void _resetSelection() {
    setState(() {
      _objekPajakLama = null;
      _searchNopController.clear();
      _selectedJenisMutasi = null;
      _nikWpBaruController.clear();
      _namaWpBaruController.clear();
      _noHpWpBaruController.clear();
      _alamatWpBaruController.clear();
      _alamatObjekController.clear();
      _rtController.clear();
      _rwController.clear();
      _luasTanahController.text = '0';
      _luasBangunanController.text = '0';
      _njopTanahController.text = '0';
      _njopBangunanController.text = '0';
    });
  }

  Future<void> _submitMutasi() async {
    if (!_formKey.currentState!.validate()) {
      _showSnack(
        'Mohon lengkapi kolom yang wajib diisi.',
        backgroundColor: _FormMutasiPalette.danger,
      );
      return;
    }
    if (_objekPajakLama == null) return;

    setState(() => _isSubmitting = true);

    try {
      // 1. Proses Subjek Pajak (Wajib Pajak Baru)
      final nikInput = _nikWpBaruController.text.trim();
      String wajibPajakId;

      final existingUser = await _supabase
          .from('users')
          .select('id')
          .eq('nik', nikInput)
          .maybeSingle();

      if (existingUser != null) {
        wajibPajakId = existingUser['id'].toString();
        await _supabase
            .from('users')
            .update({
              'nama_lengkap': _namaWpBaruController.text.trim(),
              'no_hp': _noHpWpBaruController.text.trim(),
              'alamat_lengkap': _alamatWpBaruController.text.trim(),
            })
            .eq('id', wajibPajakId);
      } else {
        final newUser = await _supabase
            .from('users')
            .insert({
              'nama_lengkap': _namaWpBaruController.text.trim(),
              'nik': nikInput,
              'no_hp': _noHpWpBaruController.text.trim(),
              'alamat_lengkap': _alamatWpBaruController.text.trim(),
              'email': '$nikInput@wp.bener-meriah.go.id',
              'role': 'user',
            })
            .select('id')
            .single();
        wajibPajakId = newUser['id'].toString();
      }

      // 2. Update Objek Pajak
      await _supabase
          .from('objek_pajak')
          .update({
            'wajib_pajak_id': wajibPajakId,
            'alamat_objek': _alamatObjekController.text.trim(),
            'rt': _rtController.text.trim(),
            'rw': _rwController.text.trim(),
            'luas_tanah': _parseNum(_luasTanahController.text),
            'luas_bangunan': _parseNum(_luasBangunanController.text),
            'njop_tanah_per_m2': _parseNum(_njopTanahController.text),
            'njop_bangunan_per_m2': _parseNum(_njopBangunanController.text),
          })
          .eq('id', _objekPajakLama!['id']);

      // 3. Catat riwayat mutasi ke tabel pengajuan_mutasi
      try {
        final uniqueNum = (DateTime.now().millisecondsSinceEpoch % 100000)
            .toString()
            .padLeft(5, '0');
        final nomorPengajuan = 'MTS-${DateTime.now().year}-$uniqueNum';
        await _supabase.from('pengajuan_mutasi').insert({
          'nomor_pengajuan': nomorPengajuan,
          'wajib_pajak_id':
              _objekPajakLama!['wajib_pajak_id'] ?? wajibPajakId,
          'objek_pajak_id': _objekPajakLama!['id'],
          'jenis_mutasi': _selectedJenisMutasi ?? 'Balik Nama (Jual Beli)',
          'status': 'Selesai',
          'nama_pemohon_baru': _namaWpBaruController.text.trim(),
          'nik_pemohon_baru': nikInput,
          'alamat_pemohon_baru': _alamatWpBaruController.text.trim(),
          'no_hp_pemohon_baru': _noHpWpBaruController.text.trim(),
          'keterangan':
              'Mutasi diproses langsung oleh petugas loket BPKPAD Bener Meriah.',
          'catatan_petugas':
              'Disetujui dan langsung diupdate ke basis data objek pajak.',
        });
      } catch (err) {
        debugPrint('Warning: gagal mencatat riwayat mutasi: $err');
      }

      if (mounted) {
        _showSnack(
          'Mutasi PBB berhasil diproses & disimpan ke basis data.',
          backgroundColor: _FormMutasiPalette.success,
        );
        Navigator.pop(context, true);
      }
    } catch (e) {
      debugPrint('Error mutasi: $e');
      _showSnack(
        'Gagal memproses mutasi: $e',
        backgroundColor: _FormMutasiPalette.danger,
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  InputDecoration _fieldDecoration({
    required String label,
    String? hint,
    String? prefixText,
    String? suffixText,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixText: prefixText,
      suffixText: suffixText,
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: _FormMutasiPalette.tileSoft,
      labelStyle: GoogleFonts.inter(
        fontSize: 13,
        color: _FormMutasiPalette.textMuted,
      ),
      floatingLabelStyle: GoogleFonts.inter(
        fontSize: 12.5,
        fontWeight: FontWeight.w700,
        color: _FormMutasiPalette.oxfordNavy,
      ),
      hintStyle: GoogleFonts.inter(
        fontSize: 13,
        color: _FormMutasiPalette.textMuted.withValues(alpha: 0.75),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _FormMutasiPalette.platinum),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _FormMutasiPalette.platinum),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(
          color: _FormMutasiPalette.oxfordNavy,
          width: 1.5,
        ),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _FormMutasiPalette.danger),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(
          color: _FormMutasiPalette.danger,
          width: 1.5,
        ),
      ),
    );
  }

  Widget _buildResponsivePair({
    required bool isCompact,
    required Widget first,
    required Widget second,
  }) {
    if (isCompact) {
      return Column(
        children: [
          first,
          const SizedBox(height: 14),
          second,
        ],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: first),
        const SizedBox(width: 14),
        Expanded(child: second),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _FormMutasiPalette.bgSoftWhite,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final isDesktop = width >= 960;
            final isCompact = width < 600;
            final hPad = isDesktop ? 28.0 : (isCompact ? 16.0 : 22.0);

            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1140),
                child: Column(
                  children: [
                    _buildTopBar(hPad: hPad, isCompact: isCompact),
                    Expanded(
                      child: SingleChildScrollView(
                        physics: const BouncingScrollPhysics(),
                        padding: EdgeInsets.fromLTRB(hPad, 4, hPad, 32),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildHeroSearchCard(isCompact: isCompact),
                            const SizedBox(height: 20),
                            if (_objekPajakLama == null)
                              _buildEmptyGuideCard(isCompact: isCompact)
                            else if (isDesktop)
                              Form(
                                key: _formKey,
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      flex: 7,
                                      child: _buildMutationFormCard(
                                        isCompact: false,
                                      ),
                                    ),
                                    const SizedBox(width: 20),
                                    Expanded(
                                      flex: 4,
                                      child: _buildSummarySidebar(),
                                    ),
                                  ],
                                ),
                              )
                            else
                              Form(
                                key: _formKey,
                                child: Column(
                                  children: [
                                    _buildMutationFormCard(
                                      isCompact: isCompact,
                                    ),
                                    const SizedBox(height: 18),
                                    _buildSummarySidebar(),
                                  ],
                                ),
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
                color: _FormMutasiPalette.cardSurface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _FormMutasiPalette.platinum),
              ),
              child: const Icon(
                LucideIcons.arrowLeft,
                size: 18,
                color: _FormMutasiPalette.oxfordNavy,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Proses Mutasi Langsung',
                  style: GoogleFonts.inter(
                    fontSize: isCompact ? 16 : 18,
                    fontWeight: FontWeight.w700,
                    color: _FormMutasiPalette.deepBlack,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  'Balik nama & pembaruan fisik objek pajak loket BPKPAD',
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    color: _FormMutasiPalette.textMuted,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          if (_objekPajakLama != null) ...[
            const SizedBox(width: 8),
            InkWell(
              onTap: _resetSelection,
              borderRadius: BorderRadius.circular(12),
              child: Container(
                height: 40,
                padding: EdgeInsets.symmetric(horizontal: isCompact ? 10 : 14),
                decoration: BoxDecoration(
                  color: _FormMutasiPalette.cardSurface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: _FormMutasiPalette.platinum),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      LucideIcons.rotateCcw,
                      size: 15,
                      color: _FormMutasiPalette.oxfordNavy,
                    ),
                    if (!isCompact) ...[
                      const SizedBox(width: 6),
                      Text(
                        'Ganti NOP',
                        style: GoogleFonts.inter(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: _FormMutasiPalette.oxfordNavy,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildHeroSearchCard({required bool isCompact}) {
    final wpLama = _objekPajakLama?['wajib_pajak'] as Map<String, dynamic>?;

    final searchField = TextField(
      controller: _searchNopController,
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      onSubmitted: (_) => _cariObjekPajakLama(),
      style: GoogleFonts.inter(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: _FormMutasiPalette.deepBlack,
      ),
      decoration: InputDecoration(
        hintText: 'Masukkan 18 digit NOP objek pajak lama...',
        hintStyle: GoogleFonts.inter(
          fontSize: 13,
          color: _FormMutasiPalette.textMuted,
        ),
        prefixIcon: const Icon(
          LucideIcons.search,
          size: 18,
          color: _FormMutasiPalette.oxfordNavy,
        ),
        filled: true,
        fillColor: _FormMutasiPalette.cardSurface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
      ),
    );

    final searchBtn = ElevatedButton.icon(
      onPressed: _isSearching ? null : () => _cariObjekPajakLama(),
      icon: _isSearching
          ? const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: _FormMutasiPalette.deepBlack,
              ),
            )
          : const Icon(LucideIcons.search, size: 17),
      label: Text(
        _isSearching ? 'Mencari...' : 'Cari NOP',
        style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w700),
      ),
      style: ElevatedButton.styleFrom(
        backgroundColor: _FormMutasiPalette.gold,
        foregroundColor: _FormMutasiPalette.deepBlack,
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(isCompact ? 18 : 22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            _FormMutasiPalette.oxfordNavy,
            Color(0xFF0A1324),
            _FormMutasiPalette.deepBlack,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: _FormMutasiPalette.gold.withValues(alpha: 0.28),
        ),
        boxShadow: [
          BoxShadow(
            color: _FormMutasiPalette.deepBlack.withValues(alpha: 0.14),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: _FormMutasiPalette.oxfordNavy,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: _FormMutasiPalette.gold.withValues(alpha: 0.65),
                  ),
                ),
                child: const Icon(
                  LucideIcons.arrowLeftRight,
                  color: _FormMutasiPalette.gold,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'LANGKAH 1 • CARI OBJEK PAJAK LAMA',
                      style: GoogleFonts.inter(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: _FormMutasiPalette.gold,
                        letterSpacing: 0.7,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Tarik Data NOP Sebelum Perubahan Mutasi',
                      style: GoogleFonts.inter(
                        fontSize: isCompact ? 15.5 : 18,
                        fontWeight: FontWeight.w700,
                        color: _FormMutasiPalette.textOnDark,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (isCompact) ...[
            searchField,
            const SizedBox(height: 10),
            SizedBox(width: double.infinity, child: searchBtn),
          ] else
            Row(
              children: [
                Expanded(child: searchField),
                const SizedBox(width: 12),
                searchBtn,
              ],
            ),

          if (_quickNops.isNotEmpty) ...[
            const SizedBox(height: 14),
            Text(
              'NOP Terdaftar Cepat:',
              style: GoogleFonts.inter(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: _FormMutasiPalette.textOnDarkMuted,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _quickNops.map((item) {
                final rawNop = (item['nop'] ?? '').toString();
                final nama =
                    ((item['wajib_pajak'] as Map<String, dynamic>?)?['nama_lengkap'] ??
                            '')
                        .toString();
                final isCurrent = _objekPajakLama?['nop']?.toString() == rawNop;

                return InkWell(
                  onTap: () => _cariObjekPajakLama(overrideNop: rawNop),
                  borderRadius: BorderRadius.circular(999),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: isCurrent
                          ? _FormMutasiPalette.gold.withValues(alpha: 0.2)
                          : _FormMutasiPalette.textOnDark.withValues(
                              alpha: 0.07,
                            ),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: isCurrent
                            ? _FormMutasiPalette.gold
                            : _FormMutasiPalette.textOnDark.withValues(
                                alpha: 0.16,
                              ),
                      ),
                    ),
                    child: Text(
                      nama.isNotEmpty ? '$rawNop • $nama' : rawNop,
                      style: GoogleFonts.inter(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: isCurrent
                            ? _FormMutasiPalette.gold
                            : _FormMutasiPalette.textOnDark,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ],

          if (_objekPajakLama != null) ...[
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: _FormMutasiPalette.gold.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: _FormMutasiPalette.gold.withValues(alpha: 0.45),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    LucideIcons.checkCircle2,
                    color: _FormMutasiPalette.gold,
                    size: 19,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Objek Ditemukan • ${_formatNop(_objekPajakLama!['nop']?.toString())}',
                          style: GoogleFonts.inter(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: _FormMutasiPalette.gold,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Pemilik Tercatat: ${wpLama?['nama_lengkap'] ?? '-'} • ${_objekPajakLama!['alamat_objek'] ?? '-'}',
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            color: _FormMutasiPalette.textOnDark,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildEmptyGuideCard({required bool isCompact}) {
    final steps = [
      (
        icon: LucideIcons.search,
        title: '1. Cari 18-Digit NOP',
        desc: 'Masukkan NOP lama atau pilih salah satu chip cepat di atas.',
      ),
      (
        icon: LucideIcons.fileEdit,
        title: '2. Ubah Subjek / Fisik',
        desc: 'Tentukan jenis mutasi lalu sunting data pemilik baru atau luas/NJOP.',
      ),
      (
        icon: LucideIcons.checkCircle2,
        title: '3. Simpan & Sah Otomatis',
        desc: 'Basis data objek pajak terbarui dan riwayat mutasi tercatat Selesai.',
      ),
    ];

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(isCompact ? 18 : 24),
      decoration: BoxDecoration(
        color: _FormMutasiPalette.cardSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _FormMutasiPalette.platinum),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Alur Mutasi Langsung Loket',
            style: GoogleFonts.inter(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: _FormMutasiPalette.deepBlack,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Cari NOP terlebih dahulu untuk menampilkan formulir perubahan data.',
            style: GoogleFonts.inter(
              fontSize: 12.5,
              color: _FormMutasiPalette.textMuted,
            ),
          ),
          const SizedBox(height: 16),
          if (isCompact)
            Column(
              children: steps
                  .map(
                    (s) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _buildGuideStepTile(s.icon, s.title, s.desc),
                    ),
                  )
                  .toList(),
            )
          else
            Row(
              children: steps
                  .map(
                    (s) => Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(
                          right: s == steps.last ? 0 : 12,
                        ),
                        child: _buildGuideStepTile(s.icon, s.title, s.desc),
                      ),
                    ),
                  )
                  .toList(),
            ),
        ],
      ),
    );
  }

  Widget _buildGuideStepTile(IconData icon, String title, String desc) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _FormMutasiPalette.bgSoftWhite,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _FormMutasiPalette.platinum),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: _FormMutasiPalette.oxfordNavy,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 17, color: _FormMutasiPalette.gold),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: _FormMutasiPalette.deepBlack,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  desc,
                  style: GoogleFonts.inter(
                    fontSize: 11.5,
                    color: _FormMutasiPalette.textMuted,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMutationFormCard({required bool isCompact}) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(isCompact ? 18 : 22),
      decoration: BoxDecoration(
        color: _FormMutasiPalette.cardSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _FormMutasiPalette.platinum),
        boxShadow: [
          BoxShadow(
            color: _FormMutasiPalette.deepBlack.withValues(alpha: 0.03),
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
                  color: _FormMutasiPalette.oxfordNavy,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  LucideIcons.fileEdit,
                  size: 19,
                  color: _FormMutasiPalette.gold,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'LANGKAH 2 • DATA PERUBAHAN MUTASI',
                      style: GoogleFonts.inter(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: _FormMutasiPalette.goldDark,
                        letterSpacing: 0.6,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Formulir Perubahan Subjek & Objek Pajak',
                      style: GoogleFonts.inter(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        color: _FormMutasiPalette.deepBlack,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),

          // Jenis Mutasi
          DropdownButtonFormField<String>(
            key: ValueKey('jenis_$_selectedJenisMutasi'),
            isExpanded: true,
            initialValue: _selectedJenisMutasi,
            decoration: _fieldDecoration(label: 'Pilih Jenis Mutasi *'),
            items: _jenisMutasiOptions
                .map(
                  (e) => DropdownMenuItem(
                    value: e,
                    child: Text(e, overflow: TextOverflow.ellipsis),
                  ),
                )
                .toList(),
            onChanged: (val) => setState(() => _selectedJenisMutasi = val),
            validator: (val) => val == null ? 'Jenis mutasi wajib dipilih' : null,
          ),

          const SizedBox(height: 22),
          const Divider(color: _FormMutasiPalette.platinum, height: 1),
          const SizedBox(height: 16),

          // Section Subjek Pajak Baru
          Row(
            children: [
              const Icon(
                LucideIcons.user,
                size: 15,
                color: _FormMutasiPalette.oxfordNavy,
              ),
              const SizedBox(width: 7),
              Text(
                'DATA WAJIB PAJAK (PEMILIK BARU)',
                style: GoogleFonts.inter(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: _FormMutasiPalette.oxfordNavy,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _buildResponsivePair(
            isCompact: isCompact,
            first: TextFormField(
              controller: _nikWpBaruController,
              decoration: _fieldDecoration(
                label: 'NIK Wajib Pajak Baru *',
                hint: 'Ketik NIK & klik cari',
                suffixIcon: _isSearchingNik
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: Padding(
                          padding: EdgeInsets.all(12),
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: _FormMutasiPalette.oxfordNavy,
                          ),
                        ),
                      )
                    : IconButton(
                        tooltip: 'Cek NIK di Database',
                        icon: const Icon(
                          LucideIcons.search,
                          size: 17,
                          color: _FormMutasiPalette.oxfordNavy,
                        ),
                        onPressed: () =>
                            _checkNikBaruAndFill(_nikWpBaruController.text),
                      ),
              ),
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(16),
              ],
              onFieldSubmitted: _checkNikBaruAndFill,
              validator: (val) => val == null || val.trim().isEmpty
                  ? 'NIK wajib diisi'
                  : null,
            ),
            second: TextFormField(
              controller: _namaWpBaruController,
              decoration: _fieldDecoration(label: 'Nama Lengkap *'),
              validator: (val) => val == null || val.trim().isEmpty
                  ? 'Nama Lengkap wajib diisi'
                  : null,
            ),
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _noHpWpBaruController,
            decoration: _fieldDecoration(
              label: 'Nomor HP / WhatsApp',
              hint: '08xxxxxxxxxx',
            ),
            keyboardType: TextInputType.phone,
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _alamatWpBaruController,
            decoration: _fieldDecoration(label: 'Alamat Domisili Wajib Pajak'),
            maxLines: 2,
          ),

          const SizedBox(height: 22),
          const Divider(color: _FormMutasiPalette.platinum, height: 1),
          const SizedBox(height: 16),

          // Section Data Objek Pajak
          Row(
            children: [
              const Icon(
                LucideIcons.mapPin,
                size: 15,
                color: _FormMutasiPalette.oxfordNavy,
              ),
              const SizedBox(width: 7),
              Text(
                'DATA OBJEK PAJAK (LOKASI & LUAS FISIK)',
                style: GoogleFonts.inter(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: _FormMutasiPalette.oxfordNavy,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _alamatObjekController,
            decoration: _fieldDecoration(label: 'Alamat Objek Pajak *'),
            maxLines: 2,
            validator: (val) => val == null || val.trim().isEmpty
                ? 'Alamat objek wajib diisi'
                : null,
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: _rtController,
                  decoration: _fieldDecoration(label: 'RT'),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: TextFormField(
                  controller: _rwController,
                  decoration: _fieldDecoration(label: 'RW'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _buildResponsivePair(
            isCompact: isCompact,
            first: TextFormField(
              controller: _luasTanahController,
              decoration: _fieldDecoration(
                label: 'Luas Tanah (m²)',
                suffixText: 'm²',
              ),
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
            ),
            second: TextFormField(
              controller: _luasBangunanController,
              decoration: _fieldDecoration(
                label: 'Luas Bangunan (m²)',
                suffixText: 'm²',
              ),
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
            ),
          ),
          const SizedBox(height: 14),
          _buildResponsivePair(
            isCompact: isCompact,
            first: TextFormField(
              controller: _njopTanahController,
              decoration: _fieldDecoration(
                label: 'NJOP Tanah (per m²)',
                prefixText: 'Rp ',
              ),
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
            ),
            second: TextFormField(
              controller: _njopBangunanController,
              decoration: _fieldDecoration(
                label: 'NJOP Bangunan (per m²)',
                prefixText: 'Rp ',
              ),
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummarySidebar() {
    final wpLama = _objekPajakLama?['wajib_pajak'] as Map<String, dynamic>?;
    final namaLama = (wpLama?['nama_lengkap'] ?? '-').toString();
    final namaBaru = _namaWpBaruController.text.trim().isEmpty
        ? '-'
        : _namaWpBaruController.text.trim();

    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: _FormMutasiPalette.cardSurface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _FormMutasiPalette.platinum),
            boxShadow: [
              BoxShadow(
                color: _FormMutasiPalette.deepBlack.withValues(alpha: 0.04),
                blurRadius: 12,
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
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: _FormMutasiPalette.oxfordNavy,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      LucideIcons.clipboardCheck,
                      size: 18,
                      color: _FormMutasiPalette.gold,
                    ),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Ringkasan Perubahan',
                          style: GoogleFonts.inter(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            color: _FormMutasiPalette.deepBlack,
                          ),
                        ),
                        Text(
                          'Perbandingan sebelum & sesudah',
                          style: GoogleFonts.inter(
                            fontSize: 11.5,
                            color: _FormMutasiPalette.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const Divider(color: _FormMutasiPalette.platinum, height: 1),
              const SizedBox(height: 14),
              _buildSummaryRow(
                'NOP Target',
                _formatNop(_objekPajakLama?['nop']?.toString()),
                bold: true,
              ),
              const SizedBox(height: 10),
              _buildSummaryRow(
                'Jenis Mutasi',
                _selectedJenisMutasi ?? 'Belum dipilih',
                valueColor: _FormMutasiPalette.goldDark,
                bold: true,
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _FormMutasiPalette.bgSoftWhite,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: _FormMutasiPalette.platinum),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'PERUBAHAN PEMILIK',
                      style: GoogleFonts.inter(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: _FormMutasiPalette.textMuted,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      namaLama,
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        color: _FormMutasiPalette.textMuted,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(
                          LucideIcons.arrowDown,
                          size: 13,
                          color: _FormMutasiPalette.goldDark,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            namaBaru,
                            style: GoogleFonts.inter(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: _FormMutasiPalette.deepBlack,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              _buildSummaryRow(
                'NJOP Sebelumnya',
                'Rp ${_currencyFormat.format(_njopLamaTotal.toInt())}',
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [
                      _FormMutasiPalette.oxfordNavy,
                      Color(0xFF0A1324),
                      _FormMutasiPalette.deepBlack,
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: _FormMutasiPalette.gold.withValues(alpha: 0.45),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'ESTIMASI TOTAL NJOP BARU',
                      style: GoogleFonts.inter(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: _FormMutasiPalette.textOnDarkMuted,
                        letterSpacing: 0.6,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      'Rp ${_currencyFormat.format(_njopBaruTotal.toInt())}',
                      style: GoogleFonts.inter(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: _FormMutasiPalette.gold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Action Panel
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: _FormMutasiPalette.cardSurface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _FormMutasiPalette.platinum),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ElevatedButton.icon(
                onPressed: _isSubmitting ? null : _submitMutasi,
                icon: _isSubmitting
                    ? const SizedBox(
                        width: 17,
                        height: 17,
                        child: CircularProgressIndicator(
                          color: _FormMutasiPalette.deepBlack,
                          strokeWidth: 2,
                        ),
                      )
                    : const Icon(LucideIcons.save, size: 17),
                label: Text(
                  _isSubmitting
                      ? 'Memproses Mutasi...'
                      : 'Simpan & Sahkan Mutasi',
                  style: GoogleFonts.inter(
                    fontWeight: FontWeight.w700,
                    fontSize: 13.5,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _FormMutasiPalette.gold,
                  foregroundColor: _FormMutasiPalette.deepBlack,
                  disabledBackgroundColor:
                      _FormMutasiPalette.gold.withValues(alpha: 0.55),
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              OutlinedButton(
                onPressed: _isSubmitting ? null : () => Navigator.pop(context),
                style: OutlinedButton.styleFrom(
                  foregroundColor: _FormMutasiPalette.oxfordNavy,
                  side: const BorderSide(color: _FormMutasiPalette.platinum),
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  'Batal & Kembali',
                  style: GoogleFonts.inter(
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSummaryRow(
    String label,
    String value, {
    bool bold = false,
    Color? valueColor,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 4,
          child: Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 12,
              color: _FormMutasiPalette.textMuted,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          flex: 6,
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: GoogleFonts.inter(
              fontSize: 12.5,
              fontWeight: bold ? FontWeight.w700 : FontWeight.w600,
              color: valueColor ?? _FormMutasiPalette.deepBlack,
            ),
          ),
        ),
      ],
    );
  }
}
