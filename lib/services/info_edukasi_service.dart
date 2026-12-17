import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class InfoEdukasiModel {
  final String id;
  String tag;
  String tagColor; // 'red', 'green', 'blue', 'amber', 'purple', 'teal'
  String title;
  String ringkasan;
  String kontenLengkap;
  String iconName; // 'calendar_month', 'school', 'info', 'campaign', 'notifications', 'percent', 'account_balance'
  int urutan;
  bool statusAktif;
  DateTime createdAt;
  DateTime updatedAt;

  InfoEdukasiModel({
    required this.id,
    required this.tag,
    required this.tagColor,
    required this.title,
    required this.ringkasan,
    required this.kontenLengkap,
    required this.iconName,
    this.urutan = 1,
    this.statusAktif = true,
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  IconData get iconData {
    switch (iconName.toLowerCase()) {
      case 'calendar_month':
      case 'calendar':
        return LucideIcons.calendar;
      case 'school':
      case 'education':
        return LucideIcons.graduationCap;
      case 'info':
        return LucideIcons.info;
      case 'campaign':
      case 'announcement':
        return LucideIcons.megaphone;
      case 'notifications':
      case 'bell':
        return LucideIcons.bell;
      case 'percent':
      case 'discount':
        return LucideIcons.percent;
      case 'account_balance':
      case 'bank':
        return LucideIcons.landmark;
      default:
        return LucideIcons.fileText;
    }
  }

  Color get primaryColor {
    switch (tagColor.toLowerCase()) {
      case 'red':
        return const Color(0xFFC62828);
      case 'green':
        return const Color(0xFF16A34A);
      case 'blue':
        return const Color(0xFF2563EB);
      case 'amber':
      case 'orange':
        return const Color(0xFFD97706);
      case 'purple':
        return const Color(0xFF7C3AED);
      case 'teal':
        return const Color(0xFF0D9488);
      default:
        return const Color(0xFF2563EB);
    }
  }

  Color get tagBgColor {
    switch (tagColor.toLowerCase()) {
      case 'red':
        return const Color(0xFFFEE2E2);
      case 'green':
        return const Color(0xFFDCFCE7);
      case 'blue':
        return const Color(0xFFDBEAFE);
      case 'amber':
      case 'orange':
        return const Color(0xFFFEF3C7);
      case 'purple':
        return const Color(0xFFEDE9FE);
      case 'teal':
        return const Color(0xFFCCFBF1);
      default:
        return const Color(0xFFDBEAFE);
    }
  }

  List<Color> get gradientColors {
    switch (tagColor.toLowerCase()) {
      case 'red':
        return [const Color(0xFFFEF2F2), const Color(0xFFFFE4E6)];
      case 'green':
        return [const Color(0xFFF0FDF4), const Color(0xFFDCFCE7)];
      case 'blue':
        return [const Color(0xFFEFF6FF), const Color(0xFFDBEAFE)];
      case 'amber':
      case 'orange':
        return [const Color(0xFFFFFBEB), const Color(0xFFFEF3C7)];
      case 'purple':
        return [const Color(0xFFF5F3FF), const Color(0xFFEDE9FE)];
      case 'teal':
        return [const Color(0xFFF0FDFA), const Color(0xFFCCFBF1)];
      default:
        return [const Color(0xFFEFF6FF), const Color(0xFFDBEAFE)];
    }
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'tag': tag,
      'tag_color': tagColor,
      'title': title,
      'ringkasan': ringkasan,
      'konten_lengkap': kontenLengkap,
      'icon_name': iconName,
      'urutan': urutan,
      'status_aktif': statusAktif,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  factory InfoEdukasiModel.fromMap(Map<String, dynamic> map) {
    return InfoEdukasiModel(
      id: map['id']?.toString() ?? DateTime.now().millisecondsSinceEpoch.toString(),
      tag: map['tag']?.toString() ?? 'INFO',
      tagColor: map['tag_color']?.toString() ?? 'blue',
      title: map['title']?.toString() ?? 'Informasi Pajak',
      ringkasan: map['ringkasan']?.toString() ?? '',
      kontenLengkap: map['konten_lengkap']?.toString() ?? '',
      iconName: map['icon_name']?.toString() ?? 'info',
      urutan: map['urutan'] is int ? map['urutan'] : int.tryParse(map['urutan']?.toString() ?? '1') ?? 1,
      statusAktif: map['status_aktif'] is bool ? map['status_aktif'] : true,
      createdAt: map['created_at'] != null ? DateTime.tryParse(map['created_at'].toString()) : null,
      updatedAt: map['updated_at'] != null ? DateTime.tryParse(map['updated_at'].toString()) : null,
    );
  }

  InfoEdukasiModel copyWith({
    String? tag,
    String? tagColor,
    String? title,
    String? ringkasan,
    String? kontenLengkap,
    String? iconName,
    int? urutan,
    bool? statusAktif,
  }) {
    return InfoEdukasiModel(
      id: id,
      tag: tag ?? this.tag,
      tagColor: tagColor ?? this.tagColor,
      title: title ?? this.title,
      ringkasan: ringkasan ?? this.ringkasan,
      kontenLengkap: kontenLengkap ?? this.kontenLengkap,
      iconName: iconName ?? this.iconName,
      urutan: urutan ?? this.urutan,
      statusAktif: statusAktif ?? this.statusAktif,
      createdAt: createdAt,
      updatedAt: DateTime.now(),
    );
  }
}

class InfoEdukasiService extends ChangeNotifier {
  static final InfoEdukasiService instance = InfoEdukasiService._internal();

  InfoEdukasiService._internal() {
    _initDefaultItems();
  }

  final _supabase = Supabase.instance.client;
  bool _isLoading = false;
  bool get isLoading => _isLoading;

  List<InfoEdukasiModel> _items = [];
  List<InfoEdukasiModel> get items => List.unmodifiable(_items);

  /// Hanya box yang aktif untuk beranda wajib pajak
  List<InfoEdukasiModel> get activeItems =>
      _items.where((e) => e.statusAktif).toList()..sort((a, b) => a.urutan.compareTo(b.urutan));

  void _initDefaultItems() {
    _items = [
      InfoEdukasiModel(
        id: 'box-1',
        tag: 'PENGINGAT',
        tagColor: 'red',
        title: 'Jatuh Tempo PBB\n30 September 2026',
        ringkasan: 'Batas akhir pembayaran PBB-P2 tahun berjalan. Bayar tepat waktu untuk hindari denda administratif.',
        kontenLengkap:
            'Batas akhir pembayaran PBB-P2 Kabupaten Bener Meriah untuk tahun pajak 2026 adalah tanggal 30 September 2026.\n\n'
            'Sesuai UU No. 1 Tahun 2022 (HKPD), PP No. 35 Tahun 2023, Qanun Kabupaten Bener Meriah Nomor 1 Tahun 2024 jo. Qanun Nomor 3 Tahun 2025, dan Perbup Nomor 1 Tahun 2025, keterlambatan pembayaran setelah tanggal jatuh tempo dikenakan sanksi bunga administratif sebesar 1% per bulan dari pokok pajak terutang, dengan batas maksimal 24 bulan (akumulasi tertinggi 24%).\n\n'
            'Mari manfaatkan kanal pembayaran online seperti QRIS Nasional, Virtual Account Bank Aceh, BSI Mobile, atau gerai Kantor Pos terdekat untuk bertransaksi secara mudah dan cepat tanpa perlu antre.',
        iconName: 'calendar_month',
        urutan: 1,
        statusAktif: true,
      ),
      InfoEdukasiModel(
        id: 'box-2',
        tag: 'EDUKASI',
        tagColor: 'green',
        title: 'Pajak Anda\nMembangun Daerah',
        ringkasan: '100% penerimaan PBB-P2 digunakan langsung untuk fasilitas umum, jalan, dan sarana kesehatan di Bener Meriah.',
        kontenLengkap:
            'Pajak Bumi dan Bangunan Perdesaan dan Perkotaan (PBB-P2) merupakan salah satu pilar Pendapatan Asli Daerah (PAD) Kabupaten Bener Meriah.\n\n'
            'Setiap rupiah pajak yang Anda bayarkan dialokasikan kembali untuk kemaslahatan masyarakat:\n'
            '1. Pembangunan dan pemeliharaan infrastruktur jalan serta jembatan antar kampung.\n'
            '2. Peningkatan sarana kesehatan Puskesmas dan RSUD Muyang Kute.\n'
            '3. Peningkatan mutu fasilitas pendidikan dan beasiswa berprestasi daerah.\n'
            '4. Penataan kawasan sentra pertanian kopi Gayo dan irigasi pedesaan.\n\n'
            'Wajib Pajak yang taat adalah pahlawan pembangunan Bener Meriah!',
        iconName: 'school',
        urutan: 2,
        statusAktif: true,
      ),
      InfoEdukasiModel(
        id: 'box-3',
        tag: 'INFO',
        tagColor: 'blue',
        title: 'Cara Mengecek\nNOP Online',
        ringkasan: 'Gunakan 18-digit NOP untuk melihat rincian tagihan, nama terdaftar, dan mengunduh lembar e-SPPT.',
        kontenLengkap:
            'Nomor Objek Pajak (NOP) adalah identitas tunggal 18 digit penomoran objek pajak tanah/bangunan standar nasional:\n\n'
            '• 2 digit pertama: Kode Provinsi (11 = Aceh)\n'
            '• 2 digit kedua: Kode Kabupaten (17 = Bener Meriah)\n'
            '• 3 digit ketiga: Kode Kecamatan\n'
            '• 3 digit keempat: Kode Desa / Gampong\n'
            '• 3 digit kelima: Kode Blok\n'
            '• 4 digit keenam: Nomor Urut Objek\n'
            '• 1 digit terakhir: Kode Tanda Khusus Objek Pajak\n\n'
            'Anda dapat menemukan NOP pada lembar SPPT tahun-tahun sebelumnya, sertifikat tanah, atau melalui buku DHKP yang dikelola oleh Reje Kampung setempat.',
        iconName: 'info',
        urutan: 3,
        statusAktif: true,
      ),
      InfoEdukasiModel(
        id: 'box-4',
        tag: 'PENGUMUMAN',
        tagColor: 'amber',
        title: 'Keringanan Pajak\nBagi Petani & Veteran',
        ringkasan: 'Tersedia program pengurangan pokok pajak hingga 50% untuk pensiunan dan petani yang terkena bencana/hama.',
        kontenLengkap:
            'Pemerintah Kabupaten Bener Meriah melalui BPKPAD memberikan fasilitas keringanan dan pengurangan PBB-P2 bagi:\n\n'
            '• Veteran, Pejuang Kemerdekaan, dan Pensiunan PNS/TNI/Polri (pengurangan hingga 50%).\n'
            '• Lahan pertanian tanaman pangan/perkebunan yang tertimpa gagal panen akibat hama atau cuaca ekstrem (pengurangan hingga 75%).\n'
            '• Objek pajak yang terkena bencana alam gempa bumi atau tanah longsor (pengurangan hingga 100%).\n\n'
            'Permohonan dapat diajukan dengan menyertakan Surat Pengantar Reje Kampung ke kantor BPKPAD Bener Meriah paling lambat 3 bulan setelah SPPT terbit.',
        iconName: 'percent',
        urutan: 4,
        statusAktif: true,
      ),
    ];
  }

  /// Memuat data dari Supabase jika tabel info_edukasi tersedia
  Future<void> loadFromSupabase() async {
    _isLoading = true;
    notifyListeners();

    try {
      final res = await _supabase.from('info_edukasi').select().order('urutan', ascending: true);
      if (res.isNotEmpty) {
        final List<InfoEdukasiModel> loaded = [];
        for (final row in res) {
          loaded.add(InfoEdukasiModel.fromMap(row));
        }
        _items = loaded;
      }
    } catch (e) {
      debugPrint('InfoEdukasi load warning (using local fallback): $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Menambah box info & edukasi baru
  Future<void> addItem(InfoEdukasiModel item) async {
    _items.add(item);
    _items.sort((a, b) => a.urutan.compareTo(b.urutan));
    notifyListeners();

    try {
      await _supabase.from('info_edukasi').insert(item.toMap());
    } catch (e) {
      debugPrint('Save info_edukasi to cloud error (saved locally): $e');
    }
  }

  /// Memperbarui box info & edukasi
  Future<void> updateItem(InfoEdukasiModel item) async {
    final idx = _items.indexWhere((e) => e.id == item.id);
    if (idx != -1) {
      _items[idx] = item;
      _items.sort((a, b) => a.urutan.compareTo(b.urutan));
      notifyListeners();

      try {
        await _supabase.from('info_edukasi').update(item.toMap()).eq('id', item.id);
      } catch (e) {
        debugPrint('Update info_edukasi to cloud error (updated locally): $e');
      }
    }
  }

  /// Menghapus box info & edukasi
  Future<void> deleteItem(String id) async {
    _items.removeWhere((e) => e.id == id);
    notifyListeners();

    try {
      await _supabase.from('info_edukasi').delete().eq('id', id);
    } catch (e) {
      debugPrint('Delete info_edukasi from cloud error (deleted locally): $e');
    }
  }

  /// Toggle status aktif/non-aktif
  Future<void> toggleStatus(String id) async {
    final idx = _items.indexWhere((e) => e.id == id);
    if (idx != -1) {
      final updated = _items[idx].copyWith(statusAktif: !_items[idx].statusAktif);
      _items[idx] = updated;
      notifyListeners();

      try {
        await _supabase.from('info_edukasi').update({
          'status_aktif': updated.statusAktif,
          'updated_at': DateTime.now().toIso8601String(),
        }).eq('id', id);
      } catch (e) {
        debugPrint('Toggle status error: $e');
      }
    }
  }
}

