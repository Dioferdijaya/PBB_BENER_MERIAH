import 'dart:convert';
import 'dart:typed_data';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Palet "Black and Gold Elegance" selaras dengan DashboardScreen
/// (latar soft off-white, tanpa #FFFFFF murni).
class _MutasiPalette {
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

/// Model Lampiran Berkas Mutasi
class FileLampiranModel {
  final String label;
  final String nama;
  final int ukuranBytes;
  final String ekstensi;
  final String dataBase64;

  FileLampiranModel({
    required this.label,
    required this.nama,
    required this.ukuranBytes,
    required this.ekstensi,
    required this.dataBase64,
  });

  Map<String, dynamic> toMap() {
    return {
      'label': label,
      'nama_file': nama,
      'ukuran_bytes': ukuranBytes,
      'ekstensi': ekstensi,
      'data_base64': dataBase64,
      'status': 'Terlampir',
    };
  }

  factory FileLampiranModel.fromMap(Map<String, dynamic> map) {
    return FileLampiranModel(
      label: map['label'] ?? map['jenis'] ?? map['nama'] ?? 'Dokumen',
      nama: map['nama_file'] ?? map['nama'] ?? map['url'] ?? 'berkas_lampiran',
      ukuranBytes: map['ukuran_bytes'] is int ? map['ukuran_bytes'] : 0,
      ekstensi: map['ekstensi'] ?? '',
      dataBase64: map['data_base64'] ?? '',
    );
  }
}

class _JenisMutasiOption {
  final String value;
  final String shortLabel;
  final IconData icon;

  const _JenisMutasiOption({
    required this.value,
    required this.shortLabel,
    required this.icon,
  });
}

class MutasiScreen extends StatefulWidget {
  final int initialTab;
  const MutasiScreen({super.key, this.initialTab = 0});

  @override
  State<MutasiScreen> createState() => _MutasiScreenState();
}

class _MutasiScreenState extends State<MutasiScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _formKey = GlobalKey<FormState>();
  final _supabase = Supabase.instance.client;

  final List<_JenisMutasiOption> _jenisOptions = const [
    _JenisMutasiOption(
      value: 'Balik Nama (Jual Beli)',
      shortLabel: 'Balik Nama\nJual Beli',
      icon: LucideIcons.handshake,
    ),
    _JenisMutasiOption(
      value: 'Balik Nama (Waris / Hibah)',
      shortLabel: 'Balik Nama\nWaris / Hibah',
      icon: LucideIcons.users,
    ),
    _JenisMutasiOption(
      value: 'Pemecahan Bidang',
      shortLabel: 'Pemecahan\nBidang',
      icon: LucideIcons.scissors,
    ),
    _JenisMutasiOption(
      value: 'Penggabungan SPPT',
      shortLabel: 'Penggabungan\nSPPT',
      icon: LucideIcons.layers,
    ),
    _JenisMutasiOption(
      value: 'Koreksi Data',
      shortLabel: 'Koreksi\nData SPPT',
      icon: LucideIcons.fileEdit,
    ),
  ];

  String _jenisMutasi = 'Balik Nama (Jual Beli)';
  int _activeTab = 0;

  // Controllers
  final _nopController = TextEditingController();
  final _alamatObjekController = TextEditingController();
  final _pemilikLamaController = TextEditingController();

  // Data Pemilik Baru
  final _nikBaruController = TextEditingController();
  final _pemilikBaruController = TextEditingController();
  final _noHpBaruController = TextEditingController();
  final _alamatBaruController = TextEditingController();

  // Rincian / Keterangan
  final _keteranganController = TextEditingController();

  // Objek Pajak Selection
  List<Map<String, dynamic>> _userObjekPajakList = [];
  String? _selectedObjekPajakId;

  // File Upload Models
  FileLampiranModel? _fileKtp;
  FileLampiranModel? _fileSertifikat;
  FileLampiranModel? _fileAjb;
  FileLampiranModel? _fileBuktiLunas;
  FileLampiranModel? _fileSuratDesa;

  bool _isSubmitting = false;

  // Riwayat Pengajuan State
  bool _isLoadingRiwayat = false;
  List<Map<String, dynamic>> _riwayatList = [];

  int get _attachedDocCount {
    int count = 0;
    if (_fileKtp != null) count++;
    if (_fileSertifikat != null) count++;
    if (_fileAjb != null) count++;
    if (_fileBuktiLunas != null) count++;
    if (_fileSuratDesa != null) count++;
    return count;
  }

  @override
  void initState() {
    super.initState();
    _activeTab = widget.initialTab;
    _tabController = TabController(
      length: 2,
      vsync: this,
      initialIndex: widget.initialTab,
    );
    _tabController.addListener(() {
      if (_tabController.index != _activeTab) {
        setState(() => _activeTab = _tabController.index);
      }
      if (_tabController.indexIsChanging && _tabController.index == 1) {
        _loadRiwayatMutasi();
      }
    });

    _loadUserObjekPajak();
    _loadRiwayatMutasi();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _nopController.dispose();
    _alamatObjekController.dispose();
    _pemilikLamaController.dispose();
    _nikBaruController.dispose();
    _pemilikBaruController.dispose();
    _noHpBaruController.dispose();
    _alamatBaruController.dispose();
    _keteranganController.dispose();
    super.dispose();
  }

  String _formatNop(String nop) {
    final clean = nop.replaceAll(RegExp(r'[^0-9]'), '');
    if (clean.length != 18) return nop;
    return '${clean.substring(0, 2)}.${clean.substring(2, 4)}.${clean.substring(4, 7)}.'
        '${clean.substring(7, 10)}.${clean.substring(10, 13)}-${clean.substring(13, 17)}.${clean.substring(17)}';
  }

  Future<void> _loadUserObjekPajak() async {
    try {
      final user = _supabase.auth.currentUser;
      String? wpId;

      if (user != null) {
        final profile = await _supabase
            .from('users')
            .select('id, nama_lengkap, no_hp, nik, alamat_lengkap')
            .or('auth_id.eq.${user.id},id.eq.${user.id}')
            .maybeSingle();

        if (profile != null) {
          wpId = profile['id'];
          if (_noHpBaruController.text.isEmpty && profile['no_hp'] != null) {
            _noHpBaruController.text = profile['no_hp'].toString();
          }
        }
      }

      final dynamic baseQuery = wpId != null
          ? _supabase
              .from('objek_pajak')
              .select(
                  'id, nop, alamat_objek, wajib_pajak_id, luas_tanah, luas_bangunan')
              .eq('wajib_pajak_id', wpId)
          : _supabase
              .from('objek_pajak')
              .select(
                  'id, nop, alamat_objek, wajib_pajak_id, luas_tanah, luas_bangunan')
              .limit(10);

      final res = await baseQuery.order('created_at', ascending: false);
      if (mounted) {
        setState(() {
          _userObjekPajakList = List<Map<String, dynamic>>.from(res);
        });
      }
    } catch (e) {
      debugPrint('Error load user objek pajak: $e');
    }
  }

