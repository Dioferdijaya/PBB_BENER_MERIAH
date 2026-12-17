import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pbb_mobile/screens/pratinjau_sppt_screen.dart';
import 'package:pbb_mobile/services/pbb_tax_rules.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _TambahObjekPalette {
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
}

class AdminTambahObjekPajakScreen extends StatefulWidget {
  const AdminTambahObjekPajakScreen({super.key});

  @override
  State<AdminTambahObjekPajakScreen> createState() =>
      _AdminTambahObjekPajakScreenState();
}

class _AdminTambahObjekPajakScreenState
    extends State<AdminTambahObjekPajakScreen> {
  final _formKey = GlobalKey<FormState>();
  final _supabase = Supabase.instance.client;
  final _currencyFormat = NumberFormat('#,###', 'id_ID');

  bool _isLoadingData = true;
  bool _isSubmitting = false;
  bool _isSearchingNik = false;
  bool _isWpExisting = false;

  // Data dari Supabase untuk dropdown kecamatan dan desa
  List<Map<String, dynamic>> _kecamatan = [];
  List<Map<String, dynamic>> _desa = [];

  // 1. SUBJEK PAJAK (WAJIB PAJAK / PEMILIK)
  String? _existingWpId;
  final _nikWpController = TextEditingController();
  final _namaWpController = TextEditingController();
  final _noHpWpController = TextEditingController();

  String _wpSelectedProvinsi = 'Aceh';
  final _wpKabupatenController = TextEditingController(text: 'Bener Meriah');
  String? _wpSelectedKecamatanId;
  String? _wpSelectedDesaId;
  List<Map<String, dynamic>> _wpFilteredDesa = [];
  final _wpJalanController = TextEditingController();
  final _wpRtController = TextEditingController(text: '001');
  final _wpRwController = TextEditingController(text: '001');

  bool _alamatObjekSamaDenganWp = false;

  final List<String> _listProvinsi = [
    'Aceh',
    'Sumatera Utara',
    'Sumatera Barat',
    'Riau',
    'DKI Jakarta',
    'Jawa Barat',
    'Jawa Tengah',
    'Jawa Timur',
    'Lainnya',
  ];

  // 2. OBJEK PAJAK (LETAK TANAH / BANGUNAN)
  String? _selectedKecamatanId;
  String? _selectedDesaId;
  List<Map<String, dynamic>> _filteredDesa = [];

  final _nopController = TextEditingController();
  final _alamatObjekController = TextEditingController();
  final _rtController = TextEditingController(text: '001');
  final _rwController = TextEditingController(text: '001');

  // 3. DATA FISIK BUMI & BANGUNAN
  final _luasTanahController = TextEditingController(text: '120');
  final _njopTanahController = TextEditingController(text: '250000');
  final _luasBangunanController = TextEditingController(text: '70');
  final _njopBangunanController = TextEditingController(text: '850000');
  final _jumlahLantaiController = TextEditingController(text: '1');
  final _tahunDibangunController = TextEditingController(
    text: DateTime.now().year.toString(),
  );

  bool _adaBangunan = true;
  String _selectedJenisBangunan = 'Rumah Tinggal';
  String _selectedKondisiBangunan = 'baik';

  final List<String> _listJenisBangunan = [
    'Rumah Tinggal',
    'Ruko / Tempat Usaha',
    'Gudang / Pabrik',
    'Lahan Pertanian / Perkebunan / Ternak (Pangan)',
    'Tanah Kosong (Tanpa Bangunan)',
    'Kantor Swasta / Bangunan Lain',
  ];

  final List<String> _listKondisiBangunan = [
    'baik',
    'sedang',
    'rusak',
  ];

  // 4. PENGATURAN KETETAPAN SPPT PERDANA
  int _selectedTahunPajak = 2026;
  DateTime _tanggalJatuhTempo = DateTime(2026, 9, 30);

  @override
  void initState() {
    super.initState();
    _fetchDropdownData();

    _luasTanahController.addListener(_updatePerhitungan);
    _njopTanahController.addListener(_updatePerhitungan);
    _luasBangunanController.addListener(_updatePerhitungan);
    _njopBangunanController.addListener(_updatePerhitungan);
  }

  @override
  void dispose() {
    _nikWpController.dispose();
    _namaWpController.dispose();
    _noHpWpController.dispose();
    _wpKabupatenController.dispose();
    _wpJalanController.dispose();
    _wpRtController.dispose();
    _wpRwController.dispose();

    _nopController.dispose();
    _alamatObjekController.dispose();
    _rtController.dispose();
    _rwController.dispose();

    _luasTanahController.dispose();
    _njopTanahController.dispose();
    _luasBangunanController.dispose();
    _njopBangunanController.dispose();
    _jumlahLantaiController.dispose();
    _tahunDibangunController.dispose();
    super.dispose();
  }

  void _updatePerhitungan() {
    if (mounted) setState(() {});
  }

  // Perhitungan Nilai Pajak Real-time
  double get _luasTanah =>
      double.tryParse(
        _luasTanahController.text.replaceAll('.', '').replaceAll(',', '.'),
      ) ??
      0;

  double get _njopTanahPerM2 =>
      double.tryParse(
        _njopTanahController.text.replaceAll('.', '').replaceAll(',', '.'),
      ) ??
      0;

  double get _luasBangunan =>
      (!_adaBangunan || _selectedJenisBangunan.contains('Tanah Kosong'))
          ? 0
          : (double.tryParse(
                _luasBangunanController.text
                    .replaceAll('.', '')
                    .replaceAll(',', '.'),
              ) ??
              0);

  double get _njopBangunanPerM2 =>
      (!_adaBangunan || _selectedJenisBangunan.contains('Tanah Kosong'))
          ? 0
          : (double.tryParse(
                _njopBangunanController.text
                    .replaceAll('.', '')
                    .replaceAll(',', '.'),
              ) ??
              0);

  double get _totalNjopTanah => _luasTanah * _njopTanahPerM2;
  double get _totalNjopBangunan => _luasBangunan * _njopBangunanPerM2;
  double get _totalNjop => _totalNjopTanah + _totalNjopBangunan;
  double get _njoptkp => PbbTaxRules.njoptkp;
  double get _njkp => PbbTaxRules.hitungDasarPengenaan(totalNjop: _totalNjop);
  bool get _isLahanPanganTernak =>
      PbbTaxRules.isLahanPanganTernak(_selectedJenisBangunan);
  double get _tarifPersen => PbbTaxRules.tentukanTarif(
        totalNjop: _totalNjop,
        isPanganTernak: _isLahanPanganTernak,
      );
  double get _pokokPbbTerutang {
    if (_totalNjop <= 0) return 0;
    return PbbTaxRules.hitungPokokPbb(
      totalNjop: _totalNjop,
      isPanganTernak: _isLahanPanganTernak,
      terapkanMinimum: true,
    );
  }

  Future<void> _fetchDropdownData() async {
    try {
      final kecamatanData = await _supabase
          .from('kecamatan')
          .select('id, nama, kode')
          .order('nama');

      final desaData = await _supabase
          .from('desa')
          .select('id, nama, kode, kecamatan_id')
          .order('nama');

      if (mounted) {
        setState(() {
          _kecamatan = List<Map<String, dynamic>>.from(kecamatanData);
          _desa = List<Map<String, dynamic>>.from(desaData);
          _isLoadingData = false;

          if (_kecamatan.isNotEmpty) {
            _wpSelectedKecamatanId = _kecamatan.first['id']?.toString();
            _wpFilteredDesa = _desa
                .where(
                  (d) => d['kecamatan_id']?.toString() == _wpSelectedKecamatanId,
                )
                .toList();
            if (_wpFilteredDesa.isNotEmpty) {
              _wpSelectedDesaId = _wpFilteredDesa.first['id']?.toString();
            }

            _selectedKecamatanId = _kecamatan.first['id']?.toString();
            _filteredDesa = _desa
                .where(
                  (d) => d['kecamatan_id']?.toString() == _selectedKecamatanId,
                )
                .toList();
            if (_filteredDesa.isNotEmpty) {
              _selectedDesaId = _filteredDesa.first['id']?.toString();
              _generateNop();
            }
          }
        });
      }
    } catch (e) {
      debugPrint('Error fetching dropdown data: $e');
      if (mounted) setState(() => _isLoadingData = false);
    }
  }

  void _onWpKecamatanChanged(String? kecamatanId) {
    setState(() {
      _wpSelectedKecamatanId = kecamatanId;
      _wpSelectedDesaId = null;
      if (kecamatanId != null) {
        _wpFilteredDesa = _desa
            .where((d) => d['kecamatan_id']?.toString() == kecamatanId)
            .toList();
        if (_wpFilteredDesa.isNotEmpty) {
          _wpSelectedDesaId = _wpFilteredDesa.first['id']?.toString();
        }
      } else {
        _wpFilteredDesa = [];
      }
      if (_alamatObjekSamaDenganWp) {
        _syncAlamatWpKeObjek();
      }
    });
  }

  void _onWpDesaChanged(String? desaId) {
    setState(() {
      _wpSelectedDesaId = desaId;
      if (_alamatObjekSamaDenganWp) {
        _syncAlamatWpKeObjek();
      }
    });
  }

  void _onKecamatanChanged(String? kecamatanId) {
    setState(() {
      _selectedKecamatanId = kecamatanId;
      _selectedDesaId = null;
      _nopController.text = '';
      if (kecamatanId != null) {
        _filteredDesa = _desa
            .where((d) => d['kecamatan_id']?.toString() == kecamatanId)
            .toList();
        if (_filteredDesa.isNotEmpty) {
          _selectedDesaId = _filteredDesa.first['id']?.toString();
          _generateNop();
        }
      } else {
        _filteredDesa = [];
      }
    });
  }

  void _onDesaChanged(String? desaId) {
    setState(() {
      _selectedDesaId = desaId;
    });
    if (desaId != null) {
      _generateNop();
    } else {
      _nopController.text = '';
    }
  }

  void _syncAlamatWpKeObjek() {
    _selectedKecamatanId = _wpSelectedKecamatanId;
    if (_selectedKecamatanId != null) {
      _filteredDesa = _desa
          .where((d) => d['kecamatan_id']?.toString() == _selectedKecamatanId)
          .toList();
      final desaExists = _filteredDesa.any(
        (d) => d['id']?.toString() == _wpSelectedDesaId,
      );
      _selectedDesaId = desaExists
          ? _wpSelectedDesaId
          : (_filteredDesa.isNotEmpty
                ? _filteredDesa.first['id']?.toString()
                : null);
    }
    _alamatObjekController.text = _wpJalanController.text;
    _rtController.text = _wpRtController.text;
    _rwController.text = _wpRwController.text;
    _generateNop();
  }

  Future<void> _generateNop() async {
    if (_selectedKecamatanId == null || _selectedDesaId == null) return;

    const kodeProv = '11';
    const kodeKab = '17';
    const kodeBlok = '000';
    const kodeKhusus = '0';

    final kec = _kecamatan.firstWhere(
      (k) => k['id']?.toString() == _selectedKecamatanId,
      orElse: () => {},
    );
    final desa = _desa.firstWhere(
      (d) => d['id']?.toString() == _selectedDesaId,
      orElse: () => {},
    );

    final kodeKec = kec['kode']?.toString().padLeft(3, '0') ?? '010';
    final kodeDesa = desa['kode']?.toString().padLeft(3, '0') ?? '001';
    final prefixNop = '$kodeProv$kodeKab$kodeKec$kodeDesa$kodeBlok';

    try {
      final existingNopList = await _supabase
          .from('objek_pajak')
          .select('nop')
          .like('nop', '$prefixNop%')
          .order('nop', ascending: false)
          .limit(1);

      int nextUrut = 1;
      if (existingNopList.isNotEmpty) {
        final lastNop = existingNopList.first['nop']?.toString() ?? '';
        if (lastNop.length >= 17) {
          final subUrut = lastNop.substring(13, 17);
          final parsed = int.tryParse(subUrut);
          if (parsed != null) {
            nextUrut = parsed + 1;
          }
        }
      }

      final nomorUrut = nextUrut.toString().padLeft(4, '0');
      final fullNop = '$prefixNop$nomorUrut$kodeKhusus';

      if (mounted) {
        setState(() => _nopController.text = fullNop);
      }
    } catch (e) {
      debugPrint('Error generating NOP: $e');
      final fallbackUrut =
          (DateTime.now().millisecondsSinceEpoch % 9000 + 1000).toString();
      if (mounted) {
        setState(() => _nopController.text = '$prefixNop$fallbackUrut$kodeKhusus');
      }
    }
  }

  Future<void> _checkNikAndFill(String nik) async {
    final cleanNik = nik.trim();
    if (cleanNik.isEmpty) return;

    setState(() => _isSearchingNik = true);

    try {
      final user = await _supabase
          .from('users')
          .select('*')
          .eq('nik', cleanNik)
          .maybeSingle();

      if (user != null) {
        if (mounted) {
          setState(() {
            _existingWpId = user['id']?.toString();
            _isWpExisting = true;
            _namaWpController.text = user['nama_lengkap'] ?? '';
            _noHpWpController.text = user['no_hp'] ?? '';

            final prov = user['provinsi']?.toString() ?? '';
            if (prov.isNotEmpty && _listProvinsi.contains(prov)) {
              _wpSelectedProvinsi = prov;
            }
            if (user['kabupaten'] != null &&
                user['kabupaten'].toString().isNotEmpty) {
              _wpKabupatenController.text = user['kabupaten'].toString();
            }

            if (user['kecamatan_id'] != null) {
              final kecId = user['kecamatan_id'].toString();
              if (_kecamatan.any((k) => k['id']?.toString() == kecId)) {
                _wpSelectedKecamatanId = kecId;
                _wpFilteredDesa = _desa
                    .where((d) => d['kecamatan_id']?.toString() == kecId)
                    .toList();
                final desaId = user['desa_id']?.toString();
                if (desaId != null &&
                    _wpFilteredDesa.any((d) => d['id']?.toString() == desaId)) {
                  _wpSelectedDesaId = desaId;
                } else if (_wpFilteredDesa.isNotEmpty) {
                  _wpSelectedDesaId = _wpFilteredDesa.first['id']?.toString();
                }
              }
            }

            if (user['jalan'] != null && user['jalan'].toString().isNotEmpty) {
              _wpJalanController.text = user['jalan'].toString();
            } else if (user['alamat_lengkap'] != null) {
              _wpJalanController.text = user['alamat_lengkap'].toString();
            }

            if (_alamatObjekSamaDenganWp) {
              _syncAlamatWpKeObjek();
            }

            _isSearchingNik = false;
          });
          _showSnack(
            'Data Wajib Pajak ditemukan dan diisi otomatis.',
            backgroundColor: _TambahObjekPalette.success,
          );
        }
      } else {
        if (mounted) {
          setState(() {
            _existingWpId = null;
            _isWpExisting = false;
            _isSearchingNik = false;
          });
          _showSnack(
            'Wajib Pajak baru (NIK belum terdaftar). Silakan lengkapi identitas.',
            backgroundColor: _TambahObjekPalette.oxfordNavy,
          );
        }
      }
    } catch (e) {
      debugPrint('Error checking NIK: $e');
      if (mounted) setState(() => _isSearchingNik = false);
    }
  }

  Future<void> _pilihTanggalJatuhTempo() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _tanggalJatuhTempo,
      firstDate: DateTime(2024),
      lastDate: DateTime(2035),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: _TambahObjekPalette.oxfordNavy,
              onPrimary: _TambahObjekPalette.gold,
              surface: _TambahObjekPalette.cardSurface,
              onSurface: _TambahObjekPalette.deepBlack,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null && picked != _tanggalJatuhTempo) {
      setState(() => _tanggalJatuhTempo = picked);
    }
  }

  String _formatDisplayNop(String rawNop) {
    if (rawNop.length != 18) return rawNop;
    return '${rawNop.substring(0, 2)}.${rawNop.substring(2, 4)}.${rawNop.substring(4, 7)}.'
        '${rawNop.substring(7, 10)}.${rawNop.substring(10, 13)}-${rawNop.substring(13, 17)}.${rawNop.substring(17)}';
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
            color: _TambahObjekPalette.textOnDark,
          ),
        ),
        backgroundColor: backgroundColor ?? _TambahObjekPalette.oxfordNavy,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Future<void> _submitData() async {
    if (!_formKey.currentState!.validate()) {
      _showSnack(
        'Mohon periksa kembali formulir yang belum lengkap.',
        backgroundColor: _TambahObjekPalette.danger,
      );
      return;
    }

    if (_selectedKecamatanId == null || _selectedDesaId == null) {
      _showSnack(
        'Pastikan Kecamatan dan Desa Objek Pajak telah dipilih.',
        backgroundColor: _TambahObjekPalette.danger,
      );
      return;
    }

    final rawNop = _nopController.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (rawNop.length != 18) {
      _showSnack(
        'Nomor NOP harus tepat 18 digit.',
        backgroundColor: _TambahObjekPalette.danger,
      );
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final nikInput = _nikWpController.text.trim();
      final namaInput = _namaWpController.text.trim();
      final noHpInput = _noHpWpController.text.trim();

      final wpProv = _wpSelectedProvinsi;
      final wpKab = _wpKabupatenController.text.trim().isEmpty
          ? 'Bener Meriah'
          : _wpKabupatenController.text.trim();
      final wpKecName = _kecamatan.firstWhere(
            (k) => k['id']?.toString() == _wpSelectedKecamatanId,
            orElse: () => {},
          )['nama'] ??
          '';
      final wpDesaName = _desa.firstWhere(
            (d) => d['id']?.toString() == _wpSelectedDesaId,
            orElse: () => {},
          )['nama'] ??
          '';
      final wpJalan = _wpJalanController.text.trim();
      final wpRt = _wpRtController.text.trim();
      final wpRw = _wpRwController.text.trim();

      final alamatWpLengkap =
          '$wpJalan, RT $wpRt/RW $wpRw, Desa $wpDesaName, Kec. $wpKecName, Kab. $wpKab, Prov. $wpProv';

      final opKecName = _kecamatan.firstWhere(
            (k) => k['id']?.toString() == _selectedKecamatanId,
            orElse: () => {},
          )['nama'] ??
          '';
      final opDesaName = _desa.firstWhere(
            (d) => d['id']?.toString() == _selectedDesaId,
            orElse: () => {},
          )['nama'] ??
          '';
      final opJalan = _alamatObjekController.text.trim();
      final opRt = _rtController.text.trim();
      final opRw = _rwController.text.trim();

      final alamatObjekLengkap =
          '$opJalan, RT $opRt/RW $opRw, Desa $opDesaName, Kec. $opKecName';

      final luasTanahVal = _luasTanah;
      final njopTanahVal = _njopTanahPerM2;
      final luasBangunanVal = _adaBangunan ? _luasBangunan : 0.0;
      final njopBangunanVal = _adaBangunan ? _njopBangunanPerM2 : 0.0;
      final jenisBangunanVal = _adaBangunan
          ? _selectedJenisBangunan
          : 'Tanah Kosong (Tanpa Bangunan)';
      final kondisiBangunanVal =
          _adaBangunan ? _selectedKondisiBangunan : 'baik';
      final jatuhTempoStr = DateFormat('yyyy-MM-dd').format(_tanggalJatuhTempo);

      Map<String, dynamic>? createdResult;

      // 1. Eksekusi via RPC Stored Procedure `daftar_pajak_pbb_baru`
      try {
        final rpcRes = await _supabase.rpc(
          'daftar_pajak_pbb_baru',
          params: {
            'p_nik': nikInput,
            'p_nama_lengkap': namaInput,
            'p_no_hp': noHpInput,
            'p_alamat_lengkap': alamatWpLengkap,
            'p_nop': rawNop,
            'p_alamat_objek': alamatObjekLengkap,
            'p_kecamatan_id': _selectedKecamatanId,
            'p_desa_id': _selectedDesaId,
            'p_rt': opRt,
            'p_rw': opRw,
            'p_luas_tanah': luasTanahVal,
            'p_njop_tanah_per_m2': njopTanahVal,
            'p_luas_bangunan': luasBangunanVal,
            'p_njop_bangunan_per_m2': njopBangunanVal,
            'p_jenis_bangunan': jenisBangunanVal,
            'p_kondisi_bangunan': kondisiBangunanVal,
            'p_tahun_pajak': _selectedTahunPajak,
            'p_jatuh_tempo': jatuhTempoStr,
            'p_wp_provinsi': wpProv,
            'p_wp_kabupaten': wpKab,
            'p_wp_kecamatan_id': _wpSelectedKecamatanId,
            'p_wp_desa_id': _wpSelectedDesaId,
            'p_wp_jalan': wpJalan,
          },
        );

        if (rpcRes != null && rpcRes is Map) {
          createdResult = Map<String, dynamic>.from(rpcRes);
        }
      } catch (rpcErr) {
        debugPrint('RPC daftar_pajak_pbb_baru fallback: $rpcErr');
      }

      // 2. Fallback Client-Side jika RPC belum tersedia
      if (createdResult == null) {
        String wpId = _existingWpId ?? '';

        if (wpId.isEmpty) {
          final userCheck = await _supabase
              .from('users')
              .select('id')
              .eq('nik', nikInput)
              .maybeSingle();

          if (userCheck != null) {
            wpId = userCheck['id'].toString();
          } else {
            final uniqueEmail =
                '${nikInput}_${DateTime.now().millisecondsSinceEpoch}@wp.bener-meriah.go.id';
            final newUser = await _supabase
                .from('users')
                .insert({
                  'nama_lengkap': namaInput,
                  'nik': nikInput,
                  'no_hp': noHpInput,
                  'provinsi': wpProv,
                  'kabupaten': wpKab,
                  'kecamatan_id': _wpSelectedKecamatanId,
                  'desa_id': _wpSelectedDesaId,
                  'jalan': wpJalan,
                  'alamat_lengkap': alamatWpLengkap,
                  'email': uniqueEmail,
                  'role': 'user',
                })
                .select('id')
                .single();

            wpId = newUser['id'].toString();
          }
        }

        final newObjek = await _supabase
            .from('objek_pajak')
            .insert({
              'nop': rawNop,
              'wajib_pajak_id': wpId,
              'alamat_objek': alamatObjekLengkap,
              'kecamatan_id': _selectedKecamatanId,
              'desa_id': _selectedDesaId,
              'rt': opRt,
              'rw': opRw,
              'luas_tanah': luasTanahVal,
              'luas_bangunan': luasBangunanVal,
              'njop_tanah_per_m2': njopTanahVal,
              'njop_bangunan_per_m2': njopBangunanVal,
              'jenis_bangunan': jenisBangunanVal,
              'kondisi_bangunan': kondisiBangunanVal,
              'jumlah_lantai': _adaBangunan
                  ? (int.tryParse(_jumlahLantaiController.text) ?? 1)
                  : 0,
              'tahun_dibangun': _adaBangunan
                  ? (int.tryParse(_tahunDibangunController.text) ??
                      DateTime.now().year)
                  : null,
              'status': 'aktif',
            })
            .select('id, nop, alamat_objek')
            .single();

        final opId = newObjek['id'];

        final tagihanBaru = await _supabase
            .from('tagihan_pajak')
            .insert({
              'objek_pajak_id': opId,
              'tahun_pajak': _selectedTahunPajak,
              'pokok_pajak': _pokokPbbTerutang,
              'denda': 0,
              'jatuh_tempo': jatuhTempoStr,
              'status': 'belum_bayar',
            })
            .select('id, pokok_pajak, tahun_pajak')
            .single();

        createdResult = {
          'success': true,
          'objek_pajak_id': opId,
          'tagihan_id': tagihanBaru['id'],
          'wajib_pajak_id': wpId,
          'nop': rawNop,
          'total_njop': _totalNjop,
          'pokok_pajak': _pokokPbbTerutang,
          'tahun_pajak': _selectedTahunPajak,
        };
      }

      if (mounted) {
        setState(() => _isSubmitting = false);
        _showSuccessDialog(createdResult, alamatWpLengkap, alamatObjekLengkap);
      }
    } catch (e) {
      debugPrint('Error inserting pajak baru: $e');
      if (mounted) {
        setState(() => _isSubmitting = false);
        _showSnack(
          'Gagal menyimpan Pajak PBB Baru: $e',
          backgroundColor: _TambahObjekPalette.danger,
        );
      }
    }
  }

  void _showSuccessDialog(
    Map<String, dynamic> result,
    String alamatWp,
    String alamatObjek,
  ) {
    final rawNop = result['nop']?.toString() ?? _nopController.text;
    final formattedNop = _formatDisplayNop(rawNop);
    final pokok = (num.tryParse(result['pokok_pajak']?.toString() ?? '') ??
            _pokokPbbTerutang)
        .toDouble();
    final tahun = result['tahun_pajak']?.toString() ?? '$_selectedTahunPajak';

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Dialog(
        backgroundColor: _TambahObjekPalette.cardSurface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Dark Header
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        _TambahObjekPalette.oxfordNavy,
                        Color(0xFF0A1324),
                        _TambahObjekPalette.deepBlack,
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  child: Column(
                    children: [
                      Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          color: _TambahObjekPalette.gold.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: _TambahObjekPalette.gold.withValues(alpha: 0.5),
                          ),
                        ),
                        child: const Icon(
                          LucideIcons.checkCircle2,
                          color: _TambahObjekPalette.gold,
                          size: 30,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'Penetapan PBB Berhasil',
                        style: GoogleFonts.inter(
                          fontSize: 19,
                          fontWeight: FontWeight.w700,
                          color: _TambahObjekPalette.textOnDark,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Objek Pajak Baru & SPPT $tahun resmi tercatat di basis data BPKPAD.',
                        style: GoogleFonts.inter(
                          fontSize: 12.5,
                          color: _TambahObjekPalette.textOnDarkMuted,
                          height: 1.4,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.all(22),
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: _TambahObjekPalette.bgSoftWhite,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: _TambahObjekPalette.platinum),
                        ),
                        child: Column(
                          children: [
                            _buildDialogRow(
                              'Nomor Objek Pajak',
                              formattedNop,
                              isBold: true,
                              color: _TambahObjekPalette.oxfordNavy,
                            ),
                            const Divider(
                              height: 18,
                              color: _TambahObjekPalette.platinum,
                            ),
                            _buildDialogRow(
                              'Subjek Pajak',
                              _namaWpController.text,
                            ),
                            const Divider(
                              height: 18,
                              color: _TambahObjekPalette.platinum,
                            ),
                            _buildDialogRow('Domisili WP', alamatWp),
                            const Divider(
                              height: 18,
                              color: _TambahObjekPalette.platinum,
                            ),
                            _buildDialogRow('Letak Objek', alamatObjek),
                            const Divider(
                              height: 18,
                              color: _TambahObjekPalette.platinum,
                            ),
                            _buildDialogRow(
                              'Total NJOP',
                              'Rp ${_currencyFormat.format(_totalNjop.toInt())}',
                            ),
                            const Divider(
                              height: 18,
                              color: _TambahObjekPalette.platinum,
                            ),
                            _buildDialogRow(
                              'Pokok PBB Terutang',
                              'Rp ${_currencyFormat.format(pokok.toInt())}',
                              isBold: true,
                              color: _TambahObjekPalette.success,
                            ),
                            const Divider(
                              height: 18,
                              color: _TambahObjekPalette.platinum,
                            ),
                            _buildDialogRow(
                              'Jatuh Tempo SPPT',
                              DateFormat(
                                'dd MMMM yyyy',
                                'id_ID',
                              ).format(_tanggalJatuhTempo),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () {
                                Navigator.pop(ctx);
                                _resetForm();
                              },
                              icon: const Icon(LucideIcons.plus, size: 16),
                              label: Text(
                                'Input Baru',
                                style: GoogleFonts.inter(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13,
                                ),
                              ),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: _TambahObjekPalette.oxfordNavy,
                                side: const BorderSide(
                                  color: _TambahObjekPalette.platinum,
                                ),
                                backgroundColor: _TambahObjekPalette.cardSurface,
                                padding: const EdgeInsets.symmetric(vertical: 14),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: () {
                                Navigator.pop(ctx);
                                final kec = _kecamatan.firstWhere(
                                  (k) =>
                                      k['id']?.toString() ==
                                      _selectedKecamatanId,
                                  orElse: () => {},
                                );
                                final desa = _desa.firstWhere(
                                  (d) => d['id']?.toString() == _selectedDesaId,
                                  orElse: () => {},
                                );

                                final mockObjek = {
                                  'id': result['objek_pajak_id'],
                                  'nop': rawNop,
                                  'alamat_objek': alamatObjek,
                                  'rt': _rtController.text,
                                  'rw': _rwController.text,
                                  'luas_tanah': _luasTanah,
                                  'luas_bangunan': _luasBangunan,
                                  'njop_tanah_per_m2': _njopTanahPerM2,
                                  'njop_bangunan_per_m2': _njopBangunanPerM2,
                                  'njop_tanah': _totalNjopTanah,
                                  'njop_bangunan': _totalNjopBangunan,
                                  'wajib_pajak': {
                                    'nama_lengkap': _namaWpController.text,
                                    'alamat_lengkap': alamatWp,
                                    'nik': _nikWpController.text,
                                  },
                                  'kecamatan': kec,
                                  'desa': desa,
                                };

                                final mockTagihan = {
                                  'id': result['tagihan_id'],
                                  'tahun_pajak': int.tryParse(tahun) ?? 2026,
                                  'pokok_pajak': pokok,
                                  'denda': 0,
                                  'total_tagihan': pokok,
                                  'jatuh_tempo': DateFormat(
                                    'yyyy-MM-dd',
                                  ).format(_tanggalJatuhTempo),
                                  'status': 'belum_bayar',
                                };

                                final nav = Navigator.of(context);
                                nav
                                    .push(
                                      MaterialPageRoute(
                                        builder: (_) => PratinjauSpptScreen(
                                          objekPajak: mockObjek,
                                          tahunPajak: tahun,
                                          tagihan: mockTagihan,
                                        ),
                                      ),
                                    )
                                    .then((_) {
                                      if (mounted) nav.pop(true);
                                    });
                              },
                              icon: const Icon(LucideIcons.printer, size: 16),
                              label: Text(
                                'Cetak E-SPPT',
                                style: GoogleFonts.inter(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                ),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: _TambahObjekPalette.gold,
                                foregroundColor: _TambahObjekPalette.deepBlack,
                                elevation: 0,
                                padding: const EdgeInsets.symmetric(vertical: 14),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      TextButton(
                        onPressed: () {
                          Navigator.pop(ctx);
                          Navigator.pop(context, true);
                        },
                        child: Text(
                          'Selesai & Kembali ke Dashboard',
                          style: GoogleFonts.inter(
                            color: _TambahObjekPalette.textMuted,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDialogRow(
    String label,
    String value, {
    bool isBold = false,
    Color? color,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 4,
          child: Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 12,
              color: _TambahObjekPalette.textMuted,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          flex: 6,
          child: Text(
            value,
            style: GoogleFonts.inter(
              fontSize: 12.5,
              fontWeight: isBold ? FontWeight.w700 : FontWeight.w600,
              color: color ?? _TambahObjekPalette.deepBlack,
            ),
            textAlign: TextAlign.end,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  void _resetForm() {
    setState(() {
      _formKey.currentState?.reset();
      _nikWpController.clear();
      _namaWpController.clear();
      _noHpWpController.clear();
      _wpJalanController.clear();
      _wpRtController.text = '001';
      _wpRwController.text = '001';
      _alamatObjekController.clear();
      _rtController.text = '001';
      _rwController.text = '001';
      _luasTanahController.text = '120';
      _njopTanahController.text = '250000';
      _luasBangunanController.text = '70';
      _njopBangunanController.text = '850000';
      _jumlahLantaiController.text = '1';
      _tahunDibangunController.text = DateTime.now().year.toString();
      _existingWpId = null;
      _isWpExisting = false;
      _alamatObjekSamaDenganWp = false;
      _adaBangunan = true;
      _selectedJenisBangunan = 'Rumah Tinggal';
      _selectedKondisiBangunan = 'baik';
    });
    _generateNop();
  }

  InputDecoration _fieldDecoration({
    required String label,
    String? hint,
    String? prefixText,
    String? suffixText,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixText: prefixText,
      suffixText: suffixText,
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: _TambahObjekPalette.tileSoft,
      labelStyle: GoogleFonts.inter(
        fontSize: 13,
        color: _TambahObjekPalette.textMuted,
        fontWeight: FontWeight.w500,
      ),
      floatingLabelStyle: GoogleFonts.inter(
        fontSize: 12.5,
        color: _TambahObjekPalette.oxfordNavy,
        fontWeight: FontWeight.w700,
      ),
      hintStyle: GoogleFonts.inter(
        fontSize: 13,
        color: _TambahObjekPalette.textMuted.withValues(alpha: 0.75),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _TambahObjekPalette.platinum),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _TambahObjekPalette.platinum),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(
          color: _TambahObjekPalette.oxfordNavy,
          width: 1.5,
        ),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _TambahObjekPalette.danger),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(
          color: _TambahObjekPalette.danger,
          width: 1.5,
        ),
      ),
    );
  }

  Widget _buildResponsivePair({
    required bool isCompact,
    required Widget first,
    required Widget second,
    int firstFlex = 1,
    int secondFlex = 1,
  }) {
    if (isCompact) {
      return Column(
        children: [
          first,
          const SizedBox(height: 14),
          second,
        ],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(flex: firstFlex, child: first),
        const SizedBox(width: 14),
        Expanded(flex: secondFlex, child: second),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _TambahObjekPalette.bgSoftWhite,
      body: SafeArea(
        child: _isLoadingData
            ? const Center(
                child: CircularProgressIndicator(
                  color: _TambahObjekPalette.oxfordNavy,
                ),
              )
            : LayoutBuilder(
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
                            child: SingleChildScrollView(
                              padding: EdgeInsets.fromLTRB(hPad, 4, hPad, 32),
                              child: Form(
                                key: _formKey,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _buildHeroBanner(isCompact: isCompact),
                                    const SizedBox(height: 20),
                                    if (isDesktop)
                                      Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Expanded(
                                            flex: 7,
                                            child: _buildFormSections(
                                              isCompact: false,
                                            ),
                                          ),
                                          const SizedBox(width: 20),
                                          Expanded(
                                            flex: 4,
                                            child: Column(
                                              children: [
                                                _buildLiveAssessmentCard(),
                                                const SizedBox(height: 16),
                                                _buildDesktopSubmitPanel(),
                                              ],
                                            ),
                                          ),
                                        ],
                                      )
                                    else ...[
                                      _buildFormSections(isCompact: isCompact),
                                      const SizedBox(height: 18),
                                      _buildLiveAssessmentCard(),
                                      const SizedBox(height: 20),
                                      _buildMobileBottomActions(
                                        isCompact: isCompact,
                                      ),
                                    ],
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
                color: _TambahObjekPalette.cardSurface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _TambahObjekPalette.platinum),
              ),
              child: const Icon(
                LucideIcons.arrowLeft,
                size: 18,
                color: _TambahObjekPalette.oxfordNavy,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Tambah Objek Pajak Baru',
                  style: GoogleFonts.inter(
                    fontSize: isCompact ? 16 : 18,
                    fontWeight: FontWeight.w700,
                    color: _TambahObjekPalette.deepBlack,
                  ),
                ),
                Text(
                  'Pendaftaran & Penetapan SPPT Perdana BPKPAD',
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    color: _TambahObjekPalette.textMuted,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Tooltip(
            message: 'Reset Formulir',
            child: InkWell(
              onTap: _resetForm,
              borderRadius: BorderRadius.circular(12),
              child: Container(
                height: 40,
                padding: EdgeInsets.symmetric(horizontal: isCompact ? 10 : 14),
                decoration: BoxDecoration(
                  color: _TambahObjekPalette.cardSurface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: _TambahObjekPalette.platinum),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      LucideIcons.rotateCcw,
                      size: 16,
                      color: _TambahObjekPalette.oxfordNavy,
                    ),
                    if (!isCompact) ...[
                      const SizedBox(width: 6),
                      Text(
                        'Reset',
                        style: GoogleFonts.inter(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: _TambahObjekPalette.oxfordNavy,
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

  Widget _buildHeroBanner({required bool isCompact}) {
    final displayNop = _formatDisplayNop(_nopController.text);

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(isCompact ? 18 : 22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            _TambahObjekPalette.oxfordNavy,
            Color(0xFF0A1324),
            _TambahObjekPalette.deepBlack,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: _TambahObjekPalette.gold.withValues(alpha: 0.28),
        ),
        boxShadow: [
          BoxShadow(
            color: _TambahObjekPalette.deepBlack.withValues(alpha: 0.14),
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
                  color: _TambahObjekPalette.oxfordNavy,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: _TambahObjekPalette.gold.withValues(alpha: 0.65),
                  ),
                ),
                child: const Icon(
                  LucideIcons.filePlus2,
                  color: _TambahObjekPalette.gold,
                  size: 22,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: _TambahObjekPalette.gold.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: _TambahObjekPalette.gold.withValues(alpha: 0.4),
                        ),
                      ),
                      child: Text(
                        'BPKPAD KAB. BENER MERIAH',
                        style: GoogleFonts.inter(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: _TambahObjekPalette.gold,
                          letterSpacing: 0.7,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Pendaftaran Objek & Ketetapan SPPT Baru',
                      style: GoogleFonts.inter(
                        fontSize: isCompact ? 17 : 20,
                        fontWeight: FontWeight.w700,
                        color: _TambahObjekPalette.textOnDark,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Isi domisili Subjek Pajak, letak fisik Objek Pajak, serta spesifikasi Bumi & Bangunan untuk menerbitkan NOP dan SPPT perdana.',
                      style: GoogleFonts.inter(
                        fontSize: 12.5,
                        color: _TambahObjekPalette.textOnDarkMuted,
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              _buildHeroStatPill(
                icon: LucideIcons.qrCode,
                label: 'NOP Otomatis',
                value: displayNop.isNotEmpty ? displayNop : 'Menunggu wilayah...',
                highlightGold: false,
              ),
              _buildHeroStatPill(
                icon: LucideIcons.calculator,
                label: 'Estimasi PBB $_selectedTahunPajak',
                value: 'Rp ${_currencyFormat.format(_pokokPbbTerutang.toInt())}',
                highlightGold: true,
              ),
              _buildHeroStatPill(
                icon: LucideIcons.layers,
                label: 'Status Bangunan',
                value: _adaBangunan ? _selectedJenisBangunan : 'Tanah Kosong',
                highlightGold: false,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHeroStatPill({
    required IconData icon,
    required String label,
    required String value,
    required bool highlightGold,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: _TambahObjekPalette.textOnDark.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: highlightGold
              ? _TambahObjekPalette.gold.withValues(alpha: 0.45)
              : _TambahObjekPalette.textOnDark.withValues(alpha: 0.14),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 16,
            color: _TambahObjekPalette.gold,
          ),
          const SizedBox(width: 9),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: GoogleFonts.inter(
                  fontSize: 10.5,
                  color: _TambahObjekPalette.textOnDarkMuted,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: highlightGold
                      ? _TambahObjekPalette.gold
                      : _TambahObjekPalette.textOnDark,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFormSections({required bool isCompact}) {
    return Column(
      children: [
        _buildSubjekPajakCard(isCompact: isCompact),
        const SizedBox(height: 16),
        _buildObjekPajakCard(isCompact: isCompact),
        const SizedBox(height: 16),
        _buildBumiBangunanCard(isCompact: isCompact),
        const SizedBox(height: 16),
        _buildKetetapanSpptCard(isCompact: isCompact),
      ],
    );
  }

  Widget _buildSectionContainer({
    required IconData icon,
    required String stepTag,
    required String title,
    required String subtitle,
    Widget? trailing,
    required Widget child,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _TambahObjekPalette.cardSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _TambahObjekPalette.platinum),
        boxShadow: [
          BoxShadow(
            color: _TambahObjekPalette.deepBlack.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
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
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: _TambahObjekPalette.oxfordNavy,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: _TambahObjekPalette.gold, size: 19),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      stepTag,
                      style: GoogleFonts.inter(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: _TambahObjekPalette.goldDark,
                        letterSpacing: 0.6,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      title,
                      style: GoogleFonts.inter(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: _TambahObjekPalette.deepBlack,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        color: _TambahObjekPalette.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              if (trailing != null) ...[
                const SizedBox(width: 8),
                trailing,
              ],
            ],
          ),
          const SizedBox(height: 18),
          child,
        ],
      ),
    );
  }

  // KARTU 1: IDENTITAS SUBJEK PAJAK (WAJIB PAJAK)
  Widget _buildSubjekPajakCard({required bool isCompact}) {
    return _buildSectionContainer(
      icon: LucideIcons.user,
      stepTag: 'LANGKAH 1 • SUBJEK PAJAK',
      title: 'Identitas & Domisili Wajib Pajak',
      subtitle: 'Cek NIK untuk mengisi otomatis data wajib pajak terdaftar.',
      trailing: _isWpExisting
          ? Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: _TambahObjekPalette.successSurface,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: _TambahObjekPalette.success.withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    LucideIcons.checkCircle2,
                    size: 13,
                    color: _TambahObjekPalette.success,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    'WP Terdaftar',
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: _TambahObjekPalette.success,
                    ),
                  ),
                ],
              ),
            )
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildResponsivePair(
            isCompact: isCompact,
            firstFlex: 5,
            secondFlex: 6,
            first: TextFormField(
              controller: _nikWpController,
              decoration: _fieldDecoration(
                label: 'NIK (16 Digit)',
                hint: 'Masukkan 16 digit NIK...',
                suffixIcon: _isSearchingNik
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: Padding(
                          padding: EdgeInsets.all(12),
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: _TambahObjekPalette.oxfordNavy,
                          ),
                        ),
                      )
                    : IconButton(
                        icon: const Icon(
                          LucideIcons.search,
                          size: 18,
                          color: _TambahObjekPalette.oxfordNavy,
                        ),
                        tooltip: 'Cek Database NIK',
                        onPressed: () =>
                            _checkNikAndFill(_nikWpController.text),
                      ),
              ),
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(16),
              ],
              onFieldSubmitted: _checkNikAndFill,
              validator: (val) {
                if (val == null || val.trim().isEmpty) {
                  return 'NIK wajib diisi';
                }
                if (val.trim().length != 16) {
                  return 'NIK harus tepat 16 digit';
                }
                return null;
              },
            ),
            second: TextFormField(
              controller: _namaWpController,
              decoration: _fieldDecoration(
                label: 'Nama Lengkap Wajib Pajak',
                hint: 'Sesuai KTP...',
              ),
              validator: (val) => val == null || val.trim().isEmpty
                  ? 'Nama Wajib Pajak wajib diisi'
                  : null,
            ),
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _noHpWpController,
            decoration: _fieldDecoration(
              label: 'Nomor WhatsApp / HP Aktif',
              hint: 'Contoh: 081234567890',
            ),
            keyboardType: TextInputType.phone,
            validator: (val) => val == null || val.trim().isEmpty
                ? 'Nomor HP wajib diisi'
                : null,
          ),
          const SizedBox(height: 18),
          const Divider(color: _TambahObjekPalette.platinum, height: 1),
          const SizedBox(height: 16),
          Row(
            children: [
              const Icon(
                LucideIcons.home,
                size: 15,
                color: _TambahObjekPalette.oxfordNavy,
              ),
              const SizedBox(width: 7),
              Text(
                'ALAMAT DOMISILI PEMILIK',
                style: GoogleFonts.inter(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: _TambahObjekPalette.oxfordNavy,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _buildResponsivePair(
            isCompact: isCompact,
            first: DropdownButtonFormField<String>(
              key: ValueKey('wp_prov_$_wpSelectedProvinsi'),
              isExpanded: true,
              decoration: _fieldDecoration(label: 'Provinsi Domisili'),
              initialValue: _wpSelectedProvinsi,
              items: _listProvinsi
                  .map(
                    (prov) => DropdownMenuItem<String>(
                      value: prov,
                      child: Text(prov, overflow: TextOverflow.ellipsis),
                    ),
                  )
                  .toList(),
              onChanged: (val) {
                if (val != null) setState(() => _wpSelectedProvinsi = val);
              },
            ),
            second: TextFormField(
              controller: _wpKabupatenController,
              decoration: _fieldDecoration(
                label: 'Kabupaten / Kota Domisili',
                hint: 'Contoh: Bener Meriah',
              ),
              validator: (val) => val == null || val.trim().isEmpty
                  ? 'Kabupaten/Kota domisili wajib diisi'
                  : null,
            ),
          ),
          const SizedBox(height: 14),
          _buildResponsivePair(
            isCompact: isCompact,
            first: DropdownButtonFormField<String>(
              key: ValueKey('wp_kec_$_wpSelectedKecamatanId'),
              isExpanded: true,
              decoration: _fieldDecoration(label: 'Kecamatan Domisili'),
              initialValue: _wpSelectedKecamatanId,
              items: _kecamatan
                  .map(
                    (kec) => DropdownMenuItem<String>(
                      value: kec['id']?.toString(),
                      child: Text(
                        '${kec['nama']} (${kec['kode'] ?? '000'})',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  )
                  .toList(),
              onChanged: _onWpKecamatanChanged,
              validator: (val) => val == null ? 'Pilih Kecamatan domisili' : null,
            ),
            second: DropdownButtonFormField<String>(
              key: ValueKey('wp_desa_$_wpSelectedDesaId'),
              isExpanded: true,
              decoration: _fieldDecoration(label: 'Desa / Kampung Domisili'),
              initialValue: _wpSelectedDesaId,
              items: _wpFilteredDesa
                  .map(
                    (d) => DropdownMenuItem<String>(
                      value: d['id']?.toString(),
                      child: Text(
                        '${d['nama']} (${d['kode'] ?? '000'})',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  )
                  .toList(),
              onChanged: _onWpDesaChanged,
              validator: (val) => val == null ? 'Pilih Desa domisili' : null,
            ),
          ),
          const SizedBox(height: 14),
          _buildAddressWithRtRw(
            isCompact: isCompact,
            jalanController: _wpJalanController,
            rtController: _wpRtController,
            rwController: _wpRwController,
            jalanLabel: 'Jalan / Dusun / No. Rumah Domisili',
            jalanHint: 'Contoh: Jl. Simpang Tiga No. 24',
            rtLabel: 'RT',
            rwLabel: 'RW',
            jalanValidator: (val) => val == null || val.trim().isEmpty
                ? 'Jalan/Dusun domisili wajib diisi'
                : null,
            onJalanChanged: (val) {
              if (_alamatObjekSamaDenganWp) {
                _alamatObjekController.text = val;
              }
            },
            onRtChanged: (val) {
              if (_alamatObjekSamaDenganWp) _rtController.text = val;
            },
            onRwChanged: (val) {
              if (_alamatObjekSamaDenganWp) _rwController.text = val;
            },
          ),
          const SizedBox(height: 14),
          InkWell(
            onTap: () {
              setState(() {
                _alamatObjekSamaDenganWp = !_alamatObjekSamaDenganWp;
                if (_alamatObjekSamaDenganWp) _syncAlamatWpKeObjek();
              });
            },
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: _alamatObjekSamaDenganWp
                    ? _TambahObjekPalette.oxfordNavy.withValues(alpha: 0.06)
                    : _TambahObjekPalette.bgSoftWhite,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: _alamatObjekSamaDenganWp
                      ? _TambahObjekPalette.oxfordNavy.withValues(alpha: 0.45)
                      : _TambahObjekPalette.platinum,
                ),
              ),
              child: Row(
                children: [
                  SizedBox(
                    width: 22,
                    height: 22,
                    child: Checkbox(
                      value: _alamatObjekSamaDenganWp,
                      activeColor: _TambahObjekPalette.oxfordNavy,
                      checkColor: _TambahObjekPalette.gold,
                      side: const BorderSide(
                        color: _TambahObjekPalette.oxfordNavy,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(5),
                      ),
                      onChanged: (val) {
                        setState(() {
                          _alamatObjekSamaDenganWp = val ?? false;
                          if (_alamatObjekSamaDenganWp) _syncAlamatWpKeObjek();
                        });
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Letak Objek Pajak sama dengan domisili Subjek Pajak (salin otomatis)',
                      style: GoogleFonts.inter(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: _TambahObjekPalette.oxfordNavy,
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

  // KARTU 2: IDENTITAS OBJEK PAJAK
  Widget _buildObjekPajakCard({required bool isCompact}) {
    final displayNop = _formatDisplayNop(_nopController.text);

    return _buildSectionContainer(
      icon: LucideIcons.mapPin,
      stepTag: 'LANGKAH 2 • OBJEK PAJAK',
      title: 'Letak Fisik Objek Pajak & NOP',
      subtitle: 'Lokasi bidang tanah / bangunan di Kabupaten Bener Meriah.',
      trailing: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: _TambahObjekPalette.gold.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: _TambahObjekPalette.gold.withValues(alpha: 0.45),
          ),
        ),
        child: Text(
          'Bener Meriah',
          style: GoogleFonts.inter(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: _TambahObjekPalette.goldDark,
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildResponsivePair(
            isCompact: isCompact,
            first: DropdownButtonFormField<String>(
              key: ValueKey('op_kec_$_selectedKecamatanId'),
              isExpanded: true,
              decoration: _fieldDecoration(label: 'Kecamatan Objek Pajak'),
              initialValue: _selectedKecamatanId,
              items: _kecamatan
                  .map(
                    (kec) => DropdownMenuItem<String>(
                      value: kec['id']?.toString(),
                      child: Text(
                        '${kec['nama']} (${kec['kode'] ?? '000'})',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  )
                  .toList(),
              onChanged: _onKecamatanChanged,
              validator: (val) => val == null ? 'Pilih Kecamatan Objek' : null,
            ),
            second: DropdownButtonFormField<String>(
              key: ValueKey('op_desa_$_selectedDesaId'),
              isExpanded: true,
              decoration: _fieldDecoration(label: 'Desa / Kampung Objek Pajak'),
              initialValue: _selectedDesaId,
              items: _filteredDesa
                  .map(
                    (d) => DropdownMenuItem<String>(
                      value: d['id']?.toString(),
                      child: Text(
                        '${d['nama']} (${d['kode'] ?? '000'})',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  )
                  .toList(),
              onChanged: _onDesaChanged,
              validator: (val) => val == null ? 'Pilih Desa Objek' : null,
            ),
          ),
          const SizedBox(height: 14),

          // Kotak NOP Otomatis (Black & Gold)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  _TambahObjekPalette.oxfordNavy,
                  Color(0xFF0D182F),
                ],
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
              ),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: _TambahObjekPalette.gold.withValues(alpha: 0.45),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: _TambahObjekPalette.gold.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    LucideIcons.qrCode,
                    color: _TambahObjekPalette.gold,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'NOMOR OBJEK PAJAK (NOP) OTOMATIS',
                        style: GoogleFonts.inter(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: _TambahObjekPalette.textOnDarkMuted,
                          letterSpacing: 0.6,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        displayNop.isNotEmpty
                            ? displayNop
                            : 'Pilih Kecamatan & Desa...',
                        style: GoogleFonts.inter(
                          fontSize: isCompact ? 15 : 17,
                          fontWeight: FontWeight.w700,
                          color: _TambahObjekPalette.gold,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Generate Ulang Nomor Urut NOP',
                  onPressed: _generateNop,
                  style: IconButton.styleFrom(
                    backgroundColor:
                        _TambahObjekPalette.textOnDark.withValues(alpha: 0.08),
                  ),
                  icon: const Icon(
                    LucideIcons.refreshCw,
                    size: 16,
                    color: _TambahObjekPalette.gold,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _buildAddressWithRtRw(
            isCompact: isCompact,
            jalanController: _alamatObjekController,
            rtController: _rtController,
            rwController: _rwController,
            jalanLabel: 'Jalan / Dusun / Blok Letak Objek',
            jalanHint: 'Misal: Jl. Bandara Rembele No. 8',
            rtLabel: 'RT',
            rwLabel: 'RW',
            jalanValidator: (val) => val == null || val.trim().isEmpty
                ? 'Letak objek pajak wajib diisi'
                : null,
          ),
        ],
      ),
    );
  }

  Widget _buildAddressWithRtRw({
    required bool isCompact,
    required TextEditingController jalanController,
    required TextEditingController rtController,
    required TextEditingController rwController,
    required String jalanLabel,
    required String jalanHint,
    required String rtLabel,
    required String rwLabel,
    String? Function(String?)? jalanValidator,
    ValueChanged<String>? onJalanChanged,
    ValueChanged<String>? onRtChanged,
    ValueChanged<String>? onRwChanged,
  }) {
    final jalanField = TextFormField(
      controller: jalanController,
      decoration: _fieldDecoration(label: jalanLabel, hint: jalanHint),
      onChanged: onJalanChanged,
      validator: jalanValidator,
    );

    final rtField = TextFormField(
      controller: rtController,
      decoration: _fieldDecoration(label: rtLabel),
      onChanged: onRtChanged,
    );

    final rwField = TextFormField(
      controller: rwController,
      decoration: _fieldDecoration(label: rwLabel),
      onChanged: onRwChanged,
    );

    if (isCompact) {
      return Column(
        children: [
          jalanField,
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(child: rtField),
              const SizedBox(width: 12),
              Expanded(child: rwField),
            ],
          ),
        ],
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(flex: 7, child: jalanField),
        const SizedBox(width: 12),
        Expanded(flex: 2, child: rtField),
        const SizedBox(width: 12),
        Expanded(flex: 2, child: rwField),
      ],
    );
  }

  // KARTU 3: DATA FISIK BUMI & BANGUNAN
  Widget _buildBumiBangunanCard({required bool isCompact}) {
    return _buildSectionContainer(
      icon: LucideIcons.mountain,
      stepTag: 'LANGKAH 3 • BUMI & BANGUNAN',
      title: 'Data Fisik & Nilai NJOP',
      subtitle: 'Masukkan luas dan NJOP per m² untuk menghitung ketetapan otomatis.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'DATA BUMI (TANAH)',
            style: GoogleFonts.inter(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: _TambahObjekPalette.oxfordNavy,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 12),
          _buildResponsivePair(
            isCompact: isCompact,
            first: TextFormField(
              controller: _luasTanahController,
              decoration: _fieldDecoration(
                label: 'Luas Tanah (m²)',
                suffixText: 'm²',
              ),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              validator: (val) =>
                  val == null || val.isEmpty ? 'Wajib diisi' : null,
            ),
            second: TextFormField(
              controller: _njopTanahController,
              decoration: _fieldDecoration(
                label: 'NJOP Tanah per m²',
                prefixText: 'Rp ',
              ),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              validator: (val) =>
                  val == null || val.isEmpty ? 'Wajib diisi' : null,
            ),
          ),
          const SizedBox(height: 18),
          const Divider(color: _TambahObjekPalette.platinum, height: 1),
          const SizedBox(height: 18),
          _buildPilihanAdaBangunan(isCompact: isCompact),
          const SizedBox(height: 18),
          if (_adaBangunan) ...[
            Text(
              'DATA BANGUNAN',
              style: GoogleFonts.inter(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: _TambahObjekPalette.oxfordNavy,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 12),
            _buildResponsivePair(
              isCompact: isCompact,
              first: DropdownButtonFormField<String>(
                key: ValueKey('jenis_bgn_$_selectedJenisBangunan'),
                isExpanded: true,
                decoration: _fieldDecoration(label: 'Jenis Penggunaan Bangunan'),
                initialValue: _selectedJenisBangunan,
                items: _listJenisBangunan
                    .map(
                      (jenis) => DropdownMenuItem<String>(
                        value: jenis,
                        child: Text(jenis, overflow: TextOverflow.ellipsis),
                      ),
                    )
                    .toList(),
                onChanged: (val) {
                  if (val != null) {
                    setState(() => _selectedJenisBangunan = val);
                  }
                },
              ),
              second: DropdownButtonFormField<String>(
                key: ValueKey('kondisi_bgn_$_selectedKondisiBangunan'),
                isExpanded: true,
                decoration: _fieldDecoration(label: 'Kondisi Bangunan'),
                initialValue: _selectedKondisiBangunan,
                items: _listKondisiBangunan
                    .map(
                      (k) => DropdownMenuItem<String>(
                        value: k,
                        child: Text(k.toUpperCase()),
                      ),
                    )
                    .toList(),
                onChanged: (val) {
                  if (val != null) {
                    setState(() => _selectedKondisiBangunan = val);
                  }
                },
              ),
            ),
            const SizedBox(height: 14),
            _buildResponsivePair(
              isCompact: isCompact,
              first: TextFormField(
                controller: _luasBangunanController,
                decoration: _fieldDecoration(
                  label: 'Luas Bangunan (m²)',
                  suffixText: 'm²',
                ),
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                validator: (val) {
                  if (_adaBangunan && (val == null || val.trim().isEmpty)) {
                    return 'Luas bangunan wajib diisi';
                  }
                  return null;
                },
              ),
              second: TextFormField(
                controller: _njopBangunanController,
                decoration: _fieldDecoration(
                  label: 'NJOP Bangunan per m²',
                  prefixText: 'Rp ',
                ),
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                validator: (val) {
                  if (_adaBangunan && (val == null || val.trim().isEmpty)) {
                    return 'NJOP bangunan wajib diisi';
                  }
                  return null;
                },
              ),
            ),
            const SizedBox(height: 14),
            _buildResponsivePair(
              isCompact: isCompact,
              first: TextFormField(
                controller: _jumlahLantaiController,
                decoration: _fieldDecoration(label: 'Jumlah Lantai'),
                keyboardType: TextInputType.number,
              ),
              second: TextFormField(
                controller: _tahunDibangunController,
                decoration: _fieldDecoration(label: 'Tahun Dibangun'),
                keyboardType: TextInputType.number,
              ),
            ),
          ] else ...[
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: _TambahObjekPalette.successSurface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: _TambahObjekPalette.success.withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: _TambahObjekPalette.oxfordNavy,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      LucideIcons.mountain,
                      color: _TambahObjekPalette.gold,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Tanah Kosong (Tanpa Bangunan)',
                          style: GoogleFonts.inter(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: _TambahObjekPalette.success,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Form bangunan dilewati. Nilai NJOP dan ketetapan SPPT dihitung 100% dari komponen Bumi (Tanah).',
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            color: _TambahObjekPalette.oxfordNavy,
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
        ],
      ),
    );
  }

  Widget _buildPilihanAdaBangunan({required bool isCompact}) {
    final adaBtn = _buildSegmentedOption(
      selected: _adaBangunan,
      icon: LucideIcons.building2,
      label: 'Ada Bangunan',
      onTap: () => setState(() => _adaBangunan = true),
    );

    final kosongBtn = _buildSegmentedOption(
      selected: !_adaBangunan,
      icon: LucideIcons.mountain,
      label: 'Tanah Kosong (Skip)',
      onTap: () {
        setState(() {
          _adaBangunan = false;
          _luasBangunanController.text = '0';
          _njopBangunanController.text = '0';
        });
      },
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Apakah terdapat bangunan fisik di atas tanah ini?',
          style: GoogleFonts.inter(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: _TambahObjekPalette.deepBlack,
          ),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(
            color: _TambahObjekPalette.tileSoft,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: _TambahObjekPalette.platinum),
          ),
          child: isCompact
              ? Column(
                  children: [
                    adaBtn,
                    const SizedBox(height: 6),
                    kosongBtn,
                  ],
                )
              : Row(
                  children: [
                    Expanded(child: adaBtn),
                    const SizedBox(width: 6),
                    Expanded(child: kosongBtn),
                  ],
                ),
        ),
      ],
    );
  }

  Widget _buildSegmentedOption({
    required bool selected,
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
        decoration: BoxDecoration(
          color: selected
              ? _TambahObjekPalette.oxfordNavy
              : _TambahObjekPalette.cardSurface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected
                ? _TambahObjekPalette.gold.withValues(alpha: 0.6)
                : _TambahObjekPalette.platinum,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 16,
              color: selected
                  ? _TambahObjekPalette.gold
                  : _TambahObjekPalette.textMuted,
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                label,
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: selected
                      ? _TambahObjekPalette.textOnDark
                      : _TambahObjekPalette.oxfordNavy,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // KARTU 4: PENGATURAN KETETAPAN SPPT
  Widget _buildKetetapanSpptCard({required bool isCompact}) {
    return _buildSectionContainer(
      icon: LucideIcons.receipt,
      stepTag: 'LANGKAH 4 • KETETAPAN SPPT',
      title: 'Pengaturan SPPT Perdana',
      subtitle: 'Tentukan tahun pajak dan batas jatuh tempo pembayaran.',
      child: _buildResponsivePair(
        isCompact: isCompact,
        first: DropdownButtonFormField<int>(
          key: ValueKey('tahun_pajak_$_selectedTahunPajak'),
          isExpanded: true,
          decoration: _fieldDecoration(label: 'Tahun Pajak Penetapan'),
          initialValue: _selectedTahunPajak,
          items: const [
            DropdownMenuItem(
              value: 2026,
              child: Text('Tahun 2026 (Berjalan)'),
            ),
            DropdownMenuItem(value: 2025, child: Text('Tahun 2025')),
            DropdownMenuItem(value: 2024, child: Text('Tahun 2024')),
          ],
          onChanged: (val) {
            if (val != null) setState(() => _selectedTahunPajak = val);
          },
        ),
        second: InkWell(
          onTap: _pilihTanggalJatuhTempo,
          borderRadius: BorderRadius.circular(12),
          child: InputDecorator(
            decoration: _fieldDecoration(
              label: 'Tanggal Jatuh Tempo',
              suffixIcon: const Icon(
                LucideIcons.calendar,
                size: 18,
                color: _TambahObjekPalette.oxfordNavy,
              ),
            ),
            child: Text(
              DateFormat('dd MMMM yyyy', 'id_ID').format(_tanggalJatuhTempo),
              style: GoogleFonts.inter(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: _TambahObjekPalette.deepBlack,
              ),
            ),
          ),
        ),
      ),
    );
  }

  // KARTU 5: LIVE ASSESSMENT & KALKULATOR PBB
  Widget _buildLiveAssessmentCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _TambahObjekPalette.cardSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _TambahObjekPalette.platinum),
        boxShadow: [
          BoxShadow(
            color: _TambahObjekPalette.deepBlack.withValues(alpha: 0.04),
            blurRadius: 12,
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
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: _TambahObjekPalette.oxfordNavy,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  LucideIcons.calculator,
                  color: _TambahObjekPalette.gold,
                  size: 19,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Kalkulator Ketetapan PBB-P2',
                      style: GoogleFonts.inter(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: _TambahObjekPalette.deepBlack,
                      ),
                    ),
                    Text(
                      'Simulasi penilaian NJOP real-time',
                      style: GoogleFonts.inter(
                        fontSize: 11.5,
                        color: _TambahObjekPalette.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(color: _TambahObjekPalette.platinum, height: 1),
          const SizedBox(height: 14),
          _buildAssessmentRow(
            'NJOP Bumi (Tanah)',
            'Rp ${_currencyFormat.format(_totalNjopTanah.toInt())}',
          ),
          const SizedBox(height: 10),
          _buildAssessmentRow(
            'NJOP Bangunan',
            _adaBangunan
                ? 'Rp ${_currencyFormat.format(_totalNjopBangunan.toInt())}'
                : 'Rp 0 (Tanah Kosong)',
            color: _adaBangunan ? null : _TambahObjekPalette.textMuted,
          ),
          const SizedBox(height: 14),
          const Divider(color: _TambahObjekPalette.platinum, height: 1),
          const SizedBox(height: 14),
          _buildAssessmentRow(
            'Total NJOP',
            'Rp ${_currencyFormat.format(_totalNjop.toInt())}',
            isBold: true,
          ),
          const SizedBox(height: 10),
          _buildAssessmentRow(
            'NJOPTKP (Bener Meriah)',
            'Rp ${_currencyFormat.format(_njoptkp.toInt())}',
            color: _TambahObjekPalette.textMuted,
          ),
          const SizedBox(height: 10),
          _buildAssessmentRow(
            'NJKP (Dasar Pengenaan)',
            'Rp ${_currencyFormat.format(_njkp.toInt())}',
          ),
          const SizedBox(height: 10),
          _buildAssessmentRow(
            'Tarif Pajak Daerah',
            PbbTaxRules.formatTarifLabel(_tarifPersen),
            color: _TambahObjekPalette.goldDark,
            isBold: true,
          ),
          const SizedBox(height: 18),

          // Highlight Estimasi PBB (Dark Gold Elegance Box)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  _TambahObjekPalette.oxfordNavy,
                  Color(0xFF0A1324),
                  _TambahObjekPalette.deepBlack,
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: _TambahObjekPalette.gold.withValues(alpha: 0.45),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'ESTIMASI POKOK PBB ($_selectedTahunPajak)',
                  style: GoogleFonts.inter(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: _TambahObjekPalette.textOnDarkMuted,
                    letterSpacing: 0.7,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Rp ${_currencyFormat.format(_pokokPbbTerutang.toInt())}',
                  style: GoogleFonts.inter(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: _TambahObjekPalette.gold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Status awal: Belum Bayar • SPPT otomatis aktif',
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    color: _TambahObjekPalette.textOnDarkMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: _TambahObjekPalette.bgSoftWhite,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _TambahObjekPalette.platinum),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  LucideIcons.info,
                  size: 15,
                  color: _TambahObjekPalette.oxfordNavy,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Perhitungan mengacu pada Qanun Kab. Bener Meriah No. 1/2024 jo. No. 3/2025 & Perbup No. 1/2025 (NJOPTKP Rp 10 juta untuk 1 objek terbesar per WP; tarif 0,08% lahan pangan/ternak, 0,10% NJOP ≤ Rp 1M, 0,20% NJOP > Rp 1M; denda 1%/bulan maks. 24 bulan).',
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      color: _TambahObjekPalette.textMuted,
                      height: 1.4,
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

  Widget _buildAssessmentRow(
    String label,
    String value, {
    bool isBold = false,
    Color? color,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 12.5,
              color: _TambahObjekPalette.textMuted,
              fontWeight: isBold ? FontWeight.w600 : FontWeight.w500,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          value,
          style: GoogleFonts.inter(
            fontSize: 12.5,
            fontWeight: isBold ? FontWeight.w700 : FontWeight.w600,
            color: color ?? _TambahObjekPalette.deepBlack,
          ),
        ),
      ],
    );
  }

  Widget _buildDesktopSubmitPanel() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _TambahObjekPalette.cardSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _TambahObjekPalette.platinum),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ElevatedButton.icon(
            onPressed: _isSubmitting ? null : _submitData,
            icon: _isSubmitting
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      color: _TambahObjekPalette.deepBlack,
                      strokeWidth: 2,
                    ),
                  )
                : const Icon(LucideIcons.checkCircle2, size: 18),
            label: Text(
              _isSubmitting
                  ? 'Memproses Penetapan...'
                  : 'Tetapkan PBB & Terbitkan SPPT',
              style: GoogleFonts.inter(
                fontWeight: FontWeight.w700,
                fontSize: 13.5,
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: _TambahObjekPalette.gold,
              foregroundColor: _TambahObjekPalette.deepBlack,
              disabledBackgroundColor:
                  _TambahObjekPalette.gold.withValues(alpha: 0.55),
              elevation: 0,
              padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 18),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          const SizedBox(height: 10),
          OutlinedButton(
            onPressed: _isSubmitting ? null : () => Navigator.pop(context),
            style: OutlinedButton.styleFrom(
              foregroundColor: _TambahObjekPalette.oxfordNavy,
              side: const BorderSide(color: _TambahObjekPalette.platinum),
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text(
              'Batal & Kembali',
              style: GoogleFonts.inter(
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMobileBottomActions({required bool isCompact}) {
    final submitBtn = ElevatedButton.icon(
      onPressed: _isSubmitting ? null : _submitData,
      icon: _isSubmitting
          ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                color: _TambahObjekPalette.deepBlack,
                strokeWidth: 2,
              ),
            )
          : const Icon(LucideIcons.checkCircle2, size: 18),
      label: Text(
        _isSubmitting
            ? 'Memproses...'
            : 'Tetapkan Pajak & Terbitkan SPPT',
        style: GoogleFonts.inter(fontWeight: FontWeight.w700, fontSize: 13.5),
      ),
      style: ElevatedButton.styleFrom(
        backgroundColor: _TambahObjekPalette.gold,
        foregroundColor: _TambahObjekPalette.deepBlack,
        disabledBackgroundColor:
            _TambahObjekPalette.gold.withValues(alpha: 0.55),
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );

    final cancelBtn = OutlinedButton(
      onPressed: _isSubmitting ? null : () => Navigator.pop(context),
      style: OutlinedButton.styleFrom(
        foregroundColor: _TambahObjekPalette.oxfordNavy,
        backgroundColor: _TambahObjekPalette.cardSurface,
        side: const BorderSide(color: _TambahObjekPalette.platinum),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      child: Text(
        'Batal',
        style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 13.5),
      ),
    );

    if (isCompact) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          submitBtn,
          const SizedBox(height: 10),
          cancelBtn,
        ],
      );
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        cancelBtn,
        const SizedBox(width: 12),
        submitBtn,
      ],
    );
  }
}
