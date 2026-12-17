import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pbb_mobile/screens/admin_form_mutasi_pbb_screen.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

class _MutasiAdminPalette {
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
  static const Color info = Color(0xFF1D4ED8);
  static const Color infoSurface = Color(0xFFEFF6FF);
  static const Color warning = Color(0xFFB45309);
  static const Color warningSurface = Color(0xFFFEF3C7);
}

class AdminMutasiPbbScreen extends StatefulWidget {
  const AdminMutasiPbbScreen({super.key});

  @override
  State<AdminMutasiPbbScreen> createState() => _AdminMutasiPbbScreenState();
}

class _AdminMutasiPbbScreenState extends State<AdminMutasiPbbScreen> {
  final _supabase = Supabase.instance.client;
  final TextEditingController _searchController = TextEditingController();

  bool _isLoading = true;
  List<Map<String, dynamic>> _mutasiList = [];

  // 0: Semua, 1: Menunggu Verifikasi, 2: Sedang Diproses, 3: Selesai / Ditolak
  int _selectedFilterIndex = 0;

  @override
  void initState() {
    super.initState();
    _fetchMutasiData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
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
            color: _MutasiAdminPalette.textOnDark,
          ),
        ),
        backgroundColor: backgroundColor ?? _MutasiAdminPalette.oxfordNavy,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Future<void> _fetchMutasiData() async {
    setState(() => _isLoading = true);
    try {
      final res = await _supabase
          .from('pengajuan_mutasi')
          .select('''
            *,
            wajib_pajak:wajib_pajak_id(nama_lengkap, email, no_hp),
            objek_pajak:objek_pajak_id(nop, alamat_objek, wajib_pajak_id)
          ''')
          .order('created_at', ascending: false);

      if (mounted) {
        setState(() {
          _mutasiList = List<Map<String, dynamic>>.from(res);
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error fetching mutasi data: $e');
      if (mounted) {
        setState(() => _isLoading = false);
        _showSnack(
          'Gagal memuat data mutasi: $e',
          backgroundColor: _MutasiAdminPalette.danger,
        );
      }
    }
  }

  List<Map<String, dynamic>> get _filteredData {
    final query = _searchController.text.trim().toLowerCase();
    final cleanQuery = query.replaceAll(RegExp(r'[^0-9a-zA-Z]'), '');
    List<Map<String, dynamic>> list = _mutasiList;

    if (_selectedFilterIndex == 1) {
      list = list.where((e) => e['status'] == 'Menunggu Verifikasi').toList();
    } else if (_selectedFilterIndex == 2) {
      list = list.where((e) => e['status'] == 'Sedang Diproses').toList();
    } else if (_selectedFilterIndex == 3) {
      list = list
          .where((e) => e['status'] == 'Selesai' || e['status'] == 'Ditolak')
          .toList();
    }

    if (query.isNotEmpty) {
      list = list.where((e) {
        final noPengajuan = (e['nomor_pengajuan'] ?? '')
            .toString()
            .toLowerCase();
        final jenis = (e['jenis_mutasi'] ?? '').toString().toLowerCase();
        final pemohonBaru = (e['nama_pemohon_baru'] ?? '')
            .toString()
            .toLowerCase();
        final nikBaru = (e['nik_pemohon_baru'] ?? '').toString().toLowerCase();

        final wp = e['wajib_pajak'] as Map<String, dynamic>?;
        final namaLama = (wp?['nama_lengkap'] ?? '').toString().toLowerCase();

        final op = e['objek_pajak'] as Map<String, dynamic>?;
        final rawNop = (op?['nop'] ?? '').toString().toLowerCase();
        final extractedNop = _extractNop(e).toLowerCase();

        return noPengajuan.contains(query) ||
            jenis.contains(query) ||
            pemohonBaru.contains(query) ||
            nikBaru.contains(query) ||
            namaLama.contains(query) ||
            rawNop.contains(query) ||
            (cleanQuery.isNotEmpty && rawNop.contains(cleanQuery)) ||
            extractedNop.contains(query);
      }).toList();
    }

    return list;
  }

  // Summary Counters
  int get _countTotal => _mutasiList.length;
  int get _countMenunggu =>
      _mutasiList.where((m) => m['status'] == 'Menunggu Verifikasi').length;
  int get _countDiproses =>
      _mutasiList.where((m) => m['status'] == 'Sedang Diproses').length;
  int get _countSelesai =>
      _mutasiList.where((m) => m['status'] == 'Selesai').length;
  int get _countSelesaiDitolak => _mutasiList
      .where((m) => m['status'] == 'Selesai' || m['status'] == 'Ditolak')
      .length;

  String _formatNop(String? nop) {
    if (nop == null || nop.isEmpty) return '-';
    final clean = nop.replaceAll(RegExp(r'[^0-9]'), '');
    if (clean.length != 18) return nop;
    return '${clean.substring(0, 2)}.${clean.substring(2, 4)}.${clean.substring(4, 7)}.'
        '${clean.substring(7, 10)}.${clean.substring(10, 13)}-${clean.substring(13, 17)}.${clean.substring(17)}';
  }

  String _extractNop(Map<String, dynamic> data) {
    final op = data['objek_pajak'] as Map<String, dynamic>?;
    String nop = _formatNop(op?['nop']?.toString());
    final keterangan = (data['keterangan'] ?? '').toString();
    if (nop == '-' && keterangan.isNotEmpty) {
      final match = RegExp(r'NOP:\s*([0-9]+)').firstMatch(keterangan);
      if (match != null) {
        nop = _formatNop(match.group(1));
      }
    }
    return nop;
  }

  String _extractAlamatObjek(Map<String, dynamic> data) {
    final op = data['objek_pajak'] as Map<String, dynamic>?;
    String alamatObjek = op?['alamat_objek']?.toString() ?? '-';
    final keterangan = (data['keterangan'] ?? '').toString();
    if (alamatObjek == '-' && keterangan.isNotEmpty) {
      final match = RegExp(r'Letak Objek:\s*([^|]+)').firstMatch(keterangan);
      if (match != null) {
        alamatObjek = match.group(1)!.trim();
      }
    }
    return alamatObjek;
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

  Color _getStatusColor(String? status) {
    switch (status) {
      case 'Menunggu Verifikasi':
        return _MutasiAdminPalette.warning;
      case 'Sedang Diproses':
        return _MutasiAdminPalette.info;
      case 'Selesai':
        return _MutasiAdminPalette.success;
      case 'Ditolak':
        return _MutasiAdminPalette.danger;
      default:
        return _MutasiAdminPalette.textMuted;
    }
  }

  Color _getStatusBg(String? status) {
    switch (status) {
      case 'Menunggu Verifikasi':
        return _MutasiAdminPalette.warningSurface;
      case 'Sedang Diproses':
        return _MutasiAdminPalette.infoSurface;
      case 'Selesai':
        return _MutasiAdminPalette.successSurface;
      case 'Ditolak':
        return _MutasiAdminPalette.dangerSurface;
      default:
        return _MutasiAdminPalette.tileSoft;
    }
  }

  Future<void> _openWhatsApp(
    String phone,
    String name,
    String noPengajuan,
  ) async {
    String cleanPhone = phone.replaceAll(RegExp(r'[^0-9]'), '');
    if (cleanPhone.startsWith('0')) {
      cleanPhone = '62${cleanPhone.substring(1)}';
    } else if (!cleanPhone.startsWith('62')) {
      cleanPhone = '62$cleanPhone';
    }

    final message = Uri.encodeComponent(
      'Halo Bapak/Ibu $name,\n'
      'Kami dari Petugas Pelayanan PBB BPKPA Bener Meriah ingin mengonfirmasi berkas permohonan mutasi No *$noPengajuan*.',
    );
    final url = Uri.parse('https://wa.me/$cleanPhone?text=$message');

    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    } else {
      _showSnack('Tidak dapat membuka WhatsApp ke $cleanPhone');
    }
  }

  Future<void> _openFormMutasiLangsung() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AdminFormMutasiPbbScreen()),
    );
    if (result == true) {
      _fetchMutasiData();
    }
  }

  List<Map<String, dynamic>> _parseLampiran(dynamic rawLampiran) {
    if (rawLampiran == null) return [];
    if (rawLampiran is List) {
      return List<Map<String, dynamic>>.from(
        rawLampiran.whereType<Map>().map((e) => Map<String, dynamic>.from(e)),
      );
    }
    if (rawLampiran is String) {
      try {
        final dec = jsonDecode(rawLampiran);
        if (dec is List) {
          return List<Map<String, dynamic>>.from(
            dec.whereType<Map>().map((e) => Map<String, dynamic>.from(e)),
          );
        }
      } catch (_) {}
    }
    return [];
  }

  void _showDetailMutasiDialog(Map<String, dynamic> data) {
    final TextEditingController catatanCtrl = TextEditingController(
      text: data['catatan_petugas'] ?? '',
    );
    String currentStatus = data['status'] ?? 'Menunggu Verifikasi';
    bool isSaving = false;

    final noPengajuan = (data['nomor_pengajuan'] ?? '-').toString();
    final jenisMutasi = (data['jenis_mutasi'] ?? 'Balik Nama').toString();
    final keterangan = (data['keterangan'] ?? '-').toString();

    final wpLama = data['wajib_pajak'] as Map<String, dynamic>?;
    final namaLama = (wpLama?['nama_lengkap'] ?? '-').toString();

    final nop = _extractNop(data);
    final alamatObjek = _extractAlamatObjek(data);

    final namaBaru = (data['nama_pemohon_baru'] ?? '-').toString();
    final nikBaru = (data['nik_pemohon_baru'] ?? '-').toString();
    final noHpBaru = (data['no_hp_pemohon_baru'] ?? '-').toString();
    final alamatBaru = (data['alamat_pemohon_baru'] ?? '-').toString();
    final lampiranList = _parseLampiran(data['lampiran_dokumen']);

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogCtx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final isNarrowModal = MediaQuery.of(context).size.width < 640;

            return Dialog(
              backgroundColor: _MutasiAdminPalette.cardSurface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              clipBehavior: Clip.antiAlias,
              insetPadding: EdgeInsets.symmetric(
                horizontal: isNarrowModal ? 14 : 24,
                vertical: 20,
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 740, maxHeight: 780),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Dark Modal Header
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.fromLTRB(22, 18, 16, 18),
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            _MutasiAdminPalette.oxfordNavy,
                            Color(0xFF0A1324),
                            _MutasiAdminPalette.deepBlack,
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: _MutasiAdminPalette.oxfordNavy,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: _MutasiAdminPalette.gold.withValues(
                                  alpha: 0.65,
                                ),
                              ),
                            ),
                            child: const Icon(
                              LucideIcons.arrowLeftRight,
                              color: _MutasiAdminPalette.gold,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 6,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    Text(
                                      noPengajuan,
                                      style: GoogleFonts.inter(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700,
                                        color: _MutasiAdminPalette.gold,
                                      ),
                                    ),
                                    _buildStatusBadge(currentStatus),
                                  ],
                                ),
                                const SizedBox(height: 5),
                                Text(
                                  '$jenisMutasi • Masuk ${_formatDate(data['created_at'])}',
                                  style: GoogleFonts.inter(
                                    fontSize: 12,
                                    color: _MutasiAdminPalette.textOnDarkMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            onPressed: isSaving
                                ? null
                                : () => Navigator.pop(dialogCtx),
                            icon: const Icon(
                              LucideIcons.x,
                              size: 19,
                              color: _MutasiAdminPalette.textOnDarkMuted,
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Scrollable Body
                    Flexible(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(22),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Perbandingan Pemilik Lama vs Pemohon Baru
                            if (isNarrowModal) ...[
                              _buildPemilikLamaBox(
                                nop: nop,
                                namaLama: namaLama,
                                alamatObjek: alamatObjek,
                              ),
                              const SizedBox(height: 12),
                              _buildPemohonBaruBox(
                                namaBaru: namaBaru,
                                nikBaru: nikBaru,
                                noHpBaru: noHpBaru,
                                alamatBaru: alamatBaru,
                                noPengajuan: noPengajuan,
                              ),
                            ] else
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: _buildPemilikLamaBox(
                                      nop: nop,
                                      namaLama: namaLama,
                                      alamatObjek: alamatObjek,
                                    ),
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: _buildPemohonBaruBox(
                                      namaBaru: namaBaru,
                                      nikBaru: nikBaru,
                                      noHpBaru: noHpBaru,
                                      alamatBaru: alamatBaru,
                                      noPengajuan: noPengajuan,
                                    ),
                                  ),
                                ],
                              ),
                            const SizedBox(height: 16),

                            // Keterangan Pemohon
                            Text(
                              'Keterangan Permohonan',
                              style: GoogleFonts.inter(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: _MutasiAdminPalette.deepBlack,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(13),
                              decoration: BoxDecoration(
                                color: _MutasiAdminPalette.bgSoftWhite,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: _MutasiAdminPalette.platinum,
                                ),
                              ),
                              child: Text(
                                keterangan,
                                style: GoogleFonts.inter(
                                  fontSize: 12.5,
                                  color: _MutasiAdminPalette.oxfordNavy,
                                  height: 1.45,
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),

                            // Berkas Persyaratan Terlampir
                            Row(
                              children: [
                                const Icon(
                                  LucideIcons.paperclip,
                                  size: 15,
                                  color: _MutasiAdminPalette.oxfordNavy,
                                ),
                                const SizedBox(width: 7),
                                Text(
                                  'Dokumen Persyaratan Terlampir (${lampiranList.length})',
                                  style: GoogleFonts.inter(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: _MutasiAdminPalette.deepBlack,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            if (lampiranList.isEmpty)
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: _MutasiAdminPalette.bgSoftWhite,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: _MutasiAdminPalette.platinum,
                                  ),
                                ),
                                child: Text(
                                  'Tidak ada berkas fisik yang dilampirkan.',
                                  style: GoogleFonts.inter(
                                    fontSize: 12,
                                    color: _MutasiAdminPalette.textMuted,
                                    fontStyle: FontStyle.italic,
                                  ),
                                ),
                              )
                            else
                              ...lampiranList.map((doc) {
                                final label = (doc['label'] ??
                                        doc['jenis'] ??
                                        doc['nama'] ??
                                        'Dokumen')
                                    .toString();
                                final fileName = (doc['nama_file'] ??
                                        doc['nama'] ??
                                        doc['url'] ??
                                        'berkas')
                                    .toString();
                                final ext = (doc['ekstensi'] ?? '')
                                    .toString()
                                    .toLowerCase();
                                final base64 =
                                    (doc['data_base64'] ?? '').toString();
                                final hasData = base64.isNotEmpty;

                                final isImg = ext == 'png' ||
                                    ext == 'jpg' ||
                                    ext == 'jpeg' ||
                                    fileName.toLowerCase().endsWith('.png') ||
                                    fileName.toLowerCase().endsWith('.jpg') ||
                                    fileName.toLowerCase().endsWith('.jpeg');

                                return Container(
                                  margin: const EdgeInsets.only(bottom: 8),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    color: _MutasiAdminPalette.bgSoftWhite,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: _MutasiAdminPalette.platinum,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 36,
                                        height: 36,
                                        decoration: BoxDecoration(
                                          color: _MutasiAdminPalette.oxfordNavy,
                                          borderRadius:
                                              BorderRadius.circular(9),
                                        ),
                                        child: Icon(
                                          isImg
                                              ? LucideIcons.image
                                              : LucideIcons.fileText,
                                          size: 17,
                                          color: _MutasiAdminPalette.gold,
                                        ),
                                      ),
                                      const SizedBox(width: 11),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              label,
                                              style: GoogleFonts.inter(
                                                fontSize: 12.5,
                                                fontWeight: FontWeight.w600,
                                                color: _MutasiAdminPalette
                                                    .deepBlack,
                                              ),
                                            ),
                                            Text(
                                              fileName,
                                              style: GoogleFonts.inter(
                                                fontSize: 11,
                                                color: _MutasiAdminPalette
                                                    .textMuted,
                                              ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ],
                                        ),
                                      ),
                                      if (hasData)
                                        OutlinedButton.icon(
                                          onPressed: () {
                                            _showFilePreviewDialog(
                                              context,
                                              label,
                                              base64,
                                              fileName,
                                            );
                                          },
                                          icon: const Icon(
                                            LucideIcons.eye,
                                            size: 14,
                                          ),
                                          label: Text(
                                            'Lihat',
                                            style: GoogleFonts.inter(
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                          style: OutlinedButton.styleFrom(
                                            foregroundColor:
                                                _MutasiAdminPalette.oxfordNavy,
                                            backgroundColor:
                                                _MutasiAdminPalette.cardSurface,
                                            side: const BorderSide(
                                              color:
                                                  _MutasiAdminPalette.platinum,
                                            ),
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 10,
                                              vertical: 6,
                                            ),
                                            minimumSize: Size.zero,
                                            tapTargetSize: MaterialTapTargetSize
                                                .shrinkWrap,
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                            ),
                                          ),
                                        )
                                      else
                                        Text(
                                          'Tercatat',
                                          style: GoogleFonts.inter(
                                            fontSize: 11,
                                            color:
                                                _MutasiAdminPalette.textMuted,
                                            fontStyle: FontStyle.italic,
                                          ),
                                        ),
                                    ],
                                  ),
                                );
                              }),

                            const SizedBox(height: 18),
                            const Divider(
                              color: _MutasiAdminPalette.platinum,
                              height: 1,
                            ),
                            const SizedBox(height: 18),

                            // Status Selector
                            Text(
                              'Tindak Lanjut & Status Pengajuan',
                              style: GoogleFonts.inter(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: _MutasiAdminPalette.deepBlack,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                'Menunggu Verifikasi',
                                'Sedang Diproses',
                                'Selesai',
                                'Ditolak',
                              ].map((st) {
                                final isSelected = currentStatus == st;
                                return InkWell(
                                  onTap: () =>
                                      setModalState(() => currentStatus = st),
                                  borderRadius: BorderRadius.circular(999),
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 150),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 13,
                                      vertical: 8,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isSelected
                                          ? _MutasiAdminPalette.oxfordNavy
                                          : _MutasiAdminPalette.tileSoft,
                                      borderRadius: BorderRadius.circular(999),
                                      border: Border.all(
                                        color: isSelected
                                            ? _MutasiAdminPalette.gold
                                            : _MutasiAdminPalette.platinum,
                                      ),
                                    ),
                                    child: Text(
                                      st,
                                      style: GoogleFonts.inter(
                                        fontSize: 12,
                                        fontWeight: isSelected
                                            ? FontWeight.w700
                                            : FontWeight.w600,
                                        color: isSelected
                                            ? _MutasiAdminPalette.gold
                                            : _MutasiAdminPalette.oxfordNavy,
                                      ),
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                            const SizedBox(height: 14),

                            // Quick Template Catatan
                            Text(
                              'Template Catatan Petugas',
                              style: GoogleFonts.inter(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: _MutasiAdminPalette.textMuted,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                _buildTemplateChip(
                                  'Berkas Lengkap & Disetujui',
                                  () {
                                    setModalState(() {
                                      catatanCtrl.text =
                                          'Berkas fisik AJB, Sertifikat, dan KTP pemohon telah diverifikasi sah. Balik nama disetujui.';
                                      currentStatus = 'Selesai';
                                    });
                                  },
                                ),
                                _buildTemplateChip(
                                  'Proses Verifikasi Lapangan',
                                  () {
                                    setModalState(() {
                                      catatanCtrl.text =
                                          'Permohonan sedang dalam peninjauan fisik lapangan oleh petugas juru ukur BPKPA.';
                                      currentStatus = 'Sedang Diproses';
                                    });
                                  },
                                ),
                                _buildTemplateChip(
                                  'Mohon Lampirkan Bukti Lunas PBB',
                                  () {
                                    setModalState(() {
                                      catatanCtrl.text =
                                          'Terdapat tunggakan PBB tahun lalu. Mohon lunasi tagihan terlebih dahulu sebelum balik nama diproses.';
                                      currentStatus = 'Menunggu Verifikasi';
                                    });
                                  },
                                ),
                                _buildTemplateChip(
                                  'Berkas Ditolak - Data Tidak Cocok',
                                  () {
                                    setModalState(() {
                                      catatanCtrl.text =
                                          'Luas tanah pada AJB berbeda signifikan dengan SPPT induk. Permohonan ditolak untuk perbaikan berkas.';
                                      currentStatus = 'Ditolak';
                                    });
                                  },
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),

                            // Catatan Petugas Text Field
                            TextField(
                              controller: catatanCtrl,
                              maxLines: 3,
                              style: GoogleFonts.inter(
                                fontSize: 13,
                                color: _MutasiAdminPalette.deepBlack,
                              ),
                              decoration: InputDecoration(
                                hintText:
                                    'Tuliskan catatan verifikasi berkas atau instruksi untuk wajib pajak...',
                                hintStyle: GoogleFonts.inter(
                                  fontSize: 12.5,
                                  color: _MutasiAdminPalette.textMuted,
                                ),
                                filled: true,
                                fillColor: _MutasiAdminPalette.tileSoft,
                                contentPadding: const EdgeInsets.all(13),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: const BorderSide(
                                    color: _MutasiAdminPalette.platinum,
                                  ),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: const BorderSide(
                                    color: _MutasiAdminPalette.platinum,
                                  ),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: const BorderSide(
                                    color: _MutasiAdminPalette.oxfordNavy,
                                    width: 1.5,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Footer Actions
                    Container(
                      padding: const EdgeInsets.fromLTRB(22, 14, 22, 16),
                      decoration: const BoxDecoration(
                        color: _MutasiAdminPalette.bgSoftWhite,
                        border: Border(
                          top: BorderSide(color: _MutasiAdminPalette.platinum),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          OutlinedButton(
                            onPressed: isSaving
                                ? null
                                : () => Navigator.pop(dialogCtx),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: _MutasiAdminPalette.oxfordNavy,
                              backgroundColor: _MutasiAdminPalette.cardSurface,
                              side: const BorderSide(
                                color: _MutasiAdminPalette.platinum,
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 18,
                                vertical: 13,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: Text(
                              'Batal',
                              style: GoogleFonts.inter(
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          ElevatedButton.icon(
                            onPressed: isSaving
                                ? null
                                : () async {
                                    setModalState(() => isSaving = true);
                                    final nav = Navigator.of(dialogCtx);
                                    try {
                                      if (currentStatus == 'Selesai') {
                                        final objekId = data['objek_pajak_id'];
                                        final namaBaruClean =
                                            (data['nama_pemohon_baru'] ?? '')
                                                .toString()
                                                .trim();
                                        final nikBaruClean =
                                            (data['nik_pemohon_baru'] ?? '')
                                                .toString()
                                                .trim();
                                        final noHpBaruClean =
                                            (data['no_hp_pemohon_baru'] ?? '')
                                                .toString()
                                                .trim();
                                        final alamatBaruClean =
                                            (data['alamat_pemohon_baru'] ?? '')
                                                .toString()
                                                .trim();
                                        final jenisLower =
                                            (data['jenis_mutasi'] ?? '')
                                                .toString()
                                                .toLowerCase();

                                        if (objekId != null &&
                                            namaBaruClean.isNotEmpty &&
                                            jenisLower.contains('balik nama')) {
                                          String? newWpId;
                                          if (nikBaruClean.isNotEmpty) {
                                            final u = await _supabase
                                                .from('users')
                                                .select('id')
                                                .eq('nik', nikBaruClean)
                                                .maybeSingle();
                                            if (u != null) {
                                              newWpId = u['id']?.toString();
                                            }
                                          }
                                          if (newWpId == null) {
                                            try {
                                              final fakeEmail = nikBaruClean
                                                      .isNotEmpty
                                                  ? '$nikBaruClean@wp.bener-meriah.go.id'
                                                  : 'user_${DateTime.now().millisecondsSinceEpoch}@wp.bener-meriah.go.id';
                                              final inserted = await _supabase
                                                  .from('users')
                                                  .insert({
                                                    'nama_lengkap':
                                                        namaBaruClean,
                                                    'nik': nikBaruClean
                                                            .isNotEmpty
                                                        ? nikBaruClean
                                                        : '1117000000000000',
                                                    'no_hp': noHpBaruClean
                                                            .isNotEmpty
                                                        ? noHpBaruClean
                                                        : '-',
                                                    'alamat_lengkap':
                                                        alamatBaruClean
                                                                .isNotEmpty
                                                            ? alamatBaruClean
                                                            : 'Kabupaten Bener Meriah',
                                                    'email': fakeEmail,
                                                    'role': 'user',
                                                  })
                                                  .select('id')
                                                  .single();
                                              newWpId =
                                                  inserted['id']?.toString();
                                            } catch (errU) {
                                              debugPrint(
                                                'Create new user for mutasi warning: $errU',
                                              );
                                            }
                                          }

                                          if (newWpId != null) {
                                            await _supabase
                                                .from('objek_pajak')
                                                .update({
                                                  'wajib_pajak_id': newWpId,
                                                  'updated_at': DateTime.now()
                                                      .toIso8601String(),
                                                })
                                                .eq('id', objekId);
                                          }
                                        }
                                      }

                                      await _supabase
                                          .from('pengajuan_mutasi')
                                          .update({
                                            'status': currentStatus,
                                            'catatan_petugas':
                                                catatanCtrl.text.trim(),
                                            'updated_at': DateTime.now()
                                                .toIso8601String(),
                                          })
                                          .eq('id', data['id']);

                                      nav.pop();
                                      _showSnack(
                                        'Status verifikasi mutasi berhasil diperbarui.',
                                        backgroundColor:
                                            _MutasiAdminPalette.success,
                                      );
                                      _fetchMutasiData();
                                    } catch (e) {
                                      setModalState(() => isSaving = false);
                                      _showSnack(
                                        'Gagal menyimpan: $e',
                                        backgroundColor:
                                            _MutasiAdminPalette.danger,
                                      );
                                    }
                                  },
                            icon: isSaving
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: _MutasiAdminPalette.deepBlack,
                                    ),
                                  )
                                : const Icon(LucideIcons.check, size: 17),
                            label: Text(
                              isSaving ? 'Menyimpan...' : 'Simpan Verifikasi',
                              style: GoogleFonts.inter(
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _MutasiAdminPalette.gold,
                              foregroundColor: _MutasiAdminPalette.deepBlack,
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 13,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    ).whenComplete(() {
      Future<void>.delayed(
        const Duration(milliseconds: 500),
        catatanCtrl.dispose,
      );
    });
  }

  Widget _buildPemilikLamaBox({
    required String nop,
    required String namaLama,
    required String alamatObjek,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: _MutasiAdminPalette.bgSoftWhite,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _MutasiAdminPalette.platinum),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'DATA OBJEK & PEMILIK LAMA',
            style: GoogleFonts.inter(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: _MutasiAdminPalette.textMuted,
              letterSpacing: 0.6,
            ),
          ),
          const SizedBox(height: 12),
          _buildMiniInfo('NOP Objek Pajak', nop, bold: true),
          const SizedBox(height: 8),
          _buildMiniInfo('Nama Pemilik Tercatat', namaLama, bold: true),
          const SizedBox(height: 8),
          _buildMiniInfo('Alamat Objek', alamatObjek),
        ],
      ),
    );
  }

  Widget _buildPemohonBaruBox({
    required String namaBaru,
    required String nikBaru,
    required String noHpBaru,
    required String alamatBaru,
    required String noPengajuan,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: _MutasiAdminPalette.oxfordNavy.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: _MutasiAdminPalette.oxfordNavy.withValues(alpha: 0.2),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'PEMOHON BARU (MUTASI)',
                  style: GoogleFonts.inter(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: _MutasiAdminPalette.oxfordNavy,
                    letterSpacing: 0.6,
                  ),
                ),
              ),
              if (noHpBaru != '-' && noHpBaru.isNotEmpty)
                InkWell(
                  onTap: () => _openWhatsApp(noHpBaru, namaBaru, noPengajuan),
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: _MutasiAdminPalette.successSurface,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: _MutasiAdminPalette.success.withValues(
                          alpha: 0.3,
                        ),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          LucideIcons.messageSquare,
                          size: 13,
                          color: _MutasiAdminPalette.success,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'WA',
                          style: GoogleFonts.inter(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: _MutasiAdminPalette.success,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          _buildMiniInfo(
            'Nama Pemohon Baru',
            namaBaru,
            bold: true,
            valueColor: _MutasiAdminPalette.oxfordNavy,
          ),
          const SizedBox(height: 8),
          _buildMiniInfo('NIK Pemohon Baru', nikBaru, bold: true),
          const SizedBox(height: 8),
          _buildMiniInfo('Kontak / No. HP', noHpBaru),
          if (alamatBaru != '-' && alamatBaru.isNotEmpty) ...[
            const SizedBox(height: 8),
            _buildMiniInfo('Alamat Pemohon', alamatBaru),
          ],
        ],
      ),
    );
  }

  Widget _buildMiniInfo(
    String label,
    String value, {
    bool bold = false,
    Color? valueColor,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 10.5,
            color: _MutasiAdminPalette.textMuted,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: GoogleFonts.inter(
            fontSize: 12.5,
            fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
            color: valueColor ?? _MutasiAdminPalette.deepBlack,
          ),
        ),
      ],
    );
  }

  Widget _buildTemplateChip(String label, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: _MutasiAdminPalette.bgSoftWhite,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: _MutasiAdminPalette.platinum),
        ),
        child: Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: _MutasiAdminPalette.oxfordNavy,
          ),
        ),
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
        backgroundColor: _MutasiAdminPalette.cardSurface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        clipBehavior: Clip.antiAlias,
        child: Container(
          constraints: const BoxConstraints(maxWidth: 600, maxHeight: 650),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.fromLTRB(20, 16, 12, 16),
                color: _MutasiAdminPalette.oxfordNavy,
                child: Row(
                  children: [
                    Icon(
                      isImage ? LucideIcons.image : LucideIcons.fileText,
                      color: _MutasiAdminPalette.gold,
                      size: 20,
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
                              color: _MutasiAdminPalette.textOnDark,
                            ),
                          ),
                          if (fileName != null && fileName.isNotEmpty)
                            Text(
                              fileName,
                              style: GoogleFonts.inter(
                                fontSize: 11.5,
                                color: _MutasiAdminPalette.textOnDarkMuted,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(
                        LucideIcons.x,
                        size: 18,
                        color: _MutasiAdminPalette.textOnDarkMuted,
                      ),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Center(
                    child: isImage && imageBytes != null
                        ? InteractiveViewer(
                            panEnabled: true,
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
                            padding: const EdgeInsets.all(24),
                            decoration: BoxDecoration(
                              color: _MutasiAdminPalette.bgSoftWhite,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: _MutasiAdminPalette.platinum,
                              ),
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Container(
                                  width: 60,
                                  height: 60,
                                  decoration: BoxDecoration(
                                    color: _MutasiAdminPalette.oxfordNavy,
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: const Icon(
                                    LucideIcons.fileText,
                                    size: 28,
                                    color: _MutasiAdminPalette.gold,
                                  ),
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  fileName ?? 'Dokumen Terlampir',
                                  style: GoogleFonts.inter(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 14.5,
                                    color: _MutasiAdminPalette.deepBlack,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Berkas dokumen telah tersimpan sah di pangkalan data BPKPAD Bener Meriah.',
                                  style: GoogleFonts.inter(
                                    fontSize: 12.5,
                                    color: _MutasiAdminPalette.textMuted,
                                  ),
                                  textAlign: TextAlign.center,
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
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredData;

    return Scaffold(
      backgroundColor: _MutasiAdminPalette.bgSoftWhite,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final isDesktop = width >= 960;
            final isCompact = width < 600;
            final hPad = isDesktop ? 28.0 : (isCompact ? 16.0 : 22.0);

            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1180),
                child: Column(
                  children: [
                    _buildTopBar(hPad: hPad, isCompact: isCompact),
                    Expanded(
                      child: RefreshIndicator(
                        color: _MutasiAdminPalette.oxfordNavy,
                        backgroundColor: _MutasiAdminPalette.cardSurface,
                        onRefresh: _fetchMutasiData,
                        child: SingleChildScrollView(
                          physics: const AlwaysScrollableScrollPhysics(
                            parent: BouncingScrollPhysics(),
                          ),
                          padding: EdgeInsets.fromLTRB(hPad, 4, hPad, 32),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildHeroSummary(isCompact: isCompact),
                              const SizedBox(height: 18),
                              _buildSearchAndFilterCard(isCompact: isCompact),
                              const SizedBox(height: 18),
                              _buildDataSection(
                                list: filtered,
                                isDesktop: isDesktop,
                                isCompact: isCompact,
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
                color: _MutasiAdminPalette.cardSurface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _MutasiAdminPalette.platinum),
              ),
              child: const Icon(
                LucideIcons.arrowLeft,
                size: 18,
                color: _MutasiAdminPalette.oxfordNavy,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Layanan Mutasi PBB',
                  style: GoogleFonts.inter(
                    fontSize: isCompact ? 16 : 18,
                    fontWeight: FontWeight.w700,
                    color: _MutasiAdminPalette.deepBlack,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  'Verifikasi balik nama & koreksi data BPKPAD Bener Meriah',
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    color: _MutasiAdminPalette.textMuted,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Tooltip(
            message: 'Muat Ulang',
            child: InkWell(
              onTap: _fetchMutasiData,
              borderRadius: BorderRadius.circular(12),
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: _MutasiAdminPalette.cardSurface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: _MutasiAdminPalette.platinum),
                ),
                child: const Icon(
                  LucideIcons.refreshCw,
                  size: 17,
                  color: _MutasiAdminPalette.oxfordNavy,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          ElevatedButton.icon(
            onPressed: _openFormMutasiLangsung,
            icon: const Icon(LucideIcons.plus, size: 17),
            label: Text(
              isCompact ? 'Mutasi Baru' : 'Mutasi Langsung',
              style: GoogleFonts.inter(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: _MutasiAdminPalette.gold,
              foregroundColor: _MutasiAdminPalette.deepBlack,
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
      ),
    );
  }

  Widget _buildHeroSummary({required bool isCompact}) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(isCompact ? 18 : 22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            _MutasiAdminPalette.oxfordNavy,
            Color(0xFF0A1324),
            _MutasiAdminPalette.deepBlack,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: _MutasiAdminPalette.gold.withValues(alpha: 0.28),
        ),
        boxShadow: [
          BoxShadow(
            color: _MutasiAdminPalette.deepBlack.withValues(alpha: 0.14),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: _MutasiAdminPalette.oxfordNavy,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: _MutasiAdminPalette.gold.withValues(alpha: 0.65),
                  ),
                ),
                child: const Icon(
                  LucideIcons.arrowLeftRight,
                  color: _MutasiAdminPalette.gold,
                  size: 22,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'ANTRIAN VERIFIKASI MUTASI & BALIK NAMA',
                      style: GoogleFonts.inter(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: _MutasiAdminPalette.textOnDarkMuted,
                        letterSpacing: 0.8,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _isLoading
                          ? 'Memuat berkas...'
                          : '$_countMenunggu Berkas Menunggu Verifikasi',
                      style: GoogleFonts.inter(
                        fontSize: isCompact ? 18 : 24,
                        fontWeight: FontWeight.w800,
                        color: _MutasiAdminPalette.gold,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _isLoading
                          ? 'Menyinkronkan data permohonan mutasi SISMIOP...'
                          : 'Total $_countTotal permohonan tercatat • $_countDiproses diproses • $_countSelesai disahkan',
                      style: GoogleFonts.inter(
                        fontSize: 12.5,
                        color: _MutasiAdminPalette.textOnDarkMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              _buildHeroStatPill(
                index: 0,
                icon: LucideIcons.folder,
                label: 'Semua',
                value: _isLoading ? '...' : '$_countTotal',
              ),
              _buildHeroStatPill(
                index: 1,
                icon: LucideIcons.clock,
                label: 'Menunggu',
                value: _isLoading ? '...' : '$_countMenunggu',
                accentColor: _MutasiAdminPalette.gold,
              ),
              _buildHeroStatPill(
                index: 2,
                icon: LucideIcons.clipboardList,
                label: 'Diproses',
                value: _isLoading ? '...' : '$_countDiproses',
                accentColor: const Color(0xFF60A5FA),
              ),
              _buildHeroStatPill(
                index: 3,
                icon: LucideIcons.checkCircle2,
                label: 'Selesai / Ditolak',
                value: _isLoading ? '...' : '$_countSelesaiDitolak',
                accentColor: const Color(0xFF4ADE80),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHeroStatPill({
    required int index,
    required IconData icon,
    required String label,
    required String value,
    Color? accentColor,
  }) {
    final isSelected = _selectedFilterIndex == index;
    final iconColor = accentColor ?? _MutasiAdminPalette.gold;

    return InkWell(
      onTap: () => setState(() => _selectedFilterIndex = index),
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected
              ? _MutasiAdminPalette.gold.withValues(alpha: 0.16)
              : _MutasiAdminPalette.textOnDark.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected
                ? _MutasiAdminPalette.gold
                : _MutasiAdminPalette.textOnDark.withValues(alpha: 0.14),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: iconColor),
            const SizedBox(width: 8),
            Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: _MutasiAdminPalette.textOnDarkMuted,
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: isSelected
                    ? _MutasiAdminPalette.gold
                    : _MutasiAdminPalette.textOnDark.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                value,
                style: GoogleFonts.inter(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: isSelected
                      ? _MutasiAdminPalette.deepBlack
                      : _MutasiAdminPalette.textOnDark,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchAndFilterCard({required bool isCompact}) {
    final searchField = TextField(
      controller: _searchController,
      onChanged: (_) => setState(() {}),
      style: GoogleFonts.inter(
        fontSize: 13.5,
        color: _MutasiAdminPalette.deepBlack,
      ),
      decoration: InputDecoration(
        hintText: 'Cari No Pengajuan, NOP, Nama Pemilik Lama / Pemohon Baru...',
        hintStyle: GoogleFonts.inter(
          fontSize: 13,
          color: _MutasiAdminPalette.textMuted,
        ),
        prefixIcon: const Icon(
          LucideIcons.search,
          color: _MutasiAdminPalette.oxfordNavy,
          size: 18,
        ),
        suffixIcon: _searchController.text.isNotEmpty
            ? IconButton(
                icon: const Icon(
                  LucideIcons.x,
                  size: 18,
                  color: _MutasiAdminPalette.textMuted,
                ),
                onPressed: () {
                  _searchController.clear();
                  setState(() {});
                },
              )
            : null,
        filled: true,
        fillColor: _MutasiAdminPalette.tileSoft,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 13,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: _MutasiAdminPalette.platinum),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: _MutasiAdminPalette.platinum),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(
            color: _MutasiAdminPalette.oxfordNavy,
            width: 1.5,
          ),
        ),
      ),
    );

    final filterPills = SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _buildFilterPill(0, 'Semua'),
          const SizedBox(width: 8),
          _buildFilterPill(1, 'Menunggu'),
          const SizedBox(width: 8),
          _buildFilterPill(2, 'Diproses'),
          const SizedBox(width: 8),
          _buildFilterPill(3, 'Selesai / Ditolak'),
        ],
      ),
    );

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _MutasiAdminPalette.cardSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _MutasiAdminPalette.platinum),
        boxShadow: [
          BoxShadow(
            color: _MutasiAdminPalette.deepBlack.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: isCompact
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                searchField,
                const SizedBox(height: 12),
                filterPills,
              ],
            )
          : Row(
              children: [
                Expanded(child: searchField),
                const SizedBox(width: 14),
                filterPills,
              ],
            ),
    );
  }

  Widget _buildFilterPill(int index, String label) {
    final isSelected = _selectedFilterIndex == index;
    return InkWell(
      onTap: () => setState(() => _selectedFilterIndex = index),
      borderRadius: BorderRadius.circular(999),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected
              ? _MutasiAdminPalette.oxfordNavy
              : _MutasiAdminPalette.tileSoft,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: isSelected
                ? _MutasiAdminPalette.gold.withValues(alpha: 0.7)
                : _MutasiAdminPalette.platinum,
          ),
        ),
        child: Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 12.5,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
            color: isSelected
                ? _MutasiAdminPalette.gold
                : _MutasiAdminPalette.oxfordNavy,
          ),
        ),
      ),
    );
  }

  Widget _buildDataSection({
    required List<Map<String, dynamic>> list,
    required bool isDesktop,
    required bool isCompact,
  }) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: _MutasiAdminPalette.cardSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _MutasiAdminPalette.platinum),
        boxShadow: [
          BoxShadow(
            color: _MutasiAdminPalette.deepBlack.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: _MutasiAdminPalette.oxfordNavy,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    LucideIcons.fileCheck2,
                    size: 17,
                    color: _MutasiAdminPalette.gold,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Daftar Permohonan Mutasi',
                        style: GoogleFonts.inter(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: _MutasiAdminPalette.deepBlack,
                        ),
                      ),
                      Text(
                        '${list.length} dari $_countTotal berkas ditampilkan',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          color: _MutasiAdminPalette.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: _MutasiAdminPalette.platinum),
          if (_isLoading)
            const Padding(
              padding: EdgeInsets.all(52),
              child: Center(
                child: CircularProgressIndicator(
                  color: _MutasiAdminPalette.oxfordNavy,
                ),
              ),
            )
          else if (list.isEmpty)
            Padding(
              padding: const EdgeInsets.all(48),
              child: Center(
                child: Column(
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: _MutasiAdminPalette.oxfordNavy,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Icon(
                        LucideIcons.inbox,
                        size: 26,
                        color: _MutasiAdminPalette.gold,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Tidak ada permohonan mutasi yang cocok',
                      style: GoogleFonts.inter(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: _MutasiAdminPalette.deepBlack,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Ubah filter status atau kata kunci pencarian untuk melihat berkas lainnya.',
                      style: GoogleFonts.inter(
                        fontSize: 12.5,
                        color: _MutasiAdminPalette.textMuted,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            )
          else if (isDesktop)
            _buildDesktopList(list)
          else
            _buildMobileCardList(list, isCompact: isCompact),
        ],
      ),
    );
  }

  Widget _buildDesktopList(List<Map<String, dynamic>> list) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          color: _MutasiAdminPalette.bgSoftWhite,
          child: Row(
            children: [
              Expanded(flex: 20, child: _tableHeader('NO PENGAJUAN & WAKTU')),
              Expanded(flex: 22, child: _tableHeader('NOP OBJEK PAJAK')),
              Expanded(flex: 26, child: _tableHeader('PEMILIK LAMA → BARU')),
              Expanded(flex: 14, child: _tableHeader('JENIS MUTASI')),
              Expanded(flex: 14, child: _tableHeader('STATUS')),
              const SizedBox(width: 112),
            ],
          ),
        ),
        const Divider(height: 1, color: _MutasiAdminPalette.platinum),
        ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: list.length,
          separatorBuilder: (_, _) =>
              const Divider(height: 1, color: _MutasiAdminPalette.platinum),
          itemBuilder: (context, index) => _buildDesktopRow(list[index]),
        ),
      ],
    );
  }

  Widget _tableHeader(String text) {
    return Text(
      text,
      style: GoogleFonts.inter(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        color: _MutasiAdminPalette.textMuted,
        letterSpacing: 0.5,
      ),
    );
  }

  Widget _buildDesktopRow(Map<String, dynamic> data) {
    final noPengajuan = (data['nomor_pengajuan'] ?? '-').toString();
    final jenis = (data['jenis_mutasi'] ?? '-').toString();
    final status = (data['status'] ?? 'Menunggu Verifikasi').toString();
    final wpLama = data['wajib_pajak'] as Map<String, dynamic>?;
    final namaLama = (wpLama?['nama_lengkap'] ?? '-').toString();
    final nop = _extractNop(data);
    final namaBaru = (data['nama_pemohon_baru'] ?? '-').toString();
    final needsAction =
        status == 'Menunggu Verifikasi' || status == 'Sedang Diproses';

    return InkWell(
      onTap: () => _showDetailMutasiDialog(data),
      hoverColor: _MutasiAdminPalette.bgSoftWhite,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        child: Row(
          children: [
            Expanded(
              flex: 20,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    noPengajuan,
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: _MutasiAdminPalette.oxfordNavy,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _formatDate(data['created_at']),
                    style: GoogleFonts.inter(
                      fontSize: 11.5,
                      color: _MutasiAdminPalette.textMuted,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 22,
              child: Text(
                nop,
                style: GoogleFonts.inter(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: _MutasiAdminPalette.deepBlack,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 26,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$namaLama (Lama)',
                    style: GoogleFonts.inter(
                      fontSize: 11.5,
                      color: _MutasiAdminPalette.textMuted,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      const Icon(
                        LucideIcons.arrowRight,
                        size: 13,
                        color: _MutasiAdminPalette.goldDark,
                      ),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          namaBaru,
                          style: GoogleFonts.inter(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: _MutasiAdminPalette.deepBlack,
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
            const SizedBox(width: 10),
            Expanded(
              flex: 14,
              child: Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: _MutasiAdminPalette.tileSoft,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: _MutasiAdminPalette.platinum),
                  ),
                  child: Text(
                    jenis,
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: _MutasiAdminPalette.oxfordNavy,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 14,
              child: Align(
                alignment: Alignment.centerLeft,
                child: _buildStatusBadge(status),
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              width: 112,
              child: needsAction
                  ? ElevatedButton.icon(
                      onPressed: () => _showDetailMutasiDialog(data),
                      icon: const Icon(LucideIcons.shieldCheck, size: 14),
                      label: Text(
                        'Verifikasi',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _MutasiAdminPalette.gold,
                        foregroundColor: _MutasiAdminPalette.deepBlack,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 9,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    )
                  : OutlinedButton.icon(
                      onPressed: () => _showDetailMutasiDialog(data),
                      icon: const Icon(LucideIcons.eye, size: 14),
                      label: Text(
                        'Detail',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: _MutasiAdminPalette.oxfordNavy,
                        backgroundColor: _MutasiAdminPalette.bgSoftWhite,
                        side: const BorderSide(
                          color: _MutasiAdminPalette.platinum,
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 9,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMobileCardList(
    List<Map<String, dynamic>> list, {
    required bool isCompact,
  }) {
    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.all(isCompact ? 14 : 18),
      itemCount: list.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) => _buildMobileCard(list[index]),
    );
  }

  Widget _buildMobileCard(Map<String, dynamic> data) {
    final noPengajuan = (data['nomor_pengajuan'] ?? '-').toString();
    final jenis = (data['jenis_mutasi'] ?? '-').toString();
    final status = (data['status'] ?? 'Menunggu Verifikasi').toString();
    final wpLama = data['wajib_pajak'] as Map<String, dynamic>?;
    final namaLama = (wpLama?['nama_lengkap'] ?? '-').toString();
    final nop = _extractNop(data);
    final namaBaru = (data['nama_pemohon_baru'] ?? '-').toString();
    final needsAction =
        status == 'Menunggu Verifikasi' || status == 'Sedang Diproses';

    return InkWell(
      onTap: () => _showDetailMutasiDialog(data),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: _MutasiAdminPalette.bgSoftWhite,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _MutasiAdminPalette.platinum),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: _MutasiAdminPalette.oxfordNavy,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    LucideIcons.arrowLeftRight,
                    size: 17,
                    color: _MutasiAdminPalette.gold,
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        noPengajuan,
                        style: GoogleFonts.inter(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: _MutasiAdminPalette.deepBlack,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '$jenis • ${_formatDate(data['created_at'])}',
                        style: GoogleFonts.inter(
                          fontSize: 11.5,
                          color: _MutasiAdminPalette.textMuted,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                _buildStatusBadge(status),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(
                color: _MutasiAdminPalette.cardSurface,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: _MutasiAdminPalette.platinum),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'NOP: $nop',
                    style: GoogleFonts.inter(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: _MutasiAdminPalette.oxfordNavy,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          namaLama,
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            color: _MutasiAdminPalette.textMuted,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 6),
                        child: Icon(
                          LucideIcons.arrowRight,
                          size: 13,
                          color: _MutasiAdminPalette.goldDark,
                        ),
                      ),
                      Flexible(
                        child: Text(
                          namaBaru,
                          style: GoogleFonts.inter(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: _MutasiAdminPalette.deepBlack,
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
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                if (needsAction)
                  ElevatedButton.icon(
                    onPressed: () => _showDetailMutasiDialog(data),
                    icon: const Icon(LucideIcons.shieldCheck, size: 14),
                    label: Text(
                      'Proses Verifikasi',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _MutasiAdminPalette.gold,
                      foregroundColor: _MutasiAdminPalette.deepBlack,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 9,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  )
                else
                  OutlinedButton.icon(
                    onPressed: () => _showDetailMutasiDialog(data),
                    icon: const Icon(LucideIcons.eye, size: 14),
                    label: Text(
                      'Lihat Detail',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: _MutasiAdminPalette.oxfordNavy,
                      backgroundColor: _MutasiAdminPalette.cardSurface,
                      side: const BorderSide(
                        color: _MutasiAdminPalette.platinum,
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 9,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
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

  Widget _buildStatusBadge(String status) {
    final fg = _getStatusColor(status);
    final bg = _getStatusBg(status);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: fg.withValues(alpha: 0.3)),
      ),
      child: Text(
        status.toUpperCase(),
        style: GoogleFonts.inter(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: fg,
          letterSpacing: 0.3,
        ),
      ),
    );
  }
}