  void _onSelectObjekPajak(String? id) {
    if (id == null) {
      setState(() {
        _selectedObjekPajakId = null;
        _nopController.clear();
        _alamatObjekController.clear();
        _pemilikLamaController.clear();
      });
      return;
    }

    final found = _userObjekPajakList.firstWhere(
      (element) => element['id'] == id,
      orElse: () => {},
    );

    if (found.isNotEmpty) {
      setState(() {
        _selectedObjekPajakId = id;
        _nopController.text = found['nop'] ?? '';
        _alamatObjekController.text = found['alamat_objek'] ?? '';
      });
      _lookupPemilikLama(found['nop'] ?? '');
    }
  }

  Future<void> _lookupPemilikLama(String nop) async {
    final cleanNop = nop.replaceAll(RegExp(r'[^0-9]'), '');
    if (cleanNop.length < 10) return;

    try {
      final res = await _supabase
          .from('objek_pajak')
          .select(
              'id, nop, alamat_objek, wajib_pajak:wajib_pajak_id(nama_lengkap, alamat_lengkap)')
          .eq('nop', cleanNop)
          .maybeSingle();

      if (res != null && mounted) {
        final wp = res['wajib_pajak'] as Map<String, dynamic>?;
        setState(() {
          _selectedObjekPajakId = res['id'];
          if (_alamatObjekController.text.isEmpty &&
              res['alamat_objek'] != null) {
            _alamatObjekController.text = res['alamat_objek'];
          }
          if (wp != null && wp['nama_lengkap'] != null) {
            _pemilikLamaController.text = wp['nama_lengkap'];
          }
        });
      }
    } catch (e) {
      debugPrint('Lookup NOP error: $e');
    }
  }

  Future<void> _loadRiwayatMutasi() async {
    setState(() => _isLoadingRiwayat = true);
    try {
      final user = _supabase.auth.currentUser;
      String? wpId;

      if (user != null) {
        final profile = await _supabase
            .from('users')
            .select('id')
            .or('auth_id.eq.${user.id},id.eq.${user.id}')
            .maybeSingle();
        if (profile != null) {
          wpId = profile['id'];
        }
      }

      var query = _supabase.from('pengajuan_mutasi').select('''
            *,
            objek_pajak:objek_pajak_id(nop, alamat_objek)
          ''');

      if (wpId != null) {
        query = query.eq('wajib_pajak_id', wpId);
      }

      final res = await query.order('created_at', ascending: false);

      if (mounted) {
        setState(() {
          _riwayatList = List<Map<String, dynamic>>.from(res);
          _isLoadingRiwayat = false;
        });
      }
    } catch (e) {
      debugPrint('Error load riwayat mutasi: $e');
      if (mounted) {
        setState(() => _isLoadingRiwayat = false);
      }
    }
  }

  // ==========================================
  // METODE UNGGAH & PEMILIHAN BERKAS
  // ==========================================

