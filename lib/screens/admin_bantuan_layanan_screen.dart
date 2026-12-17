import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pbb_mobile/services/info_edukasi_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

class _HelpdeskPalette {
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
  static const Color warning = Color(0xFFB45309);
  static const Color warningSurface = Color(0xFFFEF3C7);
}

class AdminBantuanLayananScreen extends StatefulWidget {
  final int initialTab;
  const AdminBantuanLayananScreen({super.key, this.initialTab = 0});

  @override
  State<AdminBantuanLayananScreen> createState() =>
      _AdminBantuanLayananScreenState();
}

class _AdminBantuanLayananScreenState extends State<AdminBantuanLayananScreen> {
  final _supabase = Supabase.instance.client;
  late int _activeTab;

  // Search & Filter
  final TextEditingController _searchController = TextEditingController();
  String _selectedStatusFilter = 'Semua';

  // State data
  bool _isLoading = true;
  List<Map<String, dynamic>> _tickets = [];

  // Hotline Config State
  String _hotlineWa = '0852-6000-1234';
  String _hotlineTelp = '(0643) 21123';
  String _hotlineJam = 'Senin - Jumat (08.00 - 16.30 WIB)';
  String _hotlineAlamat =
      'Komplek Perkantoran Pemkab Bener Meriah, Serule Kayu, Kec. Bukit';

  // FAQ List for CMS Tab
  final List<Map<String, String>> _faqList = [
    {
      'question': 'Bagaimana cara membayar PBB lewat aplikasi?',
      'answer':
          'Wajib pajak dapat membayar PBB melalui menu Cek Tagihan atau Bayar Pajak di halaman utama. Masukkan NOP, pilih metode pembayaran (QRIS, Virtual Account Bank Aceh, Bank BSI, atau E-Wallet), lalu selesaikan pembayaran.',
      'category': 'Pembayaran',
    },
    {
      'question': 'Berapa denda keterlambatan PBB di Bener Meriah?',
      'answer':
          'Sesuai UU No. 1 Tahun 2022 (HKPD), PP No. 35 Tahun 2023, Qanun Kabupaten Bener Meriah No. 1 Tahun 2024 jo. No. 3 Tahun 2025, dan Perbup No. 1 Tahun 2025, denda keterlambatan PBB-P2 adalah 1% per bulan dari pokok pajak terutang, dengan akumulasi maksimal 24 bulan (24%) terhitung sejak tanggal jatuh tempo.',
      'category': 'Denda & Ketentuan',
    },
    {
      'question': 'Kenapa tagihan saya tidak muncul saat memasukkan NOP?',
      'answer':
          'Pastikan 18 digit NOP sudah sesuai dengan SPPT fisik sebelumnya. Jika NOP benar namun tagihan tidak tampil, objek pajak kemungkinan belum terdaftar atau sedang dalam proses pemutakhiran data oleh BPKPA.',
      'category': 'Tagihan',
    },
    {
      'question': 'Bagaimana cara mengurus Balik Nama SPPT PBB (Mutasi Subjek)?',
      'answer':
          'Pengajuan mutasi atau balik nama dapat diajukan melalui menu Mutasi PBB dengan melampirkan foto KTP pemohon, bukti kepemilikan tanah (Sertifikat/AJB), dan SPPT tahun berjalan.',
      'category': 'Mutasi',
    },
  ];

  @override
  void initState() {
    super.initState();
    _activeTab = widget.initialTab.clamp(0, 1);
    InfoEdukasiService.instance.addListener(_onInfoEdukasiChanged);
    InfoEdukasiService.instance.loadFromSupabase();
    _fetchTickets();
  }

  @override
  void dispose() {
    InfoEdukasiService.instance.removeListener(_onInfoEdukasiChanged);
    _searchController.dispose();
    super.dispose();
  }

