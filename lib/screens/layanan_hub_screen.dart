import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:pbb_mobile/screens/cek_tagihan_screen.dart';
import 'package:pbb_mobile/services/pbb_tax_rules.dart';

/// Palet "Black and Gold Elegance" selaras dengan DashboardScreen
/// (latar soft off-white, tanpa #FFFFFF murni).
class _LayananPalette {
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

/// Halaman Hub / Katalog Layanan Terpadu PBB-P2 Kabupaten Bener Meriah.
/// Menghubungkan seluruh modul perpajakan digital, permohonan mandiri,
/// pembayaran, cetak e-SPPT, kalkulator simulasi, dan pusat bantuan.
class LayananHubScreen extends StatefulWidget {
  const LayananHubScreen({super.key});

  @override
  State<LayananHubScreen> createState() => _LayananHubScreenState();
}

class _LayananHubScreenState extends State<LayananHubScreen> {
  final TextEditingController _searchController = TextEditingController();
  final int _currentNavIndex = 2; // 2 = Layanan

  // 0 = Semua, 1 = Pembayaran, 2 = Administrasi, 3 = Bantuan
  int _selectedCategoryIndex = 0;

  static const List<String> _categoryTabs = [
    'Semua',
    'Pembayaran',
    'Administrasi',
    'Bantuan',
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<_ServiceGroupData> _buildAllGroups() {
    return [
      _ServiceGroupData(
        categoryIndex: 1,
        title: 'Tagihan & Pembayaran Pajak',
        subtitle: 'Cek ketetapan terutang, bayar online, dan cetak dokumen sah.',
        items: [
          _ServiceItemData(
            title: 'Cek Tagihan PBB',
            subtitle: 'Cek status terutang & rincian denda',
            icon: LucideIcons.receipt,
            keywords: const ['tagihan', 'cek', 'denda', 'nop', 'sppt'],
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const CekTagihanScreen(),
              ),
            ),
          ),
          _ServiceItemData(
            title: 'Bayar Pajak Online',
            subtitle: 'QRIS Dinamis & Bank Aceh Syariah',
            icon: LucideIcons.wallet,
            badge: 'Instan',
            isFeatured: true,
            keywords: const ['bayar', 'pembayaran', 'qris', 'bank aceh', 'online'],
            onTap: () => Navigator.pushNamed(context, '/bayar'),
          ),
          _ServiceItemData(
            title: 'Cetak e-SPPT Resmi',
            subtitle: 'Unduh dokumen PDF ber-QR TTE',
            icon: LucideIcons.printer,
            keywords: const ['esppt', 'sppt', 'cetak', 'pdf', 'unduh'],
            onTap: () => Navigator.pushNamed(context, '/cetak-esppt'),
          ),
          _ServiceItemData(
            title: 'Riwayat & Struk',
            subtitle: 'Arsip bukti pembayaran sah',
            icon: LucideIcons.history,
            keywords: const ['riwayat', 'struk', 'bukti', 'transaksi', 'lunas'],
            onTap: () => Navigator.pushNamed(context, '/riwayat'),
          ),
        ],
      ),
      _ServiceGroupData(
        categoryIndex: 2,
        title: 'Pelayanan & Administrasi Objek',
        subtitle: 'Pendaftaran objek baru, mutasi balik nama, dan simulasi PBB.',
        items: [
          _ServiceItemData(
            title: 'Daftar Objek Baru',
            subtitle: 'Daftar tanah & bangunan mandiri',
            icon: LucideIcons.filePlus,
            badge: 'Permohonan',
            isFeatured: true,
            keywords: const ['daftar', 'objek baru', 'tanah', 'bangunan', 'pengajuan'],
            onTap: () => Navigator.pushNamed(context, '/pengajuan-objek-baru'),
          ),
          _ServiceItemData(
            title: 'Layanan Mutasi PBB',
            subtitle: 'Balik nama, pemecahan & gabung',
            icon: LucideIcons.arrowLeftRight,
            keywords: const ['mutasi', 'balik nama', 'pemecahan', 'gabung', 'sertifikat'],
            onTap: () => Navigator.pushNamed(context, '/mutasi'),
          ),
          _ServiceItemData(
            title: 'Simulasi Kalkulator',
            subtitle: 'Estimasi NJOP & tarif Qanun resmi',
            icon: LucideIcons.calculator,
            badge: 'Alat',
            keywords: const ['simulasi', 'kalkulator', 'hitung', 'njop', 'tarif'],
            onTap: _openKalkulatorSimulasi,
          ),
        ],
      ),
      _ServiceGroupData(
        categoryIndex: 3,
        title: 'Pusat Bantuan & Pengaduan',
        subtitle: 'Panduan interaktif, titik kas daerah, dan layanan helpdesk.',
        items: [
          _ServiceItemData(
            title: 'Panduan & Qanun',
            subtitle: 'Tutorial alur pengajuan & tarif',
            icon: LucideIcons.lifeBuoy,
            keywords: const ['bantuan', 'panduan', 'tutorial', 'faq', 'aturan', 'qanun'],
            onTap: () => Navigator.pushNamed(context, '/bantuan-layanan'),
          ),
          _ServiceItemData(
            title: 'Lokasi Kas & Bank',
            subtitle: 'Peta loket kasda & kantor bayar',
            icon: LucideIcons.mapPin,
            keywords: const ['lokasi', 'tempat bayar', 'loket', 'bank aceh', 'kasda'],
            onTap: () => Navigator.pushNamed(context, '/lokasi-bayar'),
          ),
          _ServiceItemData(
            title: 'Pengaduan & Tiket',
            subtitle: 'Sampaikan kendala atau sanggahan',
            icon: LucideIcons.alertCircle,
            keywords: const ['lapor', 'masalah', 'pengaduan', 'tiket', 'kendala'],
            onTap: () => Navigator.pushNamed(context, '/lapor-masalah'),
          ),
          _ServiceItemData(
            title: 'Hotline WhatsApp',
            subtitle: 'Konsultasi langsung petugas BPKPAD',
            icon: LucideIcons.phoneCall,
            badge: 'Chat Live',
            isFeatured: true,
            keywords: const ['hotline', 'whatsapp', 'wa', 'chat', 'petugas', 'helpdesk'],
            onTap: _launchWhatsAppHelpdesk,
          ),
        ],
      ),
    ];
  }

