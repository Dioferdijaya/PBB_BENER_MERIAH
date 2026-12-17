import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pbb_mobile/screens/admin_cetak_esppt_screen.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _DetailObjekPalette {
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

class AdminDetailObjekPajakScreen extends StatefulWidget {
  final String objekPajakId;
  final Map<String, dynamic>? initialData;

  const AdminDetailObjekPajakScreen({
    super.key,
    required this.objekPajakId,
    this.initialData,
  });

  @override
  State<AdminDetailObjekPajakScreen> createState() =>
      _AdminDetailObjekPajakScreenState();
}

class _AdminDetailObjekPajakScreenState
    extends State<AdminDetailObjekPajakScreen> {
  final _supabase = Supabase.instance.client;
  final _currencyFormat = NumberFormat('#,###', 'id_ID');

  Map<String, dynamic>? _data;
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    if (widget.initialData != null) {
      _data = widget.initialData;
      _isLoading = false;
    }
    _fetchDetailObjek();
  }

  Future<void> _fetchDetailObjek() async {
    try {
      final res = await _supabase
          .from('objek_pajak')
          .select('''
            *,
            wajib_pajak:wajib_pajak_id(*),
            kecamatan:kecamatan_id(id, nama, kode),
            desa:desa_id(id, nama, kode),
            kelas_tanah:kelas_tanah_id(*),
            kelas_bangunan:kelas_bangunan_id(*),
            tagihan_pajak(*, transaksi_pembayaran(*))
          ''')
          .eq('id', widget.objekPajakId)
          .maybeSingle();

      if (mounted) {
        if (res == null) {
          setState(() {
            _isLoading = false;
            _errorMessage = 'Data Objek Pajak tidak ditemukan';
          });
        } else {
          setState(() {
            _data = res;
            _isLoading = false;
            _errorMessage = null;
          });
        }
      }
    } catch (e) {
      debugPrint('Error fetch detail objek: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
          if (_data == null) {
            _errorMessage = 'Gagal memuat detail objek: $e';
          }
        });
      }
    }
  }

  String _formatNop(String? nop) {
    if (nop == null || nop.isEmpty) return '-';
    final clean = nop.replaceAll(RegExp(r'[^0-9]'), '');
    if (clean.length != 18) return nop;
    return '${clean.substring(0, 2)}.${clean.substring(2, 4)}.${clean.substring(4, 7)}.'
        '${clean.substring(7, 10)}.${clean.substring(10, 13)}-${clean.substring(13, 17)}.${clean.substring(17)}';
  }

  void _copyNop(String rawNop) {
    Clipboard.setData(ClipboardData(text: rawNop));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'NOP berhasil disalin ke clipboard.',
          style: GoogleFonts.inter(
            fontSize: 13,
            color: _DetailObjekPalette.textOnDark,
          ),
        ),
        backgroundColor: _DetailObjekPalette.oxfordNavy,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _DetailObjekPalette.bgSoftWhite,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final isDesktop = width >= 860;
            final isCompact = width < 600;
            final hPad = isDesktop ? 28.0 : (isCompact ? 16.0 : 22.0);

            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1120),
                child: Column(
                  children: [
                    _buildTopBar(hPad: hPad, isCompact: isCompact),
                    Expanded(
                      child: _isLoading && _data == null
                          ? const Center(
                              child: CircularProgressIndicator(
                                color: _DetailObjekPalette.oxfordNavy,
                              ),
                            )
                          : _errorMessage != null && _data == null
                              ? _buildErrorState()
                              : RefreshIndicator(
                                  color: _DetailObjekPalette.oxfordNavy,
                                  backgroundColor:
                                      _DetailObjekPalette.cardSurface,
                                  onRefresh: _fetchDetailObjek,
                                  child: _buildContent(
                                    hPad: hPad,
                                    isDesktop: isDesktop,
                                    isCompact: isCompact,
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
                color: _DetailObjekPalette.cardSurface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _DetailObjekPalette.platinum),
              ),
              child: const Icon(
                LucideIcons.arrowLeft,
                size: 18,
                color: _DetailObjekPalette.oxfordNavy,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Detail Objek Pajak',
                  style: GoogleFonts.inter(
                    fontSize: isCompact ? 16 : 18,
                    fontWeight: FontWeight.w700,
                    color: _DetailObjekPalette.deepBlack,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  'Rincian subjek, fisik NJOP & riwayat SPPT',
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    color: _DetailObjekPalette.textMuted,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Tooltip(
            message: 'Segarkan Data',
            child: InkWell(
              onTap: () {
                setState(() => _isLoading = true);
                _fetchDetailObjek();
              },
              borderRadius: BorderRadius.circular(12),
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: _DetailObjekPalette.cardSurface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: _DetailObjekPalette.platinum),
                ),
                child: const Icon(
                  LucideIcons.refreshCw,
                  size: 17,
                  color: _DetailObjekPalette.oxfordNavy,
                ),
              ),
            ),
          ),
          if (_data != null) ...[
            const SizedBox(width: 8),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => AdminCetakEspptScreen(
                      initialNop: _data!['nop']?.toString(),
                    ),
                  ),
                );
              },
              icon: const Icon(LucideIcons.printer, size: 16),
              label: Text(
                isCompact ? 'E-SPPT' : 'Cetak E-SPPT',
                style: GoogleFonts.inter(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: _DetailObjekPalette.gold,
                foregroundColor: _DetailObjekPalette.deepBlack,
                elevation: 0,
                padding: EdgeInsets.symmetric(
                  horizontal: isCompact ? 12 : 16,
                  vertical: 11,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: _DetailObjekPalette.dangerSurface,
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Icon(
                LucideIcons.alertCircle,
                color: _DetailObjekPalette.danger,
                size: 28,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              _errorMessage!,
              style: GoogleFonts.inter(
                fontSize: 14.5,
                fontWeight: FontWeight.w700,
                color: _DetailObjekPalette.deepBlack,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _fetchDetailObjek,
              icon: const Icon(LucideIcons.refreshCw, size: 16),
              label: const Text('Coba Lagi'),
              style: ElevatedButton.styleFrom(
                backgroundColor: _DetailObjekPalette.oxfordNavy,
                foregroundColor: _DetailObjekPalette.gold,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent({
    required double hPad,
    required bool isDesktop,
    required bool isCompact,
  }) {
    final d = _data!;
    final nopFormatted = _formatNop(d['nop']?.toString());
    final status = (d['status'] ?? 'aktif').toString().toLowerCase();

    final wp = d['wajib_pajak'] as Map<String, dynamic>?;
    final kec = d['kecamatan'] as Map<String, dynamic>?;
    final desa = d['desa'] as Map<String, dynamic>?;
    final kt = d['kelas_tanah'] as Map<String, dynamic>?;
    final kb = d['kelas_bangunan'] as Map<String, dynamic>?;

    final luasTanah =
        (num.tryParse(d['luas_tanah']?.toString() ?? '0') ?? 0).toDouble();
    final luasBangunan =
        (num.tryParse(d['luas_bangunan']?.toString() ?? '0') ?? 0).toDouble();
    final njopTanahM2 =
        (num.tryParse(d['njop_tanah_per_m2']?.toString() ?? '0') ?? 0)
            .toDouble();
    final njopBangunanM2 =
        (num.tryParse(d['njop_bangunan_per_m2']?.toString() ?? '0') ?? 0)
            .toDouble();

    final njopTanahRaw = num.tryParse(d['njop_tanah']?.toString() ?? '');
    final njopBangunanRaw = num.tryParse(d['njop_bangunan']?.toString() ?? '');
    final njopTanahTotal = (njopTanahRaw != null && njopTanahRaw > 0)
        ? njopTanahRaw.toDouble()
        : (luasTanah * njopTanahM2);
    final njopBangunanTotal = (njopBangunanRaw != null && njopBangunanRaw > 0)
        ? njopBangunanRaw.toDouble()
        : (luasBangunan * njopBangunanM2);
    final totalNjop = njopTanahTotal + njopBangunanTotal;

    final tagihanList = List<dynamic>.from(
      (d['tagihan_pajak'] as List<dynamic>?) ?? [],
    );
    tagihanList.sort(
      (a, b) => (b['tahun_pajak'] ?? 0).compareTo(a['tahun_pajak'] ?? 0),
    );

    final subjekCard = _buildCardSection(
      title: 'Data Subjek Pajak (Wajib Pajak)',
      icon: LucideIcons.user,
      children: [
        _buildDetailRow('Nama Lengkap', (wp?['nama_lengkap'] ?? '-').toString()),
        _buildDetailRow('NIK', (wp?['nik'] ?? '-').toString()),
        _buildDetailRow('Nomor HP', (wp?['no_hp'] ?? '-').toString()),
        _buildDetailRow('Email', (wp?['email'] ?? '-').toString()),
        _buildDetailRow('Alamat WP', (wp?['alamat_lengkap'] ?? '-').toString()),
      ],
    );

    final lokasiCard = _buildCardSection(
      title: 'Lokasi & Letak Objek Pajak',
      icon: LucideIcons.mapPin,
      children: [
        _buildDetailRow('Alamat Objek', (d['alamat_objek'] ?? '-').toString()),
        _buildDetailRow(
          'Kecamatan',
          '${kec?['nama'] ?? '-'} (${kec?['kode'] ?? '-'})',
        ),
        _buildDetailRow(
          'Desa / Gampong',
          '${desa?['nama'] ?? '-'} (${desa?['kode'] ?? '-'})',
        ),
        _buildDetailRow(
          'RT / RW',
          'RT ${d['rt'] ?? '-'} / RW ${d['rw'] ?? '-'}',
        ),
        _buildDetailRow(
          'Koordinat GPS',
          '${d['latitude'] ?? '-'}, ${d['longitude'] ?? '-'}',
        ),
      ],
    );

    final tanahCard = _buildCardSection(
      title: 'Data Fisik & Penilaian Tanah',
      icon: LucideIcons.mountain,
      children: [
        _buildDetailRow(
          'Luas Tanah',
          '${_currencyFormat.format(luasTanah.toInt())} m²',
        ),
        _buildDetailRow(
          'Kelas Tanah',
          kt != null ? '${kt['kode']} (${kt['deskripsi'] ?? '-'})' : '-',
        ),
        _buildDetailRow(
          'NJOP per m²',
          'Rp ${_currencyFormat.format(njopTanahM2.toInt())}',
        ),
        const Divider(height: 18, color: _DetailObjekPalette.platinum),
        _buildDetailRow(
          'Total NJOP Tanah',
          'Rp ${_currencyFormat.format(njopTanahTotal.toInt())}',
          isBold: true,
          highlightColor: _DetailObjekPalette.goldDark,
        ),
      ],
    );

    final bangunanCard = _buildCardSection(
      title: 'Data Fisik & Penilaian Bangunan',
      icon: LucideIcons.building,
      children: [
        _buildDetailRow(
          'Luas Bangunan',
          '${_currencyFormat.format(luasBangunan.toInt())} m²',
        ),
        _buildDetailRow(
          'Jenis Bangunan',
          (d['jenis_bangunan'] ?? '-').toString().toUpperCase(),
        ),
        _buildDetailRow(
          'Kondisi Bangunan',
          (d['kondisi_bangunan'] ?? '-').toString().toUpperCase(),
        ),
        _buildDetailRow('Jumlah Lantai', '${d['jumlah_lantai'] ?? 1} Lantai'),
        _buildDetailRow(
          'Kelas Bangunan',
          kb != null ? '${kb['kode']} (${kb['deskripsi'] ?? '-'})' : '-',
        ),
        _buildDetailRow(
          'NJOP Bangunan / m²',
          'Rp ${_currencyFormat.format(njopBangunanM2.toInt())}',
        ),
        const Divider(height: 18, color: _DetailObjekPalette.platinum),
        _buildDetailRow(
          'Total NJOP Bangunan',
          'Rp ${_currencyFormat.format(njopBangunanTotal.toInt())}',
          isBold: true,
          highlightColor: _DetailObjekPalette.goldDark,
        ),
      ],
    );

    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(
        parent: BouncingScrollPhysics(),
      ),
      padding: EdgeInsets.fromLTRB(hPad, 4, hPad, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeroOverview(
            isCompact: isCompact,
            nopFormatted: nopFormatted,
            status: status,
            d: d,
            totalNjop: totalNjop,
            njopTanah: njopTanahTotal,
            njopBangunan: njopBangunanTotal,
          ),
          const SizedBox(height: 18),
          if (isDesktop)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: subjekCard),
                const SizedBox(width: 18),
                Expanded(child: lokasiCard),
              ],
            )
          else ...[
            subjekCard,
            const SizedBox(height: 16),
            lokasiCard,
          ],
          const SizedBox(height: 18),
          if (isDesktop)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: tanahCard),
                const SizedBox(width: 18),
                Expanded(child: bangunanCard),
              ],
            )
          else ...[
            tanahCard,
            const SizedBox(height: 16),
            bangunanCard,
          ],
          const SizedBox(height: 18),
          _buildTagihanSection(tagihanList, isCompact: isCompact),
          if (d['catatan'] != null &&
              d['catatan'].toString().trim().isNotEmpty) ...[
            const SizedBox(height: 18),
            _buildCardSection(
              title: 'Catatan & Keterangan Khusus',
              icon: LucideIcons.fileText,
              children: [
                Text(
                  d['catatan'].toString(),
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    color: _DetailObjekPalette.oxfordNavy,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildHeroOverview({
    required bool isCompact,
    required String nopFormatted,
    required String status,
    required Map<String, dynamic> d,
    required double totalNjop,
    required double njopTanah,
    required double njopBangunan,
  }) {
    Color statusFg;
    Color statusBg;
    String statusText;

    if (status == 'aktif') {
      statusFg = const Color(0xFF4ADE80);
      statusBg = const Color(0xFF4ADE80).withValues(alpha: 0.16);
      statusText = 'AKTIF TERDAFTAR';
    } else if (status == 'sengketa') {
      statusFg = const Color(0xFFF87171);
      statusBg = const Color(0xFFF87171).withValues(alpha: 0.16);
      statusText = 'DALAM SENGKETA';
    } else {
      statusFg = _DetailObjekPalette.textOnDarkMuted;
      statusBg = _DetailObjekPalette.textOnDark.withValues(alpha: 0.1);
      statusText = status.replaceAll('_', ' ').toUpperCase();
    }

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(isCompact ? 18 : 22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            _DetailObjekPalette.oxfordNavy,
            Color(0xFF0A1324),
            _DetailObjekPalette.deepBlack,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: _DetailObjekPalette.gold.withValues(alpha: 0.28),
        ),
        boxShadow: [
          BoxShadow(
            color: _DetailObjekPalette.deepBlack.withValues(alpha: 0.14),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: statusBg,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: statusFg.withValues(alpha: 0.45)),
                ),
                child: Text(
                  statusText,
                  style: GoogleFonts.inter(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: statusFg,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: _DetailObjekPalette.gold.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: _DetailObjekPalette.gold.withValues(alpha: 0.4),
                  ),
                ),
                child: Text(
                  'PBB-P2 Bener Meriah',
                  style: GoogleFonts.inter(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: _DetailObjekPalette.gold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Text(
                  nopFormatted,
                  style: GoogleFonts.inter(
                    fontSize: isCompact ? 17 : 22,
                    fontWeight: FontWeight.w800,
                    color: _DetailObjekPalette.textOnDark,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Salin NOP',
                onPressed: () => _copyNop(d['nop']?.toString() ?? ''),
                style: IconButton.styleFrom(
                  backgroundColor:
                      _DetailObjekPalette.textOnDark.withValues(alpha: 0.08),
                ),
                icon: const Icon(
                  LucideIcons.copy,
                  size: 16,
                  color: _DetailObjekPalette.gold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            (d['alamat_objek'] ?? 'Alamat tidak tersedia').toString(),
            style: GoogleFonts.inter(
              fontSize: 13,
              color: _DetailObjekPalette.textOnDarkMuted,
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              _buildHeroMetricPill(
                label: 'TOTAL NJOP OBJEK',
                value: 'Rp ${_currencyFormat.format(totalNjop.toInt())}',
                highlightGold: true,
              ),
              _buildHeroMetricPill(
                label: 'NJOP TANAH',
                value: 'Rp ${_currencyFormat.format(njopTanah.toInt())}',
              ),
              _buildHeroMetricPill(
                label: 'NJOP BANGUNAN',
                value: 'Rp ${_currencyFormat.format(njopBangunan.toInt())}',
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHeroMetricPill({
    required String label,
    required String value,
    bool highlightGold = false,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
      decoration: BoxDecoration(
        color: _DetailObjekPalette.textOnDark.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: highlightGold
              ? _DetailObjekPalette.gold.withValues(alpha: 0.5)
              : _DetailObjekPalette.textOnDark.withValues(alpha: 0.14),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 9.5,
              fontWeight: FontWeight.w700,
              color: _DetailObjekPalette.textOnDarkMuted,
              letterSpacing: 0.6,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            style: GoogleFonts.inter(
              fontSize: highlightGold ? 16 : 13.5,
              fontWeight: FontWeight.w800,
              color: highlightGold
                  ? _DetailObjekPalette.gold
                  : _DetailObjekPalette.textOnDark,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCardSection({
    required String title,
    required IconData icon,
    required List<Widget> children,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _DetailObjekPalette.cardSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _DetailObjekPalette.platinum),
        boxShadow: [
          BoxShadow(
            color: _DetailObjekPalette.deepBlack.withValues(alpha: 0.03),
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
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: _DetailObjekPalette.oxfordNavy,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: _DetailObjekPalette.gold, size: 18),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: GoogleFonts.inter(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: _DetailObjekPalette.deepBlack,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Divider(height: 1, color: _DetailObjekPalette.platinum),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }

  Widget _buildDetailRow(
    String label,
    String value, {
    bool isBold = false,
    Color? highlightColor,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 12.5,
              color: _DetailObjekPalette.textMuted,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: GoogleFonts.inter(
                fontSize: 12.5,
                fontWeight: isBold ? FontWeight.w800 : FontWeight.w600,
                color: highlightColor ?? _DetailObjekPalette.deepBlack,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTagihanSection(
    List<dynamic> tagihanList, {
    required bool isCompact,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _DetailObjekPalette.cardSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _DetailObjekPalette.platinum),
        boxShadow: [
          BoxShadow(
            color: _DetailObjekPalette.deepBlack.withValues(alpha: 0.03),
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
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: _DetailObjekPalette.oxfordNavy,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  LucideIcons.receipt,
                  color: _DetailObjekPalette.gold,
                  size: 18,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Riwayat Ketetapan & Status SPPT',
                      style: GoogleFonts.inter(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: _DetailObjekPalette.deepBlack,
                      ),
                    ),
                    Text(
                      '${tagihanList.length} tahun pajak tercatat',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        color: _DetailObjekPalette.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(height: 1, color: _DetailObjekPalette.platinum),
          const SizedBox(height: 16),
          if (tagihanList.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: _DetailObjekPalette.bgSoftWhite,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _DetailObjekPalette.platinum),
              ),
              alignment: Alignment.center,
              child: Text(
                'Belum ada data ketetapan SPPT pada objek pajak ini.',
                style: GoogleFonts.inter(
                  color: _DetailObjekPalette.textMuted,
                  fontSize: 13,
                ),
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: tagihanList.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, i) {
                final tagihan = tagihanList[i] as Map<String, dynamic>;
                final tahun = tagihan['tahun_pajak']?.toString() ?? '-';
                final pokok =
                    (num.tryParse(tagihan['pokok_pajak']?.toString() ?? '0') ??
                            0)
                        .toDouble();
                final denda =
                    (num.tryParse(tagihan['denda']?.toString() ?? '0') ?? 0)
                        .toDouble();
                final total = pokok + denda;
                final isLunas =
                    (tagihan['status'] ?? '').toString().toLowerCase() ==
                    'lunas';
                final jatuhTempo = tagihan['jatuh_tempo']?.toString() ?? '-';

                return Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: _DetailObjekPalette.bgSoftWhite,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: _DetailObjekPalette.platinum),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 9,
                        ),
                        decoration: BoxDecoration(
                          color: _DetailObjekPalette.oxfordNavy,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          tahun,
                          style: GoogleFonts.inter(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w800,
                            color: _DetailObjekPalette.gold,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Pokok: Rp ${_currencyFormat.format(pokok.toInt())}${denda > 0 ? " • Denda: Rp ${_currencyFormat.format(denda.toInt())}" : ""}',
                              style: GoogleFonts.inter(
                                fontSize: isCompact ? 12 : 13,
                                fontWeight: FontWeight.w600,
                                color: _DetailObjekPalette.deepBlack,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              'Jatuh Tempo: $jatuhTempo',
                              style: GoogleFonts.inter(
                                fontSize: 11.5,
                                color: _DetailObjekPalette.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            'Rp ${_currencyFormat.format(total.toInt())}',
                            style: GoogleFonts.inter(
                              fontSize: isCompact ? 13.5 : 14.5,
                              fontWeight: FontWeight.w800,
                              color: isLunas
                                  ? _DetailObjekPalette.success
                                  : _DetailObjekPalette.goldDark,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: isLunas
                                  ? _DetailObjekPalette.successSurface
                                  : _DetailObjekPalette.tileSoft,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: (isLunas
                                        ? _DetailObjekPalette.success
                                        : _DetailObjekPalette.goldDark)
                                    .withValues(alpha: 0.3),
                              ),
                            ),
                            child: Text(
                              isLunas ? 'LUNAS' : 'BELUM BAYAR',
                              style: GoogleFonts.inter(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w700,
                                color: isLunas
                                    ? _DetailObjekPalette.success
                                    : _DetailObjekPalette.goldDark,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}