  void _onInfoEdukasiChanged() {
    if (mounted) setState(() {});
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
            color: _HelpdeskPalette.textOnDark,
          ),
        ),
        backgroundColor: backgroundColor ?? _HelpdeskPalette.oxfordNavy,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Future<void> _fetchTickets() async {
    setState(() => _isLoading = true);
    try {
      final response = await _supabase
          .from('laporan_masalah')
          .select('*, wajib_pajak:wajib_pajak_id(nama_lengkap, email, no_hp)')
          .order('created_at', ascending: false);

      if (mounted) {
        setState(() {
          _tickets = List<Map<String, dynamic>>.from(response);
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error fetching tickets: $e');
      if (mounted) {
        setState(() => _isLoading = false);
        _showSnack(
          'Gagal memuat tiket: $e',
          backgroundColor: _HelpdeskPalette.danger,
        );
      }
    }
  }

  List<Map<String, dynamic>> get _filteredTickets {
    final query = _searchController.text.trim().toLowerCase();
    final cleanQuery = query.replaceAll(RegExp(r'[^0-9a-zA-Z]'), '');

    return _tickets.where((ticket) {
      final status = ticket['status']?.toString() ?? '';
      if (_selectedStatusFilter != 'Semua' && status != _selectedStatusFilter) {
        return false;
      }

      if (query.isEmpty) return true;

      final nomorTiket = (ticket['nomor_tiket'] ?? '').toString().toLowerCase();
      final rawNop = (ticket['nop'] ?? '').toString().toLowerCase();
      final formattedNop = _formatNop(ticket['nop']?.toString()).toLowerCase();
      final kategori = (ticket['kategori'] ?? '').toString().toLowerCase();
      final deskripsi = (ticket['deskripsi'] ?? '').toString().toLowerCase();
      final namaUser =
          (ticket['wajib_pajak']?['nama_lengkap'] ?? '')
              .toString()
              .toLowerCase();

      return nomorTiket.contains(query) ||
          rawNop.contains(query) ||
          (cleanQuery.isNotEmpty && rawNop.contains(cleanQuery)) ||
          formattedNop.contains(query) ||
          kategori.contains(query) ||
          deskripsi.contains(query) ||
          namaUser.contains(query);
    }).toList();
  }

  // Summary counts
  int get _countTotal => _tickets.length;
  int get _countDalamProses =>
      _tickets.where((t) => t['status'] == 'Dalam Proses').length;
  int get _countSelesai =>
      _tickets.where((t) => t['status'] == 'Selesai').length;
  int get _countDitolak =>
      _tickets.where((t) => t['status'] == 'Ditolak').length;

  String _formatNop(String? nop) {
    if (nop == null || nop.isEmpty) return '-';
    final clean = nop.replaceAll(RegExp(r'[^0-9]'), '');
    if (clean.length != 18) return nop;
    return '${clean.substring(0, 2)}.${clean.substring(2, 4)}.${clean.substring(4, 7)}.'
        '${clean.substring(7, 10)}.${clean.substring(10, 13)}-${clean.substring(13, 17)}.${clean.substring(17)}';
  }

  String _formatDateTime(String? dateStr) {
    if (dateStr == null || dateStr.isEmpty) return '-';
    try {
      final dt = DateTime.parse(dateStr).toLocal();
      return DateFormat('dd MMM yyyy, HH:mm', 'id_ID').format(dt);
    } catch (_) {
      return dateStr;
    }
  }

  Color _getStatusColor(String? status) {
    switch (status) {
      case 'Selesai':
        return _HelpdeskPalette.success;
      case 'Ditolak':
        return _HelpdeskPalette.danger;
      case 'Dalam Proses':
      default:
        return _HelpdeskPalette.warning;
    }
  }

  Color _getStatusBg(String? status) {
    switch (status) {
      case 'Selesai':
        return _HelpdeskPalette.successSurface;
      case 'Ditolak':
        return _HelpdeskPalette.dangerSurface;
      case 'Dalam Proses':
      default:
        return _HelpdeskPalette.warningSurface;
    }
  }

  Future<void> _openWhatsApp(
    String phone,
    String name,
    String nomorTiket,
  ) async {
    String cleanPhone = phone.replaceAll(RegExp(r'[^0-9]'), '');
    if (cleanPhone.startsWith('0')) {
      cleanPhone = '62${cleanPhone.substring(1)}';
    } else if (!cleanPhone.startsWith('62')) {
      cleanPhone = '62$cleanPhone';
    }

    final message = Uri.encodeComponent(
      'Halo Bapak/Ibu $name,\n'
      'Kami dari Petugas Helpdesk BPKPA Kabupaten Bener Meriah ingin menindaklanjuti pengaduan PBB dengan nomor tiket *$nomorTiket*.',
    );
    final url = Uri.parse('https://wa.me/$cleanPhone?text=$message');

    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    } else {
      _showSnack('Tidak dapat membuka WhatsApp ke: $cleanPhone');
    }
  }

  InputDecoration _inputDecoration({
    String? label,
    String? hint,
    Widget? prefixIcon,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: prefixIcon,
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: _HelpdeskPalette.tileSoft,
      labelStyle: GoogleFonts.inter(
        fontSize: 13,
        color: _HelpdeskPalette.textMuted,
      ),
      floatingLabelStyle: GoogleFonts.inter(
        fontSize: 12.5,
        fontWeight: FontWeight.w700,
        color: _HelpdeskPalette.oxfordNavy,
      ),
      hintStyle: GoogleFonts.inter(
        fontSize: 13,
        color: _HelpdeskPalette.textMuted,
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _HelpdeskPalette.platinum),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _HelpdeskPalette.platinum),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(
          color: _HelpdeskPalette.oxfordNavy,
          width: 1.5,
        ),
      ),
    );
  }

  void _showTindakLanjutiDialog(Map<String, dynamic> ticket) {
    final TextEditingController tanggapanCtrl = TextEditingController(
      text: ticket['tanggapan_admin'] ?? '',
    );
    String currentStatus = (ticket['status'] ?? 'Dalam Proses').toString();
    bool isSaving = false;

    final user = ticket['wajib_pajak'] as Map<String, dynamic>?;
    final userName = (user?['nama_lengkap'] ?? 'Wajib Pajak').toString();
    final userPhone = (user?['no_hp'] ?? '-').toString();
    final userEmail = (user?['email'] ?? '-').toString();
    final nomorTiket = (ticket['nomor_tiket'] ?? '-').toString();

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogCtx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final isNarrow = MediaQuery.of(context).size.width < 600;

            return Dialog(
              backgroundColor: _HelpdeskPalette.cardSurface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              clipBehavior: Clip.antiAlias,
              insetPadding: EdgeInsets.symmetric(
                horizontal: isNarrow ? 14 : 24,
                vertical: 20,
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 680, maxHeight: 760),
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
                            _HelpdeskPalette.oxfordNavy,
                            Color(0xFF0A1324),
                            _HelpdeskPalette.deepBlack,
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
                              color: _HelpdeskPalette.oxfordNavy,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: _HelpdeskPalette.gold.withValues(
                                  alpha: 0.65,
                                ),
                              ),
                            ),
                            child: const Icon(
                              LucideIcons.lifeBuoy,
                              color: _HelpdeskPalette.gold,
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
                                      nomorTiket,
                                      style: GoogleFonts.inter(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700,
                                        color: _HelpdeskPalette.gold,
                                      ),
                                    ),
                                    _buildStatusBadge(currentStatus),
                                  ],
                                ),
                                const SizedBox(height: 5),
                                Text(
                                  'Diajukan ${_formatDateTime(ticket['created_at']?.toString())}',
                                  style: GoogleFonts.inter(
                                    fontSize: 12,
                                    color: _HelpdeskPalette.textOnDarkMuted,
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
                              color: _HelpdeskPalette.textOnDarkMuted,
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Scrollable Content
                    Flexible(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(22),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Info Pemohon Card
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: _HelpdeskPalette.bgSoftWhite,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: _HelpdeskPalette.platinum,
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        'INFORMASI WAJIB PAJAK',
                                        style: GoogleFonts.inter(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w700,
                                          color: _HelpdeskPalette.textMuted,
                                          letterSpacing: 0.6,
                                        ),
                                      ),
                                      if (userPhone != '-' &&
                                          userPhone.isNotEmpty)
                                        InkWell(
                                          onTap: () => _openWhatsApp(
                                            userPhone,
                                            userName,
                                            nomorTiket,
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 9,
                                              vertical: 4,
                                            ),
                                            decoration: BoxDecoration(
                                              color: _HelpdeskPalette
                                                  .successSurface,
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                              border: Border.all(
                                                color: _HelpdeskPalette.success
                                                    .withValues(alpha: 0.3),
                                              ),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                const Icon(
                                                  LucideIcons.messageSquare,
                                                  size: 13,
                                                  color:
                                                      _HelpdeskPalette.success,
                                                ),
                                                const SizedBox(width: 5),
                                                Text(
                                                  'Chat WA',
                                                  style: GoogleFonts.inter(
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.w700,
                                                    color: _HelpdeskPalette
                                                        .success,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  Wrap(
                                    spacing: 20,
                                    runSpacing: 12,
                                    children: [
                                      SizedBox(
                                        width: isNarrow ? double.infinity : 260,
                                        child: _buildMiniDetail(
                                          'Nama Pelapor',
                                          userName,
                                          sub: userEmail != '-' &&
                                                  userEmail.isNotEmpty
                                              ? userEmail
                                              : null,
                                        ),
                                      ),
                                      SizedBox(
                                        width: isNarrow ? double.infinity : 220,
                                        child: _buildMiniDetail(
                                          'Kontak / WhatsApp',
                                          userPhone,
                                        ),
                                      ),
                                      SizedBox(
                                        width: isNarrow ? double.infinity : 260,
                                        child: _buildMiniDetail(
                                          'NOP Objek Pajak',
                                          _formatNop(ticket['nop']?.toString()),
                                        ),
                                      ),
                                      SizedBox(
                                        width: isNarrow ? double.infinity : 220,
                                        child: _buildMiniDetail(
                                          'Kategori Kendala',
                                          (ticket['kategori'] ?? '-').toString(),
                                          valueColor: _HelpdeskPalette.goldDark,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 16),

                            // Deskripsi Keluhan
                            Text(
                              'Deskripsi Keluhan / Permasalahan',
                              style: GoogleFonts.inter(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: _HelpdeskPalette.deepBlack,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: _HelpdeskPalette.bgSoftWhite,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: _HelpdeskPalette.platinum,
                                ),
                              ),
                              child: Text(
                                (ticket['deskripsi'] ?? '-').toString(),
                                style: GoogleFonts.inter(
                                  fontSize: 13,
                                  height: 1.45,
                                  color: _HelpdeskPalette.oxfordNavy,
                                ),
                              ),
                            ),
                            const SizedBox(height: 18),
                            const Divider(
                              color: _HelpdeskPalette.platinum,
                              height: 1,
                            ),
                            const SizedBox(height: 18),

                            // Tindak Lanjut Petugas
                            Text(
                              'Tindak Lanjut & Status Pengaduan',
                              style: GoogleFonts.inter(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: _HelpdeskPalette.deepBlack,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: ['Dalam Proses', 'Selesai', 'Ditolak']
                                  .map((st) {
                                    final isSelected = currentStatus == st;
                                    return InkWell(
                                      onTap: () => setModalState(
                                        () => currentStatus = st,
                                      ),
                                      borderRadius: BorderRadius.circular(999),
                                      child: AnimatedContainer(
                                        duration: const Duration(
                                          milliseconds: 150,
                                        ),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 14,
                                          vertical: 8,
                                        ),
                                        decoration: BoxDecoration(
                                          color: isSelected
                                              ? _HelpdeskPalette.oxfordNavy
                                              : _HelpdeskPalette.tileSoft,
                                          borderRadius: BorderRadius.circular(
                                            999,
                                          ),
                                          border: Border.all(
                                            color: isSelected
                                                ? _HelpdeskPalette.gold
                                                : _HelpdeskPalette.platinum,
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
                                                ? _HelpdeskPalette.gold
                                                : _HelpdeskPalette.oxfordNavy,
                                          ),
                                        ),
                                      ),
                                    );
                                  })
                                  .toList(),
                            ),
                            const SizedBox(height: 14),

                            // Quick Template Chips
                            Text(
                              'Template Tanggapan Cepat',
                              style: GoogleFonts.inter(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: _HelpdeskPalette.textMuted,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                _buildTemplateChip(
                                  'Pembayaran Berhasil Diverifikasi',
                                  () {
                                    setModalState(() {
                                      tanggapanCtrl.text =
                                          'Pembayaran telah diverifikasi oleh admin BPKPA. Status tagihan NOP Anda telah terupdate menjadi LUNAS.';
                                      currentStatus = 'Selesai';
                                    });
                                  },
                                ),
                                _buildTemplateChip(
                                  'Data SPPT Telah Diperbarui',
                                  () {
                                    setModalState(() {
                                      tanggapanCtrl.text =
                                          'Penyesuaian data pada SISMIOP telah selesai dilakukan. Silakan buka kembali menu Cetak E-SPPT untuk mengunduh dokumen mutakhir.';
                                      currentStatus = 'Selesai';
                                    });
                                  },
                                ),
                                _buildTemplateChip(
                                  'Jadwal Verifikasi Lapangan',
                                  () {
                                    setModalState(() {
                                      tanggapanCtrl.text =
                                          'Laporan telah diterima. Petugas penilai BPKPA menjadwalkan verifikasi fisik lapangan dalam 2-3 hari kerja.';
                                      currentStatus = 'Dalam Proses';
                                    });
                                  },
                                ),
                                _buildTemplateChip(
                                  'Mohon Kirimkan Bukti Transfer',
                                  () {
                                    setModalState(() {
                                      tanggapanCtrl.text =
                                          'Mohon kirimkan foto bukti struk transfer atau mutasi rekening via WhatsApp Helpdesk BPKPA di 0852-6000-1234 untuk pelacakan transaksi.';
                                      currentStatus = 'Dalam Proses';
                                    });
                                  },
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),

                            TextField(
                              controller: tanggapanCtrl,
                              maxLines: 4,
                              style: GoogleFonts.inter(
                                fontSize: 13,
                                color: _HelpdeskPalette.deepBlack,
                              ),
                              decoration: _inputDecoration(
                                hint:
                                    'Tuliskan catatan tindak lanjut atau solusi resmi untuk wajib pajak...',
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
                        color: _HelpdeskPalette.bgSoftWhite,
                        border: Border(
                          top: BorderSide(color: _HelpdeskPalette.platinum),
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
                              foregroundColor: _HelpdeskPalette.oxfordNavy,
                              backgroundColor: _HelpdeskPalette.cardSurface,
                              side: const BorderSide(
                                color: _HelpdeskPalette.platinum,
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
                                      await _supabase
                                          .from('laporan_masalah')
                                          .update({
                                            'status': currentStatus,
                                            'tanggapan_admin':
                                                tanggapanCtrl.text.trim(),
                                            'updated_at': DateTime.now()
                                                .toIso8601String(),
                                          })
                                          .eq('id', ticket['id']);

                                      nav.pop();
                                      _showSnack(
                                        'Tanggapan berhasil disimpan & status diperbarui.',
                                        backgroundColor:
                                            _HelpdeskPalette.success,
                                      );
                                      _fetchTickets();
                                    } catch (e) {
                                      setModalState(() => isSaving = false);
                                      _showSnack(
                                        'Gagal menyimpan: $e',
                                        backgroundColor:
                                            _HelpdeskPalette.danger,
                                      );
                                    }
                                  },
                            icon: isSaving
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: _HelpdeskPalette.deepBlack,
                                    ),
                                  )
                                : const Icon(LucideIcons.check, size: 17),
                            label: Text(
                              isSaving ? 'Menyimpan...' : 'Simpan Tanggapan',
                              style: GoogleFonts.inter(
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _HelpdeskPalette.gold,
                              foregroundColor: _HelpdeskPalette.deepBlack,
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
        tanggapanCtrl.dispose,
      );
    });
  }

  Widget _buildMiniDetail(
    String label,
    String value, {
    String? sub,
    Color? valueColor,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 10.5,
            color: _HelpdeskPalette.textMuted,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: GoogleFonts.inter(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: valueColor ?? _HelpdeskPalette.deepBlack,
          ),
        ),
        if (sub != null)
          Text(
            sub,
            style: GoogleFonts.inter(
              fontSize: 11,
              color: _HelpdeskPalette.textMuted,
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
          color: _HelpdeskPalette.bgSoftWhite,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: _HelpdeskPalette.platinum),
        ),
        child: Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: _HelpdeskPalette.oxfordNavy,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _HelpdeskPalette.bgSoftWhite,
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
                        color: _HelpdeskPalette.oxfordNavy,
                        backgroundColor: _HelpdeskPalette.cardSurface,
                        onRefresh: () async {
                          await _fetchTickets();
                          await InfoEdukasiService.instance.loadFromSupabase();
                        },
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
                              _buildSegmentedTabs(isCompact: isCompact),
                              const SizedBox(height: 18),
                              if (_activeTab == 0)
                                _buildTicketsSection(isCompact: isCompact)
                              else
                                _buildCMSFAQSection(isCompact: isCompact),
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
                color: _HelpdeskPalette.cardSurface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _HelpdeskPalette.platinum),
              ),
              child: const Icon(
                LucideIcons.arrowLeft,
                size: 18,
                color: _HelpdeskPalette.oxfordNavy,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _activeTab == 0
                      ? 'Laporan Masalah & Helpdesk'
                      : 'Kelola Bantuan & FAQ',
                  style: GoogleFonts.inter(
                    fontSize: isCompact ? 16 : 18,
                    fontWeight: FontWeight.w700,
                    color: _HelpdeskPalette.deepBlack,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  _activeTab == 0
                      ? 'Pusat pengaduan wajib pajak BPKPAD Bener Meriah'
                      : 'Kelola box info edukasi, panduan FAQ & hotline resmi',
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    color: _HelpdeskPalette.textMuted,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Tooltip(
            message: 'Muat Ulang Data',
            child: InkWell(
              onTap: () async {
                await _fetchTickets();
                await InfoEdukasiService.instance.loadFromSupabase();
              },
              borderRadius: BorderRadius.circular(12),
              child: Container(
                height: 40,
                padding: EdgeInsets.symmetric(horizontal: isCompact ? 10 : 14),
                decoration: BoxDecoration(
                  color: _HelpdeskPalette.cardSurface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: _HelpdeskPalette.platinum),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      LucideIcons.refreshCw,
                      size: 16,
                      color: _HelpdeskPalette.oxfordNavy,
                    ),
                    if (!isCompact) ...[
                      const SizedBox(width: 7),
                      Text(
                        'Muat Ulang',
                        style: GoogleFonts.inter(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: _HelpdeskPalette.oxfordNavy,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroSummary({required bool isCompact}) {
    final allBoxes = InfoEdukasiService.instance.items;
    final activeBoxes = allBoxes.where((b) => b.statusAktif).length;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(isCompact ? 18 : 22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            _HelpdeskPalette.oxfordNavy,
            Color(0xFF0A1324),
            _HelpdeskPalette.deepBlack,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: _HelpdeskPalette.gold.withValues(alpha: 0.28),
        ),
        boxShadow: [
          BoxShadow(
            color: _HelpdeskPalette.deepBlack.withValues(alpha: 0.14),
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
                  color: _HelpdeskPalette.oxfordNavy,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: _HelpdeskPalette.gold.withValues(alpha: 0.65),
                  ),
                ),
                child: Icon(
                  _activeTab == 0
                      ? LucideIcons.lifeBuoy
                      : LucideIcons.bookOpen,
                  color: _HelpdeskPalette.gold,
                  size: 22,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _activeTab == 0
                          ? 'MEJA HELPDESK & TIKET PENGADUAN'
                          : 'CMS INFORMASI EDUKASI & FAQ LAYANAN',
                      style: GoogleFonts.inter(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: _HelpdeskPalette.textOnDarkMuted,
                        letterSpacing: 0.8,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _activeTab == 0
                          ? (_isLoading
                                ? 'Memuat tiket...'
                                : '$_countDalamProses Tiket Perlu Tanggapan')
                          : '$activeBoxes Box Edukasi Aktif • ${_faqList.length} FAQ',
                      style: GoogleFonts.inter(
                        fontSize: isCompact ? 18 : 24,
                        fontWeight: FontWeight.w800,
                        color: _HelpdeskPalette.gold,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _activeTab == 0
                          ? (_isLoading
                                ? 'Menyinkronkan laporan kendala wajib pajak...'
                                : 'Total $_countTotal pengaduan masuk • $_countSelesai selesai ditangani • $_countDitolak ditolak')
                          : 'Kelola kartu informasi beranda, tanya jawab, dan kontak hotline resmi BPKPAD.',
                      style: GoogleFonts.inter(
                        fontSize: 12.5,
                        color: _HelpdeskPalette.textOnDarkMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (_activeTab == 0) ...[
            const SizedBox(height: 18),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                _buildHeroStatPill(
                  statusKey: 'Semua',
                  icon: LucideIcons.messageSquare,
                  label: 'Semua',
                  value: _isLoading ? '...' : '$_countTotal',
                ),
                _buildHeroStatPill(
                  statusKey: 'Dalam Proses',
                  icon: LucideIcons.clock,
                  label: 'Dalam Proses',
                  value: _isLoading ? '...' : '$_countDalamProses',
                  accentColor: _HelpdeskPalette.gold,
                ),
                _buildHeroStatPill(
                  statusKey: 'Selesai',
                  icon: LucideIcons.checkCircle2,
                  label: 'Selesai',
                  value: _isLoading ? '...' : '$_countSelesai',
                  accentColor: const Color(0xFF4ADE80),
                ),
                _buildHeroStatPill(
                  statusKey: 'Ditolak',
                  icon: LucideIcons.xCircle,
                  label: 'Ditolak',
                  value: _isLoading ? '...' : '$_countDitolak',
                  accentColor: const Color(0xFFF87171),
                ),
              ],
            ),
          ] else ...[
            const SizedBox(height: 18),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                _buildHeroInfoPill(
                  icon: LucideIcons.layoutGrid,
                  label: 'Total Box',
                  value: '${allBoxes.length}',
                ),
                _buildHeroInfoPill(
                  icon: LucideIcons.checkCircle2,
                  label: 'Aktif Beranda',
                  value: '$activeBoxes',
                  accentColor: const Color(0xFF4ADE80),
                ),
                _buildHeroInfoPill(
                  icon: LucideIcons.helpCircle,
                  label: 'Tanya Jawab (FAQ)',
                  value: '${_faqList.length}',
                  accentColor: _HelpdeskPalette.gold,
                ),
                _buildHeroInfoPill(
                  icon: LucideIcons.phoneCall,
                  label: 'Hotline WA',
                  value: _hotlineWa,
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildHeroInfoPill({
    required IconData icon,
    required String label,
    required String value,
    Color? accentColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
      decoration: BoxDecoration(
        color: _HelpdeskPalette.textOnDark.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: _HelpdeskPalette.textOnDark.withValues(alpha: 0.14),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: accentColor ?? _HelpdeskPalette.gold),
          const SizedBox(width: 8),
          Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: _HelpdeskPalette.textOnDarkMuted,
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            decoration: BoxDecoration(
              color: _HelpdeskPalette.textOnDark.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              value,
              style: GoogleFonts.inter(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: _HelpdeskPalette.textOnDark,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroStatPill({
    required String statusKey,
    required IconData icon,
    required String label,
    required String value,
    Color? accentColor,
  }) {
    final isSelected = _selectedStatusFilter == statusKey;
    final iconColor = accentColor ?? _HelpdeskPalette.gold;

    return InkWell(
      onTap: () => setState(() => _selectedStatusFilter = statusKey),
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected
              ? _HelpdeskPalette.gold.withValues(alpha: 0.16)
              : _HelpdeskPalette.textOnDark.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected
                ? _HelpdeskPalette.gold
                : _HelpdeskPalette.textOnDark.withValues(alpha: 0.14),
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
                color: _HelpdeskPalette.textOnDarkMuted,
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: isSelected
                    ? _HelpdeskPalette.gold
                    : _HelpdeskPalette.textOnDark.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                value,
                style: GoogleFonts.inter(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: isSelected
                      ? _HelpdeskPalette.deepBlack
                      : _HelpdeskPalette.textOnDark,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSegmentedTabs({required bool isCompact}) {
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: _HelpdeskPalette.cardSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _HelpdeskPalette.platinum),
      ),
      child: Row(
        children: [
          Expanded(
            child: _buildSegmentTabButton(
              index: 0,
              icon: LucideIcons.lifeBuoy,
              label: isCompact ? 'Tiket Masalah' : 'Meja Helpdesk & Tiket Masalah',
              badgeCount: _countDalamProses,
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: _buildSegmentTabButton(
              index: 1,
              icon: LucideIcons.bookOpen,
              label: isCompact ? 'CMS & FAQ' : 'CMS Info Edukasi & FAQ',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSegmentTabButton({
    required int index,
    required IconData icon,
    required String label,
    int badgeCount = 0,
  }) {
    final isSelected = _activeTab == index;
    return InkWell(
      onTap: () => setState(() => _activeTab = index),
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
        decoration: BoxDecoration(
          color: isSelected
              ? _HelpdeskPalette.oxfordNavy
              : _HelpdeskPalette.bgSoftWhite,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected
                ? _HelpdeskPalette.gold.withValues(alpha: 0.65)
                : _HelpdeskPalette.platinum,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 16,
              color: isSelected
                  ? _HelpdeskPalette.gold
                  : _HelpdeskPalette.textMuted,
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                label,
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: isSelected
                      ? _HelpdeskPalette.textOnDark
                      : _HelpdeskPalette.oxfordNavy,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (badgeCount > 0) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: _HelpdeskPalette.gold,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '$badgeCount',
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: _HelpdeskPalette.deepBlack,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ==========================================
  // TAB 0: TIKET PENGADUAN / LAPORAN MASALAH
  // ==========================================
  Widget _buildTicketsSection({required bool isCompact}) {
    final tickets = _filteredTickets;

    final searchField = TextField(
      controller: _searchController,
      onChanged: (_) => setState(() {}),
      style: GoogleFonts.inter(
        fontSize: 13.5,
        color: _HelpdeskPalette.deepBlack,
      ),
      decoration: _inputDecoration(
        hint: 'Cari No Tiket, NOP, Nama Pelapor, Kategori, atau keluhan...',
        prefixIcon: const Icon(
          LucideIcons.search,
          size: 18,
          color: _HelpdeskPalette.oxfordNavy,
        ),
        suffixIcon: _searchController.text.isNotEmpty
            ? IconButton(
                icon: const Icon(
                  LucideIcons.x,
                  size: 18,
                  color: _HelpdeskPalette.textMuted,
                ),
                onPressed: () {
                  _searchController.clear();
                  setState(() {});
                },
              )
            : null,
      ),
    );

    final filterPills = SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: ['Semua', 'Dalam Proses', 'Selesai', 'Ditolak'].map((st) {
          final isSelected = _selectedStatusFilter == st;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: InkWell(
              onTap: () => setState(() => _selectedStatusFilter = st),
              borderRadius: BorderRadius.circular(999),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: isSelected
                      ? _HelpdeskPalette.oxfordNavy
                      : _HelpdeskPalette.tileSoft,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: isSelected
                        ? _HelpdeskPalette.gold.withValues(alpha: 0.7)
                        : _HelpdeskPalette.platinum,
                  ),
                ),
                child: Text(
                  st,
                  style: GoogleFonts.inter(
                    fontSize: 12.5,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                    color: isSelected
                        ? _HelpdeskPalette.gold
                        : _HelpdeskPalette.oxfordNavy,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );

    return Column(
      children: [
        // Search & Filter Card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: _HelpdeskPalette.cardSurface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _HelpdeskPalette.platinum),
            boxShadow: [
              BoxShadow(
                color: _HelpdeskPalette.deepBlack.withValues(alpha: 0.03),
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
        ),
        const SizedBox(height: 16),

        // Tickets Container
        Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: _HelpdeskPalette.cardSurface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _HelpdeskPalette.platinum),
            boxShadow: [
              BoxShadow(
                color: _HelpdeskPalette.deepBlack.withValues(alpha: 0.03),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 16,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: _HelpdeskPalette.oxfordNavy,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        LucideIcons.messageSquareWarning,
                        size: 17,
                        color: _HelpdeskPalette.gold,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Daftar Laporan Masalah Wajib Pajak',
                            style: GoogleFonts.inter(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: _HelpdeskPalette.deepBlack,
                            ),
                          ),
                          Text(
                            '${tickets.length} dari $_countTotal tiket ditampilkan',
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              color: _HelpdeskPalette.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1, color: _HelpdeskPalette.platinum),
              if (_isLoading)
                const Padding(
                  padding: EdgeInsets.all(52),
                  child: Center(
                    child: CircularProgressIndicator(
                      color: _HelpdeskPalette.oxfordNavy,
                    ),
                  ),
                )
              else if (tickets.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(48),
                  child: Center(
                    child: Column(
                      children: [
                        Container(
                          width: 56,
                          height: 56,
                          decoration: BoxDecoration(
                            color: _HelpdeskPalette.oxfordNavy,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: const Icon(
                            LucideIcons.inbox,
                            size: 26,
                            color: _HelpdeskPalette.gold,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          'Tidak ada tiket pengaduan yang cocok',
                          style: GoogleFonts.inter(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            color: _HelpdeskPalette.deepBlack,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Ubah filter status atau kata kunci pencarian untuk melihat tiket lain.',
                          style: GoogleFonts.inter(
                            fontSize: 12.5,
                            color: _HelpdeskPalette.textMuted,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                )
              else
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  padding: EdgeInsets.all(isCompact ? 14 : 20),
                  itemCount: tickets.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 14),
                  itemBuilder: (context, index) => _buildTicketCard(
                    tickets[index],
                    isCompact: isCompact,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTicketCard(
    Map<String, dynamic> t, {
    required bool isCompact,
  }) {
    final user = t['wajib_pajak'] as Map<String, dynamic>?;
    final namaUser = (user?['nama_lengkap'] ?? 'Wajib Pajak').toString();
    final noHp = (user?['no_hp'] ?? '-').toString();
    final status = (t['status'] ?? 'Dalam Proses').toString();
    final tanggapan = t['tanggapan_admin']?.toString().trim() ?? '';
    final hasTanggapan = tanggapan.isNotEmpty;
    final needsAction = status == 'Dalam Proses' || !hasTanggapan;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _HelpdeskPalette.bgSoftWhite,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _HelpdeskPalette.platinum),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Row: Tiket ID, Kategori, Timestamp & Status Badge
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: _HelpdeskPalette.oxfordNavy,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  LucideIcons.ticket,
                  size: 17,
                  color: _HelpdeskPalette.gold,
                ),
              ),
              const SizedBox(width: 12),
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
                          (t['nomor_tiket'] ?? '-').toString(),
                          style: GoogleFonts.inter(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: _HelpdeskPalette.deepBlack,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: _HelpdeskPalette.gold.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: _HelpdeskPalette.gold.withValues(
                                alpha: 0.4,
                              ),
                            ),
                          ),
                          child: Text(
                            (t['kategori'] ?? '-').toString(),
                            style: GoogleFonts.inter(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: _HelpdeskPalette.goldDark,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      _formatDateTime(t['created_at']?.toString()),
                      style: GoogleFonts.inter(
                        fontSize: 11.5,
                        color: _HelpdeskPalette.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              _buildStatusBadge(status),
            ],
          ),
          const SizedBox(height: 12),

          // Metadata Pelapor & NOP (Wrap agar aman di mobile)
          Wrap(
            spacing: 14,
            runSpacing: 6,
            children: [
              _buildMetaItem(LucideIcons.user, namaUser, bold: true),
              _buildMetaItem(LucideIcons.phone, noHp),
              _buildMetaItem(
                LucideIcons.mapPin,
                'NOP: ${_formatNop(t['nop']?.toString())}',
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Deskripsi Keluhan
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              color: _HelpdeskPalette.cardSurface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _HelpdeskPalette.platinum),
            ),
            child: Text(
              (t['deskripsi'] ?? '-').toString(),
              style: GoogleFonts.inter(
                fontSize: 13,
                color: _HelpdeskPalette.oxfordNavy,
                height: 1.45,
              ),
            ),
          ),

          // Tanggapan Resmi Admin jika ada
          if (hasTanggapan) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _HelpdeskPalette.successSurface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: _HelpdeskPalette.success.withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    LucideIcons.shieldCheck,
                    size: 17,
                    color: _HelpdeskPalette.success,
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Tanggapan Resmi Petugas BPKPA',
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: _HelpdeskPalette.success,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          tanggapan,
                          style: GoogleFonts.inter(
                            fontSize: 12.5,
                            color: _HelpdeskPalette.oxfordNavy,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),

          // Action Row
          Wrap(
            alignment: WrapAlignment.end,
            spacing: 10,
            runSpacing: 8,
            children: [
              if (noHp != '-' && noHp.isNotEmpty)
                OutlinedButton.icon(
                  onPressed: () => _openWhatsApp(
                    noHp,
                    namaUser,
                    (t['nomor_tiket'] ?? '').toString(),
                  ),
                  icon: const Icon(
                    LucideIcons.messageSquare,
                    size: 15,
                    color: _HelpdeskPalette.success,
                  ),
                  label: Text(
                    isCompact ? 'WhatsApp' : 'Hubungi WhatsApp',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: _HelpdeskPalette.success,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: _HelpdeskPalette.successSurface,
                    side: BorderSide(
                      color: _HelpdeskPalette.success.withValues(alpha: 0.35),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 13,
                      vertical: 10,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              if (needsAction)
                ElevatedButton.icon(
                  onPressed: () => _showTindakLanjutiDialog(t),
                  icon: const Icon(LucideIcons.fileEdit, size: 15),
                  label: Text(
                    hasTanggapan ? 'Perbarui Tanggapan' : 'Tindak Lanjuti',
                    style: GoogleFonts.inter(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _HelpdeskPalette.gold,
                    foregroundColor: _HelpdeskPalette.deepBlack,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 15,
                      vertical: 10,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                )
              else
                OutlinedButton.icon(
                  onPressed: () => _showTindakLanjutiDialog(t),
                  icon: const Icon(LucideIcons.fileEdit, size: 15),
                  label: Text(
                    'Perbarui Tanggapan',
                    style: GoogleFonts.inter(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _HelpdeskPalette.oxfordNavy,
                    backgroundColor: _HelpdeskPalette.cardSurface,
                    side: const BorderSide(color: _HelpdeskPalette.platinum),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 15,
                      vertical: 10,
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
    );
  }

  Widget _buildMetaItem(IconData icon, String text, {bool bold = false}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: _HelpdeskPalette.textMuted),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            text,
            style: GoogleFonts.inter(
              fontSize: 12.5,
              fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
              color: bold
                  ? _HelpdeskPalette.deepBlack
                  : _HelpdeskPalette.oxfordNavy,
            ),
          ),
        ),
      ],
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

  // ==========================================
  // TAB 1: CMS INFO EDUKASI, FAQ & HOTLINE
  // ==========================================
  Widget _buildCMSFAQSection({required bool isCompact}) {
    final allBoxes = InfoEdukasiService.instance.items;
    final activeCount = allBoxes.where((b) => b.statusAktif).length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 1. MANAJEMEN BOX INFO & EDUKASI BERANDA
        Container(
          width: double.infinity,
          padding: EdgeInsets.all(isCompact ? 16 : 22),
          decoration: BoxDecoration(
            color: _HelpdeskPalette.cardSurface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _HelpdeskPalette.platinum),
            boxShadow: [
              BoxShadow(
                color: _HelpdeskPalette.deepBlack.withValues(alpha: 0.03),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 12,
                runSpacing: 12,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: _HelpdeskPalette.oxfordNavy,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          LucideIcons.layoutGrid,
                          color: _HelpdeskPalette.gold,
                          size: 19,
                        ),
                      ),
                      const SizedBox(width: 12),
                      ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: isCompact ? 220 : 540,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Box Info & Edukasi Beranda',
                              style: GoogleFonts.inter(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w700,
                                color: _HelpdeskPalette.deepBlack,
                              ),
                            ),
                            Text(
                              'Kartu informasi & pengingat yang tampil di dashboard wajib pajak.',
                              style: GoogleFonts.inter(
                                fontSize: 12,
                                color: _HelpdeskPalette.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  ElevatedButton.icon(
                    onPressed: () => _showBoxEdukasiDialog(),
                    icon: const Icon(LucideIcons.plus, size: 16),
                    label: Text(
                      'Tambah Box Baru',
                      style: GoogleFonts.inter(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _HelpdeskPalette.gold,
                      foregroundColor: _HelpdeskPalette.deepBlack,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 15,
                        vertical: 11,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _buildMiniKpiBadge(
                    'Total Box: ${allBoxes.length}',
                    _HelpdeskPalette.oxfordNavy,
                    _HelpdeskPalette.tileSoft,
                  ),
                  _buildMiniKpiBadge(
                    'Aktif di Beranda: $activeCount',
                    _HelpdeskPalette.success,
                    _HelpdeskPalette.successSurface,
                  ),
                  _buildMiniKpiBadge(
                    'Non-Aktif: ${allBoxes.length - activeCount}',
                    _HelpdeskPalette.danger,
                    _HelpdeskPalette.dangerSurface,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const Divider(color: _HelpdeskPalette.platinum, height: 1),
              const SizedBox(height: 16),
              if (allBoxes.isEmpty)
                Center(
                  child: Padding(
                    padding: const EdgeInsets.all(28),
                    child: Text(
                      'Belum ada box edukasi. Tekan "Tambah Box Baru" di atas.',
                      style: GoogleFonts.inter(
                        color: _HelpdeskPalette.textMuted,
                        fontSize: 13,
                      ),
                    ),
                  ),
                )
              else
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: allBoxes.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, idx) => _buildAdminBoxCardItem(
                    allBoxes[idx],
                    isCompact: isCompact,
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 18),

        // 2. MANAJEMEN FAQ & HOTLINE HELPDESK
        Container(
          width: double.infinity,
          padding: EdgeInsets.all(isCompact ? 16 : 22),
          decoration: BoxDecoration(
            color: _HelpdeskPalette.cardSurface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _HelpdeskPalette.platinum),
            boxShadow: [
              BoxShadow(
                color: _HelpdeskPalette.deepBlack.withValues(alpha: 0.03),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 12,
                runSpacing: 12,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: _HelpdeskPalette.oxfordNavy,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          LucideIcons.helpCircle,
                          color: _HelpdeskPalette.gold,
                          size: 19,
                        ),
                      ),
                      const SizedBox(width: 12),
                      ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: isCompact ? 220 : 540,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'FAQ & Hotline Helpdesk BPKPAD',
                              style: GoogleFonts.inter(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w700,
                                color: _HelpdeskPalette.deepBlack,
                              ),
                            ),
                            Text(
                              'Daftar tanya jawab dan kontak resmi di menu Bantuan Layanan.',
                              style: GoogleFonts.inter(
                                fontSize: 12,
                                color: _HelpdeskPalette.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  ElevatedButton.icon(
                    onPressed: _showAddFaqDialog,
                    icon: const Icon(LucideIcons.plus, size: 16),
                    label: Text(
                      'Tambah FAQ',
                      style: GoogleFonts.inter(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _HelpdeskPalette.oxfordNavy,
                      foregroundColor: _HelpdeskPalette.gold,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 15,
                        vertical: 11,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Hotline Card (Black & Gold accent)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: _HelpdeskPalette.oxfordNavy,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: _HelpdeskPalette.gold.withValues(alpha: 0.45),
                  ),
                ),
                child: Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: _HelpdeskPalette.gold.withValues(
                              alpha: 0.16,
                            ),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            LucideIcons.phoneCall,
                            color: _HelpdeskPalette.gold,
                            size: 19,
                          ),
                        ),
                        const SizedBox(width: 12),
                        ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: isCompact ? 220 : 620,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Kanal Kontak Hotline Resmi Aktif',
                                style: GoogleFonts.inter(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: _HelpdeskPalette.gold,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'WA: $_hotlineWa • Telp: $_hotlineTelp • $_hotlineJam\n$_hotlineAlamat',
                                style: GoogleFonts.inter(
                                  fontSize: 12,
                                  color: _HelpdeskPalette.textOnDarkMuted,
                                  height: 1.45,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    OutlinedButton.icon(
                      onPressed: _showEditHotlineDialog,
                      icon: const Icon(LucideIcons.fileEdit, size: 14),
                      label: Text(
                        'Sunting Kontak',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: _HelpdeskPalette.gold,
                        side: BorderSide(
                          color: _HelpdeskPalette.gold.withValues(alpha: 0.6),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 9,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              Text(
                'Daftar FAQ (${_faqList.length} Tanya Jawab)',
                style: GoogleFonts.inter(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: _HelpdeskPalette.deepBlack,
                ),
              ),
              const SizedBox(height: 12),

              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _faqList.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, idx) {
                  final faq = _faqList[idx];
                  return Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: _HelpdeskPalette.bgSoftWhite,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: _HelpdeskPalette.platinum),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Wrap(
                                spacing: 8,
                                runSpacing: 4,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: _HelpdeskPalette.oxfordNavy,
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      faq['category'] ?? 'Umum',
                                      style: GoogleFonts.inter(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w700,
                                        color: _HelpdeskPalette.gold,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    faq['question']!,
                                    style: GoogleFonts.inter(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      color: _HelpdeskPalette.deepBlack,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                faq['answer']!,
                                style: GoogleFonts.inter(
                                  fontSize: 12.5,
                                  color: _HelpdeskPalette.textMuted,
                                  height: 1.45,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(
                            LucideIcons.trash2,
                            color: _HelpdeskPalette.danger,
                            size: 18,
                          ),
                          tooltip: 'Hapus FAQ',
                          onPressed: () {
                            setState(() => _faqList.removeAt(idx));
                            _showSnack('FAQ berhasil dihapus.');
                          },
                        ),
                      ],
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMiniKpiBadge(String text, Color textColor, Color bgColor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: textColor.withValues(alpha: 0.2)),
      ),
      child: Text(
        text,
        style: GoogleFonts.inter(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          color: textColor,
        ),
      ),
    );
  }

  Widget _buildAdminBoxCardItem(
    InfoEdukasiModel item, {
    required bool isCompact,
  }) {
    final previewCard = Container(
      width: isCompact ? double.infinity : 148,
      height: 104,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _HelpdeskPalette.cardSurface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: item.primaryColor.withValues(alpha: 0.35),
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -4,
            bottom: -4,
            child: Icon(
              item.iconData,
              size: 46,
              color: item.primaryColor.withValues(alpha: 0.16),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: item.tagBgColor,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  item.tag.toUpperCase(),
                  style: GoogleFonts.inter(
                    fontSize: 8.5,
                    fontWeight: FontWeight.w700,
                    color: item.primaryColor,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                item.title,
                style: GoogleFonts.inter(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: _HelpdeskPalette.deepBlack,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ],
      ),
    );

    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: item.tagBgColor,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                'Tag: ${item.tag}',
                style: GoogleFonts.inter(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: item.primaryColor,
                ),
              ),
            ),
            Text(
              'Urutan #${item.urutan}',
              style: GoogleFonts.inter(
                fontSize: 11,
                color: _HelpdeskPalette.textMuted,
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
              decoration: BoxDecoration(
                color: item.statusAktif
                    ? _HelpdeskPalette.successSurface
                    : _HelpdeskPalette.tileSoft,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                item.statusAktif ? 'TAMPIL DI BERANDA' : 'DISEMBUNYIKAN',
                style: GoogleFonts.inter(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: item.statusAktif
                      ? _HelpdeskPalette.success
                      : _HelpdeskPalette.textMuted,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          item.title.replaceAll('\n', ' '),
          style: GoogleFonts.inter(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: _HelpdeskPalette.deepBlack,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          item.ringkasan,
          style: GoogleFonts.inter(
            fontSize: 12.5,
            color: _HelpdeskPalette.textMuted,
            height: 1.4,
          ),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );

    final controls = Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      alignment: isCompact ? WrapAlignment.spaceBetween : WrapAlignment.end,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              item.statusAktif ? 'Aktif' : 'Non-Aktif',
              style: GoogleFonts.inter(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: item.statusAktif
                    ? _HelpdeskPalette.success
                    : _HelpdeskPalette.textMuted,
              ),
            ),
            const SizedBox(width: 6),
            Switch(
              value: item.statusAktif,
              activeThumbColor: _HelpdeskPalette.gold,
              activeTrackColor: _HelpdeskPalette.oxfordNavy,
              onChanged: (_) => InfoEdukasiService.instance.toggleStatus(item.id),
            ),
          ],
        ),
        OutlinedButton.icon(
          onPressed: () => _showBoxEdukasiDialog(existingItem: item),
          icon: const Icon(LucideIcons.fileEdit, size: 14),
          label: Text(
            'Sunting',
            style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600),
          ),
          style: OutlinedButton.styleFrom(
            foregroundColor: _HelpdeskPalette.oxfordNavy,
            backgroundColor: _HelpdeskPalette.cardSurface,
            side: const BorderSide(color: _HelpdeskPalette.platinum),
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        ),
        IconButton(
          icon: const Icon(
            LucideIcons.trash2,
            color: _HelpdeskPalette.danger,
            size: 18,
          ),
          tooltip: 'Hapus Box',
          onPressed: () => _confirmDeleteBox(item),
        ),
      ],
    );

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _HelpdeskPalette.bgSoftWhite,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: item.statusAktif
              ? _HelpdeskPalette.oxfordNavy.withValues(alpha: 0.25)
              : _HelpdeskPalette.platinum,
        ),
      ),
      child: isCompact
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                previewCard,
                const SizedBox(height: 12),
                details,
                const SizedBox(height: 10),
                controls,
              ],
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                previewCard,
                const SizedBox(width: 16),
                Expanded(child: details),
                const SizedBox(width: 12),
                controls,
              ],
            ),
    );
  }

  // ==========================================
  // DIALOG TAMBAH / SUNTING BOX EDUKASI
  // ==========================================
  void _showBoxEdukasiDialog({InfoEdukasiModel? existingItem}) {
    final isEdit = existingItem != null;
    final tagCtrl = TextEditingController(text: isEdit ? existingItem.tag : 'INFO');
    final titleCtrl = TextEditingController(text: isEdit ? existingItem.title : '');
    final ringkasanCtrl = TextEditingController(
      text: isEdit ? existingItem.ringkasan : '',
    );
    final kontenCtrl = TextEditingController(
      text: isEdit ? existingItem.kontenLengkap : '',
    );
    final urutanCtrl = TextEditingController(
      text: isEdit ? existingItem.urutan.toString() : '1',
    );

    String selectedColor = isEdit ? existingItem.tagColor : 'red';
    String selectedIcon = isEdit ? existingItem.iconName : 'calendar_month';
    bool statusAktif = isEdit ? existingItem.statusAktif : true;

    final colorOptions = [
      {'key': 'red', 'color': const Color(0xFFDC2626)},
      {'key': 'green', 'color': const Color(0xFF16A34A)},
      {'key': 'blue', 'color': const Color(0xFF2563EB)},
      {'key': 'amber', 'color': const Color(0xFFD97706)},
      {'key': 'purple', 'color': const Color(0xFF7C3AED)},
      {'key': 'teal', 'color': const Color(0xFF0D9488)},
    ];

    final iconOptions = [
      {'key': 'calendar_month', 'icon': LucideIcons.calendar, 'label': 'Kalender'},
      {'key': 'school', 'icon': LucideIcons.graduationCap, 'label': 'Edukasi'},
      {'key': 'info', 'icon': LucideIcons.info, 'label': 'Informasi'},
      {'key': 'campaign', 'icon': LucideIcons.megaphone, 'label': 'Pengumuman'},
      {'key': 'percent', 'icon': LucideIcons.percent, 'label': 'Keringanan'},
      {'key': 'notifications', 'icon': LucideIcons.bell, 'label': 'Lonceng'},
      {'key': 'account_balance', 'icon': LucideIcons.landmark, 'label': 'Pemda'},
    ];

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) {
          final previewModel = InfoEdukasiModel(
            id: 'preview',
            tag: tagCtrl.text.trim().isEmpty ? 'TAG' : tagCtrl.text.trim(),
            tagColor: selectedColor,
            title: titleCtrl.text.trim().isEmpty
                ? 'Judul Box Info...'
                : titleCtrl.text.trim(),
            ringkasan: ringkasanCtrl.text.trim(),
            kontenLengkap: kontenCtrl.text.trim(),
            iconName: selectedIcon,
          );

          return Dialog(
            backgroundColor: _HelpdeskPalette.cardSurface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            clipBehavior: Clip.antiAlias,
            insetPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 20,
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 660, maxHeight: 780),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Header
                  Container(
                    padding: const EdgeInsets.fromLTRB(22, 16, 14, 16),
                    color: _HelpdeskPalette.oxfordNavy,
                    child: Row(
                      children: [
                        const Icon(
                          LucideIcons.layoutGrid,
                          color: _HelpdeskPalette.gold,
                          size: 20,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            isEdit
                                ? 'Sunting Box Info & Edukasi'
                                : 'Tambah Box Info & Edukasi Baru',
                            style: GoogleFonts.inter(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w700,
                              color: _HelpdeskPalette.textOnDark,
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(
                            LucideIcons.x,
                            size: 18,
                            color: _HelpdeskPalette.textOnDarkMuted,
                          ),
                          onPressed: () => Navigator.pop(ctx),
                        ),
                      ],
                    ),
                  ),

                  Flexible(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(22),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Pratinjau Kartu di Beranda',
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: _HelpdeskPalette.textMuted,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Container(
                            width: double.infinity,
                            height: 112,
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: _HelpdeskPalette.bgSoftWhite,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: previewModel.primaryColor.withValues(
                                  alpha: 0.35,
                                ),
                              ),
                            ),
                            child: Stack(
                              children: [
                                Positioned(
                                  right: -4,
                                  bottom: -4,
                                  child: Icon(
                                    previewModel.iconData,
                                    size: 58,
                                    color: previewModel.primaryColor.withValues(
                                      alpha: 0.16,
                                    ),
                                  ),
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: previewModel.tagBgColor,
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: Text(
                                        previewModel.tag.toUpperCase(),
                                        style: GoogleFonts.inter(
                                          fontSize: 9.5,
                                          fontWeight: FontWeight.w700,
                                          color: previewModel.primaryColor,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      previewModel.title,
                                      style: GoogleFonts.inter(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w700,
                                        color: _HelpdeskPalette.deepBlack,
                                      ),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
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
                                flex: 2,
                                child: TextField(
                                  controller: tagCtrl,
                                  onChanged: (_) => setModalState(() {}),
                                  decoration: _inputDecoration(
                                    label: 'Label Tag *',
                                    hint: 'PENGINGAT / EDUKASI / INFO',
                                  ),
                                  style: GoogleFonts.inter(fontSize: 13),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: TextField(
                                  controller: urutanCtrl,
                                  keyboardType: TextInputType.number,
                                  decoration: _inputDecoration(
                                    label: 'Urutan',
                                    hint: '1, 2, 3...',
                                  ),
                                  style: GoogleFonts.inter(fontSize: 13),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          TextField(
                            controller: titleCtrl,
                            maxLines: 2,
                            onChanged: (_) => setModalState(() {}),
                            decoration: _inputDecoration(
                              label: 'Judul Box *',
                              hint: 'Contoh: Jatuh Tempo PBB\n30 September 2026',
                            ),
                            style: GoogleFonts.inter(fontSize: 13),
                          ),
                          const SizedBox(height: 14),

                          Text(
                            'Tema Warna',
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: _HelpdeskPalette.deepBlack,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: colorOptions.map((opt) {
                              final isSelected = selectedColor == opt['key'];
                              final clr = opt['color'] as Color;
                              return InkWell(
                                onTap: () => setModalState(
                                  () => selectedColor = opt['key'] as String,
                                ),
                                borderRadius: BorderRadius.circular(999),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 11,
                                    vertical: 7,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? _HelpdeskPalette.oxfordNavy
                                        : _HelpdeskPalette.tileSoft,
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(
                                      color: isSelected
                                          ? _HelpdeskPalette.gold
                                          : _HelpdeskPalette.platinum,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Container(
                                        width: 11,
                                        height: 11,
                                        decoration: BoxDecoration(
                                          color: clr,
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                      const SizedBox(width: 7),
                                      Text(
                                        opt['key']!.toString().toUpperCase(),
                                        style: GoogleFonts.inter(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: isSelected
                                              ? _HelpdeskPalette.gold
                                              : _HelpdeskPalette.oxfordNavy,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 14),

                          Text(
                            'Ikon Latar Belakang',
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: _HelpdeskPalette.deepBlack,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: iconOptions.map((opt) {
                              final isSelected = selectedIcon == opt['key'];
                              final ic = opt['icon'] as IconData;
                              return InkWell(
                                onTap: () => setModalState(
                                  () => selectedIcon = opt['key'] as String,
                                ),
                                borderRadius: BorderRadius.circular(999),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 11,
                                    vertical: 7,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? _HelpdeskPalette.oxfordNavy
                                        : _HelpdeskPalette.tileSoft,
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(
                                      color: isSelected
                                          ? _HelpdeskPalette.gold
                                          : _HelpdeskPalette.platinum,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        ic,
                                        size: 14,
                                        color: isSelected
                                            ? _HelpdeskPalette.gold
                                            : _HelpdeskPalette.oxfordNavy,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        opt['label'] as String,
                                        style: GoogleFonts.inter(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w600,
                                          color: isSelected
                                              ? _HelpdeskPalette.gold
                                              : _HelpdeskPalette.oxfordNavy,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 14),

                          TextField(
                            controller: ringkasanCtrl,
                            maxLines: 2,
                            decoration: _inputDecoration(
                              label: 'Ringkasan Singkat',
                              hint: 'Penjelasan ringkas 1-2 kalimat...',
                            ),
                            style: GoogleFonts.inter(fontSize: 13),
                          ),
                          const SizedBox(height: 14),
                          TextField(
                            controller: kontenCtrl,
                            maxLines: 4,
                            decoration: _inputDecoration(
                              label: 'Isi Informasi / Edukasi Lengkap',
                              hint:
                                  'Tuliskan rincian lengkap peraturan atau informasi PBB...',
                            ),
                            style: GoogleFonts.inter(fontSize: 13),
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Switch(
                                value: statusAktif,
                                activeThumbColor: _HelpdeskPalette.gold,
                                activeTrackColor: _HelpdeskPalette.oxfordNavy,
                                onChanged: (val) =>
                                    setModalState(() => statusAktif = val),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  statusAktif
                                      ? 'Tampilkan di Beranda Wajib Pajak (Aktif)'
                                      : 'Sembunyikan dari Beranda (Non-Aktif)',
                                  style: GoogleFonts.inter(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    color: statusAktif
                                        ? _HelpdeskPalette.success
                                        : _HelpdeskPalette.textMuted,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),

                  Container(
                    padding: const EdgeInsets.fromLTRB(22, 12, 22, 14),
                    decoration: const BoxDecoration(
                      color: _HelpdeskPalette.bgSoftWhite,
                      border: Border(
                        top: BorderSide(color: _HelpdeskPalette.platinum),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        OutlinedButton(
                          onPressed: () => Navigator.pop(ctx),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: _HelpdeskPalette.oxfordNavy,
                            side: const BorderSide(
                              color: _HelpdeskPalette.platinum,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          child: const Text('Batal'),
                        ),
                        const SizedBox(width: 10),
                        ElevatedButton.icon(
                          onPressed: () async {
                            final tag = tagCtrl.text.trim();
                            final title = titleCtrl.text.trim();
                            final ringkasan = ringkasanCtrl.text.trim();
                            final konten = kontenCtrl.text.trim();
                            final urutan =
                                int.tryParse(urutanCtrl.text.trim()) ?? 1;

                            if (title.isEmpty) {
                              _showSnack(
                                'Silakan masukkan judul box info.',
                                backgroundColor: _HelpdeskPalette.warning,
                              );
                              return;
                            }

                            if (isEdit) {
                              final updated = existingItem.copyWith(
                                tag: tag.isNotEmpty ? tag : 'INFO',
                                tagColor: selectedColor,
                                title: title,
                                ringkasan: ringkasan,
                                kontenLengkap: konten,
                                iconName: selectedIcon,
                                urutan: urutan,
                                statusAktif: statusAktif,
                              );
                              await InfoEdukasiService.instance.updateItem(
                                updated,
                              );
                              if (ctx.mounted) Navigator.pop(ctx);
                              _showSnack(
                                'Perubahan Box Info & Edukasi berhasil disimpan.',
                                backgroundColor: _HelpdeskPalette.success,
                              );
                            } else {
                              final newItem = InfoEdukasiModel(
                                id: 'box-${DateTime.now().millisecondsSinceEpoch}',
                                tag: tag.isNotEmpty ? tag : 'INFO',
                                tagColor: selectedColor,
                                title: title,
                                ringkasan: ringkasan,
                                kontenLengkap: konten,
                                iconName: selectedIcon,
                                urutan: urutan,
                                statusAktif: statusAktif,
                              );
                              await InfoEdukasiService.instance.addItem(
                                newItem,
                              );
                              if (ctx.mounted) Navigator.pop(ctx);
                              _showSnack(
                                'Box Info & Edukasi baru berhasil diterbitkan.',
                                backgroundColor: _HelpdeskPalette.success,
                              );
                            }
                          },
                          icon: const Icon(LucideIcons.check, size: 16),
                          label: Text(
                            isEdit ? 'Simpan Perubahan' : 'Terbitkan Box Baru',
                            style: GoogleFonts.inter(
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _HelpdeskPalette.gold,
                            foregroundColor: _HelpdeskPalette.deepBlack,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 12,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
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
      ),
    ).whenComplete(() {
      Future<void>.delayed(const Duration(milliseconds: 500), () {
        tagCtrl.dispose();
        titleCtrl.dispose();
        ringkasanCtrl.dispose();
        kontenCtrl.dispose();
        urutanCtrl.dispose();
      });
    });
  }

  void _confirmDeleteBox(InfoEdukasiModel item) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _HelpdeskPalette.cardSurface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            const Icon(
              LucideIcons.alertTriangle,
              color: _HelpdeskPalette.danger,
              size: 20,
            ),
            const SizedBox(width: 8),
            Text(
              'Hapus Box Edukasi?',
              style: GoogleFonts.inter(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: _HelpdeskPalette.deepBlack,
              ),
            ),
          ],
        ),
        content: Text(
          'Apakah Anda yakin ingin menghapus box "${item.title.replaceAll('\n', ' ')}" dari beranda?',
          style: GoogleFonts.inter(
            fontSize: 13,
            color: _HelpdeskPalette.oxfordNavy,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              'Batal',
              style: GoogleFonts.inter(color: _HelpdeskPalette.textMuted),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await InfoEdukasiService.instance.deleteItem(item.id);
              _showSnack(
                'Box info berhasil dihapus.',
                backgroundColor: _HelpdeskPalette.danger,
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: _HelpdeskPalette.danger,
              foregroundColor: _HelpdeskPalette.textOnDark,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
  }

  void _showAddFaqDialog() {
    final qCtrl = TextEditingController();
    final aCtrl = TextEditingController();
    final cCtrl = TextEditingController(text: 'Umum');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _HelpdeskPalette.cardSurface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Tambah Tanya Jawab (FAQ) Baru',
          style: GoogleFonts.inter(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: _HelpdeskPalette.deepBlack,
          ),
        ),
        content: SizedBox(
          width: 440,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: cCtrl,
                decoration: _inputDecoration(
                  label: 'Kategori',
                  hint: 'Misal: Pembayaran, e-SPPT',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: qCtrl,
                decoration: _inputDecoration(label: 'Pertanyaan'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: aCtrl,
                maxLines: 3,
                decoration: _inputDecoration(label: 'Jawaban'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              'Batal',
              style: GoogleFonts.inter(color: _HelpdeskPalette.textMuted),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              if (qCtrl.text.isNotEmpty && aCtrl.text.isNotEmpty) {
                setState(() {
                  _faqList.add({
                    'category': cCtrl.text.trim().isEmpty
                        ? 'Umum'
                        : cCtrl.text.trim(),
                    'question': qCtrl.text.trim(),
                    'answer': aCtrl.text.trim(),
                  });
                });
                Navigator.pop(ctx);
                _showSnack(
                  'FAQ baru berhasil ditambahkan.',
                  backgroundColor: _HelpdeskPalette.success,
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: _HelpdeskPalette.gold,
              foregroundColor: _HelpdeskPalette.deepBlack,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: Text(
              'Simpan',
              style: GoogleFonts.inter(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    ).whenComplete(() {
      Future<void>.delayed(const Duration(milliseconds: 500), () {
        qCtrl.dispose();
        aCtrl.dispose();
        cCtrl.dispose();
      });
    });
  }

  void _showEditHotlineDialog() {
    final waCtrl = TextEditingController(text: _hotlineWa);
    final telpCtrl = TextEditingController(text: _hotlineTelp);
    final jamCtrl = TextEditingController(text: _hotlineJam);
    final alamatCtrl = TextEditingController(text: _hotlineAlamat);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _HelpdeskPalette.cardSurface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Sunting Kontak & Hotline BPKPAD',
          style: GoogleFonts.inter(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: _HelpdeskPalette.deepBlack,
          ),
        ),
        content: SizedBox(
          width: 440,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: waCtrl,
                  decoration: _inputDecoration(label: 'Nomor WhatsApp Helpdesk'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: telpCtrl,
                  decoration: _inputDecoration(label: 'Nomor Telepon Kantor'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: jamCtrl,
                  decoration: _inputDecoration(label: 'Jam Operasional Layanan'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: alamatCtrl,
                  maxLines: 2,
                  decoration: _inputDecoration(label: 'Alamat Kantor Fisik'),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              'Batal',
              style: GoogleFonts.inter(color: _HelpdeskPalette.textMuted),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              setState(() {
                _hotlineWa = waCtrl.text.trim();
                _hotlineTelp = telpCtrl.text.trim();
                _hotlineJam = jamCtrl.text.trim();
                _hotlineAlamat = alamatCtrl.text.trim();
              });
              Navigator.pop(ctx);
              _showSnack(
                'Kontak hotline berhasil diperbarui.',
                backgroundColor: _HelpdeskPalette.success,
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: _HelpdeskPalette.gold,
              foregroundColor: _HelpdeskPalette.deepBlack,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: Text(
              'Simpan',
              style: GoogleFonts.inter(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    ).whenComplete(() {
      Future<void>.delayed(const Duration(milliseconds: 500), () {
        waCtrl.dispose();
        telpCtrl.dispose();
        jamCtrl.dispose();
        alamatCtrl.dispose();
      });
    });
  }
}