  void _openKalkulatorSimulasi() {
    final luasTanahCtrl = TextEditingController(text: '100');
    final njopTanahCtrl = TextEditingController(text: '20000');
    final luasBangunanCtrl = TextEditingController(text: '45');
    final njopBangunanCtrl = TextEditingController(text: '1200000');
    bool isLahanPangan = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) => StatefulBuilder(
        builder: (context, setModalState) {
          final double lt =
              double.tryParse(luasTanahCtrl.text.replaceAll(',', '.')) ?? 0;
          final double nt =
              double.tryParse(njopTanahCtrl.text.replaceAll('.', '')) ?? 0;
          final double lb =
              double.tryParse(luasBangunanCtrl.text.replaceAll(',', '.')) ?? 0;
          final double nb =
              double.tryParse(njopBangunanCtrl.text.replaceAll('.', '')) ?? 0;

          final double totalNjopTanah = lt * nt;
          final double totalNjopBangunan = lb * nb;
          final double totalNjop = totalNjopTanah + totalNjopBangunan;
          const double njoptkp = PbbTaxRules.njoptkp;
          final double njopPajak =
              PbbTaxRules.hitungDasarPengenaan(totalNjop: totalNjop);
          final double tarif = PbbTaxRules.tentukanTarif(
            totalNjop: totalNjop,
            isPanganTernak: isLahanPangan,
          );
          final double estimasiPbb = PbbTaxRules.hitungPokokPbb(
            totalNjop: totalNjop,
            isPanganTernak: isLahanPangan,
          );

          final currencyFmt = NumberFormat.currency(
            locale: 'id_ID',
            symbol: 'Rp ',
            decimalDigits: 0,
          );

          return Container(
            padding: EdgeInsets.only(
              top: 14,
              left: 20,
              right: 20,
              bottom: MediaQuery.of(context).viewInsets.bottom + 24,
            ),
            decoration: const BoxDecoration(
              color: _LayananPalette.cardSurface,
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
                        color: _LayananPalette.platinum,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            Container(
                              width: 42,
                              height: 42,
                              decoration: BoxDecoration(
                                color: _LayananPalette.oxfordNavy,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(
                                LucideIcons.calculator,
                                color: _LayananPalette.gold,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Kalkulator Simulasi PBB-P2',
                                    style: GoogleFonts.inter(
                                      fontSize: 15.5,
                                      fontWeight: FontWeight.w700,
                                      color: _LayananPalette.deepBlack,
                                      letterSpacing: -0.2,
                                    ),
                                  ),
                                  Text(
                                    'Estimasi perhitungan berdasarkan Qanun Pajak',
                                    style: GoogleFonts.inter(
                                      fontSize: 11,
                                      color: _LayananPalette.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: () => Navigator.pop(sheetCtx),
                        child: Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: _LayananPalette.tileSoft,
                            shape: BoxShape.circle,
                            border: Border.all(color: _LayananPalette.platinum),
                          ),
                          child: const Icon(
                            LucideIcons.x,
                            size: 16,
                            color: _LayananPalette.oxfordNavy,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Container(height: 1, color: _LayananPalette.platinum),
                  const SizedBox(height: 16),

                  // Input Fields
                  Row(
                    children: [
                      Expanded(
                        child: _buildModalInputField(
                          label: 'Luas Tanah (m²)',
                          controller: luasTanahCtrl,
                          onChanged: (_) => setModalState(() {}),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildModalInputField(
                          label: 'NJOP Tanah/m² (Rp)',
                          controller: njopTanahCtrl,
                          onChanged: (_) => setModalState(() {}),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _buildModalInputField(
                          label: 'Luas Bangunan (m²)',
                          controller: luasBangunanCtrl,
                          onChanged: (_) => setModalState(() {}),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildModalInputField(
                          label: 'NJOP Bangunan/m² (Rp)',
                          controller: njopBangunanCtrl,
                          onChanged: (_) => setModalState(() {}),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  InkWell(
                    onTap: () =>
                        setModalState(() => isLahanPangan = !isLahanPangan),
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: _LayananPalette.tileSoft,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isLahanPangan
                              ? _LayananPalette.gold
                              : _LayananPalette.platinum,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            isLahanPangan
                                ? LucideIcons.checkSquare
                                : LucideIcons.square,
                            size: 16,
                            color: _LayananPalette.oxfordNavy,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Lahan Produksi Pangan / Ternak (Tarif Khusus 0,08%)',
                              style: GoogleFonts.inter(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: _LayananPalette.deepBlack,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Calculation Result Card
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: _LayananPalette.tileSoft,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: _LayananPalette.platinum),
                    ),
                    child: Column(
                      children: [
                        _buildCalcModalRow(
                          'Total NJOP Tanah',
                          currencyFmt.format(totalNjopTanah.toInt()),
                        ),
                        _buildCalcModalRow(
                          'Total NJOP Bangunan',
                          currencyFmt.format(totalNjopBangunan.toInt()),
                        ),
                        _buildCalcModalRow(
                          'Total Nilai Jual (NJOP)',
                          currencyFmt.format(totalNjop.toInt()),
                          isBold: true,
                        ),
                        _buildCalcModalRow(
                          'NJOPTKP (Tidak Kena Pajak)',
                          currencyFmt.format(njoptkp.toInt()),
                        ),
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 8),
                          child: Divider(
                            height: 1,
                            color: _LayananPalette.platinum,
                          ),
                        ),
                        _buildCalcModalRow(
                          'NJOP Perhitungan Pajak',
                          currencyFmt.format(njopPajak.toInt()),
                        ),
                        _buildCalcModalRow(
                          'Tarif Pajak PBB-P2',
                          '${PbbTaxRules.formatTarifLabel(tarif)} (Qanun Bener Meriah)',
                        ),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                _LayananPalette.oxfordNavy,
                                _LayananPalette.deepBlack,
                              ],
                            ),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Estimasi PBB-P2',
                                style: GoogleFonts.inter(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: _LayananPalette.textOnDark,
                                ),
                              ),
                              Text(
                                currencyFmt.format(estimasiPbb.toInt()),
                                style: GoogleFonts.inter(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w700,
                                  color: _LayananPalette.gold,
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
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(sheetCtx),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _LayananPalette.gold,
                        foregroundColor: _LayananPalette.deepBlack,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: Text(
                        'Tutup Simulasi',
                        style: GoogleFonts.inter(
                          fontSize: 13,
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
      ),
    ).whenComplete(() {
      Future<void>.delayed(const Duration(milliseconds: 500), () {
        luasTanahCtrl.dispose();
        njopTanahCtrl.dispose();
        luasBangunanCtrl.dispose();
        njopBangunanCtrl.dispose();
      });
    });
  }

  static Widget _buildModalInputField({
    required String label,
    required TextEditingController controller,
    required ValueChanged<String> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: _LayananPalette.oxfordNavy,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          onChanged: onChanged,
          style: GoogleFonts.inter(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: _LayananPalette.deepBlack,
          ),
          decoration: InputDecoration(
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 10,
            ),
            filled: true,
            fillColor: _LayananPalette.tileSoft,
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: _LayananPalette.platinum),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: _LayananPalette.oxfordNavy,
                width: 1.4,
              ),
            ),
          ),
        ),
      ],
    );
  }

  static Widget _buildCalcModalRow(
    String label,
    String value, {
    bool isBold = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 11.5,
              fontWeight: isBold ? FontWeight.w700 : FontWeight.w400,
              color: isBold
                  ? _LayananPalette.deepBlack
                  : _LayananPalette.textMuted,
            ),
          ),
          Text(
            value,
            style: GoogleFonts.inter(
              fontSize: 12,
              fontWeight: isBold ? FontWeight.w700 : FontWeight.w600,
              color: _LayananPalette.deepBlack,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _launchWhatsAppHelpdesk() async {
    const phone = '6281234567890';
    final message = Uri.encodeComponent(
      'Halo Helpdesk BPKPAD Kabupaten Bener Meriah, saya ingin berkonsultasi mengenai layanan perpajakan PBB-P2.',
    );
    final url = Uri.parse('https://wa.me/$phone?text=$message');
    try {
      if (await canLaunchUrl(url)) {
        await launchUrl(url, mode: LaunchMode.externalApplication);
      }
    } catch (e) {
      debugPrint('Error launching WhatsApp: $e');
    }
  }

  List<_ServiceGroupData> _getFilteredGroups(String query) {
    final allGroups = _buildAllGroups();
    final List<_ServiceGroupData> visible = [];

    for (final group in allGroups) {
      if (_selectedCategoryIndex != 0 &&
          group.categoryIndex != _selectedCategoryIndex) {
        continue;
      }

      if (query.isEmpty) {
        visible.add(group);
      } else {
        final matchedItems = group.items.where((item) {
          final inTitle = item.title.toLowerCase().contains(query);
          final inSub = item.subtitle.toLowerCase().contains(query);
          final inKeywords = item.keywords.any(
            (k) => k.contains(query) || query.contains(k),
          );
          return inTitle || inSub || inKeywords;
        }).toList();

        if (matchedItems.isNotEmpty) {
          visible.add(
            _ServiceGroupData(
              categoryIndex: group.categoryIndex,
              title: group.title,
              subtitle: group.subtitle,
              items: matchedItems,
            ),
          );
        }
      }
    }

    return visible;
  }

  @override
  Widget build(BuildContext context) {
    final query = _searchController.text.trim().toLowerCase();
    final filteredGroups = _getFilteredGroups(query);
    final totalServices = filteredGroups.fold<int>(
      0,
      (sum, g) => sum + g.items.length,
    );

    return Scaffold(
      backgroundColor: _LayananPalette.bgSoftWhite,
      body: SafeArea(
        child: Column(
          children: [
            _buildTopHeader(),
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.only(bottom: 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 6),
                    _buildSearchBar(),
                    const SizedBox(height: 14),
                    _buildHeroBanner(),
                    const SizedBox(height: 18),
                    _buildCategoryPills(totalServices),
                    const SizedBox(height: 18),
                    if (filteredGroups.isEmpty)
                      _buildEmptySearchState(query)
                    else
                      for (int i = 0; i < filteredGroups.length; i++) ...[
                        _buildServiceGroupSection(filteredGroups[i]),
                        if (i < filteredGroups.length - 1)
                          const SizedBox(height: 22),
                      ],
                    const SizedBox(height: 22),
                    _buildTrustFeatureStrip(),
                  ],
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
  // ── 1. Top Minimal Header (Gaya Dashboard) ──
  // ══════════════════════════════════════════
  Widget _buildTopHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Row(
        children: [
          GestureDetector(
            onTap: () {
              if (Navigator.canPop(context)) {
                Navigator.pop(context);
              } else {
                Navigator.pushReplacementNamed(context, '/dashboard');
              }
            },
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: _LayananPalette.cardSurface,
                shape: BoxShape.circle,
                border: Border.all(
                  color: _LayananPalette.platinum,
                  width: 1,
                ),
              ),
              child: const Icon(
                LucideIcons.arrowLeft,
                size: 18,
                color: _LayananPalette.oxfordNavy,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Layanan Lainnya',
                  style: GoogleFonts.inter(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: _LayananPalette.deepBlack,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  'Katalog Digital BPKPAD • Bener Meriah',
                  style: GoogleFonts.inter(
                    fontSize: 11.5,
                    color: _LayananPalette.textMuted,
                  ),
                ),
              ],
            ),
          ),
          Tooltip(
            message: 'Kalkulator Simulasi PBB',
            child: GestureDetector(
              onTap: _openKalkulatorSimulasi,
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: _LayananPalette.oxfordNavy,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  LucideIcons.calculator,
                  size: 18,
                  color: _LayananPalette.gold,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════
  // ── 2. Search Bar (Gaya Pill Dashboard) ──
  // ══════════════════════════════════════════
  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        height: 46,
        decoration: BoxDecoration(
          color: _LayananPalette.cardSurface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _LayananPalette.platinum, width: 1),
        ),
        child: TextField(
          controller: _searchController,
          onChanged: (_) => setState(() {}),
          style: GoogleFonts.inter(
            fontSize: 13,
            color: _LayananPalette.deepBlack,
          ),
          decoration: InputDecoration(
            isDense: true,
            hintText: 'Cari layanan (mutasi, sppt, loket, kalkulator...)',
            hintStyle: GoogleFonts.inter(
              fontSize: 12.5,
              color: _LayananPalette.textMuted,
            ),
            prefixIcon: const Icon(
              LucideIcons.search,
              size: 17,
              color: _LayananPalette.textMuted,
            ),
            suffixIcon: _searchController.text.isNotEmpty
                ? IconButton(
                    icon: const Icon(
                      LucideIcons.x,
                      size: 16,
                      color: _LayananPalette.textMuted,
                    ),
                    onPressed: () {
                      _searchController.clear();
                      setState(() {});
                    },
                  )
                : null,
            border: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(vertical: 13),
          ),
        ),
      ),
    );
  }

  // ══════════════════════════════════════════
  // ── 3. Hero Banner Card (Oxford Navy → Deep Black) ──
  // ══════════════════════════════════════════
  Widget _buildHeroBanner() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              _LayananPalette.oxfordNavy,
              _LayananPalette.deepBlack,
            ],
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: _LayananPalette.deepBlack.withValues(alpha: 0.14),
              blurRadius: 16,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Stack(
            children: [
              // Subtle gold radial glow accent
              Positioned(
                right: -32,
                top: -32,
                child: Container(
                  width: 130,
                  height: 130,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _LayananPalette.gold.withValues(alpha: 0.14),
                  ),
                ),
              ),
              Positioned(
                right: 16,
                top: 18,
                child: Icon(
                  LucideIcons.layoutGrid,
                  size: 56,
                  color: _LayananPalette.gold.withValues(alpha: 0.14),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: _LayananPalette.gold.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: _LayananPalette.gold.withValues(alpha: 0.4),
                        ),
                      ),
                      child: Text(
                        'LAYANAN DIGITAL PBB-P2',
                        style: GoogleFonts.inter(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                          color: _LayananPalette.gold,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Bayar & Urus PBB Tanpa Antre',
                      style: GoogleFonts.inter(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: _LayananPalette.textOnDark,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Akses pembayaran QRIS Instan, Bank Aceh Syariah, e-SPPT resmi, hingga pengajuan objek pajak dari satu tempat.',
                      style: GoogleFonts.inter(
                        fontSize: 11.5,
                        color: _LayananPalette.textOnDarkMuted,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: GestureDetector(
                            onTap: () => Navigator.pushNamed(context, '/bayar'),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: _LayananPalette.gold,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(
                                    LucideIcons.qrCode,
                                    size: 14,
                                    color: _LayananPalette.deepBlack,
                                  ),
                                  const SizedBox(width: 6),
                                  Flexible(
                                    child: Text(
                                      'Bayar Sekarang',
                                      style: GoogleFonts.inter(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: _LayananPalette.deepBlack,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: GestureDetector(
                            onTap: _openKalkulatorSimulasi,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: _LayananPalette.textOnDark
                                    .withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: _LayananPalette.gold
                                      .withValues(alpha: 0.35),
                                  width: 1,
                                ),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(
                                    LucideIcons.calculator,
                                    size: 14,
                                    color: _LayananPalette.textOnDark,
                                  ),
                                  const SizedBox(width: 6),
                                  Flexible(
                                    child: Text(
                                      'Simulasi PBB',
                                      style: GoogleFonts.inter(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: _LayananPalette.textOnDark,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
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
        ),
      ),
    );
  }

  // ══════════════════════════════════════════
  // ── 4. Category Filter Pills ──
  // ══════════════════════════════════════════
  Widget _buildCategoryPills(int totalServices) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Kategori Layanan',
                style: GoogleFonts.inter(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: _LayananPalette.deepBlack,
                  letterSpacing: -0.2,
                ),
              ),
              Text(
                '$totalServices Layanan',
                style: GoogleFonts.inter(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: _LayananPalette.textMuted,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 36,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: _categoryTabs.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final bool isActive = _selectedCategoryIndex == index;
              return GestureDetector(
                onTap: () => setState(() => _selectedCategoryIndex = index),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: isActive
                        ? _LayananPalette.oxfordNavy
                        : _LayananPalette.tileSoft,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: isActive
                          ? _LayananPalette.oxfordNavy
                          : _LayananPalette.platinum,
                    ),
                  ),
                  child: Text(
                    _categoryTabs[index],
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: isActive ? FontWeight.w700 : FontWeight.w600,
                      color: isActive
                          ? _LayananPalette.gold
                          : _LayananPalette.oxfordNavy,
                    ),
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
  // ── 5. Service Group Section & 2-Column Grid ──
  // ══════════════════════════════════════════
  Widget _buildServiceGroupSection(_ServiceGroupData group) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 4,
                height: 16,
                decoration: BoxDecoration(
                  color: _LayananPalette.gold,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  group.title,
                  style: GoogleFonts.inter(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: _LayananPalette.deepBlack,
                    letterSpacing: -0.2,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Padding(
            padding: const EdgeInsets.only(left: 12),
            child: Text(
              group.subtitle,
              style: GoogleFonts.inter(
                fontSize: 11,
                color: _LayananPalette.textMuted,
              ),
            ),
          ),
          const SizedBox(height: 12),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: group.items.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              mainAxisExtent: 126,
            ),
            itemBuilder: (context, index) => _buildServiceCard(group.items[index]),
          ),
        ],
      ),
    );
  }

  Widget _buildServiceCard(_ServiceItemData item) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: item.onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: _LayananPalette.cardSurface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: item.isFeatured
                  ? _LayananPalette.oxfordNavy.withValues(alpha: 0.22)
                  : _LayananPalette.platinum,
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: _LayananPalette.deepBlack.withValues(alpha: 0.03),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: _LayananPalette.oxfordNavy,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Icon(
                      item.icon,
                      size: 18,
                      color: _LayananPalette.gold,
                    ),
                  ),
                  if (item.badge != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: item.isFeatured
                            ? _LayananPalette.gold.withValues(alpha: 0.18)
                            : _LayananPalette.tileSoft,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: item.isFeatured
                              ? _LayananPalette.gold.withValues(alpha: 0.45)
                              : _LayananPalette.platinum,
                        ),
                      ),
                      child: Text(
                        item.badge!,
                        style: GoogleFonts.inter(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                          color: item.isFeatured
                              ? _LayananPalette.goldDark
                              : _LayananPalette.oxfordNavy,
                        ),
                      ),
                    )
                  else
                    Container(
                      width: 24,
                      height: 24,
                      decoration: const BoxDecoration(
                        color: _LayananPalette.tileSoft,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        LucideIcons.arrowUpRight,
                        size: 13,
                        color: _LayananPalette.oxfordNavy,
                      ),
                    ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    style: GoogleFonts.inter(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: _LayananPalette.deepBlack,
                      letterSpacing: -0.1,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    item.subtitle,
                    style: GoogleFonts.inter(
                      fontSize: 10.5,
                      color: _LayananPalette.textMuted,
                      height: 1.25,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptySearchState(String query) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
        decoration: BoxDecoration(
          color: _LayananPalette.cardSurface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: _LayananPalette.platinum),
        ),
        child: Column(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: const BoxDecoration(
                color: _LayananPalette.tileSoft,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                LucideIcons.searchX,
                size: 22,
                color: _LayananPalette.oxfordNavy,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Layanan tidak ditemukan',
              style: GoogleFonts.inter(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: _LayananPalette.deepBlack,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Tidak ada layanan yang cocok dengan kata kunci "$query".',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: 12,
                color: _LayananPalette.textMuted,
              ),
            ),
            const SizedBox(height: 14),
            GestureDetector(
              onTap: () {
                _searchController.clear();
                setState(() => _selectedCategoryIndex = 0);
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: _LayananPalette.oxfordNavy,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'Reset Pencarian',
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: _LayananPalette.gold,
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
  // ── 6. 4-Column Trust Feature Strip (Gaya Dashboard) ──
  // ══════════════════════════════════════════
  Widget _buildTrustFeatureStrip() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
      decoration: BoxDecoration(
        color: _LayananPalette.tileSoft,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _LayananPalette.platinum, width: 1),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildTrustItem(LucideIcons.shieldCheck, 'Resmi\nBPKPAD'),
          _buildTrustItem(LucideIcons.qrCode, 'QRIS\nInstan'),
          _buildTrustItem(LucideIcons.fileCheck2, 'e-SPPT\nSah TTE'),
          _buildTrustItem(LucideIcons.headphones, 'Helpdesk\nAktif'),
        ],
      ),
    );
  }

  Widget _buildTrustItem(IconData icon, String label) {
    return Expanded(
      child: Column(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: _LayananPalette.cardSurface,
              shape: BoxShape.circle,
              border: Border.all(
                color: _LayananPalette.oxfordNavy.withValues(alpha: 0.14),
                width: 1,
              ),
            ),
            child: Icon(
              icon,
              size: 16,
              color: _LayananPalette.oxfordNavy,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: _LayananPalette.oxfordNavy,
              height: 1.25,
            ),
          ),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════
  // ── 7. Bottom Navigation Bar (Active Pill Style - Dashboard) ──
  // ══════════════════════════════════════════
  Widget _buildBottomNav() {
    return Container(
      decoration: const BoxDecoration(
        color: _LayananPalette.cardSurface,
        border: Border(
          top: BorderSide(color: _LayananPalette.platinum, width: 1.0),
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
              _buildNavItem(2, LucideIcons.layoutGrid, 'Layanan', () {}),
              _buildNavItem(3, LucideIcons.user, 'Akun', () {
                Navigator.pushReplacementNamed(context, '/profil');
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
          color: isActive ? _LayananPalette.oxfordNavy : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 19,
              color: isActive ? _LayananPalette.gold : _LayananPalette.textMuted,
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 10.5,
                fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                color: isActive
                    ? _LayananPalette.textOnDark
                    : _LayananPalette.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ServiceGroupData {
  final int categoryIndex;
  final String title;
  final String subtitle;
  final List<_ServiceItemData> items;

  const _ServiceGroupData({
    required this.categoryIndex,
    required this.title,
    required this.subtitle,
    required this.items,
  });
}

class _ServiceItemData {
  final String title;
  final String subtitle;
  final IconData icon;
  final List<String> keywords;
  final String? badge;
  final bool isFeatured;
  final VoidCallback onTap;

  const _ServiceItemData({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.keywords,
    required this.onTap,
    this.badge,
    this.isFeatured = false,
  });
}