  void _showUploadPickerSheet(
    String jenis,
    Function(FileLampiranModel?) onSelected,
  ) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: _MutasiPalette.cardSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: _MutasiPalette.platinum,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Unggah $jenis',
                style: GoogleFonts.inter(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: _MutasiPalette.deepBlack,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Pilih metode untuk melampirkan berkas fisik dokumen:',
                style: GoogleFonts.inter(
                  fontSize: 12,
                  color: _MutasiPalette.textMuted,
                ),
              ),
              const SizedBox(height: 16),
              _buildPickerOptionTile(
                icon: LucideIcons.image,
                title: 'Galeri Gambar (Foto / Scan)',
                subtitle: 'Pilih file JPG/PNG dari galeri perangkat',
                onTap: () async {
                  Navigator.pop(ctx);
                  try {
                    final picker = ImagePicker();
                    final picked = await picker.pickImage(
                        source: ImageSource.gallery, imageQuality: 85);
                    if (picked != null) {
                      await _processPickedXFile(picked, jenis, onSelected);
                    }
                  } catch (e) {
                    debugPrint('Error pick gallery: $e');
                    _fallbackPickDocument(jenis, onSelected);
                  }
                },
              ),
              const SizedBox(height: 10),
              _buildPickerOptionTile(
                icon: LucideIcons.camera,
                title: 'Foto Fisik Kamera',
                subtitle: 'Ambil foto langsung dokumen atau berkas asli',
                onTap: () async {
                  Navigator.pop(ctx);
                  try {
                    final picker = ImagePicker();
                    final picked = await picker.pickImage(
                        source: ImageSource.camera, imageQuality: 85);
                    if (picked != null) {
                      await _processPickedXFile(picked, jenis, onSelected);
                    }
                  } catch (e) {
                    debugPrint('Error pick camera: $e');
                    _fallbackPickDocument(jenis, onSelected);
                  }
                },
              ),
              const SizedBox(height: 10),
              _buildPickerOptionTile(
                icon: LucideIcons.fileText,
                title: 'File Dokumen (PDF / Format Lain)',
                subtitle: 'Pilih dokumen dari memori perangkat',
                onTap: () async {
                  Navigator.pop(ctx);
                  await _fallbackPickDocument(jenis, onSelected);
                },
              ),
              const SizedBox(height: 10),
              _buildPickerOptionTile(
                icon: LucideIcons.sparkles,
                title: 'Gunakan Berkas Contoh (Simulasi)',
                subtitle: 'Pasang berkas contoh untuk pengujian cepat',
                highlightGold: true,
                onTap: () {
                  Navigator.pop(ctx);
                  _applySampleFile(jenis, onSelected);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPickerOptionTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    bool highlightGold = false,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: _MutasiPalette.tileSoft,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: highlightGold
                ? _MutasiPalette.gold.withValues(alpha: 0.6)
                : _MutasiPalette.platinum,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: highlightGold
                    ? _MutasiPalette.gold
                    : _MutasiPalette.oxfordNavy,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                icon,
                size: 18,
                color: highlightGold
                    ? _MutasiPalette.deepBlack
                    : _MutasiPalette.gold,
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
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                      color: _MutasiPalette.deepBlack,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: GoogleFonts.inter(
                      fontSize: 11.5,
                      color: _MutasiPalette.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              LucideIcons.chevronRight,
              size: 16,
              color: _MutasiPalette.oxfordNavy,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _processPickedXFile(
    XFile file,
    String jenis,
    Function(FileLampiranModel?) onSelected,
  ) async {
    try {
      final bytes = await file.readAsBytes();
      final size = bytes.length;
      if (size > 10 * 1024 * 1024) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Ukuran berkas maksimal 10 MB.'),
              backgroundColor: _MutasiPalette.deepBlack,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
        return;
      }

      String ext = '';
      if (file.name.contains('.')) {
        ext = file.name.split('.').last.toLowerCase();
      }

      String mime = 'application/octet-stream';
      if (ext == 'png') {
        mime = 'image/png';
      } else if (ext == 'jpg' || ext == 'jpeg') {
        mime = 'image/jpeg';
      } else if (ext == 'pdf') {
        mime = 'application/pdf';
      }

      final base64String = 'data:$mime;base64,${base64Encode(bytes)}';

      final model = FileLampiranModel(
        label: jenis,
        nama: file.name,
        ukuranBytes: size,
        ekstensi: ext,
        dataBase64: base64String,
      );

      setState(() => onSelected(model));

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Berkas $jenis berhasil dilampirkan: ${file.name}'),
            backgroundColor: _MutasiPalette.oxfordNavy,
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      debugPrint('Error proses berkas: $e');
    }
  }

  Future<void> _fallbackPickDocument(
    String jenis,
    Function(FileLampiranModel?) onSelected,
  ) async {
    try {
      const typeGroup = XTypeGroup(
        label: 'Dokumen & Gambar',
        extensions: <String>['jpg', 'jpeg', 'png', 'pdf', 'doc', 'docx'],
      );
      final file = await openFile(acceptedTypeGroups: <XTypeGroup>[typeGroup]);
      if (file != null) {
        await _processPickedXFile(file, jenis, onSelected);
      }
    } catch (e) {
      debugPrint('File picker fallback error: $e');
      _applySampleFile(jenis, onSelected);
    }
  }

  void _applySampleFile(String jenis, Function(FileLampiranModel?) onSelected) {
    const samplePngBase64 =
        'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==';

    String filename = 'dokumen_mutasi.png';
    String ext = 'png';
    final lower = jenis.toLowerCase();
    if (lower.contains('ktp')) {
      filename = 'ktp_pemohon_baru.png';
    } else if (lower.contains('sertifikat')) {
      filename = 'sertifikat_hak_milik_tanah.pdf';
      ext = 'pdf';
    } else if (lower.contains('akta') ||
        lower.contains('ajb') ||
        lower.contains('waris')) {
      filename = 'akta_jual_beli_ppat.pdf';
      ext = 'pdf';
    } else if (lower.contains('lunas') || lower.contains('pbb')) {
      filename = 'bukti_lunas_pbb_terakhir.pdf';
      ext = 'pdf';
    } else if (lower.contains('desa') || lower.contains('pengantar')) {
      filename = 'surat_keterangan_reje_kampung.pdf';
      ext = 'pdf';
    }

    final model = FileLampiranModel(
      label: jenis,
      nama: filename,
      ukuranBytes: 250 * 1024,
      ekstensi: ext,
      dataBase64: samplePngBase64,
    );

    setState(() => onSelected(model));

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Berkas contoh untuk $jenis dipasang: ${model.nama}'),
          backgroundColor: _MutasiPalette.oxfordNavy,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  void _showFilePreview(FileLampiranModel doc) {
    Uint8List? imageBytes;
    bool isImage = false;
    try {
      String clean = doc.dataBase64;
      if (clean.contains(',')) clean = clean.split(',').last;
      imageBytes = base64Decode(clean);
      if (doc.ekstensi == 'png' ||
          doc.ekstensi == 'jpg' ||
          doc.ekstensi == 'jpeg' ||
          doc.dataBase64.startsWith('data:image/')) {
        isImage = true;
      }
    } catch (_) {}

    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: _MutasiPalette.cardSurface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 500, maxHeight: 580),
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: _MutasiPalette.oxfordNavy,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      isImage ? LucideIcons.image : LucideIcons.fileText,
                      color: _MutasiPalette.gold,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          doc.label,
                          style: GoogleFonts.inter(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            color: _MutasiPalette.deepBlack,
                          ),
                        ),
                        Text(
                          '${doc.nama} • ${(doc.ukuranBytes / 1024).toStringAsFixed(1)} KB',
                          style: GoogleFonts.inter(
                            fontSize: 11.5,
                            color: _MutasiPalette.textMuted,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(LucideIcons.x,
                        size: 20, color: _MutasiPalette.oxfordNavy),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const Divider(height: 20, color: _MutasiPalette.platinum),
              Expanded(
                child: Center(
                  child: isImage && imageBytes != null
                      ? InteractiveViewer(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child:
                                Image.memory(imageBytes, fit: BoxFit.contain),
                          ),
                        )
                      : Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            color: _MutasiPalette.tileSoft,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: _MutasiPalette.platinum),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                width: 64,
                                height: 64,
                                decoration: BoxDecoration(
                                  color: _MutasiPalette.oxfordNavy,
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: const Icon(
                                  LucideIcons.fileCheck2,
                                  size: 32,
                                  color: _MutasiPalette.gold,
                                ),
                              ),
                              const SizedBox(height: 14),
                              Text(
                                doc.nama,
                                style: GoogleFonts.inter(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13.5,
                                  color: _MutasiPalette.deepBlack,
                                ),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Dokumen ${doc.ekstensi.toUpperCase()} terlampir sah.\nSiap diverifikasi petugas BPKPAD.',
                                style: GoogleFonts.inter(
                                  fontSize: 12,
                                  color: _MutasiPalette.textMuted,
                                  height: 1.4,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ],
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

  // ==========================================
  // PENGIRIMAN DATA PENGAJUAN MUTASI
  // ==========================================

  Future<void> _submitPengajuanMutasi() async {
    final nop = _nopController.text.trim().replaceAll(RegExp(r'[^0-9]'), '');
    final pemilikLama = _pemilikLamaController.text.trim();
    final pemilikBaru = _pemilikBaruController.text.trim();
    final nikBaru = _nikBaruController.text.trim();
    final noHp = _noHpBaruController.text.trim();
    final alamatBaru = _alamatBaruController.text.trim();
    final keterangan = _keteranganController.text.trim();
    final alamatObjek = _alamatObjekController.text.trim();

    if (nop.isEmpty) {
      _showWarningSnackBar(
          'Silakan pilih atau masukkan Nomor Objek Pajak (NOP)');
      return;
    }
    if (nop.length < 10) {
      _showWarningSnackBar('Nomor Objek Pajak (NOP) minimal 10 digit');
      return;
    }
    if (pemilikLama.isEmpty) {
      _showWarningSnackBar('Silakan isi Nama Pemilik Saat Ini / Lama');
      return;
    }

    final isNeedNewOwner = _jenisMutasi.startsWith('Balik Nama') ||
        _jenisMutasi.contains('Pemecahan');
    if (isNeedNewOwner) {
      if (pemilikBaru.isEmpty) {
        _showWarningSnackBar('Silakan isi Nama Pemilik Baru (sesuai KTP)');
        return;
      }
      if (nikBaru.length != 16) {
        _showWarningSnackBar('NIK Pemilik Baru harus 16 digit');
        return;
      }
    }

    if (noHp.isEmpty) {
      _showWarningSnackBar('Silakan masukkan nomor WhatsApp/HP aktif pemohon');
      return;
    }

    if (_fileKtp == null) {
      _showWarningSnackBar('KTP Pemohon / Penerima Hak wajib diunggah');
      return;
    }
    if (_fileSertifikat == null) {
      _showWarningSnackBar('Sertifikat / Bukti Alas Hak Tanah wajib diunggah');
      return;
    }
    if (isNeedNewOwner && _fileAjb == null) {
      _showWarningSnackBar(
          'Akta Jual Beli / Surat Waris / Hibah wajib dilampirkan untuk permohonan balik nama');
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final user = _supabase.auth.currentUser;
      String? wpId;

      if (user != null) {
        final profile = await _supabase
            .from('users')
            .select('id')
            .or('auth_id.eq.${user.id},id.eq.${user.id}')
            .maybeSingle();
        if (profile != null) {
          wpId = profile['id'];
        }
      }

      String? finalObjekId = _selectedObjekPajakId;
      if (finalObjekId == null) {
        try {
          final objekRes = await _supabase
              .from('objek_pajak')
              .select('id, wajib_pajak_id')
              .eq('nop', nop)
              .maybeSingle();
          if (objekRes != null) {
            finalObjekId = objekRes['id'];
            wpId ??= objekRes['wajib_pajak_id'];
          }
        } catch (_) {}
      }

      if (wpId == null) {
        final anyUser =
            await _supabase.from('users').select('id').limit(1).maybeSingle();
        if (anyUser != null) {
          wpId = anyUser['id'];
        } else {
          wpId = 'dacdea18-abc9-4f33-80fd-00b02001cb3c';
        }
      }

      final tahun = DateTime.now().year;
      final uniqueSuffix =
          DateTime.now().millisecondsSinceEpoch.toString().substring(7);
      final nomorPengajuan = 'MTS-$tahun-$uniqueSuffix';

      final List<Map<String, dynamic>> lampiranPayload = [];
      if (_fileKtp != null) lampiranPayload.add(_fileKtp!.toMap());
      if (_fileSertifikat != null) {
        lampiranPayload.add(_fileSertifikat!.toMap());
      }
      if (_fileAjb != null) lampiranPayload.add(_fileAjb!.toMap());
      if (_fileBuktiLunas != null) {
        lampiranPayload.add(_fileBuktiLunas!.toMap());
      }
      if (_fileSuratDesa != null) lampiranPayload.add(_fileSuratDesa!.toMap());

      final String formattedKeterangan = [
        'NOP: $nop',
        if (alamatObjek.isNotEmpty) 'Letak Objek: $alamatObjek',
        'Pemilik Terdaftar: $pemilikLama',
        if (isNeedNewOwner) 'Pemilik Baru: $pemilikBaru (NIK: $nikBaru)',
        if (keterangan.isNotEmpty) 'Catatan: $keterangan',
      ].join(' | ');

      final insertData = {
        'nomor_pengajuan': nomorPengajuan,
        'jenis_mutasi': _jenisMutasi,
        'status': 'Menunggu Verifikasi',
        'wajib_pajak_id': wpId,
        'objek_pajak_id': ?finalObjekId,
        'nama_pemohon_baru': isNeedNewOwner ? pemilikBaru : pemilikLama,
        'nik_pemohon_baru': isNeedNewOwner ? nikBaru : null,
        'alamat_pemohon_baru': isNeedNewOwner ? alamatBaru : null,
        'no_hp_pemohon_baru': noHp,
        'keterangan': formattedKeterangan,
        'lampiran_dokumen': lampiranPayload,
        'created_at': DateTime.now().toIso8601String(),
        'updated_at': DateTime.now().toIso8601String(),
      };

      await _supabase.from('pengajuan_mutasi').insert(insertData);

      if (mounted) {
        setState(() => _isSubmitting = false);
        _showSuccessDialog(nomorPengajuan);
      }
    } catch (e) {
      debugPrint('Error submit pengajuan mutasi: $e');
      if (mounted) {
        setState(() => _isSubmitting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal mengirim permohonan mutasi: $e'),
            backgroundColor: _MutasiPalette.deepBlack,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  void _showWarningSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(LucideIcons.alertTriangle,
                color: _MutasiPalette.gold, size: 18),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                message,
                style: GoogleFonts.inter(
                  fontSize: 12.5,
                  color: _MutasiPalette.textOnDark,
                ),
              ),
            ),
          ],
        ),
        backgroundColor: _MutasiPalette.oxfordNavy,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _showSuccessDialog(String nomorTiket) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogCtx) {
        return AlertDialog(
          backgroundColor: _MutasiPalette.cardSurface,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: const BoxDecoration(
                  color: _MutasiPalette.oxfordNavy,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  LucideIcons.checkCircle2,
                  color: _MutasiPalette.gold,
                  size: 40,
                ),
              ),
              const SizedBox(height: 18),
              Text(
                'Permohonan Mutasi Terkirim',
                style: GoogleFonts.inter(
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                  color: _MutasiPalette.deepBlack,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                'Data dan berkas persyaratan telah masuk ke antrean verifikasi BPKPAD Kabupaten Bener Meriah.',
                style: GoogleFonts.inter(
                  color: _MutasiPalette.textMuted,
                  fontSize: 12.5,
                  height: 1.45,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: _MutasiPalette.tileSoft,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: _MutasiPalette.platinum),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Nomor Tiket:',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        color: _MutasiPalette.textMuted,
                      ),
                    ),
                    Text(
                      nomorTiket,
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: _MutasiPalette.oxfordNavy,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      Navigator.pop(dialogCtx);
                      _resetForm();
                      _tabController.animateTo(1);
                      _loadRiwayatMutasi();
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: _MutasiPalette.oxfordNavy,
                      side: const BorderSide(color: _MutasiPalette.platinum),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(
                      'Cek Riwayat',
                      style: GoogleFonts.inter(fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(dialogCtx);
                      Navigator.pop(context);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _MutasiPalette.gold,
                      foregroundColor: _MutasiPalette.deepBlack,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(
                      'Kembali',
                      style: GoogleFonts.inter(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  void _resetForm() {
    _nopController.clear();
    _alamatObjekController.clear();
    _pemilikLamaController.clear();
    _nikBaruController.clear();
    _pemilikBaruController.clear();
    _alamatBaruController.clear();
    _keteranganController.clear();
    setState(() {
      _selectedObjekPajakId = null;
      _fileKtp = null;
      _fileSertifikat = null;
      _fileAjb = null;
      _fileBuktiLunas = null;
      _fileSuratDesa = null;
    });
  }

  // ==========================================
  // WIDGET BUILDERS (DASHBOARD CONCEPT)
  // ==========================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _MutasiPalette.bgSoftWhite,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: _buildPillTabSwitcher(),
            ),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildFormTab(),
                  _buildRiwayatTab(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── 1. Top Minimal Header Bar ──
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
              color: _MutasiPalette.deepBlack,
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Mutasi PBB-P2',
                  style: GoogleFonts.inter(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: _MutasiPalette.deepBlack,
                    letterSpacing: -0.3,
                  ),
                ),
                Text(
                  'Balik Nama, Pemecahan & Koreksi Data',
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    color: _MutasiPalette.textMuted,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: () {
              final nextTab = _activeTab == 0 ? 1 : 0;
              _tabController.animateTo(nextTab);
              if (nextTab == 1) _loadRiwayatMutasi();
            },
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: _MutasiPalette.tileSoft,
                shape: BoxShape.circle,
                border: Border.all(color: _MutasiPalette.platinum),
              ),
              child: Stack(
                alignment: Alignment.center,
                clipBehavior: Clip.none,
                children: [
                  Icon(
                    _activeTab == 0
                        ? LucideIcons.history
                        : LucideIcons.fileEdit,
                    size: 17,
                    color: _MutasiPalette.oxfordNavy,
                  ),
                  if (_activeTab == 0 && _riwayatList.isNotEmpty)
                    Positioned(
                      top: -2,
                      right: -2,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 5, vertical: 1),
                        decoration: BoxDecoration(
                          color: _MutasiPalette.gold,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: _MutasiPalette.bgSoftWhite,
                            width: 1.2,
                          ),
                        ),
                        child: Text(
                          '${_riwayatList.length}',
                          style: GoogleFonts.inter(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                            color: _MutasiPalette.deepBlack,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── 2. Pill Segmented Tab Switcher ──
  Widget _buildPillTabSwitcher() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: _MutasiPalette.tileSoft,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _MutasiPalette.platinum),
      ),
      child: Row(
        children: [
          Expanded(
            child: _buildPillTabItem(
              index: 0,
              icon: LucideIcons.fileEdit,
              label: 'Formulir Mutasi',
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: _buildPillTabItem(
              index: 1,
              icon: LucideIcons.history,
              label: _riwayatList.isNotEmpty
                  ? 'Riwayat (${_riwayatList.length})'
                  : 'Riwayat Pengajuan',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPillTabItem({
    required int index,
    required IconData icon,
    required String label,
  }) {
    final isActive = _activeTab == index;
    return GestureDetector(
      onTap: () {
        _tabController.animateTo(index);
        if (index == 1) _loadRiwayatMutasi();
      },
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
        decoration: BoxDecoration(
          color: isActive ? _MutasiPalette.oxfordNavy : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 16,
              color:
                  isActive ? _MutasiPalette.gold : _MutasiPalette.textMuted,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                style: GoogleFonts.inter(
                  fontSize: 12.5,
                  fontWeight: isActive ? FontWeight.w700 : FontWeight.w600,
                  color: isActive
                      ? _MutasiPalette.textOnDark
                      : _MutasiPalette.textMuted,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── 3. Tab Formulir Mutasi ──
  Widget _buildFormTab() {
    final isNeedNewOwner = _jenisMutasi.startsWith('Balik Nama') ||
        _jenisMutasi.contains('Pemecahan');

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeroBanner(),
          const SizedBox(height: 20),
          _buildJenisMutasiSection(),
          const SizedBox(height: 18),
          _buildDataObjekPajakSection(),
          const SizedBox(height: 18),
          if (isNeedNewOwner) ...[
            _buildDataPemohonBaruSection(),
            const SizedBox(height: 18),
          ],
          _buildKeteranganSection(),
          const SizedBox(height: 18),
          _buildDokumenPersyaratanSection(),
          const SizedBox(height: 22),
          _buildSubmitButton(),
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
            _MutasiPalette.oxfordNavy,
            Color(0xFF0B1325),
            _MutasiPalette.deepBlack,
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: _MutasiPalette.oxfordNavy.withValues(alpha: 0.22),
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
                      _MutasiPalette.gold.withValues(alpha: 0.26),
                      _MutasiPalette.gold.withValues(alpha: 0.0),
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
                  color: _MutasiPalette.gold.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: _MutasiPalette.gold.withValues(alpha: 0.3),
                  ),
                ),
                child: const Icon(
                  LucideIcons.arrowLeftRight,
                  size: 28,
                  color: _MutasiPalette.gold,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 18, 86, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Layanan Mutasi Resmi BPKPAD',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: _MutasiPalette.textOnDarkMuted,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'Mutasi & Balik Nama',
                    style: GoogleFonts.inter(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: _MutasiPalette.textOnDark,
                      letterSpacing: -0.4,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      const Icon(LucideIcons.zap,
                          size: 13, color: _MutasiPalette.gold),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Jual beli, waris, pemecahan & koreksi data',
                          style: GoogleFonts.inter(
                            fontSize: 11.5,
                            color: _MutasiPalette.textOnDark,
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
                          size: 13, color: _MutasiPalette.gold),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Pantau status verifikasi secara real-time',
                          style: GoogleFonts.inter(
                            fontSize: 11.5,
                            color: _MutasiPalette.textOnDarkMuted,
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

  Widget _buildJenisMutasiSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Pilih Jenis Mutasi *',
          style: GoogleFonts.inter(
            fontSize: 15.5,
            fontWeight: FontWeight.w700,
            color: _MutasiPalette.deepBlack,
            letterSpacing: -0.2,
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 86,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: _jenisOptions.length,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (context, idx) {
              final opt = _jenisOptions[idx];
              final isSelected = _jenisMutasi == opt.value;
              return GestureDetector(
                onTap: () => setState(() => _jenisMutasi = opt.value),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 108,
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 10),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? _MutasiPalette.oxfordNavy
                        : _MutasiPalette.tileSoft,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isSelected
                          ? _MutasiPalette.oxfordNavy
                          : _MutasiPalette.platinum,
                      width: 1.2,
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: isSelected
                              ? _MutasiPalette.gold.withValues(alpha: 0.16)
                              : _MutasiPalette.oxfordNavy
                                  .withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(9),
                        ),
                        child: Icon(
                          opt.icon,
                          size: 16,
                          color: isSelected
                              ? _MutasiPalette.gold
                              : _MutasiPalette.oxfordNavy,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        opt.shortLabel,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: isSelected
                              ? _MutasiPalette.textOnDark
                              : _MutasiPalette.oxfordNavy,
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

  Widget _buildSectionCard({
    required IconData icon,
    required String title,
    Widget? trailing,
    required Widget child,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _MutasiPalette.cardSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _MutasiPalette.platinum, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: _MutasiPalette.deepBlack.withValues(alpha: 0.03),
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
                  color: _MutasiPalette.oxfordNavy,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: _MutasiPalette.gold, size: 17),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: GoogleFonts.inter(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: _MutasiPalette.deepBlack,
                  ),
                ),
              ),
              ?trailing,
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }

  Widget _buildDataObjekPajakSection() {
    return _buildSectionCard(
      icon: LucideIcons.mapPin,
      title: 'Data Objek Pajak Lama',
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_userObjekPajakList.isNotEmpty) ...[
              Text(
                'Pilih Cepat Objek Terdaftar Anda:',
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: _MutasiPalette.textMuted,
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 58,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  itemCount: _userObjekPajakList.length + 1,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (context, idx) {
                    if (idx == 0) {
                      final isManual = _selectedObjekPajakId == null;
                      return GestureDetector(
                        onTap: () => _onSelectObjekPajak(null),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: isManual
                                ? _MutasiPalette.oxfordNavy
                                : _MutasiPalette.tileSoft,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isManual
                                  ? _MutasiPalette.oxfordNavy
                                  : _MutasiPalette.platinum,
                            ),
                          ),
                          child: Text(
                            'Input Manual',
                            style: GoogleFonts.inter(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: isManual
                                  ? _MutasiPalette.gold
                                  : _MutasiPalette.oxfordNavy,
                            ),
                          ),
                        ),
                      );
                    }
                    final op = _userObjekPajakList[idx - 1];
                    final isSel = _selectedObjekPajakId == op['id'];
                    return GestureDetector(
                      onTap: () => _onSelectObjekPajak(op['id']),
                      child: Container(
                        width: 195,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: isSel
                              ? _MutasiPalette.oxfordNavy
                              : _MutasiPalette.tileSoft,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isSel
                                ? _MutasiPalette.oxfordNavy
                                : _MutasiPalette.platinum,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              _formatNop(op['nop']?.toString() ?? '-'),
                              style: GoogleFonts.inter(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: isSel
                                    ? _MutasiPalette.gold
                                    : _MutasiPalette.deepBlack,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              op['alamat_objek']?.toString() ?? 'Tanpa Alamat',
                              style: GoogleFonts.inter(
                                fontSize: 10,
                                color: isSel
                                    ? _MutasiPalette.textOnDarkMuted
                                    : _MutasiPalette.textMuted,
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
              const SizedBox(height: 14),
            ],
            _buildInputField(
              controller: _nopController,
              label: 'Nomor Objek Pajak (NOP) 18 Digit *',
              hint: 'Contoh: 111701000100100010',
              icon: LucideIcons.hash,
              keyboardType: TextInputType.number,
              onChanged: (val) {
                if (val.length >= 10) _lookupPemilikLama(val);
              },
            ),
            const SizedBox(height: 14),
            _buildInputField(
              controller: _pemilikLamaController,
              label: 'Nama Pemilik Saat Ini / Terdaftar *',
              hint: 'Nama sesuai yang tercetak pada SPPT PBB',
              icon: LucideIcons.user,
            ),
            const SizedBox(height: 14),
            _buildInputField(
              controller: _alamatObjekController,
              label: 'Alamat / Letak Objek Pajak',
              hint: 'Contoh: Kampung Serule Kayu, Kec. Bukit',
              icon: LucideIcons.map,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDataPemohonBaruSection() {
    return _buildSectionCard(
      icon: LucideIcons.userPlus,
      title: 'Data Pemilik Baru (Penerima Hak)',
      child: Column(
        children: [
          _buildInputField(
            controller: _nikBaruController,
            label: 'NIK Pemilik Baru (16 Digit) *',
            hint: 'Contoh: 1117011234560001',
            icon: LucideIcons.idCard,
            keyboardType: TextInputType.number,
          ),
          const SizedBox(height: 14),
          _buildInputField(
            controller: _pemilikBaruController,
            label: 'Nama Lengkap Pemilik Baru *',
            hint: 'Nama lengkap sesuai KTP pemilik baru',
            icon: LucideIcons.user,
          ),
          const SizedBox(height: 14),
          _buildInputField(
            controller: _noHpBaruController,
            label: 'Nomor WhatsApp / HP Pemohon *',
            hint: 'Contoh: 081234567890',
            icon: LucideIcons.phone,
            keyboardType: TextInputType.phone,
          ),
          const SizedBox(height: 14),
          _buildInputField(
            controller: _alamatBaruController,
            label: 'Alamat Domisili Pemilik Baru',
            hint: 'Contoh: Jl. Bandara Rembele No. 20, Bale Atu',
            icon: LucideIcons.home,
          ),
        ],
      ),
    );
  }

  Widget _buildKeteranganSection() {
    return _buildSectionCard(
      icon: LucideIcons.fileText,
      title: 'Rincian / Keterangan',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Jelaskan dasar peralihan hak atau rincian pembetulan data (luas tanah, bangunan, atau nomor akta):',
            style: GoogleFonts.inter(
              fontSize: 12,
              color: _MutasiPalette.textMuted,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 12),
          _buildInputField(
            controller: _keteranganController,
            label: 'Dasar Permohonan / Catatan',
            hint:
                'Contoh: Sesuai Akta Jual Beli PPAT No. 12/AJB/2026 atau pemecahan kavling waris',
            icon: LucideIcons.fileText,
            maxLines: 3,
          ),
        ],
      ),
    );
  }

  Widget _buildDokumenPersyaratanSection() {
    final isNeedAjb = _jenisMutasi.startsWith('Balik Nama') ||
        _jenisMutasi.contains('Pemecahan');

    return _buildSectionCard(
      icon: LucideIcons.paperclip,
      title: 'Dokumen Persyaratan',
      trailing: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: _MutasiPalette.oxfordNavy,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          '$_attachedDocCount / 5 Berkas',
          style: GoogleFonts.inter(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            color: _MutasiPalette.gold,
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Lampirkan foto atau dokumen scan asli (JPG/PNG/PDF). Pastikan teks terbaca jelas.',
            style: GoogleFonts.inter(
              fontSize: 12,
              color: _MutasiPalette.textMuted,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 14),
          _buildDocumentSlot(
            label: 'KTP Pemohon / Penerima Hak',
            doc: _fileKtp,
            isRequired: true,
            icon: LucideIcons.idCard,
            onTapUpload: () =>
                _showUploadPickerSheet('KTP Pemohon', (m) => _fileKtp = m),
            onRemove: () => setState(() => _fileKtp = null),
          ),
          const SizedBox(height: 10),
          _buildDocumentSlot(
            label: 'Sertifikat Tanah / Alas Hak (SHM/Girik)',
            doc: _fileSertifikat,
            isRequired: true,
            icon: LucideIcons.fileText,
            onTapUpload: () => _showUploadPickerSheet(
                'Sertifikat Tanah', (m) => _fileSertifikat = m),
            onRemove: () => setState(() => _fileSertifikat = null),
          ),
          const SizedBox(height: 10),
          _buildDocumentSlot(
            label: 'Akta Jual Beli / Surat Waris / Hibah',
            doc: _fileAjb,
            isRequired: isNeedAjb,
            icon: LucideIcons.clipboardList,
            onTapUpload: () => _showUploadPickerSheet(
                'Akta / Surat Bukti Hak', (m) => _fileAjb = m),
            onRemove: () => setState(() => _fileAjb = null),
          ),
          const SizedBox(height: 10),
          _buildDocumentSlot(
            label: 'Bukti Lunas PBB Tahun Terakhir',
            doc: _fileBuktiLunas,
            isRequired: false,
            icon: LucideIcons.receipt,
            onTapUpload: () => _showUploadPickerSheet(
                'Bukti Lunas PBB', (m) => _fileBuktiLunas = m),
            onRemove: () => setState(() => _fileBuktiLunas = null),
          ),
          const SizedBox(height: 10),
          _buildDocumentSlot(
            label: 'Surat Pengantar Reje Kampung / Desa',
            doc: _fileSuratDesa,
            isRequired: false,
            icon: LucideIcons.building,
            onTapUpload: () => _showUploadPickerSheet(
                'Surat Reje Kampung', (m) => _fileSuratDesa = m),
            onRemove: () => setState(() => _fileSuratDesa = null),
          ),
        ],
      ),
    );
  }

  Widget _buildDocumentSlot({
    required String label,
    required FileLampiranModel? doc,
    required bool isRequired,
    required IconData icon,
    required VoidCallback onTapUpload,
    required VoidCallback onRemove,
  }) {
    final bool isAttached = doc != null;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _MutasiPalette.tileSoft,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isAttached
              ? _MutasiPalette.gold
              : _MutasiPalette.platinum,
          width: isAttached ? 1.4 : 1.0,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: isAttached
                  ? _MutasiPalette.oxfordNavy
                  : _MutasiPalette.cardSurface,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              isAttached ? LucideIcons.checkCircle2 : icon,
              color: isAttached
                  ? _MutasiPalette.gold
                  : _MutasiPalette.oxfordNavy,
              size: 18,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        label,
                        style: GoogleFonts.inter(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: _MutasiPalette.deepBlack,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (isRequired)
                      Text(
                        ' *',
                        style: GoogleFonts.inter(
                          color: _MutasiPalette.goldDark,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  isAttached
                      ? '${doc.nama} • ${(doc.ukuranBytes / 1024).toStringAsFixed(1)} KB'
                      : (isRequired ? 'Wajib dilampirkan' : 'Opsional'),
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    color: isAttached
                        ? _MutasiPalette.oxfordNavy
                        : _MutasiPalette.textMuted,
                    fontWeight:
                        isAttached ? FontWeight.w600 : FontWeight.w400,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (isAttached) ...[
            GestureDetector(
              onTap: () => _showFilePreview(doc),
              child: Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: _MutasiPalette.cardSurface,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: _MutasiPalette.platinum),
                ),
                child: const Icon(
                  LucideIcons.eye,
                  size: 15,
                  color: _MutasiPalette.oxfordNavy,
                ),
              ),
            ),
            const SizedBox(width: 6),
            GestureDetector(
              onTap: onRemove,
              child: Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: _MutasiPalette.deepBlack,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  LucideIcons.x,
                  size: 15,
                  color: _MutasiPalette.gold,
                ),
              ),
            ),
          ] else
            ElevatedButton(
              onPressed: onTapUpload,
              style: ElevatedButton.styleFrom(
                backgroundColor: _MutasiPalette.gold,
                foregroundColor: _MutasiPalette.deepBlack,
                elevation: 0,
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                minimumSize: Size.zero,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: Text(
                'Unggah',
                style: GoogleFonts.inter(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildInputField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    TextInputType? keyboardType,
    int maxLines = 1,
    Function(String)? onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: _MutasiPalette.deepBlack,
          ),
        ),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          maxLines: maxLines,
          onChanged: onChanged,
          style: GoogleFonts.inter(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: _MutasiPalette.deepBlack,
          ),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: GoogleFonts.inter(
              fontSize: 12,
              color: _MutasiPalette.textMuted,
            ),
            prefixIcon: maxLines == 1
                ? Icon(icon, size: 17, color: _MutasiPalette.oxfordNavy)
                : null,
            fillColor: _MutasiPalette.tileSoft,
            filled: true,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: _MutasiPalette.platinum),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: _MutasiPalette.platinum),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(
                color: _MutasiPalette.oxfordNavy,
                width: 1.4,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSubmitButton() {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: _isSubmitting ? null : _submitPengajuanMutasi,
        style: ElevatedButton.styleFrom(
          backgroundColor: _MutasiPalette.gold,
          foregroundColor: _MutasiPalette.deepBlack,
          padding: const EdgeInsets.symmetric(vertical: 15),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          elevation: 0,
        ),
        child: _isSubmitting
            ? const SizedBox(
                height: 20,
                width: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: _MutasiPalette.deepBlack,
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(LucideIcons.send, size: 18),
                  const SizedBox(width: 8),
                  Text(
                    'Kirim Permohonan Mutasi',
                    style: GoogleFonts.inter(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  // ==========================================
  // TAB RIWAYAT PENGAJUAN
  // ==========================================

  Widget _buildRiwayatTab() {
    if (_isLoadingRiwayat) {
      return const Center(
        child: CircularProgressIndicator(
          strokeWidth: 2.2,
          color: _MutasiPalette.gold,
        ),
      );
    }

    if (_riwayatList.isEmpty) {
      return RefreshIndicator(
        color: _MutasiPalette.gold,
        backgroundColor: _MutasiPalette.oxfordNavy,
        onRefresh: _loadRiwayatMutasi,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const SizedBox(height: 50),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: const BoxDecoration(
                  color: _MutasiPalette.tileSoft,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  LucideIcons.history,
                  size: 44,
                  color: _MutasiPalette.oxfordNavy,
                ),
              ),
              const SizedBox(height: 18),
              Text(
                'Belum Ada Riwayat Mutasi',
                style: GoogleFonts.inter(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w700,
                  color: _MutasiPalette.deepBlack,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Anda belum mengajukan permohonan balik nama atau mutasi data PBB.',
                style: GoogleFonts.inter(
                  fontSize: 12.5,
                  color: _MutasiPalette.textMuted,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: () => _tabController.animateTo(0),
                icon: const Icon(LucideIcons.plus, size: 17),
                label: Text(
                  'Buat Pengajuan Sekarang',
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _MutasiPalette.gold,
                  foregroundColor: _MutasiPalette.deepBlack,
                  elevation: 0,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      color: _MutasiPalette.gold,
      backgroundColor: _MutasiPalette.oxfordNavy,
      onRefresh: _loadRiwayatMutasi,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        itemCount: _riwayatList.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, index) => _buildRiwayatCard(_riwayatList[index]),
      ),
    );
  }

  Widget _buildRiwayatCard(Map<String, dynamic> item) {
    final status = (item['status'] ?? 'Menunggu Verifikasi').toString();
    final noTiket = item['nomor_pengajuan'] ?? '-';
    final jenis = item['jenis_mutasi'] ?? 'Mutasi PBB';
    final namaPemohon = item['nama_pemohon_baru'] ?? '-';
    final op = item['objek_pajak'] as Map<String, dynamic>?;
    final nop = op?['nop']?.toString() ?? '-';
    final alamat = op?['alamat_objek']?.toString() ?? '';
    final createdAt = item['created_at'];
    final catatanPetugas = item['catatan_petugas'];

    Color badgeBg;
    Color badgeText;
    if (status == 'Selesai') {
      badgeBg = _MutasiPalette.gold;
      badgeText = _MutasiPalette.deepBlack;
    } else if (status == 'Ditolak') {
      badgeBg = _MutasiPalette.deepBlack;
      badgeText = _MutasiPalette.textOnDark;
    } else if (status == 'Sedang Diproses') {
      badgeBg = _MutasiPalette.oxfordNavy;
      badgeText = _MutasiPalette.gold;
    } else {
      badgeBg = _MutasiPalette.gold.withValues(alpha: 0.22);
      badgeText = _MutasiPalette.goldDark;
    }

    String formattedDate = '-';
    if (createdAt != null) {
      try {
        final dt = DateTime.parse(createdAt.toString()).toLocal();
        formattedDate = DateFormat('dd MMM yyyy, HH:mm', 'id_ID').format(dt);
      } catch (_) {
        formattedDate = createdAt.toString();
      }
    }

    int lampiranCount = 0;
    if (item['lampiran_dokumen'] is List) {
      lampiranCount = (item['lampiran_dokumen'] as List).length;
    }

    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: () => _showDetailRiwayatDialog(item),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: _MutasiPalette.cardSurface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: _MutasiPalette.platinum, width: 1.2),
          boxShadow: [
            BoxShadow(
              color: _MutasiPalette.deepBlack.withValues(alpha: 0.03),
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
                Text(
                  noTiket,
                  style: GoogleFonts.inter(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: _MutasiPalette.oxfordNavy,
                  ),
                ),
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
            const SizedBox(height: 10),
            Text(
              jenis,
              style: GoogleFonts.inter(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: _MutasiPalette.deepBlack,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Pemohon / Pemilik Baru: $namaPemohon',
              style: GoogleFonts.inter(
                fontSize: 12.5,
                color: _MutasiPalette.oxfordNavy,
                fontWeight: FontWeight.w500,
              ),
            ),
            if (nop != '-') ...[
              const SizedBox(height: 2),
              Text(
                'NOP: ${_formatNop(nop)}${alamat.isNotEmpty ? " • $alamat" : ""}',
                style: GoogleFonts.inter(
                  fontSize: 11.5,
                  color: _MutasiPalette.textMuted,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
            const SizedBox(height: 10),
            Container(height: 1, color: _MutasiPalette.platinum),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  formattedDate,
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    color: _MutasiPalette.textMuted,
                  ),
                ),
                if (lampiranCount > 0)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: _MutasiPalette.tileSoft,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          LucideIcons.paperclip,
                          size: 13,
                          color: _MutasiPalette.oxfordNavy,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '$lampiranCount Berkas',
                          style: GoogleFonts.inter(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: _MutasiPalette.oxfordNavy,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
            if (catatanPetugas != null &&
                catatanPetugas.toString().trim().isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: _MutasiPalette.tileSoft,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: _MutasiPalette.platinum),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      LucideIcons.info,
                      size: 15,
                      color: _MutasiPalette.oxfordNavy,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Catatan Petugas: "$catatanPetugas"',
                        style: GoogleFonts.inter(
                          fontSize: 11.5,
                          fontStyle: FontStyle.italic,
                          color: _MutasiPalette.deepBlack,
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

  void _showDetailRiwayatDialog(Map<String, dynamic> item) {
    final status = (item['status'] ?? 'Menunggu Verifikasi').toString();
    final noTiket = item['nomor_pengajuan'] ?? '-';
    final jenis = item['jenis_mutasi'] ?? 'Mutasi PBB';
    final namaPemohon = item['nama_pemohon_baru'] ?? '-';
    final nikPemohon = item['nik_pemohon_baru'] ?? '-';
    final noHp = item['no_hp_pemohon_baru'] ?? '-';
    final keterangan = item['keterangan'] ?? '-';
    final catatan = item['catatan_petugas'] ?? '-';

    List<dynamic> lampiran = [];
    if (item['lampiran_dokumen'] is List) {
      lampiran = item['lampiran_dokumen'];
    }

    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: _MutasiPalette.cardSurface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 500, maxHeight: 650),
          padding: const EdgeInsets.all(20),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Detail Mutasi',
                      style: GoogleFonts.inter(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: _MutasiPalette.deepBlack,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(LucideIcons.x,
                          size: 20, color: _MutasiPalette.oxfordNavy),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
                const Divider(color: _MutasiPalette.platinum),
                const SizedBox(height: 8),
                _buildDetailRow('Nomor Pengajuan', noTiket),
                _buildDetailRow('Jenis Permohonan', jenis),
                _buildDetailRow('Status Saat Ini', status),
                _buildDetailRow('Nama Pemohon Baru', namaPemohon),
                if (nikPemohon != '-')
                  _buildDetailRow('NIK Pemohon Baru', nikPemohon),
                _buildDetailRow('No WhatsApp / HP', noHp),
                _buildDetailRow('Keterangan / Rincian', keterangan),
                _buildDetailRow('Catatan BPKPAD', catatan),
                const SizedBox(height: 16),
                Text(
                  'Berkas Lampiran (${lampiran.length}):',
                  style: GoogleFonts.inter(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                    color: _MutasiPalette.deepBlack,
                  ),
                ),
                const SizedBox(height: 8),
                if (lampiran.isEmpty)
                  Text(
                    'Tidak ada berkas fisik terlampir.',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      color: _MutasiPalette.textMuted,
                    ),
                  )
                else
                  ...lampiran.map((d) {
                    final label =
                        d['label'] ?? d['jenis'] ?? d['nama'] ?? 'Dokumen';
                    final fileName = d['nama_file'] ?? d['nama'] ?? 'berkas';
                    final base64 = d['data_base64'] ?? '';
                    final hasBase64 = base64.toString().isNotEmpty;

                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 9),
                      decoration: BoxDecoration(
                        color: _MutasiPalette.tileSoft,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: _MutasiPalette.platinum),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            LucideIcons.fileText,
                            size: 18,
                            color: _MutasiPalette.oxfordNavy,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  label,
                                  style: GoogleFonts.inter(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: _MutasiPalette.deepBlack,
                                  ),
                                ),
                                Text(
                                  fileName,
                                  style: GoogleFonts.inter(
                                    fontSize: 11,
                                    color: _MutasiPalette.textMuted,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                          if (hasBase64)
                            ElevatedButton(
                              onPressed: () {
                                final model = FileLampiranModel(
                                  label: label,
                                  nama: fileName,
                                  ukuranBytes: d['ukuran_bytes'] is int
                                      ? d['ukuran_bytes']
                                      : 0,
                                  ekstensi: d['ekstensi'] ?? '',
                                  dataBase64: base64,
                                );
                                _showFilePreview(model);
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: _MutasiPalette.oxfordNavy,
                                foregroundColor: _MutasiPalette.gold,
                                elevation: 0,
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 6),
                                minimumSize: Size.zero,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                              child: Text(
                                'Lihat',
                                style: GoogleFonts.inter(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                        ],
                      ),
                    );
                  }),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 132,
            child: Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 12,
                color: _MutasiPalette.textMuted,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: GoogleFonts.inter(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: _MutasiPalette.deepBlack,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
