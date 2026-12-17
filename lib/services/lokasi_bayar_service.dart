import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class LokasiBayarModel {
  final String id;
  final String namaSingkat;
  final String namaLengkap;
  final String kategori; // 'Kantor Utama', 'Bank Mitra', 'Loket Kecamatan', 'Gerai / Pos'
  final String kecamatan;
  final String alamatLengkap;
  final double latitude;
  final double longitude;
  final String jamSeninKamis;
  final String jamJumat;
  final String jamAkhirPekan;
  final String telepon;
  final List<String> layanan;
  final bool isUtama;
  final bool statusAktif;
  final int urutan;
  final DateTime createdAt;
  final DateTime updatedAt;

  LokasiBayarModel({
    required this.id,
    required this.namaSingkat,
    required this.namaLengkap,
    required this.kategori,
    required this.kecamatan,
    required this.alamatLengkap,
    required this.latitude,
    required this.longitude,
    this.jamSeninKamis = '08:00 - 16:30 WIB',
    this.jamJumat = '08:00 - 16:30 WIB\n(Istirahat 12:00 - 14:00)',
    this.jamAkhirPekan = 'Tutup / Libur Kedinasan',
    this.telepon = '(0643) 21123',
    this.layanan = const [
      'Tunai Loket Kasir',
      'EDC & QRIS',
      'Cetak SPPT',
      'Konsultasi NOP',
    ],
    this.isUtama = false,
    this.statusAktif = true,
    this.urutan = 1,
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  String get ddCoordinates =>
      '${latitude.toStringAsFixed(6)}, ${longitude.toStringAsFixed(6)}';

  String get dmsCoordinates {
    String toDms(double value, String pos, String neg) {
      final dir = value >= 0 ? pos : neg;
      final abs = value.abs();
      final deg = abs.floor();
      final minFull = (abs - deg) * 60;
      final min = minFull.floor();
      final sec = (minFull - min) * 60;
      return '$deg°$min\'${sec.toStringAsFixed(1)}"$dir';
    }

    return '${toDms(latitude, 'LU', 'LS')} ${toDms(longitude, 'BT', 'BB')}';
  }

  IconData get iconData {
    switch (kategori.toLowerCase()) {
      case 'kantor utama':
        return LucideIcons.landmark;
      case 'bank mitra':
        return LucideIcons.building2;
      case 'loket kecamatan':
        return LucideIcons.building;
      case 'gerai / pos':
        return LucideIcons.store;
      default:
        return LucideIcons.mapPin;
    }
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'nama_singkat': namaSingkat,
      'nama_lengkap': namaLengkap,
      'kategori': kategori,
      'kecamatan': kecamatan,
      'alamat_lengkap': alamatLengkap,
      'latitude': latitude,
      'longitude': longitude,
      'jam_senin_kamis': jamSeninKamis,
      'jam_jumat': jamJumat,
      'jam_akhir_pekan': jamAkhirPekan,
      'telepon': telepon,
      'layanan': layanan,
      'is_utama': isUtama,
      'status_aktif': statusAktif,
      'urutan': urutan,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  factory LokasiBayarModel.fromMap(Map<String, dynamic> map) {
    List<String> parsedLayanan = const [
      'Tunai Loket Kasir',
      'EDC & QRIS',
    ];
    final rawLayanan = map['layanan'];
    if (rawLayanan is List) {
      parsedLayanan = rawLayanan
          .map((e) => e.toString().trim())
          .where((e) => e.isNotEmpty)
          .toList();
    } else if (rawLayanan is String && rawLayanan.trim().isNotEmpty) {
      parsedLayanan = rawLayanan
          .split(',')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();
    }

    return LokasiBayarModel(
      id: map['id']?.toString() ??
          'lok-${DateTime.now().millisecondsSinceEpoch}',
      namaSingkat: map['nama_singkat']?.toString() ?? 'Loket Pembayaran PBB',
      namaLengkap: map['nama_lengkap']?.toString() ??
          map['nama_singkat']?.toString() ??
          'Loket Pembayaran PBB',
      kategori: map['kategori']?.toString() ?? 'Kantor Utama',
      kecamatan: map['kecamatan']?.toString() ?? 'Bukit, Bener Meriah',
      alamatLengkap: map['alamat_lengkap']?.toString() ?? '',
      latitude: (num.tryParse(map['latitude']?.toString() ?? '') ?? 4.708666)
          .toDouble(),
      longitude: (num.tryParse(map['longitude']?.toString() ?? '') ?? 96.859770)
          .toDouble(),
      jamSeninKamis:
          map['jam_senin_kamis']?.toString() ?? '08:00 - 16:30 WIB',
      jamJumat: map['jam_jumat']?.toString() ??
          '08:00 - 16:30 WIB\n(Istirahat 12:00 - 14:00)',
      jamAkhirPekan:
          map['jam_akhir_pekan']?.toString() ?? 'Tutup / Libur Kedinasan',
      telepon: map['telepon']?.toString() ?? '(0643) 21123',
      layanan: parsedLayanan.isEmpty
          ? const ['Tunai Loket Kasir']
          : parsedLayanan,
      isUtama: map['is_utama'] == true,
      statusAktif: map['status_aktif'] is bool ? map['status_aktif'] : true,
      urutan: map['urutan'] is int
          ? map['urutan']
          : int.tryParse(map['urutan']?.toString() ?? '1') ?? 1,
      createdAt: map['created_at'] != null
          ? DateTime.tryParse(map['created_at'].toString())
          : null,
      updatedAt: map['updated_at'] != null
          ? DateTime.tryParse(map['updated_at'].toString())
          : null,
    );
  }

  LokasiBayarModel copyWith({
    String? namaSingkat,
    String? namaLengkap,
    String? kategori,
    String? kecamatan,
    String? alamatLengkap,
    double? latitude,
    double? longitude,
    String? jamSeninKamis,
    String? jamJumat,
    String? jamAkhirPekan,
    String? telepon,
    List<String>? layanan,
    bool? isUtama,
    bool? statusAktif,
    int? urutan,
  }) {
    return LokasiBayarModel(
      id: id,
      namaSingkat: namaSingkat ?? this.namaSingkat,
      namaLengkap: namaLengkap ?? this.namaLengkap,
      kategori: kategori ?? this.kategori,
      kecamatan: kecamatan ?? this.kecamatan,
      alamatLengkap: alamatLengkap ?? this.alamatLengkap,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      jamSeninKamis: jamSeninKamis ?? this.jamSeninKamis,
      jamJumat: jamJumat ?? this.jamJumat,
      jamAkhirPekan: jamAkhirPekan ?? this.jamAkhirPekan,
      telepon: telepon ?? this.telepon,
      layanan: layanan ?? this.layanan,
      isUtama: isUtama ?? this.isUtama,
      statusAktif: statusAktif ?? this.statusAktif,
      urutan: urutan ?? this.urutan,
      createdAt: createdAt,
      updatedAt: DateTime.now(),
    );
  }
}

class LokasiBayarService extends ChangeNotifier {
  static final LokasiBayarService instance = LokasiBayarService._internal();

  LokasiBayarService._internal() {
    _initDefaultItems();
  }

  final _supabase = Supabase.instance.client;
  bool _isLoading = false;
  bool get isLoading => _isLoading;

  List<LokasiBayarModel> _items = [];
  List<LokasiBayarModel> get items => List.unmodifiable(_items);

  /// Daftar lokasi aktif untuk halaman User, diurutkan Lokasi Utama dulu lalu urutan
  List<LokasiBayarModel> get activeItems {
    final list = _items.where((e) => e.statusAktif).toList();
    list.sort((a, b) {
      if (a.isUtama != b.isUtama) return a.isUtama ? -1 : 1;
      return a.urutan.compareTo(b.urutan);
    });
    return list;
  }

  LokasiBayarModel get primaryLocation {
    final actives = activeItems;
    if (actives.isNotEmpty) return actives.first;
    return _items.first;
  }

  static const List<String> kategoriOptions = [
    'Kantor Utama',
    'Bank Mitra',
    'Loket Kecamatan',
    'Gerai / Pos',
  ];

  static const List<String> layananOptions = [
    'Tunai Loket Kasir',
    'EDC & QRIS',
    'Cetak SPPT',
    'Konsultasi NOP',
    'Layanan Mutasi',
    'Pembayaran Kolektif',
  ];

  void _initDefaultItems() {
    _items = [
      LokasiBayarModel(
        id: 'lok-bpkpa-pusat',
        namaSingkat: 'BPKPA Kabupaten Bener Meriah',
        namaLengkap:
            'Kantor Badan Pengelolaan Keuangan, Pendapatan dan Aset (BPKPA)',
        kategori: 'Kantor Utama',
        kecamatan: 'Bukit, Bener Meriah',
        alamatLengkap:
            'Komplek Perkantoran Pemkab Bener Meriah, Serule Kayu, Kecamatan Bukit, Kabupaten Bener Meriah, Aceh',
        latitude: 4.708666,
        longitude: 96.859770,
        jamSeninKamis: '08:00 - 16:30 WIB',
        jamJumat: '08:00 - 16:30 WIB\n(Istirahat 12:00 - 14:00)',
        jamAkhirPekan: 'Tutup / Libur Kedinasan',
        telepon: '(0643) 21123',
        layanan: const [
          'Tunai Loket Kasir',
          'EDC & QRIS',
          'Cetak SPPT',
          'Konsultasi NOP',
        ],
        isUtama: true,
        statusAktif: true,
        urutan: 1,
      ),
      LokasiBayarModel(
        id: 'lok-bank-aceh-redelong',
        namaSingkat: 'Bank Aceh Syariah Redelong',
        namaLengkap: 'PT Bank Aceh Syariah Cabang Redelong (Kasda PBB-P2)',
        kategori: 'Bank Mitra',
        kecamatan: 'Bukit, Bener Meriah',
        alamatLengkap:
            'Jl. Simpang Tiga Redelong, Bale Atu, Kecamatan Bukit, Kabupaten Bener Meriah, Aceh',
        latitude: 4.711240,
        longitude: 96.857890,
        jamSeninKamis: '08:00 - 15:30 WIB',
        jamJumat: '08:00 - 15:30 WIB\n(Istirahat 12:00 - 14:00)',
        jamAkhirPekan: 'Tutup / Libur Nasional',
        telepon: '(0643) 7426100',
        layanan: const [
          'Tunai Loket Kasir',
          'EDC & QRIS',
          'Pembayaran Kolektif',
        ],
        isUtama: false,
        statusAktif: true,
        urutan: 2,
      ),
      LokasiBayarModel(
        id: 'lok-pos-redelong',
        namaSingkat: 'Kantor Pos Simpang Tiga',
        namaLengkap: 'PT Pos Indonesia KCP Simpang Tiga Redelong',
        kategori: 'Gerai / Pos',
        kecamatan: 'Bukit, Bener Meriah',
        alamatLengkap:
            'Jl. Raya Simpang Tiga Redelong No. 12, Kecamatan Bukit, Kabupaten Bener Meriah, Aceh',
        latitude: 4.714520,
        longitude: 96.856240,
        jamSeninKamis: '08:00 - 16:00 WIB',
        jamJumat: '08:00 - 16:00 WIB\n(Istirahat 12:00 - 13:30)',
        jamAkhirPekan: 'Sabtu 08:00 - 13:00 WIB • Minggu Tutup',
        telepon: '1500161',
        layanan: const [
          'Tunai Loket Kasir',
          'EDC & QRIS',
        ],
        isUtama: false,
        statusAktif: true,
        urutan: 3,
      ),
    ];
  }

  void _sortItems() {
    _items.sort((a, b) {
      if (a.isUtama != b.isUtama) return a.isUtama ? -1 : 1;
      return a.urutan.compareTo(b.urutan);
    });
  }

  Future<void> loadFromSupabase() async {
    _isLoading = true;
    notifyListeners();

    try {
      final res = await _supabase
          .from('lokasi_bayar')
          .select()
          .order('urutan', ascending: true);
      if (res.isNotEmpty) {
        _items = res
            .map<LokasiBayarModel>(
              (row) => LokasiBayarModel.fromMap(Map<String, dynamic>.from(row)),
            )
            .toList();
        _sortItems();
      }
    } catch (e) {
      debugPrint('LokasiBayar load warning (using local fallback): $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> addItem(LokasiBayarModel item) async {
    if (item.isUtama) {
      _items = _items.map((e) => e.copyWith(isUtama: false)).toList();
    }
    _items.add(item);
    _sortItems();
    notifyListeners();

    try {
      if (item.isUtama) {
        await _supabase
            .from('lokasi_bayar')
            .update({'is_utama': false})
            .neq('id', item.id);
      }
      await _supabase.from('lokasi_bayar').insert(item.toMap());
    } catch (e) {
      debugPrint('Save lokasi_bayar to cloud warning (saved locally): $e');
    }
  }

  Future<void> updateItem(LokasiBayarModel item) async {
    final idx = _items.indexWhere((e) => e.id == item.id);
    if (idx != -1) {
      if (item.isUtama) {
        _items = _items
            .map((e) => e.id == item.id ? item : e.copyWith(isUtama: false))
            .toList();
      } else {
        _items[idx] = item;
      }
      _sortItems();
      notifyListeners();

      try {
        if (item.isUtama) {
          await _supabase
              .from('lokasi_bayar')
              .update({'is_utama': false})
              .neq('id', item.id);
        }
        await _supabase
            .from('lokasi_bayar')
            .update(item.toMap())
            .eq('id', item.id);
      } catch (e) {
        debugPrint('Update lokasi_bayar to cloud warning (updated locally): $e');
      }
    }
  }

  Future<void> deleteItem(String id) async {
    final wasPrimary =
        _items.any((e) => e.id == id && e.isUtama) && _items.length > 1;
    _items.removeWhere((e) => e.id == id);
    if (wasPrimary && _items.isNotEmpty) {
      _items[0] = _items[0].copyWith(isUtama: true, statusAktif: true);
    }
    _sortItems();
    notifyListeners();

    try {
      await _supabase.from('lokasi_bayar').delete().eq('id', id);
      if (wasPrimary && _items.isNotEmpty) {
        await _supabase
            .from('lokasi_bayar')
            .update({'is_utama': true, 'status_aktif': true})
            .eq('id', _items[0].id);
      }
    } catch (e) {
      debugPrint('Delete lokasi_bayar warning (deleted locally): $e');
    }
  }

  Future<void> toggleStatus(String id) async {
    final idx = _items.indexWhere((e) => e.id == id);
    if (idx != -1) {
      final updated = _items[idx].copyWith(
        statusAktif: !_items[idx].statusAktif,
      );
      _items[idx] = updated;
      notifyListeners();

      try {
        await _supabase
            .from('lokasi_bayar')
            .update({
              'status_aktif': updated.statusAktif,
              'updated_at': DateTime.now().toIso8601String(),
            })
            .eq('id', id);
      } catch (e) {
        debugPrint('Toggle lokasi_bayar status warning: $e');
      }
    }
  }

  Future<void> setPrimary(String id) async {
    _items = _items
        .map(
          (e) => e.id == id
              ? e.copyWith(isUtama: true, statusAktif: true)
              : e.copyWith(isUtama: false),
        )
        .toList();
    _sortItems();
    notifyListeners();

    try {
      await _supabase
          .from('lokasi_bayar')
          .update({'is_utama': false})
          .neq('id', id);
      await _supabase
          .from('lokasi_bayar')
          .update({
            'is_utama': true,
            'status_aktif': true,
            'updated_at': DateTime.now().toIso8601String(),
          })
          .eq('id', id);
    } catch (e) {
      debugPrint('Set primary lokasi_bayar warning: $e');
    }
  }
}
