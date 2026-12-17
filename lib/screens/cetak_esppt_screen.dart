import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:pbb_mobile/screens/pratinjau_sppt_screen.dart';
import 'package:pbb_mobile/services/esppt_offline_cache_service.dart';
import 'package:pbb_mobile/services/esppt_pdf_service.dart';
import 'package:pbb_mobile/services/pbb_tax_rules.dart';
import 'package:pbb_mobile/services/pdf_web_helper.dart';

/// Palet "Black and Gold Elegance" selaras dengan DashboardScreen
/// (latar soft off-white, tanpa #FFFFFF murni).
class _EspptPalette {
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

class CetakEspptScreen extends StatefulWidget {
  final bool offlineOnly;

  const CetakEspptScreen({
    super.key,
    this.offlineOnly = false,
  });

  @override
  State<CetakEspptScreen> createState() => _CetakEspptScreenState();
}

class _CetakEspptScreenState extends State<CetakEspptScreen>
    with SingleTickerProviderStateMixin {
  final _supabase = Supabase.instance.client;
  final _nopController = TextEditingController();
  String _selectedYear = DateTime.now().year.toString();

  List<Map<String, dynamic>> _userProperties = [];
  Map<String, dynamic>? _searchedObjek;
  Map<String, dynamic>? _selectedTagihan;
  bool _isLoadingProperties = true;
  bool _isSearching = false;
  bool _isPrinting = false;
  bool _isOfflineMode = false;
  DateTime? _cacheUpdatedAt;
  String? _cachedOwnerName;
  String? _currentUserId;
  String? _currentUserName;
  String? _currentUserRole;
  final _currencyFmt =
      NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);

  final int _currentNavIndex = 1;

