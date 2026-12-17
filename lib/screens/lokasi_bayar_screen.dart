import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pbb_mobile/services/lokasi_bayar_service.dart';
import 'package:url_launcher/url_launcher.dart';

/// Palet "Black and Gold Elegance" selaras dengan DashboardScreen
/// (latar soft off-white, tanpa #FFFFFF murni).
class _LokasiPalette {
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
}

class LokasiBayarScreen extends StatefulWidget {
  const LokasiBayarScreen({super.key});

  @override
  State<LokasiBayarScreen> createState() => _LokasiBayarScreenState();
}

class _LokasiBayarScreenState extends State<LokasiBayarScreen>
    with SingleTickerProviderStateMixin {
  final _lokasiService = LokasiBayarService.instance;
  String? _selectedLocationId;

  late final AnimationController _pulseController;
  late final Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _lokasiService.addListener(_onLokasiChanged);
    _lokasiService.loadFromSupabase();

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 0.9, end: 1.14).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _lokasiService.removeListener(_onLokasiChanged);
    _pulseController.dispose();
    super.dispose();
  }

  void _onLokasiChanged() {
    if (mounted) setState(() {});
  }

  LokasiBayarModel get _currentLocation {
    final active = _lokasiService.activeItems;
    if (active.isEmpty) return _lokasiService.primaryLocation;
    if (_selectedLocationId != null) {
      final match = active.where((e) => e.id == _selectedLocationId);
      if (match.isNotEmpty) return match.first;
    }
    return active.first;
  }

  Map<String, dynamic> _getLiveStatus() {
    final now = DateTime.now().toUtc().add(const Duration(hours: 7)); // WIB
    final weekday = now.weekday;
    final currentTimeInMinutes = now.hour * 60 + now.minute;

    if (weekday >= DateTime.monday && weekday <= DateTime.thursday) {
      if (currentTimeInMinutes >= 8 * 60 &&
          currentTimeInMinutes <= 16 * 60 + 30) {
        return {
          'state': 'open',
          'badge': 'Loket Buka',
          'desc': 'Pelayanan s/d 16:30 WIB',
        };
      }
    } else if (weekday == DateTime.friday) {
      if (currentTimeInMinutes >= 8 * 60 && currentTimeInMinutes < 12 * 60) {
        return {
          'state': 'open',
          'badge': 'Loket Buka',
          'desc': 'Istirahat Jum\'at pukul 12:00 WIB',
        };
      } else if (currentTimeInMinutes >= 12 * 60 &&
          currentTimeInMinutes < 14 * 60) {
        return {
          'state': 'break',
          'badge': 'Istirahat',
          'desc': 'Buka kembali pukul 14:00 WIB',
        };
      } else if (currentTimeInMinutes >= 14 * 60 &&
          currentTimeInMinutes <= 16 * 60 + 30) {
        return {
          'state': 'open',
          'badge': 'Loket Buka',
          'desc': 'Pelayanan s/d 16:30 WIB',
        };
      }
    }

    return {
      'state': 'closed',
      'badge': 'Loket Tutup',
      'desc': 'Buka hari kerja pukul 08:00 WIB',
    };
  }

  Future<void> _openGoogleMaps({bool isDirections = true}) async {
    final loc = _currentLocation;
    final String urlString = isDirections
        ? 'https://www.google.com/maps/dir/?api=1&destination=${loc.latitude},${loc.longitude}'
        : 'https://www.google.com/maps/search/?api=1&query=${loc.latitude},${loc.longitude}';

    final Uri uri = Uri.parse(urlString);

    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched && mounted) {
        await launchUrl(uri, mode: LaunchMode.platformDefault);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Tidak dapat membuka peta: $e'),
            backgroundColor: _LokasiPalette.oxfordNavy,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  void _copyToClipboard(String text, String message) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(LucideIcons.checkCircle2,
                color: _LokasiPalette.gold, size: 18),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: GoogleFonts.inter(
                  fontSize: 12.5,
                  color: _LokasiPalette.textOnDark,
                ),
              ),
            ),
          ],
        ),
        backgroundColor: _LokasiPalette.oxfordNavy,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final status = _getLiveStatus();
    final activeLocations = _lokasiService.activeItems;
    final loc = _currentLocation;

    return Scaffold(
      backgroundColor: _LokasiPalette.bgSoftWhite,
      body: SafeArea(
        child: Column(
          children: [
            _buildTopHeader(loc),
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (activeLocations.length > 1) ...[
                      _buildLocationSelectorStrip(activeLocations, loc),
                      const SizedBox(height: 14),
                    ],

                    // ── 1. Dark Map Hero Card ──
                    _buildMapHeroCard(loc),
                    const SizedBox(height: 16),

                    // ── 2. Office Info & Quick Actions Card ──
                    _buildOfficeHeaderCard(status, loc),
                    const SizedBox(height: 20),

                    // ── 3. Layanan di Loket (Grid 2x2 Gaya Dashboard) ──
                    _buildAvailableServicesGrid(loc),
                    const SizedBox(height: 20),

                    // ── 4. Titik Koordinat Lokasi ──
                    _buildCoordinatesCard(loc),
                    const SizedBox(height: 16),

                    // ── 5. Jadwal & Jam Operasional ──
                    _buildOperatingHoursCard(loc),
                    const SizedBox(height: 16),

                    // ── 6. Panduan Datang ke Loket ──
                    _buildPaymentGuideCard(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: _buildBottomActionBar(),
    );
  }

  Widget _buildLocationSelectorStrip(
    List<LokasiBayarModel> locations,
    LokasiBayarModel selected,
  ) {
    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: locations.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final item = locations[index];
          final isSelected = item.id == selected.id;
          return GestureDetector(
            onTap: () => setState(() => _selectedLocationId = item.id),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
              decoration: BoxDecoration(
                color: isSelected
                    ? _LokasiPalette.oxfordNavy
                    : _LokasiPalette.cardSurface,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: isSelected
                      ? _LokasiPalette.gold
                      : _LokasiPalette.platinum,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    item.iconData,
                    size: 14,
                    color: isSelected
                        ? _LokasiPalette.gold
                        : _LokasiPalette.oxfordNavy,
                  ),
                  const SizedBox(width: 7),
                  Text(
                    item.namaSingkat,
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight:
                          isSelected ? FontWeight.w700 : FontWeight.w600,
                      color: isSelected
                          ? _LokasiPalette.gold
                          : _LokasiPalette.oxfordNavy,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // ══════════════════════════════════════════
  // ── Top Minimal Header Bar ──
  // ══════════════════════════════════════════
  Widget _buildTopHeader(LokasiBayarModel loc) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 8, 16, 8),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.maybePop(context),
            icon: const Icon(
              LucideIcons.arrowLeft,
              size: 21,
              color: _LokasiPalette.deepBlack,
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Lokasi Bayar',
                  style: GoogleFonts.inter(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: _LokasiPalette.deepBlack,
                    letterSpacing: -0.3,
                  ),
                ),
                Text(
                  'Loket Resmi & Mitra BPKPA Bener Meriah',
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    color: _LokasiPalette.textMuted,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: () {
              _copyToClipboard(
                '${loc.namaLengkap}\n${loc.alamatLengkap}\nKoordinat: ${loc.ddCoordinates}\nGoogle Maps: https://www.google.com/maps/search/?api=1&query=${loc.latitude},${loc.longitude}',
                'Informasi lokasi berhasil disalin!',
              );
            },
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: _LokasiPalette.tileSoft,
                shape: BoxShape.circle,
                border: Border.all(color: _LokasiPalette.platinum),
              ),
              child: const Icon(
                LucideIcons.share2,
                size: 17,
                color: _LokasiPalette.oxfordNavy,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════
  // ── 1. Dark Map Hero Card (Black & Gold Elegance) ──
  // ══════════════════════════════════════════
  Widget _buildMapHeroCard(LokasiBayarModel loc) {
    return Container(
      width: double.infinity,
      height: 212,
      decoration: BoxDecoration(
        color: _LokasiPalette.oxfordNavy,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: _LokasiPalette.oxfordNavy.withValues(alpha: 0.24),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Stack(
          children: [
            CustomPaint(
              size: const Size(double.infinity, 212),
              painter: _DarkBenerMeriahMapPainter(),
            ),

            // Top Badges
            Positioned(
              left: 12,
              top: 12,
              right: 12,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: _LokasiPalette.gold,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          LucideIcons.shieldCheck,
                          color: _LokasiPalette.deepBlack,
                          size: 13,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          loc.kategori,
                          style: GoogleFonts.inter(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: _LokasiPalette.deepBlack,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: _LokasiPalette.deepBlack.withValues(alpha: 0.7),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: _LokasiPalette.platinum.withValues(alpha: 0.25),
                      ),
                    ),
                    child: Text(
                      loc.kecamatan,
                      style: GoogleFonts.inter(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: _LokasiPalette.textOnDark,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Pulsing Gold Landmark Marker
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ScaleTransition(
                    scale: _pulseAnimation,
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: _LokasiPalette.gold.withValues(alpha: 0.24),
                        shape: BoxShape.circle,
                      ),
                      child: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: _LokasiPalette.gold,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: _LokasiPalette.oxfordNavy,
                            width: 2.5,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color:
                                  _LokasiPalette.gold.withValues(alpha: 0.45),
                              blurRadius: 10,
                            ),
                          ],
                        ),
                        child: Icon(
                          loc.iconData,
                          color: _LokasiPalette.deepBlack,
                          size: 20,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: _LokasiPalette.cardSurface,
                      borderRadius: BorderRadius.circular(10),
                      boxShadow: [
                        BoxShadow(
                          color:
                              _LokasiPalette.deepBlack.withValues(alpha: 0.25),
                          blurRadius: 8,
                        ),
                      ],
                    ),
                    child: Text(
                      loc.namaSingkat,
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: _LokasiPalette.deepBlack,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Bottom-Right Map Button
            Positioned(
              right: 12,
              bottom: 12,
              child: GestureDetector(
                onTap: () => _openGoogleMaps(isDirections: false),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  decoration: BoxDecoration(
                    color: _LokasiPalette.cardSurface,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: _LokasiPalette.platinum),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        LucideIcons.map,
                        size: 14,
                        color: _LokasiPalette.oxfordNavy,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        'Lihat Peta',
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: _LokasiPalette.oxfordNavy,
                        ),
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
  }

  // ══════════════════════════════════════════
  // ── 2. Office Info & Quick Actions Card ──
  // ══════════════════════════════════════════
  Widget _buildOfficeHeaderCard(
    Map<String, dynamic> status,
    LokasiBayarModel loc,
  ) {
    final String state = status['state'] as String;
    final Color badgeBg = state == 'open'
        ? _LokasiPalette.gold
        : (state == 'break'
            ? _LokasiPalette.gold.withValues(alpha: 0.24)
            : _LokasiPalette.oxfordNavy);
    final Color badgeText = state == 'open'
        ? _LokasiPalette.deepBlack
        : (state == 'break' ? _LokasiPalette.goldDark : _LokasiPalette.gold);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _LokasiPalette.cardSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _LokasiPalette.platinum, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: _LokasiPalette.deepBlack.withValues(alpha: 0.03),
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
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: badgeBg,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: badgeText,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      status['badge'] as String,
                      style: GoogleFonts.inter(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: badgeText,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  status['desc'] as String,
                  style: GoogleFonts.inter(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                    color: _LokasiPalette.textMuted,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            loc.namaSingkat,
            style: GoogleFonts.inter(
              fontSize: 16.5,
              fontWeight: FontWeight.w800,
              color: _LokasiPalette.deepBlack,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            loc.namaLengkap,
            style: GoogleFonts.inter(
              fontSize: 12,
              color: _LokasiPalette.textMuted,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: _LokasiPalette.tileSoft,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: _LokasiPalette.oxfordNavy,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    LucideIcons.mapPin,
                    size: 16,
                    color: _LokasiPalette.gold,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    loc.alamatLengkap,
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: _LokasiPalette.deepBlack,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          // 2 Pill Buttons Sejajar (Gaya Dashboard)
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => _openGoogleMaps(isDirections: true),
                  icon: const Icon(LucideIcons.navigation, size: 16),
                  label: Text(
                    'Petunjuk Arah',
                    style: GoogleFonts.inter(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _LokasiPalette.gold,
                    foregroundColor: _LokasiPalette.deepBlack,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {
                    _copyToClipboard(
                      loc.alamatLengkap,
                      'Alamat ${loc.namaSingkat} berhasil disalin!',
                    );
                  },
                  icon: const Icon(LucideIcons.copy, size: 15),
                  label: Text(
                    'Salin Alamat',
                    style: GoogleFonts.inter(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: _LokasiPalette.tileSoft,
                    foregroundColor: _LokasiPalette.oxfordNavy,
                    side: const BorderSide(color: _LokasiPalette.platinum),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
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

  // ══════════════════════════════════════════
  // ── 3. Layanan di Loket BPKPA (Grid 2x2 Gaya Dashboard) ──
  // ══════════════════════════════════════════
  ({IconData icon, String title, String desc}) _serviceMeta(String name) {
    switch (name) {
      case 'Tunai Loket Kasir':
        return (
          icon: LucideIcons.wallet,
          title: 'Tunai Loket Kasir',
          desc: 'Terbit bukti sah STTS langsung di loket.',
        );
      case 'EDC & QRIS':
        return (
          icon: LucideIcons.qrCode,
          title: 'EDC & QRIS',
          desc: 'Bank Aceh, BSI & seluruh e-wallet.',
        );
      case 'Cetak SPPT':
        return (
          icon: LucideIcons.fileText,
          title: 'Cetak SPPT',
          desc: 'Salinan fisik lembar SPPT resmi.',
        );
      case 'Konsultasi NOP':
        return (
          icon: LucideIcons.lifeBuoy,
          title: 'Konsultasi NOP',
          desc: 'Perbaikan data, pemecahan & mutasi.',
        );
      case 'Layanan Mutasi':
        return (
          icon: LucideIcons.arrowLeftRight,
          title: 'Layanan Mutasi',
          desc: 'Balik nama & pemutakhiran subjek pajak.',
        );
      case 'Pembayaran Kolektif':
        return (
          icon: LucideIcons.users,
          title: 'Pembayaran Kolektif',
          desc: 'Setoran kolektif desa & instansi.',
        );
      default:
        return (
          icon: LucideIcons.checkCircle2,
          title: name,
          desc: 'Layanan resmi pembayaran PBB-P2.',
        );
    }
  }

  Widget _buildAvailableServicesGrid(LokasiBayarModel loc) {
    final services = loc.layanan.map(_serviceMeta).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Layanan di ${loc.namaSingkat}',
          style: GoogleFonts.inter(
            fontSize: 15.5,
            fontWeight: FontWeight.w700,
            color: _LokasiPalette.deepBlack,
            letterSpacing: -0.2,
          ),
        ),
        const SizedBox(height: 12),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: services.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            childAspectRatio: 1.48,
          ),
          itemBuilder: (context, idx) {
            final item = services[idx];
            return Container(
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: _LokasiPalette.tileSoft,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: _LokasiPalette.platinum),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: _LokasiPalette.oxfordNavy,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      item.icon,
                      size: 16,
                      color: _LokasiPalette.gold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    item.title,
                    style: GoogleFonts.inter(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: _LokasiPalette.deepBlack,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    item.desc,
                    style: GoogleFonts.inter(
                      fontSize: 10.5,
                      color: _LokasiPalette.textMuted,
                      height: 1.25,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }

  // ══════════════════════════════════════════
  // ── 4. Titik Koordinat Lokasi ──
  // ══════════════════════════════════════════
  Widget _buildCoordinatesCard(LokasiBayarModel loc) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _LokasiPalette.cardSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _LokasiPalette.platinum, width: 1.2),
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
                  color: _LokasiPalette.oxfordNavy,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  LucideIcons.crosshair,
                  size: 17,
                  color: _LokasiPalette.gold,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Titik Koordinat Lokasi',
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: _LokasiPalette.deepBlack,
                      ),
                    ),
                    Text(
                      'Akurat untuk navigasi GPS dan Google Maps',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        color: _LokasiPalette.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _buildCoordRow(
            label: 'Derajat Desimal (DD)',
            value: loc.ddCoordinates,
            onCopy: () => _copyToClipboard(
              loc.ddCoordinates,
              'Koordinat DD (${loc.ddCoordinates}) berhasil disalin!',
            ),
          ),
          const SizedBox(height: 10),
          _buildCoordRow(
            label: 'Derajat Menit Detik (DMS)',
            value: loc.dmsCoordinates,
            onCopy: () => _copyToClipboard(
              loc.dmsCoordinates,
              'Koordinat DMS (${loc.dmsCoordinates}) berhasil disalin!',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCoordRow({
    required String label,
    required String value,
    required VoidCallback onCopy,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: _LokasiPalette.tileSoft,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _LokasiPalette.platinum),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: GoogleFonts.inter(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w500,
                    color: _LokasiPalette.textMuted,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: _LokasiPalette.deepBlack,
                  ),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: onCopy,
            child: Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: _LokasiPalette.cardSurface,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: _LokasiPalette.platinum),
              ),
              child: const Icon(
                LucideIcons.copy,
                size: 16,
                color: _LokasiPalette.oxfordNavy,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════
  // ── 5. Jadwal & Jam Operasional Loket ──
  // ══════════════════════════════════════════
  Widget _buildOperatingHoursCard(LokasiBayarModel loc) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _LokasiPalette.cardSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _LokasiPalette.platinum, width: 1.2),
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
                  color: _LokasiPalette.oxfordNavy,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  LucideIcons.clock,
                  size: 17,
                  color: _LokasiPalette.gold,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                'Jadwal & Jam Operasional',
                style: GoogleFonts.inter(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: _LokasiPalette.deepBlack,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(height: 1, color: _LokasiPalette.platinum),
          const SizedBox(height: 12),
          _buildDayScheduleRow(
            day: 'Senin - Kamis',
            hours: loc.jamSeninKamis,
            isOpen: true,
          ),
          const SizedBox(height: 10),
          _buildDayScheduleRow(
            day: 'Jumat',
            hours: loc.jamJumat,
            isOpen: true,
          ),
          const SizedBox(height: 10),
          _buildDayScheduleRow(
            day: 'Sabtu, Minggu & Libur',
            hours: loc.jamAkhirPekan,
            isOpen: false,
          ),
          if (loc.telepon.isNotEmpty && loc.telepon != '-') ...[
            const SizedBox(height: 10),
            _buildDayScheduleRow(
              day: 'Kontak Loket',
              hours: loc.telepon,
              isOpen: true,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDayScheduleRow({
    required String day,
    required String hours,
    required bool isOpen,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 136,
          child: Text(
            day,
            style: GoogleFonts.inter(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: _LokasiPalette.deepBlack,
            ),
          ),
        ),
        Expanded(
          child: Text(
            hours,
            textAlign: TextAlign.right,
            style: GoogleFonts.inter(
              fontSize: 12,
              fontWeight: isOpen ? FontWeight.w600 : FontWeight.w700,
              color: isOpen
                  ? _LokasiPalette.oxfordNavy
                  : _LokasiPalette.goldDark,
              height: 1.35,
            ),
          ),
        ),
      ],
    );
  }

  // ══════════════════════════════════════════
  // ── 6. Panduan Datang ke Loket ──
  // ══════════════════════════════════════════
  Widget _buildPaymentGuideCard() {
    final steps = const [
      'Siapkan 18 digit Nomor Objek Pajak (NOP) atau bawa lembar SPPT PBB tahun sebelumnya.',
      'Tunjukkan kartu identitas (KTP) apabila mengurus perubahan nama atau data objek pajak.',
      'Pastikan datang pada hari dan jam operasional pelayanan kantor BPKPA.',
    ];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _LokasiPalette.tileSoft,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: _LokasiPalette.gold.withValues(alpha: 0.55),
          width: 1.2,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                LucideIcons.sparkles,
                color: _LokasiPalette.goldDark,
                size: 18,
              ),
              const SizedBox(width: 8),
              Text(
                'Panduan Datang ke Loket',
                style: GoogleFonts.inter(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: _LokasiPalette.deepBlack,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ...steps.asMap().entries.map((e) {
            return Padding(
              padding: EdgeInsets.only(bottom: e.key < steps.length - 1 ? 8 : 0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 20,
                    height: 20,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: _LokasiPalette.oxfordNavy,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      '${e.key + 1}',
                      style: GoogleFonts.inter(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: _LokasiPalette.gold,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      e.value,
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        color: _LokasiPalette.oxfordNavy,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════
  // ── Bottom Fixed Action Bar ──
  // ══════════════════════════════════════════
  Widget _buildBottomActionBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
      decoration: const BoxDecoration(
        color: _LokasiPalette.cardSurface,
        border: Border(
          top: BorderSide(color: _LokasiPalette.platinum, width: 1),
        ),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: () => _openGoogleMaps(isDirections: true),
            icon: const Icon(LucideIcons.navigation, size: 18),
            label: Text(
              'Buka Navigasi Google Maps',
              style: GoogleFonts.inter(
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: _LokasiPalette.gold,
              foregroundColor: _LokasiPalette.deepBlack,
              padding: const EdgeInsets.symmetric(vertical: 14),
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════
// ── Dark Elegance Custom Map Painter (Bener Meriah) ──
// ══════════════════════════════════════════
class _DarkBenerMeriahMapPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    // 1. Deep Oxford Navy base terrain
    final bgPaint = Paint()..color = const Color(0xFF14213D);
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), bgPaint);

    // 2. Highland contour layers
    final hillPaint = Paint()
      ..color = const Color(0xFF1B2C4E)
      ..style = PaintingStyle.fill;

    final path1 = Path()
      ..moveTo(0, 42)
      ..quadraticBezierTo(size.width * 0.35, 10, size.width * 0.7, 52)
      ..quadraticBezierTo(size.width * 0.85, 72, size.width, 32)
      ..lineTo(size.width, 0)
      ..lineTo(0, 0)
      ..close();
    canvas.drawPath(path1, hillPaint);

    final path2 = Path()
      ..moveTo(0, size.height - 22)
      ..quadraticBezierTo(size.width * 0.4, size.height - 56, size.width * 0.75,
          size.height - 16)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(path2, hillPaint);

    // 3. Roads (Sleek gold-tinted protocol roads)
    final roadBorder = Paint()
      ..color = const Color(0xFF0A1120)
      ..strokeWidth = 7.5
      ..style = PaintingStyle.stroke;

    final roadPaint = Paint()
      ..color = const Color(0xFFFCA311).withValues(alpha: 0.45)
      ..strokeWidth = 3.2
      ..style = PaintingStyle.stroke;

    final mainRoad = Path()
      ..moveTo(0, 145)
      ..quadraticBezierTo(size.width * 0.3, 132, size.width * 0.5, 118)
      ..quadraticBezierTo(size.width * 0.75, 98, size.width, 108);

    canvas.drawPath(mainRoad, roadBorder);
    canvas.drawPath(mainRoad, roadPaint);

    final branchRoad = Path()
      ..moveTo(size.width * 0.5, 118)
      ..lineTo(size.width * 0.5, 58);

    canvas.drawPath(branchRoad, roadBorder);
    canvas.drawPath(branchRoad, roadPaint);

    final loopRect = Rect.fromCircle(
      center: Offset(size.width * 0.5, 58),
      radius: 18,
    );
    canvas.drawOval(loopRect, roadBorder);
    canvas.drawOval(loopRect, roadPaint);

    // 4. Subtle building silhouettes
    final buildingPaint = Paint()..color = const Color(0xFF23365E);
    final buildings = [
      Rect.fromLTWH(size.width * 0.4 - 38, 42, 28, 18),
      Rect.fromLTWH(size.width * 0.6 + 10, 42, 30, 20),
      Rect.fromLTWH(size.width * 0.35, 138, 26, 16),
      Rect.fromLTWH(size.width * 0.65, 122, 32, 18),
    ];
    for (final b in buildings) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(b, const Radius.circular(4)),
        buildingPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
