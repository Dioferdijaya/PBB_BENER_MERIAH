import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

/// Palet "Black and Gold Elegance" selaras dengan DashboardScreen
/// (latar soft off-white, tanpa #FFFFFF murni).
class _LaporPalette {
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

class LaporMasalahScreen extends StatefulWidget {
  final int initialCategoryIndex;
  final String? initialNop;

  const LaporMasalahScreen({
    super.key,
    this.initialCategoryIndex = -1,
    this.initialNop,
  });

  @override
  State<LaporMasalahScreen> createState() => _LaporMasalahScreenState();
}

class _LaporMasalahScreenState extends State<LaporMasalahScreen>
    with TickerProviderStateMixin {
  final _supabase = Supabase.instance.client;

  int _selectedCategory = -1;
  final TextEditingController _detailController = TextEditingController();
  final TextEditingController _nopController = TextEditingController();

  bool _isSubmitting = false;
  bool _isLoadingHistory = true;

  String? _currentUserId;
  String? _currentUserName;
  List<String> _userNopList = [];
  List<Map<String, dynamic>> _reportHistory = [];

  final List<Map<String, dynamic>> _categories = [
    {
      'icon': LucideIcons.receipt,
      'label': 'Tagihan Tidak Muncul',
      'short': 'Tagihan\nTidak Muncul',
    },
    {
      'icon': LucideIcons.fileText,
      'label': 'Kesalahan Data SPPT',
      'short': 'Kesalahan\nData SPPT',
    },
    {
      'icon': LucideIcons.creditCard,
      'label': 'Masalah Pembayaran',
      'short': 'Masalah\nPembayaran',
    },
    {
      'icon': LucideIcons.mapPin,
      'label': 'Lupa NOP',
      'short': 'Lupa\nNomor NOP',
    },
    {
      'icon': LucideIcons.lifeBuoy,
      'label': 'Lainnya',
      'short': 'Kendala\nLainnya',
    },
  ];

  late final List<AnimationController> _sectionAnimControllers;
  late final List<Animation<Offset>> _slideAnimations;
  late final List<Animation<double>> _fadeAnimations;

  @override
  void initState() {
    super.initState();
    _selectedCategory = widget.initialCategoryIndex;
    if (widget.initialNop != null) {
      _nopController.text = widget.initialNop!;
    }

    _sectionAnimControllers = List.generate(
      6,
      (index) => AnimationController(
        duration: const Duration(milliseconds: 450),
        vsync: this,
      ),
    );

    _slideAnimations = _sectionAnimControllers.map((controller) {
      return Tween<Offset>(
        begin: const Offset(0, 0.1),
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

    _startStaggeredAnimations();
    _initUserDataAndHistory();
  }

  Future<void> _startStaggeredAnimations() async {
    for (int i = 0; i < _sectionAnimControllers.length; i++) {
      await Future.delayed(const Duration(milliseconds: 65));
      if (mounted) _sectionAnimControllers[i].forward();
    }
  }

  Future<void> _initUserDataAndHistory() async {
    try {
      final authUser = _supabase.auth.currentUser;

      if (authUser != null) {
        final userData = await _supabase
            .from('users')
            .select('id, nama_lengkap, email, no_hp')
            .or('auth_id.eq.${authUser.id},id.eq.${authUser.id}')
            .maybeSingle();

        if (userData != null) {
          _currentUserId = userData['id']?.toString();
          _currentUserName = userData['nama_lengkap']?.toString();
        }
      }

      if (_currentUserId == null) {
        final defaultUser = await _supabase
            .from('users')
            .select('id, nama_lengkap')
            .eq('role', 'user')
            .limit(1)
            .maybeSingle();

        if (defaultUser != null) {
          _currentUserId = defaultUser['id']?.toString();
          _currentUserName = defaultUser['nama_lengkap']?.toString();
        }
      }

      if (_currentUserId != null) {
        final objekRows = await _supabase
            .from('objek_pajak')
            .select('nop')
            .eq('wajib_pajak_id', _currentUserId!);

        _userNopList = objekRows
            .map<String>((e) => e['nop']?.toString() ?? '')
            .where((n) => n.isNotEmpty)
            .toList();

        if (_nopController.text.isEmpty && _userNopList.isNotEmpty) {
          _nopController.text = _userNopList.first;
        }
      }

      await _fetchReportHistory();
    } catch (e) {
      debugPrint('Error init user or report history: $e');
      if (mounted) setState(() => _isLoadingHistory = false);
    }
  }

  Future<void> _fetchReportHistory() async {
    if (_currentUserId == null) {
      if (mounted) setState(() => _isLoadingHistory = false);
      return;
    }

    try {
      final rows = await _supabase
          .from('laporan_masalah')
          .select('*')
          .eq('wajib_pajak_id', _currentUserId!)
          .order('created_at', ascending: false);

      if (mounted) {
        setState(() {
          _reportHistory = List<Map<String, dynamic>>.from(rows);
          _isLoadingHistory = false;
        });
      }
    } catch (e) {
      debugPrint('Error fetching reports: $e');
      if (mounted) setState(() => _isLoadingHistory = false);
    }
  }

  @override
  void dispose() {
    _detailController.dispose();
    _nopController.dispose();
    for (final c in _sectionAnimControllers) {
      c.dispose();
    }
    super.dispose();
  }

  Widget _buildAnimatedSection(int index, Widget child) {
    if (index >= _sectionAnimControllers.length) {
      index = _sectionAnimControllers.length - 1;
    }
    return SlideTransition(
      position: _slideAnimations[index],
      child: FadeTransition(
        opacity: _fadeAnimations[index],
        child: child,
      ),
    );
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(LucideIcons.alertCircle,
                color: _LaporPalette.gold, size: 18),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                message,
                style: GoogleFonts.inter(
                  fontSize: 12.5,
                  color: _LaporPalette.textOnDark,
                ),
              ),
            ),
          ],
        ),
        backgroundColor: _LaporPalette.oxfordNavy,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _submitReport() async {
    if (_selectedCategory < 0) {
      _showSnack('Silakan pilih salah satu kategori masalah terlebih dahulu.');
      return;
    }

    final detailText = _detailController.text.trim();
    if (detailText.isEmpty) {
      _showSnack('Silakan tuliskan detail kendala Anda secara rinci.');
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      if (_currentUserId == null) {
        throw Exception('User belum terautentikasi');
      }

      final kategoriName = _categories[_selectedCategory]['label'] as String;
      final rawNop = _nopController.text.replaceAll(RegExp(r'[^0-9]'), '');
      final uniqueSuffix = (DateTime.now().millisecondsSinceEpoch % 100000)
          .toString()
          .padLeft(5, '0');
      final nomorTiket = 'REP-${DateTime.now().year}-$uniqueSuffix';

      await _supabase.from('laporan_masalah').insert({
        'nomor_tiket': nomorTiket,
        'wajib_pajak_id': _currentUserId,
        'nop': rawNop.isEmpty ? null : rawNop,
        'kategori': kategoriName,
        'deskripsi': detailText,
        'status': 'Dalam Proses',
      });

      if (!mounted) return;

      setState(() {
        _isSubmitting = false;
        _detailController.clear();
        _selectedCategory = -1;
      });

      await _fetchReportHistory();
      _showSuccessDialog(nomorTiket);
    } catch (e) {
      if (mounted) {
        setState(() => _isSubmitting = false);
        _showSnack('Gagal mengirim laporan: $e');
      }
    }
  }

  void _showSuccessDialog(String nomorTiket) {
    showDialog(
      context: context,
      builder: (ctx) {
        return Dialog(
          backgroundColor: _LaporPalette.cardSurface,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 62,
                  height: 62,
                  decoration: const BoxDecoration(
                    color: _LaporPalette.oxfordNavy,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    LucideIcons.checkCircle2,
                    color: _LaporPalette.gold,
                    size: 34,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Laporan Berhasil Dikirim!',
                  style: GoogleFonts.inter(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: _LaporPalette.deepBlack,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  'Petugas BPKPA Kabupaten Bener Meriah akan menindaklanjuti kendala Anda dalam 1×24 jam kerja.',
                  style: GoogleFonts.inter(
                    fontSize: 12.5,
                    color: _LaporPalette.textMuted,
                    height: 1.45,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                    color: _LaporPalette.tileSoft,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: _LaporPalette.platinum),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(LucideIcons.ticket,
                          size: 18, color: _LaporPalette.oxfordNavy),
                      const SizedBox(width: 8),
                      Text(
                        nomorTiket,
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: _LaporPalette.oxfordNavy,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(ctx),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _LaporPalette.gold,
                      foregroundColor: _LaporPalette.deepBlack,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: Text(
                      'Tutup',
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showTicketDetailModal(Map<String, dynamic> report) {
    final status = report['status']?.toString() ?? 'Dalam Proses';
    final isDone = status == 'Selesai';
    final isRejected = status == 'Ditolak';
    final tanggapan = report['tanggapan_admin'];
    final hasReply =
        tanggapan != null && tanggapan.toString().trim().isNotEmpty;

    final Color badgeBg = isDone
        ? _LaporPalette.gold
        : (isRejected
            ? _LaporPalette.deepBlack
            : _LaporPalette.gold.withValues(alpha: 0.22));
    final Color badgeText = isDone
        ? _LaporPalette.deepBlack
        : (isRejected ? _LaporPalette.textOnDark : _LaporPalette.goldDark);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (modalCtx) {
        return Container(
          decoration: const BoxDecoration(
            color: _LaporPalette.cardSurface,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: EdgeInsets.only(
            top: 14,
            left: 20,
            right: 20,
            bottom: MediaQuery.of(modalCtx).viewInsets.bottom + 24,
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
                      color: _LaporPalette.platinum,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          report['nomor_tiket'] ?? '-',
                          style: GoogleFonts.inter(
                            fontSize: 16.5,
                            fontWeight: FontWeight.w800,
                            color: _LaporPalette.oxfordNavy,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _formatDate(report['created_at']),
                          style: GoogleFonts.inter(
                            fontSize: 11.5,
                            color: _LaporPalette.textMuted,
                          ),
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 11, vertical: 5),
                      decoration: BoxDecoration(
                        color: badgeBg,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        status,
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: badgeText,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Container(height: 1, color: _LaporPalette.platinum),
                const SizedBox(height: 14),
                _buildInfoRow('Kategori Masalah', report['kategori'] ?? '-'),
                if (report['nop'] != null &&
                    report['nop'].toString().isNotEmpty) ...[
                  const SizedBox(height: 8),
                  _buildInfoRow('NOP Objek Pajak', _formatNop(report['nop'])),
                ],
                const SizedBox(height: 14),
                Text(
                  'Deskripsi Keluhan Anda',
                  style: GoogleFonts.inter(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: _LaporPalette.deepBlack,
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: _LaporPalette.tileSoft,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: _LaporPalette.platinum),
                  ),
                  child: Text(
                    report['deskripsi'] ?? '-',
                    style: GoogleFonts.inter(
                      fontSize: 12.5,
                      height: 1.45,
                      color: _LaporPalette.deepBlack,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Tanggapan Resmi BPKPA Bener Meriah',
                  style: GoogleFonts.inter(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: _LaporPalette.deepBlack,
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: hasReply
                        ? _LaporPalette.oxfordNavy
                        : _LaporPalette.tileSoft,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: hasReply
                          ? _LaporPalette.oxfordNavy
                          : _LaporPalette.gold.withValues(alpha: 0.6),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        hasReply ? LucideIcons.shieldCheck : LucideIcons.clock,
                        size: 18,
                        color: hasReply
                            ? _LaporPalette.gold
                            : _LaporPalette.goldDark,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              hasReply
                                  ? 'Solusi Petugas:'
                                  : 'Dalam Antrean Petugas:',
                              style: GoogleFonts.inter(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: hasReply
                                    ? _LaporPalette.gold
                                    : _LaporPalette.oxfordNavy,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              hasReply
                                  ? tanggapan.toString()
                                  : 'Laporan Anda sudah masuk sistem dan sedang diproses verifikasi oleh petugas BPKPA Bener Meriah.',
                              style: GoogleFonts.inter(
                                fontSize: 12.5,
                                height: 1.4,
                                color: hasReply
                                    ? _LaporPalette.textOnDark
                                    : _LaporPalette.oxfordNavy,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () async {
                      final url = Uri.parse(
                        'https://wa.me/6285260001234?text=Halo%20BPKPA%20Bener%20Meriah%2C%20saya%20ingin%20menanyakan%20status%20laporan%20tiket%20${report['nomor_tiket']}',
                      );
                      if (await canLaunchUrl(url)) {
                        await launchUrl(url,
                            mode: LaunchMode.externalApplication);
                      }
                    },
                    icon: const Icon(LucideIcons.messageSquare, size: 17),
                    label: Text(
                      'Tanya Petugas via WhatsApp',
                      style: GoogleFonts.inter(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _LaporPalette.gold,
                      foregroundColor: _LaporPalette.deepBlack,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 12.5,
            color: _LaporPalette.textMuted,
          ),
        ),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: GoogleFonts.inter(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: _LaporPalette.deepBlack,
            ),
          ),
        ),
      ],
    );
  }

  String _formatDate(dynamic dateStr) {
    if (dateStr == null) return '-';
    try {
      final dt = DateTime.parse(dateStr.toString()).toLocal();
      return DateFormat('dd MMM yyyy, HH:mm', 'id_ID').format(dt);
    } catch (_) {
      return dateStr.toString();
    }
  }

  String _formatNop(dynamic nop) {
    if (nop == null || nop.toString().isEmpty) return '-';
    final s = nop.toString().replaceAll(RegExp(r'[^0-9]'), '');
    if (s.length != 18) return nop.toString();
    return '${s.substring(0, 2)}.${s.substring(2, 4)}.${s.substring(4, 7)}.'
        '${s.substring(7, 10)}.${s.substring(10, 13)}-${s.substring(13, 17)}.${s.substring(17)}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _LaporPalette.bgSoftWhite,
      body: SafeArea(
        child: Column(
          children: [
            _buildTopHeader(),
            Expanded(
              child: RefreshIndicator(
                color: _LaporPalette.gold,
                backgroundColor: _LaporPalette.oxfordNavy,
                onRefresh: _fetchReportHistory,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(
                    parent: BouncingScrollPhysics(),
                  ),
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // ── Hero Banner ──
                      _buildAnimatedSection(0, _buildHeroBanner()),
                      const SizedBox(height: 20),

                      // ── Pilih Kategori Masalah (Tile Horizontal Gaya Dashboard) ──
                      _buildAnimatedSection(1, _buildKategoriSection()),
                      const SizedBox(height: 18),

                      // ── NOP & Detail Kendala ──
                      _buildAnimatedSection(2, _buildFormCard()),
                      const SizedBox(height: 18),

                      // ── Kirim Button ──
                      _buildAnimatedSection(3, _buildKirimButton()),
                      const SizedBox(height: 26),

                      // ── Riwayat Laporan Saya ──
                      _buildAnimatedSection(4, _buildLaporanSayaSection()),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 8, 16, 8),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.maybePop(context),
            icon: const Icon(
              LucideIcons.arrowLeft,
              size: 21,
              color: _LaporPalette.deepBlack,
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Lapor Masalah',
                  style: GoogleFonts.inter(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: _LaporPalette.deepBlack,
                    letterSpacing: -0.3,
                  ),
                ),
                Text(
                  _currentUserName != null && _currentUserName!.isNotEmpty
                      ? 'Pemohon: $_currentUserName'
                      : 'Helpdesk BPKPA Kab. Bener Meriah',
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    color: _LaporPalette.textMuted,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: _fetchReportHistory,
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: _LaporPalette.tileSoft,
                shape: BoxShape.circle,
                border: Border.all(color: _LaporPalette.platinum),
              ),
              child: const Icon(
                LucideIcons.refreshCw,
                size: 17,
                color: _LaporPalette.oxfordNavy,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroBanner() {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            _LaporPalette.oxfordNavy,
            Color(0xFF0B1325),
            _LaporPalette.deepBlack,
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: _LaporPalette.oxfordNavy.withValues(alpha: 0.22),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Stack(
          children: [
            Positioned(
              right: -24,
              top: -24,
              child: Container(
                width: 132,
                height: 132,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      _LaporPalette.gold.withValues(alpha: 0.26),
                      _LaporPalette.gold.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              right: 16,
              top: 22,
              child: Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: _LaporPalette.gold.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: _LaporPalette.gold.withValues(alpha: 0.3),
                  ),
                ),
                child: const Icon(
                  LucideIcons.headphones,
                  size: 28,
                  color: _LaporPalette.gold,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 18, 86, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Helpdesk Resmi BPKPA',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: _LaporPalette.textOnDarkMuted,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'Pusat Pengaduan PBB',
                    style: GoogleFonts.inter(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: _LaporPalette.textOnDark,
                      letterSpacing: -0.4,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      const Icon(LucideIcons.zap,
                          size: 13, color: _LaporPalette.gold),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Ditindaklanjuti dalam 1×24 jam kerja',
                          style: GoogleFonts.inter(
                            fontSize: 11.5,
                            color: _LaporPalette.textOnDark,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(LucideIcons.shieldCheck,
                          size: 13, color: _LaporPalette.gold),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Pantau status & balasan petugas real-time',
                          style: GoogleFonts.inter(
                            fontSize: 11.5,
                            color: _LaporPalette.textOnDarkMuted,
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
          ],
        ),
      ),
    );
  }

  // ══════════════════════════════════════════
  // ── Kategori Masalah (Tile Horizontal Gaya Dashboard) ──
  // ══════════════════════════════════════════
  Widget _buildKategoriSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Pilih Kategori Masalah *',
          style: GoogleFonts.inter(
            fontSize: 15.5,
            fontWeight: FontWeight.w700,
            color: _LaporPalette.deepBlack,
            letterSpacing: -0.2,
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 92,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: _categories.length,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (context, index) {
              final cat = _categories[index];
              final isSelected = _selectedCategory == index;
              return GestureDetector(
                onTap: () => setState(() => _selectedCategory = index),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 106,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? _LaporPalette.oxfordNavy
                        : _LaporPalette.tileSoft,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isSelected
                          ? _LaporPalette.oxfordNavy
                          : _LaporPalette.platinum,
                      width: 1.2,
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: isSelected
                              ? _LaporPalette.gold.withValues(alpha: 0.16)
                              : _LaporPalette.oxfordNavy
                                  .withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          cat['icon'] as IconData,
                          size: 17,
                          color: isSelected
                              ? _LaporPalette.gold
                              : _LaporPalette.oxfordNavy,
                        ),
                      ),
                      const SizedBox(height: 7),
                      Text(
                        cat['short'] as String,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: isSelected
                              ? _LaporPalette.textOnDark
                              : _LaporPalette.oxfordNavy,
                          height: 1.15,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  // ══════════════════════════════════════════
  // ── Form Card: NOP Terkait & Detail Masalah ──
  // ══════════════════════════════════════════
  Widget _buildFormCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _LaporPalette.cardSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _LaporPalette.platinum, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: _LaporPalette.deepBlack.withValues(alpha: 0.03),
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
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: _LaporPalette.oxfordNavy,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  LucideIcons.fileText,
                  size: 17,
                  color: _LaporPalette.gold,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Detail Pengaduan',
                  style: GoogleFonts.inter(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: _LaporPalette.deepBlack,
                  ),
                ),
              ),
              if (_userNopList.isNotEmpty)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: _LaporPalette.tileSoft,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${_userNopList.length} NOP',
                    style: GoogleFonts.inter(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: _LaporPalette.oxfordNavy,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),

          Text(
            'NOP Terkait (Opsional)',
            style: GoogleFonts.inter(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: _LaporPalette.deepBlack,
            ),
          ),
          const SizedBox(height: 8),

          if (_userNopList.isNotEmpty) ...[
            SizedBox(
              height: 36,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                itemCount: _userNopList.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, idx) {
                  final nop = _userNopList[idx];
                  final isSel = _nopController.text == nop;
                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        _nopController.text = isSel ? '' : nop;
                      });
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 7),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: isSel
                            ? _LaporPalette.oxfordNavy
                            : _LaporPalette.tileSoft,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isSel
                              ? _LaporPalette.oxfordNavy
                              : _LaporPalette.platinum,
                        ),
                      ),
                      child: Text(
                        _formatNop(nop),
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: isSel
                              ? _LaporPalette.gold
                              : _LaporPalette.oxfordNavy,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 10),
          ],

          TextField(
            controller: _nopController,
            keyboardType: TextInputType.number,
            style: GoogleFonts.inter(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: _LaporPalette.deepBlack,
            ),
            decoration: InputDecoration(
              hintText: 'Contoh: 111702000500801120',
              hintStyle: GoogleFonts.inter(
                fontSize: 12,
                color: _LaporPalette.textMuted,
              ),
              prefixIcon: const Icon(
                LucideIcons.hash,
                size: 17,
                color: _LaporPalette.oxfordNavy,
              ),
              filled: true,
              fillColor: _LaporPalette.tileSoft,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: _LaporPalette.platinum),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: _LaporPalette.platinum),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(
                  color: _LaporPalette.oxfordNavy,
                  width: 1.4,
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),

          Text(
            'Jelaskan Kendala Anda *',
            style: GoogleFonts.inter(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: _LaporPalette.deepBlack,
            ),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _detailController,
            maxLines: 4,
            style: GoogleFonts.inter(
              fontSize: 13,
              color: _LaporPalette.deepBlack,
              height: 1.45,
            ),
            decoration: InputDecoration(
              hintText:
                  'Contoh: Saya sudah melakukan pembayaran namun status tagihan masih Belum Lunas, mohon pengecekan.',
              hintStyle: GoogleFonts.inter(
                fontSize: 12,
                color: _LaporPalette.textMuted,
                height: 1.45,
              ),
              filled: true,
              fillColor: _LaporPalette.tileSoft,
              contentPadding: const EdgeInsets.all(14),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: _LaporPalette.platinum),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: _LaporPalette.platinum),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(
                  color: _LaporPalette.oxfordNavy,
                  width: 1.4,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildKirimButton() {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: ElevatedButton.icon(
        onPressed: _isSubmitting ? null : _submitReport,
        icon: _isSubmitting
            ? const SizedBox(
                width: 19,
                height: 19,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: _LaporPalette.deepBlack,
                ),
              )
            : const Icon(LucideIcons.send, size: 18),
        label: Text(
          _isSubmitting ? 'Mengirim Laporan...' : 'Kirim Laporan Pengaduan',
          style: GoogleFonts.inter(
            fontSize: 14.5,
            fontWeight: FontWeight.w700,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: _LaporPalette.gold,
          foregroundColor: _LaporPalette.deepBlack,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
    );
  }

  // ══════════════════════════════════════════
  // ── Laporan & Pengaduan Saya ──
  // ══════════════════════════════════════════
  Widget _buildLaporanSayaSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Laporan & Pengaduan Saya',
              style: GoogleFonts.inter(
                fontSize: 15.5,
                fontWeight: FontWeight.w700,
                color: _LaporPalette.deepBlack,
                letterSpacing: -0.2,
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: _LaporPalette.tileSoft,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '${_reportHistory.length} Tiket',
                style: GoogleFonts.inter(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: _LaporPalette.oxfordNavy,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (_isLoadingHistory)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Center(
              child: CircularProgressIndicator(
                strokeWidth: 2.2,
                color: _LaporPalette.gold,
              ),
            ),
          )
        else if (_reportHistory.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: _LaporPalette.cardSurface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: _LaporPalette.platinum, width: 1.2),
            ),
            child: Column(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: const BoxDecoration(
                    color: _LaporPalette.tileSoft,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    LucideIcons.inbox,
                    size: 24,
                    color: _LaporPalette.oxfordNavy,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Belum Ada Laporan Pengaduan',
                  style: GoogleFonts.inter(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: _LaporPalette.deepBlack,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Laporan masalah yang Anda kirim akan tampil di sini beserta status tanggapan admin BPKPA.',
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    color: _LaporPalette.textMuted,
                    height: 1.4,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          )
        else
          ...List.generate(_reportHistory.length, (index) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: index < _reportHistory.length - 1 ? 12 : 0,
              ),
              child: _buildReportCard(_reportHistory[index]),
            );
          }),
      ],
    );
  }

  Widget _buildReportCard(Map<String, dynamic> report) {
    final String status = report['status']?.toString() ?? 'Dalam Proses';
    final bool isDone = status == 'Selesai';
    final bool isRejected = status == 'Ditolak';
    final hasAdminReply = report['tanggapan_admin'] != null &&
        report['tanggapan_admin'].toString().trim().isNotEmpty;

    final Color badgeBg = isDone
        ? _LaporPalette.gold
        : (isRejected
            ? _LaporPalette.deepBlack
            : _LaporPalette.gold.withValues(alpha: 0.22));
    final Color badgeText = isDone
        ? _LaporPalette.deepBlack
        : (isRejected ? _LaporPalette.textOnDark : _LaporPalette.goldDark);

    return GestureDetector(
      onTap: () => _showTicketDetailModal(report),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: _LaporPalette.cardSurface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: _LaporPalette.platinum, width: 1.2),
          boxShadow: [
            BoxShadow(
              color: _LaporPalette.deepBlack.withValues(alpha: 0.03),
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
                    color: _LaporPalette.oxfordNavy,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    LucideIcons.ticket,
                    size: 18,
                    color: _LaporPalette.gold,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        report['kategori'] ?? 'Pengaduan PBB',
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: _LaporPalette.deepBlack,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${report['nomor_tiket']} • ${_formatDate(report['created_at'])}',
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          color: _LaporPalette.textMuted,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: badgeBg,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    status,
                    style: GoogleFonts.inter(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: badgeText,
                    ),
                  ),
                ),
              ],
            ),
            if (hasAdminReply) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                decoration: BoxDecoration(
                  color: _LaporPalette.tileSoft,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: _LaporPalette.gold.withValues(alpha: 0.55),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      LucideIcons.checkCheck,
                      size: 15,
                      color: _LaporPalette.oxfordNavy,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Admin merespons: "${report['tanggapan_admin']}"',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(
                          fontSize: 11.5,
                          color: _LaporPalette.oxfordNavy,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
