import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pbb_mobile/services/lokasi_bayar_service.dart';
import 'package:url_launcher/url_launcher.dart';

class _AdminLokasiPalette {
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
  static const Color dangerSurface = Color(0xFFFDF2F2);
}

class AdminLokasiBayarScreen extends StatefulWidget {
  const AdminLokasiBayarScreen({super.key});

  @override
  State<AdminLokasiBayarScreen> createState() => _AdminLokasiBayarScreenState();
}

class _AdminLokasiBayarScreenState extends State<AdminLokasiBayarScreen> {
  final _service = LokasiBayarService.instance;
  final TextEditingController _searchController = TextEditingController();

  // Filter status: 'semua', 'aktif', 'nonaktif'
  String _statusFilter = 'semua';
  // Filter kategori: 'Semua' atau kategoriOptions
  String _kategoriFilter = 'Semua';

  @override
  void initState() {
    super.initState();
    _service.addListener(_onServiceChanged);
    _service.loadFromSupabase();
  }

  @override
  void dispose() {
    _service.removeListener(_onServiceChanged);
    _searchController.dispose();
    super.dispose();
  }

  void _onServiceChanged() {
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
            color: _AdminLokasiPalette.textOnDark,
          ),
        ),
        backgroundColor: backgroundColor ?? _AdminLokasiPalette.oxfordNavy,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  List<LokasiBayarModel> get _filteredItems {
    final query = _searchController.text.trim().toLowerCase();
    return _service.items.where((item) {
      if (_statusFilter == 'aktif' && !item.statusAktif) return false;
      if (_statusFilter == 'nonaktif' && item.statusAktif) return false;
      if (_kategoriFilter != 'Semua' && item.kategori != _kategoriFilter) {
        return false;
      }

      if (query.isEmpty) return true;
      return item.namaSingkat.toLowerCase().contains(query) ||
          item.namaLengkap.toLowerCase().contains(query) ||
          item.alamatLengkap.toLowerCase().contains(query) ||
          item.kecamatan.toLowerCase().contains(query) ||
          item.kategori.toLowerCase().contains(query) ||
          item.layanan.any((l) => l.toLowerCase().contains(query));
    }).toList();
  }

  Future<void> _openGoogleMaps(double lat, double lng) async {
    final uri = Uri.parse(
      'https://www.google.com/maps/search/?api=1&query=$lat,$lng',
    );
    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched && mounted) {
        await launchUrl(uri, mode: LaunchMode.platformDefault);
      }
    } catch (e) {
      _showSnack(
        'Tidak dapat membuka Google Maps: $e',
        backgroundColor: _AdminLokasiPalette.danger,
      );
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
      fillColor: _AdminLokasiPalette.tileSoft,
      labelStyle: GoogleFonts.inter(
        fontSize: 13,
        color: _AdminLokasiPalette.textMuted,
      ),
      floatingLabelStyle: GoogleFonts.inter(
        fontSize: 12.5,
        fontWeight: FontWeight.w700,
        color: _AdminLokasiPalette.oxfordNavy,
      ),
      hintStyle: GoogleFonts.inter(
        fontSize: 13,
        color: _AdminLokasiPalette.textMuted,
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _AdminLokasiPalette.platinum),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _AdminLokasiPalette.platinum),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(
          color: _AdminLokasiPalette.oxfordNavy,
          width: 1.5,
        ),
      ),
    );
  }

  void _showLokasiFormDialog({LokasiBayarModel? existing}) {
    final isEdit = existing != null;
    final namaSingkatCtrl = TextEditingController(
      text: isEdit ? existing.namaSingkat : '',
    );
    final namaLengkapCtrl = TextEditingController(
      text: isEdit ? existing.namaLengkap : '',
    );
    final kecamatanCtrl = TextEditingController(
      text: isEdit ? existing.kecamatan : 'Bukit, Bener Meriah',
    );
    final alamatCtrl = TextEditingController(
      text: isEdit ? existing.alamatLengkap : '',
    );
    final latCtrl = TextEditingController(
      text: isEdit ? existing.latitude.toStringAsFixed(6) : '4.708666',
    );
    final lngCtrl = TextEditingController(
      text: isEdit ? existing.longitude.toStringAsFixed(6) : '96.859770',
    );
    final telpCtrl = TextEditingController(
      text: isEdit ? existing.telepon : '(0643) 21123',
    );
    final jamSeninCtrl = TextEditingController(
      text: isEdit ? existing.jamSeninKamis : '08:00 - 16:30 WIB',
    );
    final jamJumatCtrl = TextEditingController(
      text: isEdit
          ? existing.jamJumat
          : '08:00 - 16:30 WIB (Istirahat 12:00 - 14:00)',
    );
    final jamLiburCtrl = TextEditingController(
      text: isEdit ? existing.jamAkhirPekan : 'Tutup / Libur Kedinasan',
    );
    final urutanCtrl = TextEditingController(
      text: isEdit
          ? existing.urutan.toString()
          : (_service.items.length + 1).toString(),
    );

    String selectedKategori = isEdit
        ? (LokasiBayarService.kategoriOptions.contains(existing.kategori)
            ? existing.kategori
            : LokasiBayarService.kategoriOptions.first)
        : 'Bank Mitra';
    final List<String> selectedLayanan = isEdit
        ? List<String>.from(existing.layanan)
        : ['Tunai Loket Kasir', 'EDC & QRIS'];
    bool statusAktif = isEdit ? existing.statusAktif : true;
    bool isUtama = isEdit ? existing.isUtama : false;
    bool isSaving = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) {
          final isNarrow = MediaQuery.of(context).size.width < 620;
          final parsedLat = double.tryParse(latCtrl.text.trim());
          final parsedLng = double.tryParse(lngCtrl.text.trim());

          return Dialog(
            backgroundColor: _AdminLokasiPalette.cardSurface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            clipBehavior: Clip.antiAlias,
            insetPadding: EdgeInsets.symmetric(
              horizontal: isNarrow ? 14 : 24,
              vertical: 20,
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680, maxHeight: 800),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Dark Header
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(22, 18, 14, 18),
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          _AdminLokasiPalette.oxfordNavy,
                          Color(0xFF0A1324),
                          _AdminLokasiPalette.deepBlack,
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: _AdminLokasiPalette.oxfordNavy,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: _AdminLokasiPalette.gold.withValues(
                                alpha: 0.65,
                              ),
                            ),
                          ),
                          child: const Icon(
                            LucideIcons.mapPin,
                            color: _AdminLokasiPalette.gold,
                            size: 19,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                isEdit
                                    ? 'Sunting Lokasi Bayar'
                                    : 'Tambah Lokasi Bayar Baru',
                                style: GoogleFonts.inter(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: _AdminLokasiPalette.textOnDark,
                                ),
                              ),
                              Text(
                                'Perubahan otomatis tampil pada halaman Lokasi Bayar Wajib Pajak.',
                                style: GoogleFonts.inter(
                                  fontSize: 11.5,
                                  color: _AdminLokasiPalette.textOnDarkMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: isSaving ? null : () => Navigator.pop(ctx),
                          icon: const Icon(
                            LucideIcons.x,
                            size: 19,
                            color: _AdminLokasiPalette.textOnDarkMuted,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Form Body
                  Flexible(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(22),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'IDENTITAS LOKET / MITRA',
                            style: GoogleFonts.inter(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: _AdminLokasiPalette.goldDark,
                              letterSpacing: 0.6,
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: namaSingkatCtrl,
                            decoration: _inputDecoration(
                              label: 'Nama Singkat Lokasi *',
                              hint: 'Contoh: Bank Aceh Syariah Redelong',
                            ),
                            style: GoogleFonts.inter(fontSize: 13),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: namaLengkapCtrl,
                            decoration: _inputDecoration(
                              label: 'Nama Lengkap Kantor / Unit *',
                              hint:
                                  'Contoh: PT Bank Aceh Syariah Cabang Redelong (Kasda PBB-P2)',
                            ),
                            style: GoogleFonts.inter(fontSize: 13),
                          ),
                          const SizedBox(height: 12),
                          if (isNarrow) ...[
                            DropdownButtonFormField<String>(
                              key: ValueKey('kat_$selectedKategori'),
                              isExpanded: true,
                              initialValue: selectedKategori,
                              decoration: _inputDecoration(label: 'Kategori'),
                              items: LokasiBayarService.kategoriOptions
                                  .map(
                                    (k) => DropdownMenuItem(
                                      value: k,
                                      child: Text(k),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (val) {
                                if (val != null) {
                                  setModalState(() => selectedKategori = val);
                                }
                              },
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  flex: 2,
                                  child: TextField(
                                    controller: kecamatanCtrl,
                                    decoration: _inputDecoration(
                                      label: 'Wilayah / Kecamatan',
                                      hint: 'Bukit, Bener Meriah',
                                    ),
                                    style: GoogleFonts.inter(fontSize: 13),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: TextField(
                                    controller: urutanCtrl,
                                    keyboardType: TextInputType.number,
                                    decoration: _inputDecoration(
                                      label: 'Urutan',
                                    ),
                                    style: GoogleFonts.inter(fontSize: 13),
                                  ),
                                ),
                              ],
                            ),
                          ] else
                            Row(
                              children: [
                                Expanded(
                                  flex: 4,
                                  child: DropdownButtonFormField<String>(
                                    key: ValueKey('kat_$selectedKategori'),
                                    isExpanded: true,
                                    initialValue: selectedKategori,
                                    decoration: _inputDecoration(
                                      label: 'Kategori',
                                    ),
                                    items: LokasiBayarService.kategoriOptions
                                        .map(
                                          (k) => DropdownMenuItem(
                                            value: k,
                                            child: Text(k),
                                          ),
                                        )
                                        .toList(),
                                    onChanged: (val) {
                                      if (val != null) {
                                        setModalState(
                                          () => selectedKategori = val,
                                        );
                                      }
                                    },
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  flex: 4,
                                  child: TextField(
                                    controller: kecamatanCtrl,
                                    decoration: _inputDecoration(
                                      label: 'Wilayah / Kecamatan',
                                      hint: 'Bukit, Bener Meriah',
                                    ),
                                    style: GoogleFonts.inter(fontSize: 13),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  flex: 2,
                                  child: TextField(
                                    controller: urutanCtrl,
                                    keyboardType: TextInputType.number,
                                    decoration: _inputDecoration(
                                      label: 'Urutan',
                                    ),
                                    style: GoogleFonts.inter(fontSize: 13),
                                  ),
                                ),
                              ],
                            ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: alamatCtrl,
                            maxLines: 2,
                            decoration: _inputDecoration(
                              label: 'Alamat Lengkap Lokasi *',
                              hint:
                                  'Komplek Perkantoran / Nama Jalan, Desa, Kecamatan, Kab. Bener Meriah',
                            ),
                            style: GoogleFonts.inter(fontSize: 13),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: telpCtrl,
                            decoration: _inputDecoration(
                              label: 'Nomor Telepon / Kontak Loket',
                              hint: '(0643) 21123',
                            ),
                            style: GoogleFonts.inter(fontSize: 13),
                          ),

                          const SizedBox(height: 18),
                          const Divider(
                            color: _AdminLokasiPalette.platinum,
                            height: 1,
                          ),
                          const SizedBox(height: 16),

                          // Koordinat GPS
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'KOORDINAT PETA & NAVIGASI GPS',
                                style: GoogleFonts.inter(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  color: _AdminLokasiPalette.goldDark,
                                  letterSpacing: 0.6,
                                ),
                              ),
                              if (parsedLat != null && parsedLng != null)
                                InkWell(
                                  onTap: () =>
                                      _openGoogleMaps(parsedLat, parsedLng),
                                  borderRadius: BorderRadius.circular(8),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(
                                          LucideIcons.externalLink,
                                          size: 13,
                                          color: _AdminLokasiPalette.oxfordNavy,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          'Uji di Google Maps',
                                          style: GoogleFonts.inter(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w700,
                                            color:
                                                _AdminLokasiPalette.oxfordNavy,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: latCtrl,
                                  onChanged: (_) => setModalState(() {}),
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                        decimal: true,
                                        signed: true,
                                      ),
                                  decoration: _inputDecoration(
                                    label: 'Latitude *',
                                    hint: '4.708666',
                                  ),
                                  style: GoogleFonts.inter(fontSize: 13),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: TextField(
                                  controller: lngCtrl,
                                  onChanged: (_) => setModalState(() {}),
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                        decimal: true,
                                        signed: true,
                                      ),
                                  decoration: _inputDecoration(
                                    label: 'Longitude *',
                                    hint: '96.859770',
                                  ),
                                  style: GoogleFonts.inter(fontSize: 13),
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 18),
                          const Divider(
                            color: _AdminLokasiPalette.platinum,
                            height: 1,
                          ),
                          const SizedBox(height: 16),

                          // Jam Operasional
                          Text(
                            'JADWAL & JAM OPERASIONAL',
                            style: GoogleFonts.inter(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: _AdminLokasiPalette.goldDark,
                              letterSpacing: 0.6,
                            ),
                          ),
                          const SizedBox(height: 10),
                          TextField(
                            controller: jamSeninCtrl,
                            decoration: _inputDecoration(
                              label: 'Senin - Kamis',
                              hint: '08:00 - 16:30 WIB',
                            ),
                            style: GoogleFonts.inter(fontSize: 13),
                          ),
                          const SizedBox(height: 10),
                          TextField(
                            controller: jamJumatCtrl,
                            decoration: _inputDecoration(
                              label: 'Jumat',
                              hint:
                                  '08:00 - 16:30 WIB (Istirahat 12:00 - 14:00)',
                            ),
                            style: GoogleFonts.inter(fontSize: 13),
                          ),
                          const SizedBox(height: 10),
                          TextField(
                            controller: jamLiburCtrl,
                            decoration: _inputDecoration(
                              label: 'Sabtu, Minggu & Hari Libur',
                              hint: 'Tutup / Libur Kedinasan',
                            ),
                            style: GoogleFonts.inter(fontSize: 13),
                          ),

                          const SizedBox(height: 18),
                          const Divider(
                            color: _AdminLokasiPalette.platinum,
                            height: 1,
                          ),
                          const SizedBox(height: 16),

                          // Layanan tersedia
                          Text(
                            'LAYANAN TERSEDIA DI LOKET',
                            style: GoogleFonts.inter(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: _AdminLokasiPalette.goldDark,
                              letterSpacing: 0.6,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: LokasiBayarService.layananOptions.map((
                              lay,
                            ) {
                              final selected = selectedLayanan.contains(lay);
                              return InkWell(
                                onTap: () {
                                  setModalState(() {
                                    if (selected) {
                                      if (selectedLayanan.length > 1) {
                                        selectedLayanan.remove(lay);
                                      }
                                    } else {
                                      selectedLayanan.add(lay);
                                    }
                                  });
                                },
                                borderRadius: BorderRadius.circular(999),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 150),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: selected
                                        ? _AdminLokasiPalette.oxfordNavy
                                        : _AdminLokasiPalette.tileSoft,
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(
                                      color: selected
                                          ? _AdminLokasiPalette.gold
                                          : _AdminLokasiPalette.platinum,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        selected
                                            ? LucideIcons.check
                                            : LucideIcons.plus,
                                        size: 13,
                                        color: selected
                                            ? _AdminLokasiPalette.gold
                                            : _AdminLokasiPalette.textMuted,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        lay,
                                        style: GoogleFonts.inter(
                                          fontSize: 12,
                                          fontWeight: selected
                                              ? FontWeight.w700
                                              : FontWeight.w600,
                                          color: selected
                                              ? _AdminLokasiPalette.gold
                                              : _AdminLokasiPalette.oxfordNavy,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }).toList(),
                          ),

                          const SizedBox(height: 18),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: _AdminLokasiPalette.bgSoftWhite,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: _AdminLokasiPalette.platinum,
                              ),
                            ),
                            child: Column(
                              children: [
                                Row(
                                  children: [
                                    Switch(
                                      value: statusAktif,
                                      activeThumbColor:
                                          _AdminLokasiPalette.gold,
                                      activeTrackColor:
                                          _AdminLokasiPalette.oxfordNavy,
                                      onChanged: (val) =>
                                          setModalState(() => statusAktif = val),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        statusAktif
                                            ? 'Tampilkan di Halaman Lokasi Bayar User (Aktif)'
                                            : 'Sembunyikan dari User (Non-Aktif)',
                                        style: GoogleFonts.inter(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w600,
                                          color: statusAktif
                                              ? _AdminLokasiPalette.success
                                              : _AdminLokasiPalette.textMuted,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const Divider(
                                  color: _AdminLokasiPalette.platinum,
                                  height: 12,
                                ),
                                Row(
                                  children: [
                                    Switch(
                                      value: isUtama,
                                      activeThumbColor:
                                          _AdminLokasiPalette.gold,
                                      activeTrackColor:
                                          _AdminLokasiPalette.oxfordNavy,
                                      onChanged: (val) => setModalState(() {
                                        isUtama = val;
                                        if (val) statusAktif = true;
                                      }),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        'Jadikan Lokasi Utama (Tampil pertama kali saat user membuka Lokasi Bayar)',
                                        style: GoogleFonts.inter(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w600,
                                          color: isUtama
                                              ? _AdminLokasiPalette.goldDark
                                              : _AdminLokasiPalette.oxfordNavy,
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

                  // Footer Buttons
                  Container(
                    padding: const EdgeInsets.fromLTRB(22, 14, 22, 16),
                    decoration: const BoxDecoration(
                      color: _AdminLokasiPalette.bgSoftWhite,
                      border: Border(
                        top: BorderSide(color: _AdminLokasiPalette.platinum),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        OutlinedButton(
                          onPressed: isSaving ? null : () => Navigator.pop(ctx),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: _AdminLokasiPalette.oxfordNavy,
                            backgroundColor: _AdminLokasiPalette.cardSurface,
                            side: const BorderSide(
                              color: _AdminLokasiPalette.platinum,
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
                                  final namaSingkat =
                                      namaSingkatCtrl.text.trim();
                                  final namaLengkap =
                                      namaLengkapCtrl.text.trim();
                                  final alamat = alamatCtrl.text.trim();
                                  final lat = double.tryParse(
                                    latCtrl.text.trim().replaceAll(',', '.'),
                                  );
                                  final lng = double.tryParse(
                                    lngCtrl.text.trim().replaceAll(',', '.'),
                                  );

                                  if (namaSingkat.isEmpty || alamat.isEmpty) {
                                    _showSnack(
                                      'Nama singkat dan alamat lokasi wajib diisi.',
                                      backgroundColor:
                                          _AdminLokasiPalette.danger,
                                    );
                                    return;
                                  }
                                  if (lat == null || lng == null) {
                                    _showSnack(
                                      'Koordinat Latitude & Longitude harus berupa angka desimal valid.',
                                      backgroundColor:
                                          _AdminLokasiPalette.danger,
                                    );
                                    return;
                                  }

                                  setModalState(() => isSaving = true);
                                  final urutan =
                                      int.tryParse(urutanCtrl.text.trim()) ?? 1;

                                  if (isEdit) {
                                    final updated = existing.copyWith(
                                      namaSingkat: namaSingkat,
                                      namaLengkap: namaLengkap.isEmpty
                                          ? namaSingkat
                                          : namaLengkap,
                                      kategori: selectedKategori,
                                      kecamatan: kecamatanCtrl.text
                                              .trim()
                                              .isEmpty
                                          ? 'Bener Meriah'
                                          : kecamatanCtrl.text.trim(),
                                      alamatLengkap: alamat,
                                      latitude: lat,
                                      longitude: lng,
                                      jamSeninKamis:
                                          jamSeninCtrl.text.trim().isEmpty
                                              ? '08:00 - 16:30 WIB'
                                              : jamSeninCtrl.text.trim(),
                                      jamJumat: jamJumatCtrl.text.trim().isEmpty
                                          ? '08:00 - 16:30 WIB'
                                          : jamJumatCtrl.text.trim(),
                                      jamAkhirPekan:
                                          jamLiburCtrl.text.trim().isEmpty
                                              ? 'Tutup / Libur Kedinasan'
                                              : jamLiburCtrl.text.trim(),
                                      telepon: telpCtrl.text.trim().isEmpty
                                          ? '-'
                                          : telpCtrl.text.trim(),
                                      layanan: List<String>.from(
                                        selectedLayanan,
                                      ),
                                      isUtama: isUtama,
                                      statusAktif: statusAktif,
                                      urutan: urutan,
                                    );
                                    await _service.updateItem(updated);
                                    if (ctx.mounted) Navigator.pop(ctx);
                                    _showSnack(
                                      'Perubahan lokasi bayar berhasil disimpan.',
                                      backgroundColor:
                                          _AdminLokasiPalette.success,
                                    );
                                  } else {
                                    final newItem = LokasiBayarModel(
                                      id: 'lok-${DateTime.now().millisecondsSinceEpoch}',
                                      namaSingkat: namaSingkat,
                                      namaLengkap: namaLengkap.isEmpty
                                          ? namaSingkat
                                          : namaLengkap,
                                      kategori: selectedKategori,
                                      kecamatan: kecamatanCtrl.text
                                              .trim()
                                              .isEmpty
                                          ? 'Bener Meriah'
                                          : kecamatanCtrl.text.trim(),
                                      alamatLengkap: alamat,
                                      latitude: lat,
                                      longitude: lng,
                                      jamSeninKamis:
                                          jamSeninCtrl.text.trim().isEmpty
                                              ? '08:00 - 16:30 WIB'
                                              : jamSeninCtrl.text.trim(),
                                      jamJumat: jamJumatCtrl.text.trim().isEmpty
                                          ? '08:00 - 16:30 WIB'
                                          : jamJumatCtrl.text.trim(),
                                      jamAkhirPekan:
                                          jamLiburCtrl.text.trim().isEmpty
                                              ? 'Tutup / Libur Kedinasan'
                                              : jamLiburCtrl.text.trim(),
                                      telepon: telpCtrl.text.trim().isEmpty
                                          ? '-'
                                          : telpCtrl.text.trim(),
                                      layanan: List<String>.from(
                                        selectedLayanan,
                                      ),
                                      isUtama: isUtama,
                                      statusAktif: statusAktif,
                                      urutan: urutan,
                                    );
                                    await _service.addItem(newItem);
                                    if (ctx.mounted) Navigator.pop(ctx);
                                    _showSnack(
                                      'Lokasi bayar baru berhasil ditambahkan untuk user.',
                                      backgroundColor:
                                          _AdminLokasiPalette.success,
                                    );
                                  }
                                },
                          icon: isSaving
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: _AdminLokasiPalette.deepBlack,
                                  ),
                                )
                              : const Icon(LucideIcons.check, size: 17),
                          label: Text(
                            isEdit ? 'Simpan Perubahan' : 'Simpan Lokasi',
                            style: GoogleFonts.inter(
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _AdminLokasiPalette.gold,
                            foregroundColor: _AdminLokasiPalette.deepBlack,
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
      ),
    ).whenComplete(() {
      Future<void>.delayed(const Duration(milliseconds: 500), () {
        namaSingkatCtrl.dispose();
        namaLengkapCtrl.dispose();
        kecamatanCtrl.dispose();
        alamatCtrl.dispose();
        latCtrl.dispose();
        lngCtrl.dispose();
        telpCtrl.dispose();
        jamSeninCtrl.dispose();
        jamJumatCtrl.dispose();
        jamLiburCtrl.dispose();
        urutanCtrl.dispose();
      });
    });
  }

  void _confirmDelete(LokasiBayarModel item) {
    if (_service.items.length <= 1) {
      _showSnack(
        'Minimal harus ada 1 lokasi bayar yang tersimpan di sistem.',
        backgroundColor: _AdminLokasiPalette.danger,
      );
      return;
    }

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _AdminLokasiPalette.cardSurface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            const Icon(
              LucideIcons.alertTriangle,
              color: _AdminLokasiPalette.danger,
              size: 20,
            ),
            const SizedBox(width: 8),
            Text(
              'Hapus Lokasi Bayar?',
              style: GoogleFonts.inter(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: _AdminLokasiPalette.deepBlack,
              ),
            ),
          ],
        ),
        content: Text(
          'Hapus "${item.namaSingkat}" dari daftar lokasi bayar wajib pajak?',
          style: GoogleFonts.inter(
            fontSize: 13,
            color: _AdminLokasiPalette.oxfordNavy,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              'Batal',
              style: GoogleFonts.inter(color: _AdminLokasiPalette.textMuted),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await _service.deleteItem(item.id);
              _showSnack(
                'Lokasi bayar berhasil dihapus.',
                backgroundColor: _AdminLokasiPalette.danger,
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: _AdminLokasiPalette.danger,
              foregroundColor: _AdminLokasiPalette.textOnDark,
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

  @override
  Widget build(BuildContext context) {
    final all = _service.items;
    final activeCount = all.where((e) => e.statusAktif).length;
    final inactiveCount = all.length - activeCount;
    final filtered = _filteredItems;
    final primary = _service.primaryLocation;

    return Scaffold(
      backgroundColor: _AdminLokasiPalette.bgSoftWhite,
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
                        color: _AdminLokasiPalette.oxfordNavy,
                        backgroundColor: _AdminLokasiPalette.cardSurface,
                        onRefresh: _service.loadFromSupabase,
                        child: SingleChildScrollView(
                          physics: const AlwaysScrollableScrollPhysics(
                            parent: BouncingScrollPhysics(),
                          ),
                          padding: EdgeInsets.fromLTRB(hPad, 4, hPad, 32),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildHeroSummary(
                                isCompact: isCompact,
                                total: all.length,
                                activeCount: activeCount,
                                inactiveCount: inactiveCount,
                                primaryName: primary.namaSingkat,
                              ),
                              const SizedBox(height: 18),
                              _buildSearchAndFilterCard(isCompact: isCompact),
                              const SizedBox(height: 18),
                              _buildLocationListSection(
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
                color: _AdminLokasiPalette.cardSurface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _AdminLokasiPalette.platinum),
              ),
              child: const Icon(
                LucideIcons.arrowLeft,
                size: 18,
                color: _AdminLokasiPalette.oxfordNavy,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Kelola Lokasi Bayar',
                  style: GoogleFonts.inter(
                    fontSize: isCompact ? 16 : 18,
                    fontWeight: FontWeight.w700,
                    color: _AdminLokasiPalette.deepBlack,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  'Atur titik loket resmi, bank mitra & jadwal tampil di user',
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    color: _AdminLokasiPalette.textMuted,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Tooltip(
            message: 'Lihat Tampilan User',
            child: InkWell(
              onTap: () => Navigator.pushNamed(context, '/lokasi-bayar'),
              borderRadius: BorderRadius.circular(12),
              child: Container(
                height: 40,
                padding: EdgeInsets.symmetric(horizontal: isCompact ? 10 : 13),
                decoration: BoxDecoration(
                  color: _AdminLokasiPalette.cardSurface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: _AdminLokasiPalette.platinum),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      LucideIcons.eye,
                      size: 16,
                      color: _AdminLokasiPalette.oxfordNavy,
                    ),
                    if (!isCompact) ...[
                      const SizedBox(width: 6),
                      Text(
                        'Pratinjau User',
                        style: GoogleFonts.inter(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: _AdminLokasiPalette.oxfordNavy,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          ElevatedButton.icon(
            onPressed: () => _showLokasiFormDialog(),
            icon: const Icon(LucideIcons.plus, size: 17),
            label: Text(
              isCompact ? 'Tambah' : 'Tambah Lokasi',
              style: GoogleFonts.inter(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: _AdminLokasiPalette.gold,
              foregroundColor: _AdminLokasiPalette.deepBlack,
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

  Widget _buildHeroSummary({
    required bool isCompact,
    required int total,
    required int activeCount,
    required int inactiveCount,
    required String primaryName,
  }) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(isCompact ? 18 : 22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            _AdminLokasiPalette.oxfordNavy,
            Color(0xFF0A1324),
            _AdminLokasiPalette.deepBlack,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: _AdminLokasiPalette.gold.withValues(alpha: 0.28),
        ),
        boxShadow: [
          BoxShadow(
            color: _AdminLokasiPalette.deepBlack.withValues(alpha: 0.14),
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
                  color: _AdminLokasiPalette.oxfordNavy,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: _AdminLokasiPalette.gold.withValues(alpha: 0.65),
                  ),
                ),
                child: const Icon(
                  LucideIcons.mapPin,
                  color: _AdminLokasiPalette.gold,
                  size: 22,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'PENGATURAN TITIK LOKASI BAYAR WAJIB PAJAK',
                      style: GoogleFonts.inter(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: _AdminLokasiPalette.textOnDarkMuted,
                        letterSpacing: 0.8,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '$activeCount Lokasi Aktif di Aplikasi User',
                      style: GoogleFonts.inter(
                        fontSize: isCompact ? 18 : 24,
                        fontWeight: FontWeight.w800,
                        color: _AdminLokasiPalette.gold,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Lokasi Utama saat ini: $primaryName',
                      style: GoogleFonts.inter(
                        fontSize: 12.5,
                        color: _AdminLokasiPalette.textOnDarkMuted,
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
                statusKey: 'semua',
                icon: LucideIcons.layers,
                label: 'Semua Lokasi',
                value: '$total',
              ),
              _buildHeroStatPill(
                statusKey: 'aktif',
                icon: LucideIcons.checkCircle2,
                label: 'Tampil di User',
                value: '$activeCount',
                accentColor: const Color(0xFF4ADE80),
              ),
              _buildHeroStatPill(
                statusKey: 'nonaktif',
                icon: LucideIcons.eyeOff,
                label: 'Disembunyikan',
                value: '$inactiveCount',
                accentColor: _AdminLokasiPalette.textOnDarkMuted,
              ),
            ],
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
    final isSelected = _statusFilter == statusKey;
    return InkWell(
      onTap: () => setState(() => _statusFilter = statusKey),
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected
              ? _AdminLokasiPalette.gold.withValues(alpha: 0.16)
              : _AdminLokasiPalette.textOnDark.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected
                ? _AdminLokasiPalette.gold
                : _AdminLokasiPalette.textOnDark.withValues(alpha: 0.14),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: accentColor ?? _AdminLokasiPalette.gold),
            const SizedBox(width: 8),
            Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: _AdminLokasiPalette.textOnDarkMuted,
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: isSelected
                    ? _AdminLokasiPalette.gold
                    : _AdminLokasiPalette.textOnDark.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                value,
                style: GoogleFonts.inter(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: isSelected
                      ? _AdminLokasiPalette.deepBlack
                      : _AdminLokasiPalette.textOnDark,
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
        color: _AdminLokasiPalette.deepBlack,
      ),
      decoration: _inputDecoration(
        hint: 'Cari nama loket, bank mitra, alamat, kecamatan, atau layanan...',
        prefixIcon: const Icon(
          LucideIcons.search,
          size: 18,
          color: _AdminLokasiPalette.oxfordNavy,
        ),
        suffixIcon: _searchController.text.isNotEmpty
            ? IconButton(
                icon: const Icon(
                  LucideIcons.x,
                  size: 18,
                  color: _AdminLokasiPalette.textMuted,
                ),
                onPressed: () {
                  _searchController.clear();
                  setState(() {});
                },
              )
            : null,
      ),
    );

    final kategoriList = ['Semua', ...LokasiBayarService.kategoriOptions];
    final filterPills = SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: kategoriList.map((kat) {
          final isSelected = _kategoriFilter == kat;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: InkWell(
              onTap: () => setState(() => _kategoriFilter = kat),
              borderRadius: BorderRadius.circular(999),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: isSelected
                      ? _AdminLokasiPalette.oxfordNavy
                      : _AdminLokasiPalette.tileSoft,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: isSelected
                        ? _AdminLokasiPalette.gold.withValues(alpha: 0.7)
                        : _AdminLokasiPalette.platinum,
                  ),
                ),
                child: Text(
                  kat,
                  style: GoogleFonts.inter(
                    fontSize: 12.5,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                    color: isSelected
                        ? _AdminLokasiPalette.gold
                        : _AdminLokasiPalette.oxfordNavy,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _AdminLokasiPalette.cardSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _AdminLokasiPalette.platinum),
        boxShadow: [
          BoxShadow(
            color: _AdminLokasiPalette.deepBlack.withValues(alpha: 0.03),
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

  Widget _buildLocationListSection({
    required List<LokasiBayarModel> list,
    required bool isDesktop,
    required bool isCompact,
  }) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: _AdminLokasiPalette.cardSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _AdminLokasiPalette.platinum),
        boxShadow: [
          BoxShadow(
            color: _AdminLokasiPalette.deepBlack.withValues(alpha: 0.03),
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
                    color: _AdminLokasiPalette.oxfordNavy,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    LucideIcons.map,
                    size: 17,
                    color: _AdminLokasiPalette.gold,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Daftar Titik Lokasi Pembayaran',
                        style: GoogleFonts.inter(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: _AdminLokasiPalette.deepBlack,
                        ),
                      ),
                      Text(
                        '${list.length} dari ${_service.items.length} lokasi ditampilkan',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          color: _AdminLokasiPalette.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: _AdminLokasiPalette.platinum),
          if (_service.isLoading)
            const Padding(
              padding: EdgeInsets.all(48),
              child: Center(
                child: CircularProgressIndicator(
                  color: _AdminLokasiPalette.oxfordNavy,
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
                        color: _AdminLokasiPalette.oxfordNavy,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Icon(
                        LucideIcons.mapPinOff,
                        size: 26,
                        color: _AdminLokasiPalette.gold,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Tidak ada lokasi bayar yang cocok',
                      style: GoogleFonts.inter(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: _AdminLokasiPalette.deepBlack,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Ubah filter atau klik "Tambah Lokasi" untuk menambahkan titik bayar baru.',
                      style: GoogleFonts.inter(
                        fontSize: 12.5,
                        color: _AdminLokasiPalette.textMuted,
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
              itemCount: list.length,
              separatorBuilder: (_, _) => const SizedBox(height: 14),
              itemBuilder: (context, index) => _buildLocationCard(
                list[index],
                isDesktop: isDesktop,
                isCompact: isCompact,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildLocationCard(
    LokasiBayarModel item, {
    required bool isDesktop,
    required bool isCompact,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _AdminLokasiPalette.bgSoftWhite,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: item.isUtama
              ? _AdminLokasiPalette.gold.withValues(alpha: 0.7)
              : _AdminLokasiPalette.platinum,
          width: item.isUtama ? 1.4 : 1.0,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: _AdminLokasiPalette.oxfordNavy,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  item.iconData,
                  size: 19,
                  color: _AdminLokasiPalette.gold,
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
                          item.namaSingkat,
                          style: GoogleFonts.inter(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            color: _AdminLokasiPalette.deepBlack,
                          ),
                        ),
                        if (item.isUtama)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: _AdminLokasiPalette.gold,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              'LOKASI UTAMA',
                              style: GoogleFonts.inter(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w800,
                                color: _AdminLokasiPalette.deepBlack,
                                letterSpacing: 0.4,
                              ),
                            ),
                          ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: _AdminLokasiPalette.oxfordNavy,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            item.kategori,
                            style: GoogleFonts.inter(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: _AdminLokasiPalette.gold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      item.namaLengkap,
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        color: _AdminLokasiPalette.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Switch(
                    value: item.statusAktif,
                    activeThumbColor: _AdminLokasiPalette.gold,
                    activeTrackColor: _AdminLokasiPalette.oxfordNavy,
                    onChanged: (_) => _service.toggleStatus(item.id),
                  ),
                  Text(
                    item.statusAktif ? 'Tampil' : 'Sembunyi',
                    style: GoogleFonts.inter(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: item.statusAktif
                          ? _AdminLokasiPalette.success
                          : _AdminLokasiPalette.textMuted,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Info Strip
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: _AdminLokasiPalette.cardSurface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _AdminLokasiPalette.platinum),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      LucideIcons.mapPin,
                      size: 14,
                      color: _AdminLokasiPalette.oxfordNavy,
                    ),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        item.alamatLengkap,
                        style: GoogleFonts.inter(
                          fontSize: 12.5,
                          color: _AdminLokasiPalette.deepBlack,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 16,
                  runSpacing: 6,
                  children: [
                    _buildMetaChip(LucideIcons.crosshair, item.ddCoordinates),
                    _buildMetaChip(LucideIcons.clock, item.jamSeninKamis),
                    _buildMetaChip(LucideIcons.phone, item.telepon),
                    _buildMetaChip(LucideIcons.hash, 'Urutan #${item.urutan}'),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          // Layanan Chips
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: item.layanan.map((lay) {
              return Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 9,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: _AdminLokasiPalette.tileSoft,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: _AdminLokasiPalette.platinum),
                ),
                child: Text(
                  lay,
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: _AdminLokasiPalette.oxfordNavy,
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 12),

          // Action Row
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.end,
            children: [
              OutlinedButton.icon(
                onPressed: () => _openGoogleMaps(item.latitude, item.longitude),
                icon: const Icon(LucideIcons.navigation, size: 14),
                label: Text(
                  'Buka Maps',
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: _AdminLokasiPalette.oxfordNavy,
                  backgroundColor: _AdminLokasiPalette.cardSurface,
                  side: const BorderSide(color: _AdminLokasiPalette.platinum),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 9,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              if (!item.isUtama)
                OutlinedButton.icon(
                  onPressed: () async {
                    await _service.setPrimary(item.id);
                    _showSnack(
                      '"${item.namaSingkat}" ditetapkan sebagai Lokasi Utama.',
                      backgroundColor: _AdminLokasiPalette.success,
                    );
                  },
                  icon: const Icon(
                    LucideIcons.star,
                    size: 14,
                    color: _AdminLokasiPalette.goldDark,
                  ),
                  label: Text(
                    'Jadikan Utama',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: _AdminLokasiPalette.goldDark,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    backgroundColor:
                        _AdminLokasiPalette.gold.withValues(alpha: 0.1),
                    side: BorderSide(
                      color: _AdminLokasiPalette.gold.withValues(alpha: 0.5),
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
              ElevatedButton.icon(
                onPressed: () => _showLokasiFormDialog(existing: item),
                icon: const Icon(LucideIcons.fileEdit, size: 14),
                label: Text(
                  'Sunting',
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _AdminLokasiPalette.gold,
                  foregroundColor: _AdminLokasiPalette.deepBlack,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 9,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              IconButton(
                onPressed: () => _confirmDelete(item),
                tooltip: 'Hapus Lokasi',
                style: IconButton.styleFrom(
                  backgroundColor: _AdminLokasiPalette.dangerSurface,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                icon: const Icon(
                  LucideIcons.trash2,
                  size: 16,
                  color: _AdminLokasiPalette.danger,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMetaChip(IconData icon, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: _AdminLokasiPalette.textMuted),
        const SizedBox(width: 5),
        Text(
          text,
          style: GoogleFonts.inter(
            fontSize: 11.5,
            fontWeight: FontWeight.w500,
            color: _AdminLokasiPalette.textMuted,
          ),
        ),
      ],
    );
  }
}
