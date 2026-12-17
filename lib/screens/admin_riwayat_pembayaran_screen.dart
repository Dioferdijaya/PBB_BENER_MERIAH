import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:pbb_mobile/services/midtrans_service.dart';

/// Palet "Black and Gold Elegance" selaras dengan DashboardScreen
/// (latar soft off-white, tanpa #FFFFFF murni).
class _AdminRiwayatPalette {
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

class AdminRiwayatPembayaranScreen extends StatefulWidget {
  const AdminRiwayatPembayaranScreen({super.key});

  @override
  State<AdminRiwayatPembayaranScreen> createState() =>
      _AdminRiwayatPembayaranScreenState();
}

class _AdminRiwayatPembayaranScreenState
    extends State<AdminRiwayatPembayaranScreen> {
  final _supabase = Supabase.instance.client;
  final _currencyFormat = NumberFormat('#,###', 'id_ID');
  final _searchController = TextEditingController();

  bool _isLoading = true;
  String _selectedMetodeFilter = 'Semua';
  String _selectedStatusFilter = 'Semua';

  List<Map<String, dynamic>> _transaksiList = [];

  static const List<String> _metodeFilters = [
    'Semua',
    'Loket',
    'QRIS',
    'Bank',
    'E-Wallet',
  ];

  static const List<String> _statusFilters = [
    'Semua',
    'Berhasil',
    'Menunggu',
    'Gagal',
  ];

  @override
  void initState() {
    super.initState();
    _fetchTransaksi();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _showSnack(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              isError ? LucideIcons.alertTriangle : LucideIcons.checkCircle2,
              color: isError
                  ? _AdminRiwayatPalette.textOnDark
                  : _AdminRiwayatPalette.gold,
              size: 18,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: _AdminRiwayatPalette.textOnDark,
                ),
              ),
            ),
          ],
        ),
        backgroundColor: isError
            ? _AdminRiwayatPalette.danger
            : _AdminRiwayatPalette.oxfordNavy,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  Future<void> _fetchTransaksi() async {
    setState(() => _isLoading = true);
    try {
      final res = await _supabase
          .from('transaksi_pembayaran')
          .select('''
            *,
            wajib_pajak:wajib_pajak_id(nama_lengkap, nik, no_hp),
            tagihan:tagihan_id(
              tahun_pajak,
              pokok_pajak,
              denda,
              objek_pajak:objek_pajak_id(nop, alamat_objek)
            )
          ''')
          .order('tanggal_pembayaran', ascending: false);

      if (mounted) {
        setState(() {
          _transaksiList = List<Map<String, dynamic>>.from(res);
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error fetching transaksi admin: $e');
      if (mounted) {
        setState(() => _isLoading = false);
        _showSnack('Gagal memuat log transaksi: $e', isError: true);
      }
    }
  }

  double _resolveTotalAmount(Map<String, dynamic> tx) {
    final totalBayar =
        (num.tryParse(tx['total_bayar']?.toString() ?? '0') ?? 0).toDouble();
    if (totalBayar > 0) return totalBayar;
    return (num.tryParse(tx['jumlah_dibayar']?.toString() ?? '0') ?? 0)
        .toDouble();
  }

  List<Map<String, dynamic>> get _filteredTransaksi {
    final query = _searchController.text.trim().toLowerCase();

    return _transaksiList.where((tx) {
      final metode = (tx['metode_pembayaran'] ?? '').toString().toLowerCase();
      final status = (tx['status'] ?? '').toString().toLowerCase();

      // Filter Metode
      if (_selectedMetodeFilter != 'Semua') {
        final filterNorm = _selectedMetodeFilter
            .toLowerCase()
            .replaceAll('-', '')
            .replaceAll(' ', '_');
        if (_selectedMetodeFilter == 'E-Wallet') {
          final isEwallet = metode.contains('ewallet') ||
              metode.contains('gopay') ||
              metode.contains('ovo') ||
              metode.contains('dana') ||
              metode.contains('shopee');
          if (!isEwallet) return false;
        } else if (_selectedMetodeFilter == 'Bank') {
          if (!metode.contains('bank') && !metode.contains('va')) return false;
        } else if (!metode.contains(filterNorm)) {
          return false;
        }
      }

      // Filter Status
      if (_selectedStatusFilter == 'Berhasil') {
        if (status != 'berhasil' && status != 'lunas') return false;
      } else if (_selectedStatusFilter == 'Menunggu') {
        if (!status.contains('menunggu') && status != 'pending') return false;
      } else if (_selectedStatusFilter == 'Gagal') {
        if (status == 'berhasil' ||
            status == 'lunas' ||
            status.contains('menunggu') ||
            status == 'pending') {
          return false;
        }
      }

      if (query.isEmpty) return true;

      final noTrx = (tx['nomor_transaksi'] ?? '').toString().toLowerCase();
      final wp = tx['wajib_pajak'] as Map<String, dynamic>?;
      final namaWp = (wp?['nama_lengkap'] ?? '').toString().toLowerCase();
      final tagihan = tx['tagihan'] as Map<String, dynamic>?;
      final op = tagihan?['objek_pajak'] as Map<String, dynamic>?;
      final nop = (op?['nop'] ?? '').toString().toLowerCase();

      return noTrx.contains(query) ||
          namaWp.contains(query) ||
          nop.contains(query);
    }).toList();
  }

  // Summary Metrics
  double get _totalPenerimaan {
    double total = 0;
    for (final tx in _transaksiList) {
      final st = (tx['status'] ?? '').toString().toLowerCase();
      if (st == 'berhasil' || st == 'lunas') {
        total += _resolveTotalAmount(tx);
      }
    }
    return total;
  }

  int get _countBerhasil => _transaksiList.where((tx) {
        final st = (tx['status'] ?? '').toString().toLowerCase();
        return st == 'berhasil' || st == 'lunas';
      }).length;

  int get _countPendingVerifikasi => _transaksiList.where((tx) {
        final st = (tx['status'] ?? '').toString().toLowerCase();
        return st == 'menunggu_verifikasi' || st == 'pending';
      }).length;

  int get _countLoket => _transaksiList
      .where((tx) => (tx['metode_pembayaran'] ?? '')
          .toString()
          .toLowerCase()
          .contains('loket'))
      .length;

  int get _countDigital => _transaksiList
      .where((tx) => !(tx['metode_pembayaran'] ?? '')
          .toString()
          .toLowerCase()
          .contains('loket'))
      .length;

  String _formatNop(String? nop) {
    if (nop == null || nop.isEmpty) return '-';
    if (nop.length != 18) return nop;
    return '${nop.substring(0, 2)}.${nop.substring(2, 4)}.${nop.substring(4, 7)}.'
        '${nop.substring(7, 10)}.${nop.substring(10, 13)}-${nop.substring(13, 17)}.${nop.substring(17)}';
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

  String _formatMetodeLabel(String? raw) {
    if (raw == null) return '-';
    switch (raw.toLowerCase()) {
      case 'loket_tunai':
      case 'loket':
        return 'Loket Tunai';
      case 'loket_qris':
        return 'QRIS Loket';
      case 'loket_edc':
        return 'EDC / Debit';
      case 'qris':
        return 'QRIS Dinamis';
      case 'bank_aceh':
      case 'bank_aceh_va':
        return 'Bank Aceh Syariah';
      case 'bank_transfer':
      case 'va_bank_aceh':
      case 'va_bsi':
        return 'Virtual Account';
      case 'ewallet':
      case 'gopay':
      case 'ovo':
      case 'dana':
        return 'E-Wallet';
      default:
        return raw.toUpperCase().replaceAll('_', ' ');
    }
  }

  IconData _getMetodeIcon(String? raw) {
    final l = (raw ?? '').toLowerCase();
    if (l.contains('loket')) return LucideIcons.banknote;
    if (l.contains('qris')) return LucideIcons.qrCode;
    if (l.contains('bank') || l.contains('va')) return LucideIcons.landmark;
    return LucideIcons.wallet;
  }

  void _showDetailTransaksiDialog(Map<String, dynamic> tx) {
    final wp = tx['wajib_pajak'] as Map<String, dynamic>?;
    final namaWp = (wp?['nama_lengkap'] ?? 'Wajib Pajak').toString();
    final noHp = (wp?['no_hp'] ?? '-').toString();
    final tagihan = tx['tagihan'] as Map<String, dynamic>?;
    final tahunPajak = (tagihan?['tahun_pajak'] ?? '-').toString();
    final op = tagihan?['objek_pajak'] as Map<String, dynamic>?;
    final nop = _formatNop(op?['nop']?.toString());
    final alamat = (op?['alamat_objek'] ?? '-').toString();

    final pokok =
        (num.tryParse(tx['jumlah_dibayar']?.toString() ?? '0') ?? 0).toInt();
    final admin =
        (num.tryParse(tx['biaya_admin']?.toString() ?? '0') ?? 0).toInt();
    final total = _resolveTotalAmount(tx).toInt();

    final rawStatus = (tx['status'] ?? 'berhasil').toString().toLowerCase();
    final isPendingVerification = rawStatus == 'menunggu_verifikasi';
    final isLunas = rawStatus == 'berhasil' || rawStatus == 'lunas';

    final gatewayResp = tx['payment_gateway_response'] is Map
        ? tx['payment_gateway_response'] as Map
        : null;
    final base64Bukti = gatewayResp?['bukti_transfer_base64']?.toString();
    final namaBukti = gatewayResp?['bukti_transfer_nama']?.toString();

    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: _AdminRiwayatPalette.cardSurface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 540),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: _AdminRiwayatPalette.oxfordNavy,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        LucideIcons.receipt,
                        color: _AdminRiwayatPalette.gold,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            (tx['nomor_transaksi'] ?? '-').toString(),
                            style: GoogleFonts.robotoMono(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: _AdminRiwayatPalette.deepBlack,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            _formatDate(
                              tx['tanggal_pembayaran'] ?? tx['created_at'],
                            ),
                            style: GoogleFonts.inter(
                              fontSize: 11.5,
                              color: _AdminRiwayatPalette.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    _buildStatusBadge(rawStatus),
                  ],
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 14),
                  child: Divider(
                    height: 1,
                    color: _AdminRiwayatPalette.platinum,
                  ),
                ),

                // Detail Block
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: _AdminRiwayatPalette.tileSoft,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: _AdminRiwayatPalette.platinum),
                  ),
                  child: Column(
                    children: [
                      _buildModalRow('Wajib Pajak', namaWp),
                      _buildModalRow('Kontak', noHp),
                      _buildModalRow('NOP Objek Pajak', nop),
                      _buildModalRow('Alamat Objek', alamat),
                      _buildModalRow('Tahun Pajak', tahunPajak),
                      _buildModalRow(
                        'Kanal Pembayaran',
                        _formatMetodeLabel(tx['metode_pembayaran']?.toString()),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // Nominal Breakdown
                _buildModalRow(
                  'Pokok Pembayaran',
                  'Rp ${_currencyFormat.format(pokok)}',
                ),
                _buildModalRow(
                  'Biaya Administrasi',
                  'Rp ${_currencyFormat.format(admin)}',
                ),
                const SizedBox(height: 10),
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
                        _AdminRiwayatPalette.oxfordNavy,
                        _AdminRiwayatPalette.deepBlack,
                      ],
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Total Pembayaran Sah',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: _AdminRiwayatPalette.textOnDark,
                        ),
                      ),
                      Text(
                        'Rp ${_currencyFormat.format(total)}',
                        style: GoogleFonts.inter(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: _AdminRiwayatPalette.gold,
                        ),
                      ),
                    ],
                  ),
                ),

                if (base64Bukti != null) ...[
                  const SizedBox(height: 16),
                  Text(
                    'Lampiran Bukti Transfer Wajib Pajak',
                    style: GoogleFonts.inter(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: _AdminRiwayatPalette.deepBlack,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: _AdminRiwayatPalette.tileSoft,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: _AdminRiwayatPalette.platinum),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              LucideIcons.fileCheck2,
                              size: 16,
                              color: _AdminRiwayatPalette.success,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                namaBukti ?? 'struk_transfer.jpg',
                                style: GoogleFonts.inter(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: _AdminRiwayatPalette.deepBlack,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                        if (base64Bukti.startsWith('data:image')) ...[
                          const SizedBox(height: 10),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.memory(
                              base64Decode(base64Bukti.split(',').last),
                              height: 160,
                              width: double.infinity,
                              fit: BoxFit.contain,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 20),

                if (isPendingVerification)
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            Navigator.pop(ctx);
                            final ok = await MidtransService.instance
                                .adminVerifyTransaction(
                              orderId: tx['nomor_transaksi'],
                              tagihanId: tx['tagihan_id']?.toString(),
                              approve: false,
                            );
                            if (ok) {
                              _fetchTransaksi();
                              _showSnack(
                                'Pembayaran berhasil DITOLAK.',
                                isError: true,
                              );
                            }
                          },
                          icon: const Icon(LucideIcons.x, size: 15),
                          label: const Text('Tolak'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: _AdminRiwayatPalette.danger,
                            side: const BorderSide(
                              color: _AdminRiwayatPalette.danger,
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 2,
                        child: ElevatedButton.icon(
                          onPressed: () async {
                            Navigator.pop(ctx);
                            final ok = await MidtransService.instance
                                .adminVerifyTransaction(
                              orderId: tx['nomor_transaksi'],
                              tagihanId: tx['tagihan_id']?.toString(),
                              approve: true,
                            );
                            if (ok) {
                              _fetchTransaksi();
                              _showSnack(
                                'Pembayaran berhasil DISAHKAN & LUNAS!',
                              );
                            }
                          },
                          icon: const Icon(LucideIcons.checkCheck, size: 16),
                          label: const Text('Sahkan (Lunas)'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _AdminRiwayatPalette.gold,
                            foregroundColor: _AdminRiwayatPalette.deepBlack,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(vertical: 12),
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
                else
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(ctx),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: isLunas
                            ? _AdminRiwayatPalette.oxfordNavy
                            : _AdminRiwayatPalette.gold,
                        foregroundColor: isLunas
                            ? _AdminRiwayatPalette.gold
                            : _AdminRiwayatPalette.deepBlack,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        'Tutup',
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
        ),
      ),
    );
  }

  Widget _buildModalRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3.5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 11.5,
              color: _AdminRiwayatPalette.textMuted,
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: GoogleFonts.inter(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: _AdminRiwayatPalette.deepBlack,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusBadge(String rawStatus) {
    final lower = rawStatus.toLowerCase();
    final bool isSuccess = lower == 'berhasil' || lower == 'lunas';
    final bool isPending =
        lower == 'menunggu_verifikasi' || lower == 'pending';

    Color bg = _AdminRiwayatPalette.dangerSurface;
    Color fg = _AdminRiwayatPalette.danger;
    String text = rawStatus.toUpperCase().replaceAll('_', ' ');

    if (isSuccess) {
      bg = _AdminRiwayatPalette.successSurface;
      fg = _AdminRiwayatPalette.success;
      text = 'BERHASIL';
    } else if (isPending) {
      bg = _AdminRiwayatPalette.gold.withValues(alpha: 0.16);
      fg = _AdminRiwayatPalette.goldDark;
      text = lower == 'menunggu_verifikasi' ? 'VERIFIKASI' : 'PENDING';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: fg.withValues(alpha: 0.25)),
      ),
      child: Text(
        text,
        style: GoogleFonts.inter(
          fontSize: 9.5,
          fontWeight: FontWeight.w700,
          color: fg,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredTransaksi;

    return Scaffold(
      backgroundColor: _AdminRiwayatPalette.bgSoftWhite,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final bool isDesktop = constraints.maxWidth >= 900;
            final double hPad = isDesktop ? 28 : 16;

            return Column(
              children: [
                _buildTopBar(hPad: hPad),
                Expanded(
                  child: RefreshIndicator(
                    color: _AdminRiwayatPalette.gold,
                    backgroundColor: _AdminRiwayatPalette.oxfordNavy,
                    onRefresh: _fetchTransaksi,
                    child: SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(
                        parent: BouncingScrollPhysics(),
                      ),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 1200),
                          child: Padding(
                            padding: EdgeInsets.fromLTRB(hPad, 16, hPad, 28),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                // ── 1. Hero Summary Banner (Penerimaan + Kanal) ──
                                _buildHeroSummary(isDesktop: isDesktop),
                                const SizedBox(height: 18),

                                // ── 2. Search & Filter Card ──
                                _buildFilterToolbar(isDesktop: isDesktop),
                                const SizedBox(height: 18),

                                // ── 3. List / Table Transaksi ──
                                _buildTransactionListCard(
                                  filtered: filtered,
                                  isDesktop: isDesktop,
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
  // ── 1. Top Minimal Bar ──
  // ══════════════════════════════════════════
  Widget _buildTopBar({required double hPad}) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: hPad, vertical: 12),
      decoration: const BoxDecoration(
        color: _AdminRiwayatPalette.cardSurface,
        border: Border(
          bottom: BorderSide(color: _AdminRiwayatPalette.platinum, width: 1),
        ),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1200),
          child: Row(
            children: [
              GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: _AdminRiwayatPalette.tileSoft,
                    shape: BoxShape.circle,
                    border: Border.all(color: _AdminRiwayatPalette.platinum),
                  ),
                  child: const Icon(
                    LucideIcons.arrowLeft,
                    size: 18,
                    color: _AdminRiwayatPalette.oxfordNavy,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Riwayat Pembayaran',
                      style: GoogleFonts.inter(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w700,
                        color: _AdminRiwayatPalette.deepBlack,
                        letterSpacing: -0.2,
                      ),
                    ),
                    Text(
                      'Audit Kas & Rekonsiliasi • BPKPAD Bener Meriah',
                      style: GoogleFonts.inter(
                        fontSize: 11.5,
                        color: _AdminRiwayatPalette.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Tooltip(
                message: 'Muat ulang log transaksi',
                child: GestureDetector(
                  onTap: _fetchTransaksi,
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: const BoxDecoration(
                      color: _AdminRiwayatPalette.oxfordNavy,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      LucideIcons.refreshCw,
                      size: 17,
                      color: _AdminRiwayatPalette.gold,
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
  Widget _buildHeroSummary({required bool isDesktop}) {
    final statsRow = Row(
      children: [
        _buildHeroStatPill('$_countLoket', 'Loket Kantor'),
        const SizedBox(width: 10),
        _buildHeroStatPill('$_countDigital', 'Kanal Digital'),
        const SizedBox(width: 10),
        _buildHeroStatPill(
          '$_countPendingVerifikasi',
          'Verifikasi',
          highlight: _countPendingVerifikasi > 0,
        ),
      ],
    );

    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            _AdminRiwayatPalette.oxfordNavy,
            _AdminRiwayatPalette.deepBlack,
          ],
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: _AdminRiwayatPalette.deepBlack.withValues(alpha: 0.14),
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
                width: 144,
                height: 144,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _AdminRiwayatPalette.gold.withValues(alpha: 0.14),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.all(isDesktop ? 24 : 18),
              child: isDesktop
                  ? Row(
                      children: [
                        Expanded(flex: 6, child: _buildHeroRevenueText()),
                        const SizedBox(width: 24),
                        Expanded(flex: 5, child: statsRow),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildHeroRevenueText(),
                        const SizedBox(height: 16),
                        statsRow,
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeroRevenueText() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
          decoration: BoxDecoration(
            color: _AdminRiwayatPalette.gold.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: _AdminRiwayatPalette.gold.withValues(alpha: 0.4),
            ),
          ),
          child: Text(
            'TOTAL PENERIMAAN KAS SAH',
            style: GoogleFonts.inter(
              fontSize: 9.5,
              fontWeight: FontWeight.w700,
              color: _AdminRiwayatPalette.gold,
              letterSpacing: 0.6,
            ),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          _isLoading
              ? '...'
              : 'Rp ${_currencyFormat.format(_totalPenerimaan.toInt())}',
          style: GoogleFonts.inter(
            fontSize: 26,
            fontWeight: FontWeight.w700,
            color: _AdminRiwayatPalette.textOnDark,
            letterSpacing: -0.6,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          '$_countBerhasil transaksi terkonfirmasi lunas dari ${_transaksiList.length} total log.',
          style: GoogleFonts.inter(
            fontSize: 11.5,
            color: _AdminRiwayatPalette.textOnDarkMuted,
          ),
        ),
      ],
    );
  }

  Widget _buildHeroStatPill(
    String value,
    String label, {
    bool highlight = false,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        decoration: BoxDecoration(
          color: highlight
              ? _AdminRiwayatPalette.gold.withValues(alpha: 0.16)
              : _AdminRiwayatPalette.textOnDark.withValues(alpha: 0.07),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: highlight
                ? _AdminRiwayatPalette.gold.withValues(alpha: 0.5)
                : _AdminRiwayatPalette.gold.withValues(alpha: 0.2),
          ),
        ),
        child: Column(
          children: [
            Text(
              _isLoading ? '-' : value,
              style: GoogleFonts.inter(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: _AdminRiwayatPalette.gold,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.inter(
                fontSize: 10.5,
                color: _AdminRiwayatPalette.textOnDarkMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ══════════════════════════════════════════
  // ── 3. Search & Filter Toolbar ──
  // ══════════════════════════════════════════
  Widget _buildFilterToolbar({required bool isDesktop}) {
    final searchField = Container(
      height: 44,
      decoration: BoxDecoration(
        color: _AdminRiwayatPalette.tileSoft,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: _AdminRiwayatPalette.platinum),
      ),
      child: TextField(
        controller: _searchController,
        onChanged: (_) => setState(() {}),
        style: GoogleFonts.inter(
          fontSize: 13,
          color: _AdminRiwayatPalette.deepBlack,
        ),
        decoration: InputDecoration(
          isDense: true,
          hintText: 'Cari No. Transaksi, NOP, atau Nama Wajib Pajak...',
          hintStyle: GoogleFonts.inter(
            fontSize: 12.5,
            color: _AdminRiwayatPalette.textMuted,
          ),
          prefixIcon: const Icon(
            LucideIcons.search,
            size: 17,
            color: _AdminRiwayatPalette.textMuted,
          ),
          suffixIcon: _searchController.text.isNotEmpty
              ? IconButton(
                  icon: const Icon(
                    LucideIcons.x,
                    size: 16,
                    color: _AdminRiwayatPalette.textMuted,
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
    );

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _AdminRiwayatPalette.cardSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _AdminRiwayatPalette.platinum),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isDesktop)
            Row(
              children: [
                Expanded(flex: 5, child: searchField),
                const SizedBox(width: 14),
                Wrap(
                  spacing: 6,
                  children: _statusFilters.map((st) {
                    final active = _selectedStatusFilter == st;
                    return _buildFilterPill(
                      label: st,
                      isActive: active,
                      onTap: () => setState(() => _selectedStatusFilter = st),
                    );
                  }).toList(),
                ),
              ],
            )
          else ...[
            searchField,
            const SizedBox(height: 10),
            SizedBox(
              height: 34,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _statusFilters.length,
                separatorBuilder: (_, _) => const SizedBox(width: 6),
                itemBuilder: (_, i) {
                  final st = _statusFilters[i];
                  return _buildFilterPill(
                    label: st,
                    isActive: _selectedStatusFilter == st,
                    onTap: () => setState(() => _selectedStatusFilter = st),
                  );
                },
              ),
            ),
          ],
          const SizedBox(height: 10),
          SizedBox(
            height: 34,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _metodeFilters.length,
              separatorBuilder: (_, _) => const SizedBox(width: 6),
              itemBuilder: (_, i) {
                final m = _metodeFilters[i];
                final active = _selectedMetodeFilter == m;
                return _buildFilterPill(
                  label: m == 'Semua' ? 'Semua Kanal' : m,
                  isActive: active,
                  onTap: () => setState(() => _selectedMetodeFilter = m),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterPill({
    required String label,
    required bool isActive,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
        decoration: BoxDecoration(
          color: isActive
              ? _AdminRiwayatPalette.oxfordNavy
              : _AdminRiwayatPalette.tileSoft,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isActive
                ? _AdminRiwayatPalette.oxfordNavy
                : _AdminRiwayatPalette.platinum,
          ),
        ),
        child: Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 11.5,
            fontWeight: isActive ? FontWeight.w700 : FontWeight.w600,
            color: isActive
                ? _AdminRiwayatPalette.gold
                : _AdminRiwayatPalette.oxfordNavy,
          ),
        ),
      ),
    );
  }

  // ══════════════════════════════════════════
  // ── 4. Daftar Transaksi Card ──
  // ══════════════════════════════════════════
  Widget _buildTransactionListCard({
    required List<Map<String, dynamic>> filtered,
    required bool isDesktop,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _AdminRiwayatPalette.cardSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _AdminRiwayatPalette.platinum),
        boxShadow: [
          BoxShadow(
            color: _AdminRiwayatPalette.deepBlack.withValues(alpha: 0.025),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 4,
                    height: 18,
                    decoration: BoxDecoration(
                      color: _AdminRiwayatPalette.gold,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Daftar Transaksi (${filtered.length})',
                    style: GoogleFonts.inter(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: _AdminRiwayatPalette.deepBlack,
                    ),
                  ),
                ],
              ),
              Text(
                'Urutkan: Terbaru',
                style: GoogleFonts.inter(
                  fontSize: 11.5,
                  color: _AdminRiwayatPalette.textMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (_isLoading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: Center(
                child: CircularProgressIndicator(
                  strokeWidth: 2.4,
                  color: _AdminRiwayatPalette.gold,
                ),
              ),
            )
          else if (filtered.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 36),
              child: Center(
                child: Column(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: _AdminRiwayatPalette.oxfordNavy,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        LucideIcons.inbox,
                        size: 22,
                        color: _AdminRiwayatPalette.gold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Tidak ada riwayat transaksi yang cocok',
                      style: GoogleFonts.inter(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: _AdminRiwayatPalette.deepBlack,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Coba ubah filter kanal, status, atau kata kunci pencarian.',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        color: _AdminRiwayatPalette.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            Column(
              children: List.generate(filtered.length, (idx) {
                final tx = filtered[idx];
                return Padding(
                  padding: EdgeInsets.only(
                    bottom: idx < filtered.length - 1 ? 10 : 0,
                  ),
                  child: _buildTransactionRow(tx, isDesktop: isDesktop),
                );
              }),
            ),
        ],
      ),
    );
  }

  Widget _buildTransactionRow(
    Map<String, dynamic> tx, {
    required bool isDesktop,
  }) {
    final wp = tx['wajib_pajak'] as Map<String, dynamic>?;
    final namaWp = (wp?['nama_lengkap'] ?? 'Wajib Pajak').toString();
    final tagihan = tx['tagihan'] as Map<String, dynamic>?;
    final op = tagihan?['objek_pajak'] as Map<String, dynamic>?;
    final nop = _formatNop(op?['nop']?.toString());
    final total = _resolveTotalAmount(tx).toInt();
    final status = (tx['status'] ?? 'berhasil').toString();
    final metode = tx['metode_pembayaran']?.toString();
    final nomorTrx = (tx['nomor_transaksi'] ?? '-').toString();
    final tanggal = _formatDate(tx['tanggal_pembayaran'] ?? tx['created_at']);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _showDetailTransaksiDialog(tx),
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: _AdminRiwayatPalette.tileSoft,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: _AdminRiwayatPalette.platinum),
          ),
          child: isDesktop
              ? Row(
                  children: [
                    // Ikon biru gelap garis kuning emas
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: _AdminRiwayatPalette.oxfordNavy,
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: Icon(
                        _getMetodeIcon(metode),
                        size: 18,
                        color: _AdminRiwayatPalette.gold,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 3,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            nomorTrx,
                            style: GoogleFonts.robotoMono(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: _AdminRiwayatPalette.deepBlack,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            tanggal,
                            style: GoogleFonts.inter(
                              fontSize: 11,
                              color: _AdminRiwayatPalette.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 3,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            namaWp,
                            style: GoogleFonts.inter(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: _AdminRiwayatPalette.deepBlack,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            nop,
                            style: GoogleFonts.robotoMono(
                              fontSize: 11,
                              color: _AdminRiwayatPalette.textMuted,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: Text(
                        _formatMetodeLabel(metode),
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: _AdminRiwayatPalette.oxfordNavy,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: Text(
                        'Rp ${_currencyFormat.format(total)}',
                        style: GoogleFonts.inter(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: _AdminRiwayatPalette.deepBlack,
                        ),
                        textAlign: TextAlign.right,
                      ),
                    ),
                    const SizedBox(width: 14),
                    _buildStatusBadge(status),
                    const SizedBox(width: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: _AdminRiwayatPalette.oxfordNavy,
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: Text(
                        'Detail',
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: _AdminRiwayatPalette.gold,
                        ),
                      ),
                    ),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: _AdminRiwayatPalette.oxfordNavy,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            _getMetodeIcon(metode),
                            size: 17,
                            color: _AdminRiwayatPalette.gold,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                namaWp,
                                style: GoogleFonts.inter(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: _AdminRiwayatPalette.deepBlack,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                nomorTrx,
                                style: GoogleFonts.robotoMono(
                                  fontSize: 11,
                                  color: _AdminRiwayatPalette.textMuted,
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
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            '${_formatMetodeLabel(metode)} • $tanggal',
                            style: GoogleFonts.inter(
                              fontSize: 11,
                              color: _AdminRiwayatPalette.textMuted,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Rp ${_currencyFormat.format(total)}',
                          style: GoogleFonts.inter(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: _AdminRiwayatPalette.deepBlack,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
