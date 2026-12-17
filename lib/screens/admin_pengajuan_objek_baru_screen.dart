import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:pbb_mobile/screens/pratinjau_sppt_screen.dart';
import 'package:pbb_mobile/services/pbb_tax_rules.dart';

/// Palet "Black and Gold Elegance" selaras dengan DashboardScreen
/// (latar soft off-white, tanpa #FFFFFF murni).
class _VerifObjekPalette {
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

class AdminPengajuanObjekBaruScreen extends StatefulWidget {
  final String? initialStatusFilter;
  const AdminPengajuanObjekBaruScreen({super.key, this.initialStatusFilter});

  @override
  State<AdminPengajuanObjekBaruScreen> createState() =>
      _AdminPengajuanObjekBaruScreenState();
}

class _AdminPengajuanObjekBaruScreenState
    extends State<AdminPengajuanObjekBaruScreen> {
  bool _isLoading = true;
  List<Map<String, dynamic>> _listPengajuan = [];
  String _selectedStatusFilter = 'Semua';
  final _searchController = TextEditingController();

  static const List<String> _statusFilters = [
    'Semua',
    'Menunggu Verifikasi',
    'Disetujui',
    'Ditolak',
  ];

  @override
  void initState() {
    super.initState();
    if (widget.initialStatusFilter != null) {
      _selectedStatusFilter = widget.initialStatusFilter!;
    }
    _loadData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final supabase = Supabase.instance.client;
      final data = await supabase
          .from('pengajuan_objek_baru')
          .select('*, kecamatan(nama, kode), desa(nama, kode)')
          .order('created_at', ascending: false);

      if (mounted) {
        setState(() {
          _listPengajuan = List<Map<String, dynamic>>.from(data);
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error / Fallback load pengajuan objek: $e');
      if (mounted) {
        setState(() {
          _listPengajuan = _getMockAdminList();
          _isLoading = false;
        });
      }
    }
  }

  List<Map<String, dynamic>> _getMockAdminList() {
    return [
      {
        'id': 'mock-adm-1',
        'nomor_pengajuan': 'POB-2026-00101',
        'nama_pemohon': 'Ibrahim Aman Surya',
        'nik_pemohon': '1117011203850005',
        'no_hp_pemohon': '081362889900',
        'email_pemohon': 'ibrahim.surya@gmail.com',
        'alamat_ktp_provinsi': 'Aceh',
        'alamat_ktp_kabupaten': 'Kabupaten Bener Meriah',
        'alamat_ktp_kecamatan': 'Bukit',
        'alamat_ktp_desa': 'Bale Atu',
        'alamat_ktp_jalan': 'Jl. Bandara Rembele No. 12',
        'alamat_objek': 'Jl. Bandara Rembele Lr. Damai No. 8',
        'nama_kecamatan': 'Bukit',
        'kode_kecamatan': '010',
        'nama_desa': 'Bale Atu',
        'kode_desa': '001',
        'rt_objek': '002',
        'rw_objek': '001',
        'patokan_lokasi': '50 meter di belakang Puskesmas Bale Atu',
        'luas_tanah': 450.0,
        'jenis_tanah': 'Tanah Darat / Pekarangan',
        'status_hak_tanah': 'Sertifikat Hak Milik (SHM)',
        'nomor_dokumen_tanah': 'SHM No. 00812/Bale Atu/2021',
        'ada_bangunan': true,
        'luas_bangunan': 120.0,
        'jenis_bangunan': 'Rumah Tinggal',
        'kondisi_bangunan': 'Baik',
        'jumlah_lantai': 1,
        'tahun_dibangun': 2022,
        'status': 'Menunggu Verifikasi',
        'catatan_pemohon':
            'Mohon diterbitkan NOP PBB baru untuk rumah tinggal yang baru selesai dibangun tahun 2022.',
        'lampiran_dokumen': [
          {'label': 'KTP Pemohon', 'nama_file': 'ktp_ibrahim.jpg'},
          {'label': 'Sertifikat SHM', 'nama_file': 'shm_00812.pdf'},
          {'label': 'Foto Rumah', 'nama_file': 'rumah_tampak_depan.jpg'},
        ],
        'created_at':
            DateTime.now().subtract(const Duration(hours: 3)).toIso8601String(),
      },
      {
        'id': 'mock-adm-2',
        'nomor_pengajuan': 'POB-2026-00102',
        'nama_pemohon': 'Cut Maryamwati',
        'nik_pemohon': '1117024508900004',
        'no_hp_pemohon': '085270112233',
        'alamat_ktp_provinsi': 'Aceh',
        'alamat_ktp_kabupaten': 'Kabupaten Bener Meriah',
        'alamat_ktp_kecamatan': 'Bukit',
        'alamat_ktp_desa': 'Babussalam',
        'alamat_ktp_jalan': 'Dusun Mutiara RT 01 RW 01',
        'alamat_objek': 'Jalan Poros Paya Gajah, Dusun Rawa',
        'nama_kecamatan': 'Bukit',
        'kode_kecamatan': '010',
        'nama_desa': 'Babussalam',
        'kode_desa': '002',
        'rt_objek': '001',
        'rw_objek': '002',
        'patokan_lokasi': 'Samping Kebun Kopi Pak Sulaiman',
        'luas_tanah': 2500.0,
        'jenis_tanah': 'Tanah Perkebunan (Kebun Kopi)',
        'status_hak_tanah': 'Surat Keterangan Tanah (SKT) Desa',
        'nomor_dokumen_tanah': 'SKT/Gampong/14/II/2025',
        'ada_bangunan': false,
        'luas_bangunan': 0.0,
        'jenis_bangunan': 'Tanah Kosong (Tanpa Bangunan)',
        'status': 'Menunggu Verifikasi',
        'catatan_pemohon':
            'Tanah kebun kopi produktif tanpa bangunan. Belum pernah terbit SPPT sebelumnya.',
        'lampiran_dokumen': [
          {'label': 'KTP Pemohon', 'nama_file': 'ktp_maryam.jpg'},
          {'label': 'SKT Desa Keuchik', 'nama_file': 'skt_desa.pdf'},
        ],
        'created_at':
            DateTime.now().subtract(const Duration(hours: 8)).toIso8601String(),
      },
      {
        'id': 'mock-adm-3',
        'nomor_pengajuan': 'POB-2026-00088',
        'nama_pemohon': 'Teuku Arman Syahputra',
        'nik_pemohon': '1117031407820001',
        'no_hp_pemohon': '082199001122',
        'alamat_ktp_provinsi': 'Aceh',
        'alamat_ktp_kabupaten': 'Kabupaten Bener Meriah',
        'alamat_ktp_kecamatan': 'Wih Pesam',
        'alamat_ktp_desa': 'Simpang Balek',
        'alamat_ktp_jalan': 'Jl. Bireuen - Takengon Km 72',
        'alamat_objek': 'Jl. Lintas Gayo No. 19, Simpang Balek',
        'nama_kecamatan': 'Wih Pesam',
        'kode_kecamatan': '020',
        'nama_desa': 'Simpang Balek',
        'kode_desa': '005',
        'luas_tanah': 300.0,
        'jenis_tanah': 'Tanah Komersial / Toko',
        'status_hak_tanah': 'Akta Jual Beli (AJB)',
        'nomor_dokumen_tanah': 'AJB/PPAT/09/2024',
        'ada_bangunan': true,
        'luas_bangunan': 150.0,
        'jenis_bangunan': 'Toko / Ruko',
        'status': 'Disetujui',
        'nop_diterbitkan': '111702000500100150',
        'njop_tanah_per_m2_disetujui': 250000,
        'njop_bangunan_per_m2_disetujui': 800000,
        'pbb_terutang_disetujui': 185000,
        'catatan_petugas':
            'Verifikasi lapangan selesai. NOP resmi telah dialokasikan.',
        'created_at':
            DateTime.now().subtract(const Duration(days: 3)).toIso8601String(),
      },
      {
        'id': 'mock-adm-4',
        'nomor_pengajuan': 'POB-2026-00062',
        'nama_pemohon': 'Siti Rohani',
        'nik_pemohon': '1117014402920002',
        'no_hp_pemohon': '085288991100',
        'alamat_ktp_provinsi': 'Aceh',
        'alamat_ktp_kabupaten': 'Kabupaten Bener Meriah',
        'alamat_ktp_kecamatan': 'Timang Gajah',
        'alamat_ktp_desa': 'Tunyang',
        'alamat_ktp_jalan': 'Dusun Timang Indah',
        'alamat_objek': 'Kebun Kopi Blok A, Dusun Tunyang',
        'nama_kecamatan': 'Timang Gajah',
        'kode_kecamatan': '030',
        'nama_desa': 'Tunyang',
        'kode_desa': '001',
        'luas_tanah': 3500.0,
        'jenis_tanah': 'Tanah Perkebunan (Kebun Kopi)',
        'status_hak_tanah': 'Girik / Petuk / Warisan',
        'ada_bangunan': false,
        'luas_bangunan': 0.0,
        'jenis_bangunan': 'Tanah Kosong (Tanpa Bangunan)',
        'status': 'Ditolak',
        'alasan_penolakan':
            'Foto dokumen kepemilikan buram dan tidak terbaca jelas. Mohon unggah ulang atau sertakan Surat Keterangan Tanah (SKT) dari Keuchik Desa.',
        'created_at':
            DateTime.now().subtract(const Duration(days: 6)).toIso8601String(),
      },
    ];
  }

  String _generateSuggestedNop(Map<String, dynamic> item) {
    String kodeKec = '010';
    String kodeDesa = '001';

    if (item['kecamatan'] != null &&
        (item['kecamatan']['kode'] != null ||
            item['kecamatan']['kode_kecamatan'] != null)) {
      kodeKec = (item['kecamatan']['kode'] ??
              item['kecamatan']['kode_kecamatan'])
          .toString()
          .padLeft(3, '0');
    } else if (item['kode_kecamatan'] != null) {
      kodeKec = item['kode_kecamatan'].toString().padLeft(3, '0');
    }

    if (item['desa'] != null &&
        (item['desa']['kode'] != null || item['desa']['kode_desa'] != null)) {
      kodeDesa = (item['desa']['kode'] ?? item['desa']['kode_desa'])
          .toString()
          .padLeft(3, '0');
    } else if (item['kode_desa'] != null) {
      kodeDesa = item['kode_desa'].toString().padLeft(3, '0');
    }

    final randBlock = (1 + Random().nextInt(9)).toString().padLeft(3, '0');
    final randUrut = (100 + Random().nextInt(899)).toString().padLeft(4, '0');
    final randTipe = item['ada_bangunan'] == true ? '0' : '7';

    return '1117$kodeKec$kodeDesa$randBlock$randUrut$randTipe';
  }

  String _formatNop(String raw) {
    final clean = raw.replaceAll(RegExp(r'\D'), '');
    if (clean.length == 18) {
      return '${clean.substring(0, 2)}.${clean.substring(2, 4)}.${clean.substring(4, 7)}.'
          '${clean.substring(7, 10)}.${clean.substring(10, 13)}-${clean.substring(13, 17)}.${clean.substring(17)}';
    }
    return raw;
  }

  void _openDetailDialog(Map<String, dynamic> item) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogCtx) => _DialogDetailPengajuan(
        item: item,
        suggestedNop: _generateSuggestedNop(item),
        onStatusChanged: () {
          Navigator.pop(dialogCtx);
          _loadData();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filteredList = _listPengajuan.where((item) {
      final matchesStatus = _selectedStatusFilter == 'Semua' ||
          (item['status'] ?? '').toString().toLowerCase() ==
              _selectedStatusFilter.toLowerCase();

      final q = _searchController.text.trim().toLowerCase();
      if (q.isEmpty) return matchesStatus;

      final nomor = (item['nomor_pengajuan'] ?? '').toString().toLowerCase();
      final nama = (item['nama_pemohon'] ?? '').toString().toLowerCase();
      final nik = (item['nik_pemohon'] ?? '').toString().toLowerCase();
      final alamat = (item['alamat_objek'] ?? '').toString().toLowerCase();
      final nop = (item['nop_diterbitkan'] ?? '').toString().toLowerCase();

      return matchesStatus &&
          (nomor.contains(q) ||
              nama.contains(q) ||
              nik.contains(q) ||
              alamat.contains(q) ||
              nop.contains(q));
    }).toList();

    final countTotal = _listPengajuan.length;
    final countPending = _listPengajuan
        .where((i) =>
            (i['status'] ?? '').toString().toLowerCase().contains('menunggu'))
        .length;
    final countApproved = _listPengajuan
        .where((i) => (i['status'] ?? '').toString().toLowerCase() == 'disetujui')
        .length;
    final countRejected = _listPengajuan
        .where((i) => (i['status'] ?? '').toString().toLowerCase() == 'ditolak')
        .length;

    return Scaffold(
      backgroundColor: _VerifObjekPalette.bgSoftWhite,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final bool isDesktop = constraints.maxWidth >= 860;
            final double hPad = isDesktop ? 28 : 16;

            return Column(
              children: [
                _buildTopBar(hPad: hPad),
                Expanded(
                  child: _isLoading
                      ? const Center(
                          child: CircularProgressIndicator(
                            strokeWidth: 2.4,
                            color: _VerifObjekPalette.gold,
                          ),
                        )
                      : RefreshIndicator(
                          color: _VerifObjekPalette.gold,
                          backgroundColor: _VerifObjekPalette.oxfordNavy,
                          onRefresh: _loadData,
                          child: SingleChildScrollView(
                            physics: const AlwaysScrollableScrollPhysics(
                              parent: BouncingScrollPhysics(),
                            ),
                            child: Center(
                              child: ConstrainedBox(
                                constraints:
                                    const BoxConstraints(maxWidth: 1160),
                                child: Padding(
                                  padding:
                                      EdgeInsets.fromLTRB(hPad, 16, hPad, 28),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      _buildHeroSummary(
                                        isDesktop: isDesktop,
                                        total: countTotal,
                                        pending: countPending,
                                        approved: countApproved,
                                        rejected: countRejected,
                                      ),
                                      const SizedBox(height: 16),
                                      _buildSearchAndFilterCard(),
                                      const SizedBox(height: 18),
                                      _buildSectionTitle(filteredList.length),
                                      const SizedBox(height: 12),
                                      if (filteredList.isEmpty)
                                        _buildEmptyCard()
                                      else
                                        ...filteredList.map(
                                          (item) => _buildPengajuanCard(
                                            item,
                                            isDesktop: isDesktop,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  // ══════════════════════════════════════════
  // ── 1. Top Minimal Header ──
  // ══════════════════════════════════════════
  Widget _buildTopBar({required double hPad}) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: hPad, vertical: 12),
      decoration: const BoxDecoration(
        color: _VerifObjekPalette.cardSurface,
        border: Border(
          bottom: BorderSide(color: _VerifObjekPalette.platinum, width: 1),
        ),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1160),
          child: Row(
            children: [
              GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: _VerifObjekPalette.tileSoft,
                    shape: BoxShape.circle,
                    border: Border.all(color: _VerifObjekPalette.platinum),
                  ),
                  child: const Icon(
                    LucideIcons.arrowLeft,
                    size: 18,
                    color: _VerifObjekPalette.oxfordNavy,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Verifikasi Objek Baru',
                      style: GoogleFonts.inter(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w700,
                        color: _VerifObjekPalette.deepBlack,
                        letterSpacing: -0.2,
                      ),
                    ),
                    Text(
                      'Antrean Permohonan Pendaftaran NOP • BPKPAD',
                      style: GoogleFonts.inter(
                        fontSize: 11.5,
                        color: _VerifObjekPalette.textMuted,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              Tooltip(
                message: 'Muat ulang antrean',
                child: GestureDetector(
                  onTap: _loadData,
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: const BoxDecoration(
                      color: _VerifObjekPalette.oxfordNavy,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      LucideIcons.refreshCw,
                      size: 17,
                      color: _VerifObjekPalette.gold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ══════════════════════════════════════════
  // ── 2. Hero Summary Banner (Oxford Navy → Deep Black) ──
  // ══════════════════════════════════════════
  Widget _buildHeroSummary({
    required bool isDesktop,
    required int total,
    required int pending,
    required int approved,
    required int rejected,
  }) {
    final leftInfo = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
          decoration: BoxDecoration(
            color: _VerifObjekPalette.gold.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: _VerifObjekPalette.gold.withValues(alpha: 0.4),
            ),
          ),
          child: Text(
            'ANTREAN PENETAPAN NOP',
            style: GoogleFonts.inter(
              fontSize: 9.5,
              fontWeight: FontWeight.w700,
              color: _VerifObjekPalette.gold,
              letterSpacing: 0.6,
            ),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          pending > 0
              ? '$pending Berkas Menunggu Verifikasi'
              : 'Semua Berkas Tertangani',
          style: GoogleFonts.inter(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: _VerifObjekPalette.textOnDark,
            letterSpacing: -0.3,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Total $total permohonan pendaftaran objek pajak baru masuk dari wajib pajak.',
          style: GoogleFonts.inter(
            fontSize: 12,
            color: _VerifObjekPalette.textOnDarkMuted,
          ),
        ),
      ],
    );

    final statPills = Row(
      children: [
        _buildHeroStatPill(
          '$pending',
          'Menunggu',
          highlight: pending > 0,
          onTap: () =>
              setState(() => _selectedStatusFilter = 'Menunggu Verifikasi'),
        ),
        const SizedBox(width: 10),
        _buildHeroStatPill(
          '$approved',
          'Disetujui',
          onTap: () => setState(() => _selectedStatusFilter = 'Disetujui'),
        ),
        const SizedBox(width: 10),
        _buildHeroStatPill(
          '$rejected',
          'Ditolak',
          onTap: () => setState(() => _selectedStatusFilter = 'Ditolak'),
        ),
      ],
    );

    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            _VerifObjekPalette.oxfordNavy,
            _VerifObjekPalette.deepBlack,
          ],
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: _VerifObjekPalette.deepBlack.withValues(alpha: 0.14),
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
              right: -34,
              top: -34,
              child: Container(
                width: 146,
                height: 146,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _VerifObjekPalette.gold.withValues(alpha: 0.14),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.all(isDesktop ? 24 : 18),
              child: isDesktop
                  ? Row(
                      children: [
                        Expanded(flex: 6, child: leftInfo),
                        const SizedBox(width: 24),
                        Expanded(flex: 5, child: statPills),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        leftInfo,
                        const SizedBox(height: 16),
                        statPills,
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeroStatPill(
    String value,
    String label, {
    required VoidCallback onTap,
    bool highlight = false,
  }) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
          decoration: BoxDecoration(
            color: highlight
                ? _VerifObjekPalette.gold.withValues(alpha: 0.15)
                : _VerifObjekPalette.textOnDark.withValues(alpha: 0.07),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: highlight
                  ? _VerifObjekPalette.gold.withValues(alpha: 0.45)
                  : _VerifObjekPalette.gold.withValues(alpha: 0.2),
            ),
          ),
          child: Column(
            children: [
              Text(
                value,
                style: GoogleFonts.inter(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: _VerifObjekPalette.gold,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.inter(
                  fontSize: 10.5,
                  color: _VerifObjekPalette.textOnDarkMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ══════════════════════════════════════════
  // ── 3. Search & Filter Card ──
  // ══════════════════════════════════════════
  Widget _buildSearchAndFilterCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _VerifObjekPalette.cardSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _VerifObjekPalette.platinum),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 44,
            decoration: BoxDecoration(
              color: _VerifObjekPalette.tileSoft,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _VerifObjekPalette.platinum),
            ),
            child: TextField(
              controller: _searchController,
              onChanged: (_) => setState(() {}),
              style: GoogleFonts.inter(
                fontSize: 13,
                color: _VerifObjekPalette.deepBlack,
              ),
              decoration: InputDecoration(
                isDense: true,
                hintText:
                    'Cari no tiket, nama pemohon, NIK, NOP, atau alamat...',
                hintStyle: GoogleFonts.inter(
                  fontSize: 12.5,
                  color: _VerifObjekPalette.textMuted,
                ),
                prefixIcon: const Icon(
                  LucideIcons.search,
                  size: 17,
                  color: _VerifObjekPalette.textMuted,
                ),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(
                          LucideIcons.x,
                          size: 16,
                          color: _VerifObjekPalette.textMuted,
                        ),
                        onPressed: () {
                          _searchController.clear();
                          setState(() {});
                        },
                      )
                    : null,
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 34,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _statusFilters.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, idx) {
                final label = _statusFilters[idx];
                final isSelected = _selectedStatusFilter == label;
                return GestureDetector(
                  onTap: () => setState(() => _selectedStatusFilter = label),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: isSelected
                          ? _VerifObjekPalette.oxfordNavy
                          : _VerifObjekPalette.tileSoft,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: isSelected
                            ? _VerifObjekPalette.oxfordNavy
                            : _VerifObjekPalette.platinum,
                      ),
                    ),
                    child: Text(
                      label,
                      style: GoogleFonts.inter(
                        fontSize: 11.5,
                        fontWeight:
                            isSelected ? FontWeight.w700 : FontWeight.w600,
                        color: isSelected
                            ? _VerifObjekPalette.gold
                            : _VerifObjekPalette.oxfordNavy,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(int count) {
    return Row(
      children: [
        Container(
          width: 4,
          height: 18,
          decoration: BoxDecoration(
            color: _VerifObjekPalette.gold,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          'Daftar Permohonan ($count)',
          style: GoogleFonts.inter(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: _VerifObjekPalette.deepBlack,
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyCard() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 36),
      decoration: BoxDecoration(
        color: _VerifObjekPalette.cardSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _VerifObjekPalette.platinum),
      ),
      child: Column(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: _VerifObjekPalette.oxfordNavy,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              LucideIcons.searchX,
              size: 22,
              color: _VerifObjekPalette.gold,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Tidak Ada Data Pengajuan',
            style: GoogleFonts.inter(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: _VerifObjekPalette.deepBlack,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Tidak ditemukan permohonan sesuai filter atau kata kunci.',
            style: GoogleFonts.inter(
              fontSize: 12,
              color: _VerifObjekPalette.textMuted,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════
  // ── 4. Kartu Pengajuan Objek Baru ──
  // ══════════════════════════════════════════
  Widget _buildPengajuanCard(
    Map<String, dynamic> item, {
    required bool isDesktop,
  }) {
    final nomor = (item['nomor_pengajuan'] ?? '-').toString();
    final nama = (item['nama_pemohon'] ?? '-').toString();
    final nik = (item['nik_pemohon'] ?? '-').toString();
    final noHp = (item['no_hp_pemohon'] ?? '-').toString();
    final status = (item['status'] ?? 'Menunggu Verifikasi').toString();
    final adaBangunan = item['ada_bangunan'] == true;
    final luasTanah = item['luas_tanah'] ?? 0;
    final luasBng = item['luas_bangunan'] ?? 0;
    final nop = item['nop_diterbitkan']?.toString();
    final isPending = status.toLowerCase().contains('menunggu');

    final kecName = item['kecamatan'] != null
        ? (item['kecamatan']['nama'] ??
                item['kecamatan']['nama_kecamatan'] ??
                '-')
            .toString()
        : (item['nama_kecamatan'] ?? '-').toString();
    final desaName = item['desa'] != null
        ? (item['desa']['nama'] ?? item['desa']['nama_desa'] ?? '-').toString()
        : (item['nama_desa'] ?? '-').toString();

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _VerifObjekPalette.cardSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isPending
              ? _VerifObjekPalette.oxfordNavy.withValues(alpha: 0.25)
              : _VerifObjekPalette.platinum,
        ),
        boxShadow: [
          BoxShadow(
            color: _VerifObjekPalette.deepBlack.withValues(alpha: 0.025),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: Icon + Ticket + Status
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: _VerifObjekPalette.oxfordNavy,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(
                  adaBangunan ? LucideIcons.home : LucideIcons.mountain,
                  size: 18,
                  color: _VerifObjekPalette.gold,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      nama,
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: _VerifObjekPalette.deepBlack,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$nomor • ${adaBangunan ? "Ada Bangunan" : "Tanah Kosong"}',
                      style: GoogleFonts.robotoMono(
                        fontSize: 11,
                        color: _VerifObjekPalette.textMuted,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              _buildStatusPill(status),
            ],
          ),
          const SizedBox(height: 12),

          // Body Info Box
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: _VerifObjekPalette.tileSoft,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _VerifObjekPalette.platinum),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'NIK: $nik • WA: $noHp',
                  style: GoogleFonts.inter(
                    fontSize: 11.5,
                    color: _VerifObjekPalette.textMuted,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(
                      LucideIcons.mapPin,
                      size: 14,
                      color: _VerifObjekPalette.oxfordNavy,
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        '${item['alamat_objek'] ?? '-'}, Desa $desaName, Kec. $kecName',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: _VerifObjekPalette.deepBlack,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 12,
                  children: [
                    Text(
                      'Tanah: $luasTanah m²',
                      style: GoogleFonts.inter(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: _VerifObjekPalette.oxfordNavy,
                      ),
                    ),
                    Text(
                      adaBangunan
                          ? 'Bangunan: $luasBng m²'
                          : 'Tanpa Bangunan',
                      style: GoogleFonts.inter(
                        fontSize: 11.5,
                        color: _VerifObjekPalette.textMuted,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          if (nop != null && nop.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
              decoration: BoxDecoration(
                color: _VerifObjekPalette.oxfordNavy,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  const Icon(
                    LucideIcons.shieldCheck,
                    size: 15,
                    color: _VerifObjekPalette.gold,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'NOP Terbit: ',
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      color: _VerifObjekPalette.textOnDarkMuted,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      _formatNop(nop),
                      style: GoogleFonts.robotoMono(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: _VerifObjekPalette.gold,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                item['created_at'] != null
                    ? DateFormat('dd MMM yyyy, HH:mm', 'id_ID').format(
                        DateTime.parse(item['created_at'].toString()).toLocal(),
                      )
                    : '-',
                style: GoogleFonts.inter(
                  fontSize: 11,
                  color: _VerifObjekPalette.textMuted,
                ),
              ),
              ElevatedButton.icon(
                onPressed: () => _openDetailDialog(item),
                icon: Icon(
                  isPending ? LucideIcons.shieldCheck : LucideIcons.eye,
                  size: 15,
                ),
                label: Text(
                  isPending ? 'Periksa & Putuskan' : 'Rincian Berkas',
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: isPending
                      ? _VerifObjekPalette.gold
                      : _VerifObjekPalette.oxfordNavy,
                  foregroundColor: isPending
                      ? _VerifObjekPalette.deepBlack
                      : _VerifObjekPalette.gold,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 9,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  textStyle: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatusPill(String status) {
    final lower = status.toLowerCase();
    Color bg = _VerifObjekPalette.gold.withValues(alpha: 0.16);
    Color fg = _VerifObjekPalette.goldDark;

    if (lower == 'disetujui') {
      bg = _VerifObjekPalette.successSurface;
      fg = _VerifObjekPalette.success;
    } else if (lower == 'ditolak') {
      bg = _VerifObjekPalette.dangerSurface;
      fg = _VerifObjekPalette.danger;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: fg.withValues(alpha: 0.28)),
      ),
      child: Text(
        status,
        style: GoogleFonts.inter(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: fg,
        ),
      ),
    );
  }
}

// =========================================================================
// MODAL DIALOG DETAIL VERIFIKASI & PENETAPAN NOP (BLACK & GOLD)
// =========================================================================
class _DialogDetailPengajuan extends StatefulWidget {
  final Map<String, dynamic> item;
  final String suggestedNop;
  final VoidCallback onStatusChanged;

  const _DialogDetailPengajuan({
    required this.item,
    required this.suggestedNop,
    required this.onStatusChanged,
  });

  @override
  State<_DialogDetailPengajuan> createState() => _DialogDetailPengajuanState();
}

class _DialogDetailPengajuanState extends State<_DialogDetailPengajuan> {
  final _currencyFormat = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  late TextEditingController _nopController;
  late TextEditingController _njopTanahController;
  late TextEditingController _njopBangunanController;
  late TextEditingController _catatanPetugasController;
  late TextEditingController _alasanPenolakanController;

  bool _isProcessing = false;
  String _approvalAction = 'none'; // 'none', 'approve_form', 'reject_form'

  @override
  void initState() {
    super.initState();
    _nopController = TextEditingController(text: widget.suggestedNop);
    _njopTanahController = TextEditingController(text: '150000');
    _njopBangunanController = TextEditingController(
      text: widget.item['ada_bangunan'] == true ? '650000' : '0',
    );
    _catatanPetugasController = TextEditingController();
    _alasanPenolakanController = TextEditingController(
      text:
          'Foto sertifikat tanah buram / tidak terbaca jelas. Mohon unggah ulang.',
    );
  }

  @override
  void dispose() {
    _nopController.dispose();
    _njopTanahController.dispose();
    _njopBangunanController.dispose();
    _catatanPetugasController.dispose();
    _alasanPenolakanController.dispose();
    super.dispose();
  }

  double _hitungTotalNjop() {
    final luasTanah = (widget.item['luas_tanah'] as num?)?.toDouble() ?? 0;
    final luasBangunan = widget.item['ada_bangunan'] == true
        ? ((widget.item['luas_bangunan'] as num?)?.toDouble() ?? 0)
        : 0.0;

    final njopTanahM2 = double.tryParse(
          _njopTanahController.text.replaceAll(RegExp(r'\D'), ''),
        ) ??
        0;
    final njopBngM2 = double.tryParse(
          _njopBangunanController.text.replaceAll(RegExp(r'\D'), ''),
        ) ??
        0;

    return (luasTanah * njopTanahM2) + (luasBangunan * njopBngM2);
  }

  double _hitungEstimasiPbb() {
    final totalNjop = _hitungTotalNjop();
    return PbbTaxRules.hitungPokokPbb(
      totalNjop: totalNjop,
      isPanganTernak: PbbTaxRules.isObjekPanganTernak(widget.item),
      terapkanMinimum: true,
    );
  }

  String _formatNop(String raw) {
    final clean = raw.replaceAll(RegExp(r'\D'), '');
    if (clean.length == 18) {
      return '${clean.substring(0, 2)}.${clean.substring(2, 4)}.${clean.substring(4, 7)}.'
          '${clean.substring(7, 10)}.${clean.substring(10, 13)}-${clean.substring(13, 17)}.${clean.substring(17)}';
    }
    return raw;
  }

  Future<void> _submitPersetujuan() async {
    final cleanNop = _nopController.text.replaceAll(RegExp(r'\D'), '');
    if (cleanNop.length != 18) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('NOP harus 18 digit angka standar nasional'),
          backgroundColor: _VerifObjekPalette.danger,
        ),
      );
      return;
    }

    setState(() => _isProcessing = true);

    try {
      final supabase = Supabase.instance.client;
      final pengajuanId = widget.item['id'];
      final njopTanah = double.tryParse(
            _njopTanahController.text.replaceAll(RegExp(r'\D'), ''),
          ) ??
          150000;
      final njopBng = widget.item['ada_bangunan'] == true
          ? (double.tryParse(
                _njopBangunanController.text.replaceAll(RegExp(r'\D'), ''),
              ) ??
              650000)
          : 0.0;
      final estimasiPbb = _hitungEstimasiPbb();

      bool rpcSuccess = false;
      try {
        final resRpc =
            await supabase.rpc('proses_verifikasi_pengajuan_objek', params: {
          'p_pengajuan_id': pengajuanId,
          'p_action': 'setujui',
          'p_nop': cleanNop,
          'p_njop_tanah_per_m2': njopTanah,
          'p_njop_bangunan_per_m2': njopBng,
          'p_catatan_petugas': _catatanPetugasController.text.trim().isEmpty
              ? null
              : _catatanPetugasController.text.trim(),
        });
        if (resRpc != null && resRpc['success'] == true) {
          rpcSuccess = true;
        }
      } catch (eRpc) {
        debugPrint('RPC error/fallback to direct update: $eRpc');
      }

      if (!rpcSuccess) {
        String? wpId = widget.item['wajib_pajak_id'];
        if (wpId == null && widget.item['nik_pemohon'] != null) {
          final userCheck = await supabase
              .from('users')
              .select('id')
              .eq('nik', widget.item['nik_pemohon'])
              .maybeSingle();
          if (userCheck != null) wpId = userCheck['id'];
        }

        String? objekPajakId;
        final existingOp = await supabase
            .from('objek_pajak')
            .select('id')
            .eq('nop', cleanNop)
            .maybeSingle();

        if (existingOp != null) {
          objekPajakId = existingOp['id'];
        } else {
          final opRes = await supabase
              .from('objek_pajak')
              .insert({
                'nop': cleanNop,
                'wajib_pajak_id': wpId,
                'alamat_objek': widget.item['alamat_objek'] ?? 'Alamat Objek',
                'kecamatan_id': widget.item['kecamatan_id'],
                'desa_id': widget.item['desa_id'],
                'rt': widget.item['rt_objek'] ?? '001',
                'rw': widget.item['rw_objek'] ?? '001',
                'luas_tanah': widget.item['luas_tanah'] ?? 0,
                'njop_tanah_per_m2': njopTanah,
                'luas_bangunan': widget.item['ada_bangunan'] == true
                    ? (widget.item['luas_bangunan'] ?? 0)
                    : 0,
                'njop_bangunan_per_m2': njopBng,
                'jenis_bangunan': widget.item['ada_bangunan'] == true
                    ? (widget.item['jenis_bangunan'] ?? 'rumah')
                    : 'Tanah Kosong (Tanpa Bangunan)',
                'kondisi_bangunan': widget.item['kondisi_bangunan'] ?? 'baik',
                'jumlah_lantai': widget.item['jumlah_lantai'] ?? 1,
                'tahun_dibangun': widget.item['tahun_dibangun'],
                'latitude': widget.item['latitude'],
                'longitude': widget.item['longitude'],
                'catatan':
                    'Penetapan pengajuan mandiri: ${widget.item['nomor_pengajuan'] ?? ''}',
                'status': 'aktif',
              })
              .select('id')
              .single();
          objekPajakId = opRes['id'];
        }

        final tahunSekarang = DateTime.now().year;
        final existingTagihan = await supabase
            .from('tagihan_pajak')
            .select('id')
            .eq('objek_pajak_id', objekPajakId!)
            .eq('tahun_pajak', tahunSekarang)
            .maybeSingle();

        if (existingTagihan == null) {
          await supabase.from('tagihan_pajak').insert({
            'objek_pajak_id': objekPajakId,
            'tahun_pajak': tahunSekarang,
            'pokok_pajak': estimasiPbb,
            'denda': 0,
            'status': 'belum_bayar',
            'jatuh_tempo': '$tahunSekarang-09-30',
          });
        }

        await supabase.from('pengajuan_objek_baru').update({
          'status': 'Disetujui',
          'nop_diterbitkan': cleanNop,
          'objek_pajak_id': objekPajakId,
          'njop_tanah_per_m2_disetujui': njopTanah,
          'njop_bangunan_per_m2_disetujui': njopBng,
          'pbb_terutang_disetujui': estimasiPbb,
          'catatan_petugas': _catatanPetugasController.text.trim().isEmpty
              ? 'Telah disetujui petugas BPKPAD'
              : _catatanPetugasController.text.trim(),
          'tanggal_verifikasi': DateTime.now().toIso8601String(),
          'updated_at': DateTime.now().toIso8601String(),
        }).eq('id', pengajuanId);
      }

      if (mounted) {
        setState(() => _isProcessing = false);
        _showSuccessApproveDialog(cleanNop, estimasiPbb);
      }
    } catch (e) {
      debugPrint('Error submit approval: $e');
      if (mounted) {
        setState(() => _isProcessing = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Terjadi kendala: $e'),
            backgroundColor: _VerifObjekPalette.danger,
          ),
        );
      }
    }
  }

  Future<void> _submitPenolakan() async {
    final alasan = _alasanPenolakanController.text.trim();
    if (alasan.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Masukkan alasan penolakan terlebih dahulu'),
          backgroundColor: _VerifObjekPalette.danger,
        ),
      );
      return;
    }

    setState(() => _isProcessing = true);

    try {
      final supabase = Supabase.instance.client;
      final pengajuanId = widget.item['id'];

      bool rpcSuccess = false;
      try {
        final resRpc =
            await supabase.rpc('proses_verifikasi_pengajuan_objek', params: {
          'p_pengajuan_id': pengajuanId,
          'p_action': 'tolak',
          'p_alasan_penolakan': alasan,
          'p_catatan_petugas': _catatanPetugasController.text.trim().isEmpty
              ? null
              : _catatanPetugasController.text.trim(),
        });
        if (resRpc != null) rpcSuccess = true;
      } catch (eRpc) {
        debugPrint('RPC error: $eRpc');
      }

      if (!rpcSuccess) {
        try {
          await supabase.from('pengajuan_objek_baru').update({
            'status': 'Ditolak',
            'alasan_penolakan': alasan,
            'catatan_petugas': _catatanPetugasController.text.trim().isEmpty
                ? null
                : _catatanPetugasController.text.trim(),
            'tanggal_verifikasi': DateTime.now().toIso8601String(),
          }).eq('id', pengajuanId);
        } catch (_) {}
      }

      if (mounted) {
        setState(() => _isProcessing = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Permohonan telah ditolak.'),
            backgroundColor: _VerifObjekPalette.oxfordNavy,
          ),
        );
        widget.onStatusChanged();
      }
    } catch (e) {
      debugPrint('Error submit rejection: $e');
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  void _showSuccessApproveDialog(String nop, double pokokPajak) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (successCtx) => AlertDialog(
        backgroundColor: _VerifObjekPalette.cardSurface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 54,
              height: 54,
              decoration: BoxDecoration(
                color: _VerifObjekPalette.oxfordNavy,
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Icon(
                LucideIcons.checkCircle2,
                color: _VerifObjekPalette.gold,
                size: 28,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Objek Pajak Ditetapkan!',
              style: GoogleFonts.inter(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: _VerifObjekPalette.deepBlack,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              'NOP resmi 18-digit dan ketetapan SPPT perdana telah diterbitkan.',
              style: GoogleFonts.inter(
                fontSize: 12,
                color: _VerifObjekPalette.textMuted,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [
                    _VerifObjekPalette.oxfordNavy,
                    _VerifObjekPalette.deepBlack,
                  ],
                ),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                children: [
                  Text(
                    'NOMOR OBJEK PAJAK (NOP)',
                    style: GoogleFonts.inter(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w700,
                      color: _VerifObjekPalette.textOnDarkMuted,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _formatNop(nop),
                    style: GoogleFonts.robotoMono(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: _VerifObjekPalette.gold,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Ketetapan SPPT ${DateTime.now().year}',
                        style: GoogleFonts.inter(
                          fontSize: 11.5,
                          color: _VerifObjekPalette.textOnDarkMuted,
                        ),
                      ),
                      Text(
                        _currencyFormat.format(pokokPajak.toInt()),
                        style: GoogleFonts.inter(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: _VerifObjekPalette.textOnDark,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      Navigator.pop(successCtx);
                      widget.onStatusChanged();
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: _VerifObjekPalette.oxfordNavy,
                      side: const BorderSide(
                        color: _VerifObjekPalette.platinum,
                      ),
                      backgroundColor: _VerifObjekPalette.tileSoft,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(11),
                      ),
                    ),
                    child: const Text('Selesai'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      final nav = Navigator.of(context);
                      Navigator.pop(successCtx);
                      widget.onStatusChanged();
                      final mockObjek = {
                        'nop': nop,
                        'alamat_objek': widget.item['alamat_objek'] ?? '',
                        'luas_tanah':
                            (widget.item['luas_tanah'] as num?)?.toDouble() ??
                                0,
                        'luas_bangunan': widget.item['ada_bangunan'] == true
                            ? ((widget.item['luas_bangunan'] as num?)
                                    ?.toDouble() ??
                                0)
                            : 0,
                        'njop_tanah_per_m2': double.tryParse(
                              _njopTanahController.text
                                  .replaceAll(RegExp(r'\D'), ''),
                            ) ??
                            150000,
                        'njop_bangunan_per_m2': double.tryParse(
                              _njopBangunanController.text
                                  .replaceAll(RegExp(r'\D'), ''),
                            ) ??
                            0,
                        'wajib_pajak': {
                          'nama_lengkap':
                              widget.item['nama_pemohon'] ?? 'Wajib Pajak',
                          'alamat_lengkap':
                              widget.item['alamat_ktp_jalan'] ?? '',
                          'nik': widget.item['nik_pemohon'] ?? '',
                        },
                        'kecamatan': {
                          'nama': widget.item['kecamatan'] != null
                              ? (widget.item['kecamatan']['nama'] ??
                                  widget.item['kecamatan']['nama_kecamatan'] ??
                                  'Bukit')
                              : (widget.item['nama_kecamatan'] ?? 'Bukit'),
                        },
                        'desa': {
                          'nama': widget.item['desa'] != null
                              ? (widget.item['desa']['nama'] ??
                                  widget.item['desa']['nama_desa'] ??
                                  'Bale Atu')
                              : (widget.item['nama_desa'] ?? 'Bale Atu'),
                        },
                      };
                      final mockTagihan = {
                        'tahun_pajak': DateTime.now().year,
                        'pokok_pajak': pokokPajak,
                        'denda': 0,
                        'total_tagihan': pokokPajak,
                        'jatuh_tempo': '${DateTime.now().year}-08-31',
                        'status': 'belum_bayar',
                      };
                      nav.push(
                        MaterialPageRoute(
                          builder: (_) => PratinjauSpptScreen(
                            objekPajak: mockObjek,
                            tahunPajak: DateTime.now().year.toString(),
                            tagihan: mockTagihan,
                          ),
                        ),
                      );
                    },
                    icon: const Icon(LucideIcons.printer, size: 15),
                    label: const Text('Cetak SPPT'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _VerifObjekPalette.gold,
                      foregroundColor: _VerifObjekPalette.deepBlack,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(11),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  InputDecoration _formInputDecoration({
    required String label,
    String? helperText,
    String? hint,
  }) {
    return InputDecoration(
      labelText: label,
      helperText: helperText,
      hintText: hint,
      labelStyle: GoogleFonts.inter(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: _VerifObjekPalette.oxfordNavy,
      ),
      filled: true,
      fillColor: _VerifObjekPalette.cardSurface,
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(11),
        borderSide: const BorderSide(color: _VerifObjekPalette.platinum),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(11),
        borderSide: const BorderSide(
          color: _VerifObjekPalette.oxfordNavy,
          width: 1.4,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final status = (item['status'] ?? 'Menunggu Verifikasi').toString();
    final adaBangunan = item['ada_bangunan'] == true;
    final luasTanah = item['luas_tanah'] ?? 0;
    final luasBng = item['luas_bangunan'] ?? 0;
    final isPending = status.toLowerCase().contains('menunggu');

    final kecName = item['kecamatan'] != null
        ? (item['kecamatan']['nama'] ??
                item['kecamatan']['nama_kecamatan'] ??
                '-')
            .toString()
        : (item['nama_kecamatan'] ?? '-').toString();
    final desaName = item['desa'] != null
        ? (item['desa']['nama'] ?? item['desa']['nama_desa'] ?? '-').toString()
        : (item['nama_desa'] ?? '-').toString();

    return Dialog(
      backgroundColor: _VerifObjekPalette.cardSurface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 680,
          maxHeight: MediaQuery.of(context).size.height * 0.88,
        ),
        child: Column(
          children: [
            // Dark Header
            Container(
              padding: const EdgeInsets.all(16),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    _VerifObjekPalette.oxfordNavy,
                    _VerifObjekPalette.deepBlack,
                  ],
                ),
                borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: _VerifObjekPalette.gold.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      LucideIcons.shieldCheck,
                      color: _VerifObjekPalette.gold,
                      size: 19,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Verifikasi Objek Pajak Baru',
                          style: GoogleFonts.inter(
                            color: _VerifObjekPalette.textOnDark,
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                          ),
                        ),
                        Text(
                          'Tiket: ${item['nomor_pengajuan'] ?? '-'}',
                          style: GoogleFonts.robotoMono(
                            color: _VerifObjekPalette.gold,
                            fontSize: 11.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(
                      LucideIcons.x,
                      color: _VerifObjekPalette.textOnDark,
                      size: 19,
                    ),
                  ),
                ],
              ),
            ),

            // Body
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildSectionHeader('Identitas Pemohon'),
                    const SizedBox(height: 8),
                    _buildInfoBox([
                      _buildRowInfo(
                        'Nama Lengkap',
                        (item['nama_pemohon'] ?? '-').toString(),
                      ),
                      _buildRowInfo(
                        'NIK KTP',
                        (item['nik_pemohon'] ?? '-').toString(),
                      ),
                      _buildRowInfo(
                        'Nomor HP/WA',
                        (item['no_hp_pemohon'] ?? '-').toString(),
                      ),
                      _buildRowInfo(
                        'Domisili KTP',
                        '${item['alamat_ktp_jalan'] ?? '-'}, Desa ${item['alamat_ktp_desa'] ?? '-'}, Kec. ${item['alamat_ktp_kecamatan'] ?? '-'}',
                      ),
                    ]),
                    const SizedBox(height: 14),

                    _buildSectionHeader('Lokasi & Fisik Objek Pajak'),
                    const SizedBox(height: 8),
                    _buildInfoBox([
                      _buildRowInfo('Wilayah', 'Desa $desaName, Kec. $kecName'),
                      _buildRowInfo(
                        'Alamat Objek',
                        (item['alamat_objek'] ?? '-').toString(),
                      ),
                      if (item['patokan_lokasi'] != null)
                        _buildRowInfo(
                          'Patokan',
                          item['patokan_lokasi'].toString(),
                        ),
                      _buildRowInfo('Luas Tanah', '$luasTanah m²'),
                      _buildRowInfo(
                        'Bukti Hak',
                        '${item['status_hak_tanah'] ?? '-'} (${item['nomor_dokumen_tanah'] ?? '-'})',
                      ),
                      _buildRowInfo(
                        'Bangunan',
                        adaBangunan
                            ? '$luasBng m² • ${item['jenis_bangunan'] ?? "-"}'
                            : 'Tanah Kosong (0 m²)',
                      ),
                    ]),
                    const SizedBox(height: 14),

                    _buildSectionHeader('Dokumen Persyaratan Terlampir'),
                    const SizedBox(height: 8),
                    _buildLampiranBox(item),

                    if (isPending) ...[
                      const SizedBox(height: 20),
                      if (_approvalAction == 'none')
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () => setState(
                                  () => _approvalAction = 'reject_form',
                                ),
                                icon: const Icon(LucideIcons.xCircle, size: 16),
                                label: const Text('Tolak'),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: _VerifObjekPalette.danger,
                                  side: const BorderSide(
                                    color: _VerifObjekPalette.danger,
                                  ),
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 13),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              flex: 2,
                              child: ElevatedButton.icon(
                                onPressed: () => setState(
                                  () => _approvalAction = 'approve_form',
                                ),
                                icon: const Icon(
                                  LucideIcons.shieldCheck,
                                  size: 16,
                                ),
                                label: const Text('Setujui & Terbitkan NOP'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: _VerifObjekPalette.gold,
                                  foregroundColor: _VerifObjekPalette.deepBlack,
                                  elevation: 0,
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 13),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  textStyle: GoogleFonts.inter(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        )
                      else if (_approvalAction == 'approve_form')
                        _buildApproveForm(adaBangunan)
                      else if (_approvalAction == 'reject_form')
                        _buildRejectForm(),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLampiranBox(Map<String, dynamic> item) {
    List<Map<String, dynamic>> lampiranList = [];
    if (item['lampiran_dokumen'] != null) {
      if (item['lampiran_dokumen'] is List) {
        lampiranList = List<Map<String, dynamic>>.from(
          (item['lampiran_dokumen'] as List)
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e)),
        );
      } else if (item['lampiran_dokumen'] is String) {
        try {
          final decoded = jsonDecode(item['lampiran_dokumen']);
          if (decoded is List) {
            lampiranList = List<Map<String, dynamic>>.from(
              decoded
                  .whereType<Map>()
                  .map((e) => Map<String, dynamic>.from(e)),
            );
          }
        } catch (_) {}
      }
    }

    if (lampiranList.isEmpty) {
      if (item['foto_ktp'] != null && item['foto_ktp'].toString().isNotEmpty) {
        lampiranList.add({
          'label': 'KTP Pemohon',
          'nama_file': 'ktp_pemohon.png',
          'data_base64': item['foto_ktp'],
        });
      }
      if (item['foto_sertifikat'] != null &&
          item['foto_sertifikat'].toString().isNotEmpty) {
        lampiranList.add({
          'label': 'Bukti Hak Tanah / Sertifikat',
          'nama_file': 'sertifikat_tanah.pdf',
          'data_base64': item['foto_sertifikat'],
        });
      }
      if (item['foto_objek'] != null &&
          item['foto_objek'].toString().isNotEmpty) {
        lampiranList.add({
          'label': 'Foto Fisik Objek Pajak',
          'nama_file': 'foto_objek.png',
          'data_base64': item['foto_objek'],
        });
      }
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _VerifObjekPalette.tileSoft,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _VerifObjekPalette.platinum),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (lampiranList.isEmpty)
            Text(
              'Tidak ada berkas digital terlampir.',
              style: GoogleFonts.inter(
                fontSize: 12,
                color: _VerifObjekPalette.textMuted,
              ),
            )
          else
            ...lampiranList.map((doc) {
              final label =
                  (doc['label'] ?? doc['jenis'] ?? 'Dokumen').toString();
              final fileName =
                  (doc['nama_file'] ?? doc['status'] ?? 'Terlampir').toString();
              final hasData = doc['data_base64'] != null &&
                  doc['data_base64'].toString().isNotEmpty;

              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
                decoration: BoxDecoration(
                  color: _VerifObjekPalette.cardSurface,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: _VerifObjekPalette.platinum),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: _VerifObjekPalette.oxfordNavy,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        LucideIcons.fileText,
                        size: 15,
                        color: _VerifObjekPalette.gold,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            label,
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: _VerifObjekPalette.deepBlack,
                            ),
                          ),
                          Text(
                            fileName,
                            style: GoogleFonts.inter(
                              fontSize: 11,
                              color: _VerifObjekPalette.textMuted,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    if (hasData)
                      GestureDetector(
                        onTap: () => _showFilePreviewDialog(
                          context,
                          label,
                          doc['data_base64']?.toString(),
                          fileName,
                        ),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: _VerifObjekPalette.oxfordNavy,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            'Lihat',
                            style: GoogleFonts.inter(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: _VerifObjekPalette.gold,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              );
            }),
          if (item['catatan_pemohon'] != null &&
              item['catatan_pemohon'].toString().trim().isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              'Catatan Pemohon: "${item['catatan_pemohon']}"',
              style: GoogleFonts.inter(
                fontSize: 11.5,
                fontStyle: FontStyle.italic,
                color: _VerifObjekPalette.oxfordNavy,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildApproveForm(bool adaBangunan) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _VerifObjekPalette.tileSoft,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: _VerifObjekPalette.oxfordNavy.withValues(alpha: 0.35),
          width: 1.3,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'FORM PENETAPAN NOP RESMI',
                style: GoogleFonts.inter(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: _VerifObjekPalette.oxfordNavy,
                ),
              ),
              TextButton(
                onPressed: () => setState(() => _approvalAction = 'none'),
                child: Text(
                  'Batal',
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: _VerifObjekPalette.textMuted,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _nopController,
            style: GoogleFonts.robotoMono(
              fontWeight: FontWeight.w700,
              fontSize: 13.5,
              color: _VerifObjekPalette.deepBlack,
            ),
            decoration: _formInputDecoration(
              label: 'Alokasi NOP 18-Digit Resmi *',
              helperText: 'Format: 11.17.Kec.Desa.Blok.NoUrut.Tipe',
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _njopTanahController,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setState(() {}),
                  decoration:
                      _formInputDecoration(label: 'NJOP Tanah/m² (Rp) *'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _njopBangunanController,
                  enabled: adaBangunan,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setState(() {}),
                  decoration: _formInputDecoration(
                    label: adaBangunan
                        ? 'NJOP Bangunan/m² *'
                        : 'NJOP Bangunan (0)',
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  _VerifObjekPalette.oxfordNavy,
                  _VerifObjekPalette.deepBlack,
                ],
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Total NJOP',
                      style: GoogleFonts.inter(
                        fontSize: 10.5,
                        color: _VerifObjekPalette.textOnDarkMuted,
                      ),
                    ),
                    Text(
                      _currencyFormat.format(_hitungTotalNjop().toInt()),
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: _VerifObjekPalette.textOnDark,
                      ),
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      'Estimasi Pokok PBB',
                      style: GoogleFonts.inter(
                        fontSize: 10.5,
                        color: _VerifObjekPalette.textOnDarkMuted,
                      ),
                    ),
                    Text(
                      _currencyFormat.format(_hitungEstimasiPbb().toInt()),
                      style: GoogleFonts.inter(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: _VerifObjekPalette.gold,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            height: 46,
            child: ElevatedButton.icon(
              onPressed: _isProcessing ? null : _submitPersetujuan,
              icon: _isProcessing
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        color: _VerifObjekPalette.deepBlack,
                        strokeWidth: 2,
                      ),
                    )
                  : const Icon(LucideIcons.checkCircle2, size: 17),
              label: Text(
                _isProcessing
                    ? 'Menyimpan...'
                    : 'Konfirmasi & Terbitkan NOP + SPPT',
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: _VerifObjekPalette.gold,
                foregroundColor: _VerifObjekPalette.deepBlack,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                textStyle: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRejectForm() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _VerifObjekPalette.dangerSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: _VerifObjekPalette.danger.withValues(alpha: 0.3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'ALASAN PENOLAKAN BERKAS',
                style: GoogleFonts.inter(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: _VerifObjekPalette.danger,
                ),
              ),
              TextButton(
                onPressed: () => setState(() => _approvalAction = 'none'),
                child: const Text('Batal'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _alasanPenolakanController,
            maxLines: 3,
            decoration: _formInputDecoration(
              label: 'Alasan Penolakan',
              hint: 'Tuliskan alasan penolakan secara jelas...',
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            height: 46,
            child: ElevatedButton.icon(
              onPressed: _isProcessing ? null : _submitPenolakan,
              icon: _isProcessing
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        color: _VerifObjekPalette.textOnDark,
                        strokeWidth: 2,
                      ),
                    )
                  : const Icon(LucideIcons.send, size: 16),
              label: Text(
                _isProcessing ? 'Memproses...' : 'Kirim Penolakan ke Pemohon',
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: _VerifObjekPalette.danger,
                foregroundColor: _VerifObjekPalette.textOnDark,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                textStyle: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Row(
      children: [
        Container(
          width: 4,
          height: 15,
          decoration: BoxDecoration(
            color: _VerifObjekPalette.gold,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          title,
          style: GoogleFonts.inter(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: _VerifObjekPalette.deepBlack,
          ),
        ),
      ],
    );
  }

  Widget _buildInfoBox(List<Widget> rows) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _VerifObjekPalette.tileSoft,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _VerifObjekPalette.platinum),
      ),
      child: Column(children: rows),
    );
  }

  Widget _buildRowInfo(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 11.5,
              color: _VerifObjekPalette.textMuted,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: GoogleFonts.inter(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: _VerifObjekPalette.deepBlack,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showFilePreviewDialog(
    BuildContext context,
    String title,
    String? base64Str,
    String? fileName,
  ) {
    Uint8List? imageBytes;
    bool isImage = false;
    if (base64Str != null && base64Str.isNotEmpty) {
      try {
        String cleanBase64 = base64Str;
        if (cleanBase64.contains(',')) {
          cleanBase64 = cleanBase64.split(',').last;
        }
        imageBytes = base64Decode(cleanBase64.trim());
        final lowerName = (fileName ?? '').toLowerCase();
        if (base64Str.startsWith('data:image/') ||
            lowerName.endsWith('.png') ||
            lowerName.endsWith('.jpg') ||
            lowerName.endsWith('.jpeg')) {
          isImage = true;
        }
      } catch (e) {
        debugPrint('Error decode base64 file preview: $e');
      }
    }

    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: _VerifObjekPalette.cardSurface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 560, maxHeight: 620),
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: _VerifObjekPalette.oxfordNavy,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      isImage ? LucideIcons.image : LucideIcons.fileText,
                      color: _VerifObjekPalette.gold,
                      size: 18,
                    ),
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
                            color: _VerifObjekPalette.deepBlack,
                          ),
                        ),
                        if (fileName != null && fileName.isNotEmpty)
                          Text(
                            fileName,
                            style: GoogleFonts.inter(
                              fontSize: 11.5,
                              color: _VerifObjekPalette.textMuted,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(LucideIcons.x, size: 18),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const Divider(height: 22, color: _VerifObjekPalette.platinum),
              Expanded(
                child: Center(
                  child: isImage && imageBytes != null
                      ? InteractiveViewer(
                          minScale: 0.5,
                          maxScale: 4.0,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: Image.memory(
                              imageBytes,
                              fit: BoxFit.contain,
                            ),
                          ),
                        )
                      : Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            color: _VerifObjekPalette.tileSoft,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: _VerifObjekPalette.platinum,
                            ),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(
                                LucideIcons.fileText,
                                size: 52,
                                color: _VerifObjekPalette.oxfordNavy,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                fileName ?? 'Dokumen Digital Terlampir',
                                textAlign: TextAlign.center,
                                style: GoogleFonts.inter(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: _VerifObjekPalette.deepBlack,
                                ),
                              ),
                            ],
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(ctx),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _VerifObjekPalette.oxfordNavy,
                    foregroundColor: _VerifObjekPalette.gold,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(
                    'Tutup',
                    style: GoogleFonts.inter(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