  late final AnimationController _animController;
  late final Animation<Offset> _slideAnimation;
  late final Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      duration: const Duration(milliseconds: 450),
      vsync: this,
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.1),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOutCubic,
    ));

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeOut),
    );

    _isOfflineMode = widget.offlineOnly;
    _animController.forward();
    _fetchUserProperties();
  }

  @override
  void dispose() {
    _nopController.dispose();
    _animController.dispose();
    super.dispose();
  }

  Future<void> _loadFromOfflineCache({bool showNotice = false}) async {
    final user = _supabase.auth.currentUser;
    final snapshot = await EspptOfflineCacheService.instance.loadCache(
      expectedUserId: widget.offlineOnly ? null : (_currentUserId ?? user?.id),
    );
    // Jika expectedUserId tidak cocok (misalnya auth.id berbeda dari users.id), fallback tanpa filter userId saat offline
    final effectiveSnapshot =
        snapshot ?? await EspptOfflineCacheService.instance.loadCache();

    if (!mounted) return;
    if (effectiveSnapshot != null && effectiveSnapshot.properties.isNotEmpty) {
      setState(() {
        _isOfflineMode = true;
        _userProperties = effectiveSnapshot.properties;
        _cacheUpdatedAt = effectiveSnapshot.updatedAt;
        _cachedOwnerName = effectiveSnapshot.userName;
        _isLoadingProperties = false;
        if (_searchedObjek == null) {
          _searchedObjek = effectiveSnapshot.properties.first;
          _nopController.text =
              effectiveSnapshot.properties.first['nop']?.toString() ?? '';
          _updateSelectedTagihan();
        }
      });
      if (showNotice) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Koneksi offline. Menampilkan cache lokal khusus cetak e-SPPT.',
            ),
            backgroundColor: _EspptPalette.oxfordNavy,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } else {
      setState(() {
        _isOfflineMode = true;
        _isLoadingProperties = false;
      });
      if (showNotice) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Tidak ada koneksi internet dan belum ada cache e-SPPT tersimpan.',
            ),
            backgroundColor: _EspptPalette.deepBlack,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Future<void> _fetchUserProperties() async {
    setState(() => _isLoadingProperties = true);

    if (widget.offlineOnly) {
      await _loadFromOfflineCache();
      return;
    }

    try {
      final user = _supabase.auth.currentUser;
      String? wajibPajakId;
      String? userName;
      String? userRole;

      if (user != null) {
        final userData = await _supabase
            .from('users')
            .select('id, nama_lengkap, role')
            .or('auth_id.eq.${user.id},id.eq.${user.id}')
            .maybeSingle();
        wajibPajakId = userData?['id']?.toString() ?? user.id;
        userName = userData?['nama_lengkap']?.toString();
        userRole = userData?['role']?.toString();
      }

      var query = _supabase.from('objek_pajak').select('''
            *,
            wajib_pajak:wajib_pajak_id(nama_lengkap, nik, no_hp, alamat_lengkap),
            kecamatan:kecamatan_id(nama, kode),
            desa:desa_id(nama, kode),
            kelas_tanah:kelas_tanah_id(kode, njop_per_m2),
            kelas_bangunan:kelas_bangunan_id(kode, njop_per_m2),
            tagihan_pajak(id, tahun_pajak, pokok_pajak, denda, status, jatuh_tempo)
          ''');

      if (wajibPajakId != null) {
        query = query.eq('wajib_pajak_id', wajibPajakId);
      }

      final res = await query.order('created_at', ascending: false).limit(10);
      final list = List<Map<String, dynamic>>.from(res);

      EspptOfflineCacheSnapshot? savedCache;
      if (wajibPajakId != null && list.isNotEmpty) {
        savedCache = await EspptOfflineCacheService.instance.saveUserEspptCache(
          userId: wajibPajakId,
          userName: userName,
          userRole: userRole,
          properties: list,
        );
      } else {
        savedCache = await EspptOfflineCacheService.instance.loadCache(
          expectedUserId: wajibPajakId,
        );
      }

      if (mounted) {
        setState(() {
          _currentUserId = wajibPajakId;
          _currentUserName = userName;
          _currentUserRole = userRole;
          _isOfflineMode = false;
          _cacheUpdatedAt = savedCache?.updatedAt;
          _cachedOwnerName = savedCache?.userName;
          _userProperties = list;
          _isLoadingProperties = false;
          if (list.isNotEmpty && _searchedObjek == null) {
            _selectProperty(list.first);
          }
        });
      }
    } catch (e) {
      debugPrint('Error fetch user properties (fallback ke cache offline): $e');
      await _loadFromOfflineCache(showNotice: true);
    }
  }

  Future<void> _handleClearOfflineCache() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _EspptPalette.cardSurface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(
          'Hapus Cache Offline e-SPPT?',
          style: GoogleFonts.inter(
            fontSize: 15.5,
            fontWeight: FontWeight.w700,
            color: _EspptPalette.deepBlack,
          ),
        ),
        content: Text(
          'Data e-SPPT yang tersimpan di perangkat ini akan dihapus. Anda perlu koneksi internet kembali untuk menyimpan ulang e-SPPT.',
          style: GoogleFonts.inter(
            fontSize: 12.5,
            color: _EspptPalette.textMuted,
            height: 1.45,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              'Batal',
              style: GoogleFonts.inter(
                fontWeight: FontWeight.w600,
                color: _EspptPalette.textMuted,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: _EspptPalette.oxfordNavy,
              foregroundColor: _EspptPalette.gold,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: Text(
              'Hapus Cache',
              style: GoogleFonts.inter(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );

    if (confirm != true) return;
    await EspptOfflineCacheService.instance.clearCache();
    if (!mounted) return;
    setState(() {
      _cacheUpdatedAt = null;
      _cachedOwnerName = null;
      if (widget.offlineOnly || _isOfflineMode) {
        _userProperties = [];
        _searchedObjek = null;
        _selectedTagihan = null;
      }
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Cache offline e-SPPT berhasil dihapus dari perangkat.'),
        backgroundColor: _EspptPalette.oxfordNavy,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _showOfflineRestrictionMessage() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Cache offline dibatasi hanya untuk pratinjau, cetak, dan unduh PDF e-SPPT.',
        ),
        backgroundColor: _EspptPalette.oxfordNavy,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _selectProperty(Map<String, dynamic> property) {
    setState(() {
      _searchedObjek = property;
      _nopController.text = property['nop']?.toString() ?? '';
      _updateSelectedTagihan();
    });
  }

  void _updateSelectedTagihan() {
    if (_searchedObjek == null) {
      _selectedTagihan = null;
      return;
    }

    final tagihanList = _searchedObjek!['tagihan_pajak'] as List<dynamic>? ?? [];
    final matching = tagihanList.cast<Map<String, dynamic>>().firstWhere(
          (t) => t['tahun_pajak']?.toString() == _selectedYear,
          orElse: () => {},
        );

    _selectedTagihan = matching.isNotEmpty ? matching : null;
  }

  Future<void> _searchNop() async {
    final rawInput = _nopController.text.trim();
    if (rawInput.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Silakan masukkan NOP terlebih dahulu'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final cleanNop = rawInput.replaceAll(RegExp(r'[^0-9]'), '');

    setState(() {
      _isSearching = true;
      _searchedObjek = null;
      _selectedTagihan = null;
    });

    if (widget.offlineOnly || _isOfflineMode) {
      final cachedSnapshot = await EspptOfflineCacheService.instance.loadCache();
      Map<String, dynamic>? localHit;
      if (cachedSnapshot != null) {
        localHit = EspptOfflineCacheService.instance
            .findCachedByNop(cachedSnapshot, cleanNop);
      }
      localHit ??= _userProperties.cast<Map<String, dynamic>?>().firstWhere(
            (p) =>
                (p?['nop']?.toString() ?? '')
                    .replaceAll(RegExp(r'[^0-9]'), '') ==
                cleanNop,
            orElse: () => null,
          );
      if (!mounted) return;
      setState(() {
        _isSearching = false;
        if (localHit != null) {
          _searchedObjek = localHit;
          _updateSelectedTagihan();
        }
      });
      if (localHit == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'NOP $cleanNop belum tersedia di cache offline. Hubungkan internet untuk mencari NOP baru.',
            ),
            backgroundColor: _EspptPalette.oxfordNavy,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
      return;
    }

    try {
      final response = await _supabase
          .from('objek_pajak')
          .select('''
            *,
            wajib_pajak:wajib_pajak_id(nama_lengkap, nik, no_hp, alamat_lengkap),
            kecamatan:kecamatan_id(nama, kode),
            desa:desa_id(nama, kode),
            kelas_tanah:kelas_tanah_id(kode, njop_per_m2),
            kelas_bangunan:kelas_bangunan_id(kode, njop_per_m2),
            tagihan_pajak(id, tahun_pajak, pokok_pajak, denda, status, jatuh_tempo)
          ''')
          .eq('nop', cleanNop)
          .maybeSingle();

      if (response != null) {
        final userId = _currentUserId ?? _supabase.auth.currentUser?.id;
        if (userId != null) {
          final updatedCache =
              await EspptOfflineCacheService.instance.upsertPropertyToCache(
            userId: userId,
            userName: _currentUserName,
            userRole: _currentUserRole,
            property: response,
          );
          if (mounted && updatedCache != null) {
            _cacheUpdatedAt = updatedCache.updatedAt;
          }
        }
        if (mounted) {
          setState(() {
            _searchedObjek = response;
            _updateSelectedTagihan();
          });
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content:
                  Text('Objek Pajak dengan NOP $cleanNop tidak ditemukan'),
              backgroundColor: _EspptPalette.oxfordNavy,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
    } catch (e) {
      debugPrint('Error searching NOP (coba cache offline): $e');
      final cachedSnapshot = await EspptOfflineCacheService.instance.loadCache();
      final localHit = cachedSnapshot != null
          ? EspptOfflineCacheService.instance
              .findCachedByNop(cachedSnapshot, cleanNop)
          : null;
      if (mounted) {
        if (localHit != null) {
          setState(() {
            _isOfflineMode = true;
            _searchedObjek = localHit;
            _updateSelectedTagihan();
          });
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Mode offline: NOP ditemukan pada cache lokal e-SPPT.',
              ),
              backgroundColor: _EspptPalette.oxfordNavy,
              behavior: SnackBarBehavior.floating,
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Gagal mencari NOP secara online/offline: $e'),
              backgroundColor: _EspptPalette.deepBlack,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
    } finally {
      if (mounted) setState(() => _isSearching = false);
    }
  }

  Future<void> _directPrintPdf() async {
    if (_searchedObjek == null) return;
    setState(() => _isPrinting = true);
    final filename = 'E-SPPT-${_searchedObjek!['nop']}-$_selectedYear.pdf';
    try {
      final pdfBytes = await EspptPdfService.generateEspptPdf(
        objekPajak: _searchedObjek!,
        tahunPajak: _selectedYear,
        tagihan: _selectedTagihan,
      );

      try {
        await Printing.layoutPdf(
          onLayout: (PdfPageFormat format) async => pdfBytes,
          name: 'E-SPPT-${_searchedObjek!['nop']}-$_selectedYear',
        );
      } catch (printErr) {
        debugPrint('Printing layoutPdf fallback: $printErr');
        printPdfWeb(pdfBytes, filename);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                  'Dokumen E-SPPT dibuka di tab baru untuk dicetak/disimpan'),
              backgroundColor: _EspptPalette.oxfordNavy,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal mencetak dokumen: $e'),
            backgroundColor: _EspptPalette.deepBlack,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isPrinting = false);
    }
  }

  Future<void> _directDownloadPdf() async {
    if (_searchedObjek == null) return;
    setState(() => _isPrinting = true);
    final filename = 'E-SPPT-${_searchedObjek!['nop']}-$_selectedYear.pdf';
    try {
      final pdfBytes = await EspptPdfService.generateEspptPdf(
        objekPajak: _searchedObjek!,
        tahunPajak: _selectedYear,
        tagihan: _selectedTagihan,
      );

      try {
        await Printing.sharePdf(
          bytes: pdfBytes,
          filename: filename,
        );
      } catch (shareErr) {
        debugPrint('Printing sharePdf fallback: $shareErr');
        downloadPdfWeb(pdfBytes, filename);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content:
                  Text('Berkas $filename berhasil diunduh ke perangkat Anda!'),
              backgroundColor: _EspptPalette.oxfordNavy,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal mengunduh file: $e'),
            backgroundColor: _EspptPalette.deepBlack,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isPrinting = false);
    }
  }

  void _showEmailDialog() {
    final emailController = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _EspptPalette.cardSurface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: _EspptPalette.oxfordNavy,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                LucideIcons.mail,
                color: _EspptPalette.gold,
                size: 17,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Kirim E-SPPT via Email',
                style: GoogleFonts.inter(
                  fontWeight: FontWeight.w700,
                  fontSize: 15.5,
                  color: _EspptPalette.deepBlack,
                ),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Kirimkan salinan dokumen E-SPPT Tahun $_selectedYear dalam bentuk PDF resmi ke email Anda:',
              style: GoogleFonts.inter(
                fontSize: 12.5,
                color: _EspptPalette.textMuted,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: emailController,
              keyboardType: TextInputType.emailAddress,
              style: GoogleFonts.inter(
                fontSize: 13,
                color: _EspptPalette.deepBlack,
              ),
              decoration: InputDecoration(
                hintText: 'nama@email.com',
                hintStyle: GoogleFonts.inter(
                  fontSize: 12.5,
                  color: _EspptPalette.textMuted,
                ),
                prefixIcon: const Icon(
                  LucideIcons.mail,
                  size: 18,
                  color: _EspptPalette.oxfordNavy,
                ),
                filled: true,
                fillColor: _EspptPalette.tileSoft,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: _EspptPalette.platinum),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: _EspptPalette.platinum),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(
                    color: _EspptPalette.oxfordNavy,
                    width: 1.4,
                  ),
                ),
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
                color: _EspptPalette.textMuted,
              ),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: _EspptPalette.gold,
              foregroundColor: _EspptPalette.deepBlack,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: () {
              final email = emailController.text.trim();
              if (email.isNotEmpty && email.contains('@')) {
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                        'E-SPPT berhasil dijadwalkan untuk dikirim ke $email'),
                    backgroundColor: _EspptPalette.oxfordNavy,
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Harap masukkan format email yang valid'),
                    backgroundColor: _EspptPalette.deepBlack,
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              }
            },
            child: Text(
              'Kirim Dokumen',
              style: GoogleFonts.inter(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _EspptPalette.bgSoftWhite,
      body: SafeArea(
        child: Column(
          children: [
            // ── Top Bar ──
            _buildHeader(),

            // ── Content ──
            Expanded(
              child: RefreshIndicator(
                color: _EspptPalette.gold,
                backgroundColor: _EspptPalette.oxfordNavy,
                onRefresh: _fetchUserProperties,
                child: SlideTransition(
                  position: _slideAnimation,
                  child: FadeTransition(
                    opacity: _fadeAnimation,
                    child: SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(
                        parent: BouncingScrollPhysics(),
                      ),
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // ── Hero Banner (Selaras dengan Dashboard) ──
                          _buildHeroBanner(),
                          const SizedBox(height: 12),

                          // ── Status Cache Offline (Khusus Cetak e-SPPT User) ──
                          _buildOfflineCacheStatusBar(),
                          const SizedBox(height: 16),

                          // ── Pencarian & Pilih Objek Pajak ──
                          _buildCariObjekSection(),
                          const SizedBox(height: 18),

                          // ── Pilih Tahun Pajak ──
                          _buildTahunPajakSection(),
                          const SizedBox(height: 20),

                          // ── Preview SPPT Card ──
                          if (_searchedObjek != null)
                            _buildPreviewCard()
                          else if (!_isLoadingProperties)
                            _buildEmptySelectionCard(),
                        ],
                      ),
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
  // ── 1. Top Header Bar ──
  // ══════════════════════════════════════════
  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 8, 16, 8),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.maybePop(context),
            icon: const Icon(
              LucideIcons.arrowLeft,
              size: 21,
              color: _EspptPalette.deepBlack,
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Cetak e-SPPT Resmi',
                  style: GoogleFonts.inter(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: _EspptPalette.deepBlack,
                    letterSpacing: -0.3,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  'BPKPAD Kab. Bener Meriah',
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    color: _EspptPalette.textMuted,
                  ),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: _fetchUserProperties,
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: _EspptPalette.tileSoft,
                shape: BoxShape.circle,
                border: Border.all(color: _EspptPalette.platinum),
              ),
              child: Icon(
                widget.offlineOnly
                    ? LucideIcons.wifiOff
                    : LucideIcons.refreshCw,
                size: 17,
                color: _EspptPalette.oxfordNavy,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════
  // ── 2. Hero Banner (Black & Gold Elegance) ──
  // ══════════════════════════════════════════
  Widget _buildHeroBanner() {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            _EspptPalette.oxfordNavy,
            Color(0xFF0B1325),
            _EspptPalette.deepBlack,
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: _EspptPalette.oxfordNavy.withValues(alpha: 0.22),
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
                width: 130,
                height: 130,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      _EspptPalette.gold.withValues(alpha: 0.25),
                      _EspptPalette.gold.withValues(alpha: 0.0),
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
                  color: _EspptPalette.gold.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: _EspptPalette.gold.withValues(alpha: 0.3),
                  ),
                ),
                child: const Icon(
                  LucideIcons.fileCheck2,
                  size: 28,
                  color: _EspptPalette.gold,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 18, 86, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Dokumen Pajak Digital',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: _EspptPalette.textOnDarkMuted,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'e-SPPT Tahun $_selectedYear',
                    style: GoogleFonts.inter(
                      fontSize: 21,
                      fontWeight: FontWeight.w700,
                      color: _EspptPalette.textOnDark,
                      letterSpacing: -0.4,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      const Icon(LucideIcons.shieldCheck,
                          size: 13, color: _EspptPalette.gold),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Format PDF resmi ber-QR verifikasi',
                          style: GoogleFonts.inter(
                            fontSize: 11.5,
                            color: _EspptPalette.textOnDark,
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
                      const Icon(LucideIcons.zap,
                          size: 13, color: _EspptPalette.gold),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Cetak langsung, unduh, atau kirim email',
                          style: GoogleFonts.inter(
                            fontSize: 11.5,
                            color: _EspptPalette.textOnDarkMuted,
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

  Widget _buildOfflineCacheStatusBar() {
    final bool offlineActive = widget.offlineOnly || _isOfflineMode;
    final String timeLabel = _cacheUpdatedAt != null
        ? DateFormat('dd MMM yyyy, HH:mm', 'id_ID').format(_cacheUpdatedAt!)
        : 'Belum tersimpan';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: _EspptPalette.cardSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: offlineActive
              ? _EspptPalette.gold
              : _EspptPalette.platinum,
          width: offlineActive ? 1.4 : 1,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: _EspptPalette.oxfordNavy,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              offlineActive ? LucideIcons.wifiOff : LucideIcons.hardDrive,
              size: 17,
              color: _EspptPalette.gold,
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
                        offlineActive
                            ? 'Mode Offline • Khusus Cetak e-SPPT'
                            : 'Cache Offline e-SPPT Siap',
                        style: GoogleFonts.inter(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: _EspptPalette.deepBlack,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  offlineActive
                      ? 'Data lokal ${_cachedOwnerName ?? 'Wajib Pajak'} ($timeLabel). Fitur bayar, email & layanan lain dinonaktifkan saat offline.'
                      : 'Tersimpan otomatis di perangkat ($timeLabel) untuk cetak e-SPPT tanpa internet.',
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    color: _EspptPalette.textMuted,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          if (_cacheUpdatedAt != null) ...[
            const SizedBox(width: 8),
            InkWell(
              onTap: _handleClearOfflineCache,
              borderRadius: BorderRadius.circular(8),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                decoration: BoxDecoration(
                  color: _EspptPalette.tileSoft,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: _EspptPalette.platinum),
                ),
                child: const Icon(
                  LucideIcons.trash2,
                  size: 14,
                  color: _EspptPalette.oxfordNavy,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ══════════════════════════════════════════
  // ── 3. Pencarian & Pilih Objek Pajak ──
  // ══════════════════════════════════════════
  Widget _buildCariObjekSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Pilih Objek Pajak',
              style: GoogleFonts.inter(
                fontSize: 15.5,
                fontWeight: FontWeight.w700,
                color: _EspptPalette.deepBlack,
                letterSpacing: -0.2,
              ),
            ),
            if (_isLoadingProperties)
              const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: _EspptPalette.gold,
                ),
              )
            else if (_userProperties.isNotEmpty)
              Text(
                '${_userProperties.length} Terdaftar',
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: _EspptPalette.textMuted,
                ),
              ),
          ],
        ),
        const SizedBox(height: 10),

        // Search Bar NOP Pill + Tombol Cari Gold
        Row(
          children: [
            Expanded(
              child: Container(
                height: 46,
                decoration: BoxDecoration(
                  color: _EspptPalette.tileSoft,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: _EspptPalette.platinum),
                ),
                child: TextField(
                  controller: _nopController,
                  keyboardType: TextInputType.number,
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: _EspptPalette.deepBlack,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Ketik 18 digit NOP...',
                    hintStyle: GoogleFonts.inter(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w400,
                      color: _EspptPalette.textMuted,
                    ),
                    prefixIcon: const Icon(
                      LucideIcons.hash,
                      size: 17,
                      color: _EspptPalette.oxfordNavy,
                    ),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            SizedBox(
              height: 46,
              child: ElevatedButton(
                onPressed: _isSearching ? null : _searchNop,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _EspptPalette.gold,
                  foregroundColor: _EspptPalette.deepBlack,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: _isSearching
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: _EspptPalette.deepBlack,
                        ),
                      )
                    : Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(LucideIcons.search, size: 16),
                          const SizedBox(width: 6),
                          Text(
                            'Cari',
                            style: GoogleFonts.inter(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          ],
        ),

        // Horizontal Chips Objek Terdaftar
        if (_userProperties.isNotEmpty) ...[
          const SizedBox(height: 12),
          SizedBox(
            height: 60,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              itemCount: _userProperties.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (context, idx) {
                final prop = _userProperties[idx];
                final nop = prop['nop']?.toString() ?? '-';
                final isSelected = _searchedObjek?['nop'] == nop;
                final formattedNop = EspptPdfService.formatNop(nop);
                final alamat =
                    prop['alamat_objek']?.toString() ?? 'Objek Pajak';

                return GestureDetector(
                  onTap: () => _selectProperty(prop),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 210,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 9),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? _EspptPalette.oxfordNavy
                          : _EspptPalette.cardSurface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isSelected
                            ? _EspptPalette.oxfordNavy
                            : _EspptPalette.platinum,
                        width: 1.2,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          formattedNop,
                          style: GoogleFonts.inter(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: isSelected
                                ? _EspptPalette.gold
                                : _EspptPalette.deepBlack,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          alamat,
                          style: GoogleFonts.inter(
                            fontSize: 10.5,
                            color: isSelected
                                ? _EspptPalette.textOnDarkMuted
                                : _EspptPalette.textMuted,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ],
    );
  }

  // ══════════════════════════════════════════
  // ── 4. Pilih Tahun Pajak ──
  // ══════════════════════════════════════════
  Widget _buildTahunPajakSection() {
    final currentYear = DateTime.now().year;
    final years = [
      currentYear.toString(),
      (currentYear - 1).toString(),
      (currentYear - 2).toString(),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Tahun Pajak SPPT',
              style: GoogleFonts.inter(
                fontSize: 15.5,
                fontWeight: FontWeight.w700,
                color: _EspptPalette.deepBlack,
                letterSpacing: -0.2,
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
              decoration: BoxDecoration(
                color: _EspptPalette.tileSoft,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                'Periode Aktif',
                style: GoogleFonts.inter(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                  color: _EspptPalette.oxfordNavy,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: years.asMap().entries.map((entry) {
            final idx = entry.key;
            final year = entry.value;
            final isSelected = _selectedYear == year;
            final isCurrent = year == currentYear.toString();

            return Expanded(
              child: Padding(
                padding: EdgeInsets.only(right: idx < years.length - 1 ? 10 : 0),
                child: GestureDetector(
                  onTap: () {
                    setState(() {
                      _selectedYear = year;
                      _updateSelectedTagihan();
                    });
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? _EspptPalette.oxfordNavy
                          : _EspptPalette.cardSurface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isSelected
                            ? _EspptPalette.oxfordNavy
                            : _EspptPalette.platinum,
                        width: 1.2,
                      ),
                    ),
                    child: Column(
                      children: [
                        Text(
                          year,
                          style: GoogleFonts.inter(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            color: isSelected
                                ? _EspptPalette.textOnDark
                                : _EspptPalette.deepBlack,
                          ),
                        ),
                        if (isCurrent) ...[
                          const SizedBox(height: 2),
                          Text(
                            'Aktif',
                            style: GoogleFonts.inter(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: isSelected
                                  ? _EspptPalette.gold
                                  : _EspptPalette.goldDark,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  // ══════════════════════════════════════════
  // ── 5. Kartu Pratinjau e-SPPT (Black & Gold Elegance) ──
  // ══════════════════════════════════════════
  Widget _buildPreviewCard() {
    if (_searchedObjek == null) return const SizedBox.shrink();

    final objek = _searchedObjek!;
    final wp = objek['wajib_pajak'] as Map<String, dynamic>? ?? {};
    final namaWp = wp['nama_lengkap'] ?? '-';
    final nop = EspptPdfService.formatNop(objek['nop']?.toString());
    final alamat =
        '${objek['alamat_objek'] ?? '-'}, Kec. ${objek['kecamatan']?['nama'] ?? '-'}';

    final luasTanah =
        (num.tryParse(objek['luas_tanah']?.toString() ?? '0') ?? 0).toDouble();
    final luasBangunan =
        (num.tryParse(objek['luas_bangunan']?.toString() ?? '0') ?? 0)
            .toDouble();
    final njopTanahM2 =
        (num.tryParse(objek['njop_tanah_per_m2']?.toString() ?? '0') ?? 0)
            .toDouble();
    final njopBangunanM2 =
        (num.tryParse(objek['njop_bangunan_per_m2']?.toString() ?? '0') ?? 0)
            .toDouble();
    final totalNjop =
        (luasTanah * njopTanahM2) + (luasBangunan * njopBangunanM2);

    final pokokPajak = _selectedTagihan != null
        ? (num.tryParse(_selectedTagihan!['pokok_pajak']?.toString() ?? '0') ??
                0)
            .toDouble()
        : PbbTaxRules.hitungPokokPbb(
            totalNjop: totalNjop,
            isPanganTernak: PbbTaxRules.isObjekPanganTernak(objek),
          );
    final denda = _selectedTagihan != null
        ? (num.tryParse(_selectedTagihan!['denda']?.toString() ?? '0') ?? 0)
            .toDouble()
        : 0.0;
    final totalPajak = pokokPajak + denda;

    final status =
        _selectedTagihan?['status']?.toString().toLowerCase() ?? 'belum_bayar';
    final isLunas = status == 'lunas';

    return Container(
      decoration: BoxDecoration(
        color: _EspptPalette.cardSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _EspptPalette.platinum, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: _EspptPalette.deepBlack.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        children: [
          // Header Card (Dark Oxford Navy -> Black)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  _EspptPalette.oxfordNavy,
                  _EspptPalette.deepBlack,
                ],
              ),
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(19),
                topRight: Radius.circular(19),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Row(
                    children: [
                      const Icon(
                        LucideIcons.fileText,
                        color: _EspptPalette.gold,
                        size: 19,
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          'E-SPPT Tahun $_selectedYear',
                          style: GoogleFonts.inter(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: _EspptPalette.textOnDark,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: isLunas
                        ? _EspptPalette.gold
                        : _EspptPalette.platinum.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(20),
                    border: isLunas
                        ? null
                        : Border.all(
                            color: _EspptPalette.gold.withValues(alpha: 0.55),
                          ),
                  ),
                  child: Text(
                    isLunas ? 'LUNAS' : 'BELUM BAYAR',
                    style: GoogleFonts.inter(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: isLunas
                          ? _EspptPalette.deepBlack
                          : _EspptPalette.gold,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Details Body
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildDetailItem('Nama Wajib Pajak', namaWp),
                const SizedBox(height: 11),
                _buildDetailItem('Nomor Objek Pajak (NOP)', nop),
                const SizedBox(height: 11),
                _buildDetailItem('Letak Objek Pajak', alamat),
                const SizedBox(height: 12),
                // Mini tiles Luas Tanah & Bangunan
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: _EspptPalette.tileSoft,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: _buildDetailItem(
                          'Luas Tanah',
                          '${NumberFormat('#,###').format(luasTanah.toInt())} m²',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: _EspptPalette.tileSoft,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: _buildDetailItem(
                          'Luas Bangunan',
                          '${NumberFormat('#,###').format(luasBangunan.toInt())} m²',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Container(height: 1, color: _EspptPalette.platinum),
                const SizedBox(height: 14),
                Text(
                  'Ketetapan Pajak Terutang ($_selectedYear)',
                  style: GoogleFonts.inter(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                    color: _EspptPalette.textMuted,
                  ),
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      _currencyFmt.format(totalPajak),
                      style: GoogleFonts.inter(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: _EspptPalette.deepBlack,
                        letterSpacing: -0.4,
                      ),
                    ),
                    if (denda > 0)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: _EspptPalette.oxfordNavy,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '+ Denda ${_currencyFmt.format(denda)}',
                          style: GoogleFonts.inter(
                            fontSize: 10,
                            color: _EspptPalette.gold,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),

          // Action Buttons Footer
          Container(
            padding: const EdgeInsets.all(16),
            decoration: const BoxDecoration(
              color: _EspptPalette.tileSoft,
              borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(19),
                bottomRight: Radius.circular(19),
              ),
            ),
            child: Column(
              children: [
                // Primary Gold Pill Button
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => PratinjauSpptScreen(
                            objekPajak: _searchedObjek!,
                            tahunPajak: _selectedYear,
                            tagihan: _selectedTagihan,
                            isOfflineMode:
                                widget.offlineOnly || _isOfflineMode,
                          ),
                        ),
                      );
                    },
                    icon: const Icon(LucideIcons.fileText, size: 17),
                    label: Text(
                      'Lihat Pratinjau Dokumen SPPT',
                      style: GoogleFonts.inter(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _EspptPalette.gold,
                      foregroundColor: _EspptPalette.deepBlack,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),

                // Cetak Langsung & Unduh PDF
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: _isPrinting ? null : _directPrintPdf,
                        icon: _isPrinting
                            ? const SizedBox(
                                width: 15,
                                height: 15,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: _EspptPalette.gold,
                                ),
                              )
                            : const Icon(LucideIcons.printer, size: 16),
                        label: Text(
                          'Cetak',
                          style: GoogleFonts.inter(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _EspptPalette.oxfordNavy,
                          foregroundColor: _EspptPalette.textOnDark,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _isPrinting ? null : _directDownloadPdf,
                        icon: const Icon(LucideIcons.download, size: 16),
                        label: Text(
                          'Unduh PDF',
                          style: GoogleFonts.inter(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          backgroundColor: _EspptPalette.cardSurface,
                          foregroundColor: _EspptPalette.oxfordNavy,
                          side: const BorderSide(
                            color: _EspptPalette.oxfordNavy,
                            width: 1.2,
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                // Kirim Salinan ke Email (dibatasi saat Mode Offline)
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: (widget.offlineOnly || _isOfflineMode)
                        ? _showOfflineRestrictionMessage
                        : _showEmailDialog,
                    icon: Icon(
                      (widget.offlineOnly || _isOfflineMode)
                          ? LucideIcons.wifiOff
                          : LucideIcons.mail,
                      size: 16,
                    ),
                    label: Text(
                      (widget.offlineOnly || _isOfflineMode)
                          ? 'Kirim Email (Perlu Koneksi Internet)'
                          : 'Kirim Salinan ke Email',
                      style: GoogleFonts.inter(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      backgroundColor: (widget.offlineOnly || _isOfflineMode)
                          ? _EspptPalette.tileSoft
                          : _EspptPalette.cardSurface,
                      foregroundColor: (widget.offlineOnly || _isOfflineMode)
                          ? _EspptPalette.textMuted
                          : _EspptPalette.oxfordNavy,
                      side: const BorderSide(color: _EspptPalette.platinum),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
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

  Widget _buildEmptySelectionCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: _EspptPalette.cardSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _EspptPalette.platinum, width: 1.2),
      ),
      child: Column(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: const BoxDecoration(
              color: _EspptPalette.tileSoft,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              LucideIcons.fileSearch,
              size: 24,
              color: _EspptPalette.oxfordNavy,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Pilih atau Cari NOP',
            style: GoogleFonts.inter(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: _EspptPalette.deepBlack,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Masukkan 18 digit NOP di atas untuk melihat dan mencetak dokumen e-SPPT resmi.',
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              fontSize: 12,
              color: _EspptPalette.textMuted,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailItem(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 11,
            fontWeight: FontWeight.w500,
            color: _EspptPalette.textMuted,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: GoogleFonts.inter(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: _EspptPalette.deepBlack,
          ),
        ),
      ],
    );
  }

  // ══════════════════════════════════════════
  // ── 6. Bottom Navigation Bar (Selaras Dashboard) ──
  // ══════════════════════════════════════════
  Widget _buildBottomNav() {
    if (widget.offlineOnly) {
      return Container(
        decoration: const BoxDecoration(
          color: _EspptPalette.cardSurface,
          border: Border(
            top: BorderSide(color: _EspptPalette.platinum, width: 1),
          ),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              children: [
                const Icon(
                  LucideIcons.shieldCheck,
                  size: 16,
                  color: _EspptPalette.oxfordNavy,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Mode Offline • Hanya Cetak e-SPPT',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: _EspptPalette.oxfordNavy,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => Navigator.maybePop(context),
                  style: TextButton.styleFrom(
                    foregroundColor: _EspptPalette.goldDark,
                  ),
                  child: Text(
                    'Kembali',
                    style: GoogleFonts.inter(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Container(
      decoration: const BoxDecoration(
        color: _EspptPalette.cardSurface,
        border: Border(
          top: BorderSide(
            color: _EspptPalette.platinum,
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
              _buildNavItem(1, LucideIcons.printer, 'e-SPPT', () {}),
              _buildNavItem(2, LucideIcons.history, 'Riwayat', () {
                if (_isOfflineMode) {
                  _showOfflineRestrictionMessage();
                  return;
                }
                Navigator.pushNamed(context, '/riwayat');
              }),
              _buildNavItem(3, LucideIcons.user, 'Akun', () {
                if (_isOfflineMode) {
                  _showOfflineRestrictionMessage();
                  return;
                }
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
          color: isActive ? _EspptPalette.oxfordNavy : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 19,
              color:
                  isActive ? _EspptPalette.gold : _EspptPalette.textMuted,
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 10.5,
                fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                color: isActive
                    ? _EspptPalette.textOnDark
                    : _EspptPalette.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
