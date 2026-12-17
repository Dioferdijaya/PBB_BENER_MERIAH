import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Snapshot cache offline e-SPPT khusus Wajib Pajak (User).
/// Dibatasi ketat hanya menyimpan data objek pajak & tagihan yang diperlukan
/// untuk pratinjau, cetak, dan unduh PDF e-SPPT saat offline.
class EspptOfflineCacheSnapshot {
  final String userId;
  final String userName;
  final DateTime updatedAt;
  final List<Map<String, dynamic>> properties;

  const EspptOfflineCacheSnapshot({
    required this.userId,
    required this.userName,
    required this.updatedAt,
    required this.properties,
  });

  int get count => properties.length;

  Map<String, dynamic> toJson() => {
        'user_id': userId,
        'user_name': userName,
        'updated_at': updatedAt.toIso8601String(),
        'properties': properties,
      };

  static EspptOfflineCacheSnapshot? fromJson(Map<String, dynamic> map) {
    try {
      final rawProps = map['properties'] as List<dynamic>? ?? const [];
      final props = rawProps
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
      final updatedAt = DateTime.tryParse(map['updated_at']?.toString() ?? '') ??
          DateTime.now();
      return EspptOfflineCacheSnapshot(
        userId: map['user_id']?.toString() ?? '',
        userName: map['user_name']?.toString() ?? 'Wajib Pajak',
        updatedAt: updatedAt,
        properties: props,
      );
    } catch (e) {
      debugPrint('Gagal parsing cache e-SPPT offline: $e');
      return null;
    }
  }
}

/// Service offline cache khusus USER (bukan Admin) dan dibatasi HANYA
/// untuk kebutuhan pratinjau, cetak, dan unduh PDF e-SPPT.
class EspptOfflineCacheService {
  EspptOfflineCacheService._();
  static final EspptOfflineCacheService instance = EspptOfflineCacheService._();

  static const String _storageKey = 'user_esppt_offline_cache_v1';
  static const int _maxCachedProperties = 25;

  /// Pastikan role Admin/Petugas tidak pernah menyimpan cache ini.
  static bool isAdminRole(String? role) {
    if (role == null) return false;
    final r = role.trim().toLowerCase();
    return r == 'admin' || r == 'superadmin' || r == 'petugas';
  }

  /// Hanya simpan field yang dibutuhkan oleh `EspptPdfService` & `PratinjauSpptScreen`.
  Map<String, dynamic> _sanitizePropertyForEsppt(Map<String, dynamic> raw) {
    Map<String, dynamic>? sanitizeMap(dynamic value) {
      if (value is Map) {
        return Map<String, dynamic>.from(value);
      }
      return null;
    }

    List<Map<String, dynamic>> sanitizeTagihan(dynamic value) {
      if (value is! List) return [];
      return value.whereType<Map>().map((t) {
        return <String, dynamic>{
          'id': t['id'],
          'tahun_pajak': t['tahun_pajak'],
          'pokok_pajak': t['pokok_pajak'],
          'denda': t['denda'],
          'total_tagihan': t['total_tagihan'],
          'status': t['status'],
          'jatuh_tempo': t['jatuh_tempo'],
        };
      }).toList();
    }

    final wpRaw = sanitizeMap(raw['wajib_pajak']);
    final kecRaw = sanitizeMap(raw['kecamatan']);
    final desaRaw = sanitizeMap(raw['desa']);
    final ktRaw = sanitizeMap(raw['kelas_tanah']);
    final kbRaw = sanitizeMap(raw['kelas_bangunan']);

    return <String, dynamic>{
      'id': raw['id'],
      'nop': raw['nop'],
      'alamat_objek': raw['alamat_objek'],
      'rt': raw['rt'],
      'rw': raw['rw'],
      'luas_tanah': raw['luas_tanah'],
      'luas_bangunan': raw['luas_bangunan'],
      'njop_tanah_per_m2': raw['njop_tanah_per_m2'],
      'njop_bangunan_per_m2': raw['njop_bangunan_per_m2'],
      'njop_tanah': raw['njop_tanah'],
      'njop_bangunan': raw['njop_bangunan'],
      'jenis_bangunan': raw['jenis_bangunan'],
      'status': raw['status'],
      if (wpRaw != null)
        'wajib_pajak': {
          'nama_lengkap': wpRaw['nama_lengkap'],
          'nik': wpRaw['nik'],
          'no_hp': wpRaw['no_hp'],
          'alamat_lengkap': wpRaw['alamat_lengkap'],
        },
      if (kecRaw != null)
        'kecamatan': {
          'nama': kecRaw['nama'],
          'kode': kecRaw['kode'],
        },
      if (desaRaw != null)
        'desa': {
          'nama': desaRaw['nama'],
          'kode': desaRaw['kode'],
        },
      if (ktRaw != null)
        'kelas_tanah': {
          'kode': ktRaw['kode'],
          'njop_per_m2': ktRaw['njop_per_m2'],
        },
      if (kbRaw != null)
        'kelas_bangunan': {
          'kode': kbRaw['kode'],
          'njop_per_m2': kbRaw['njop_per_m2'],
        },
      'tagihan_pajak': sanitizeTagihan(raw['tagihan_pajak']),
    };
  }

  /// Simpan daftar objek pajak milik user untuk kebutuhan cetak e-SPPT offline.
  Future<EspptOfflineCacheSnapshot?> saveUserEspptCache({
    required String userId,
    String? userName,
    String? userRole,
    required List<Map<String, dynamic>> properties,
  }) async {
    if (isAdminRole(userRole) || userId.trim().isEmpty) {
      return null;
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      final existing = await loadCache(expectedUserId: userId);

      // Gabungkan objek baru dengan objek yang sebelumnya pernah dicari user ini
      final Map<String, Map<String, dynamic>> mergedByNop = {};
      for (final p in properties) {
        final clean = _sanitizePropertyForEsppt(p);
        final key = _normalizeNop(clean['nop']?.toString() ?? '');
        if (key.isNotEmpty) {
          mergedByNop[key] = clean;
        }
      }

      if (existing != null) {
        for (final oldProp in existing.properties) {
          final key = _normalizeNop(oldProp['nop']?.toString() ?? '');
          if (key.isNotEmpty && !mergedByNop.containsKey(key)) {
            mergedByNop[key] = oldProp;
          }
        }
      }

      final limited = mergedByNop.values.take(_maxCachedProperties).toList();
      if (limited.isEmpty) return existing;

      final snapshot = EspptOfflineCacheSnapshot(
        userId: userId,
        userName: (userName != null && userName.trim().isNotEmpty)
            ? userName.trim()
            : (existing?.userName ?? 'Wajib Pajak'),
        updatedAt: DateTime.now(),
        properties: limited,
      );

      await prefs.setString(_storageKey, jsonEncode(snapshot.toJson()));
      return snapshot;
    } catch (e) {
      debugPrint('Error saving e-SPPT offline cache: $e');
      return null;
    }
  }

  /// Tambahkan / perbarui 1 objek pajak (misalnya dari hasil pencarian NOP online)
  /// ke dalam cache offline e-SPPT user.
  Future<EspptOfflineCacheSnapshot?> upsertPropertyToCache({
    required String userId,
    String? userName,
    String? userRole,
    required Map<String, dynamic> property,
  }) async {
    if (isAdminRole(userRole) || userId.trim().isEmpty) {
      return null;
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      final existing = await loadCache(expectedUserId: userId);
      final sanitized = _sanitizePropertyForEsppt(property);
      final targetKey = _normalizeNop(sanitized['nop']?.toString() ?? '');
      if (targetKey.isEmpty) return existing;

      final List<Map<String, dynamic>> updatedList = [sanitized];
      if (existing != null) {
        for (final item in existing.properties) {
          final k = _normalizeNop(item['nop']?.toString() ?? '');
          if (k.isNotEmpty && k != targetKey) {
            updatedList.add(item);
          }
        }
      }

      final snapshot = EspptOfflineCacheSnapshot(
        userId: userId,
        userName: (userName != null && userName.trim().isNotEmpty)
            ? userName.trim()
            : (existing?.userName ?? 'Wajib Pajak'),
        updatedAt: DateTime.now(),
        properties: updatedList.take(_maxCachedProperties).toList(),
      );

      await prefs.setString(_storageKey, jsonEncode(snapshot.toJson()));
      return snapshot;
    } catch (e) {
      debugPrint('Error upserting e-SPPT offline cache: $e');
      return null;
    }
  }

  /// Muat snapshot cache offline e-SPPT user.
  /// Jika [expectedUserId] diisi dan tidak cocok, kembalikan null agar data
  /// antar user yang sedang login online tidak bercampur.
  Future<EspptOfflineCacheSnapshot?> loadCache({String? expectedUserId}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);
      if (raw == null || raw.isEmpty) return null;

      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;

      final snapshot = EspptOfflineCacheSnapshot.fromJson(decoded);
      if (snapshot == null || snapshot.properties.isEmpty) return null;

      if (expectedUserId != null &&
          expectedUserId.trim().isNotEmpty &&
          snapshot.userId.isNotEmpty &&
          snapshot.userId != expectedUserId) {
        return null;
      }

      return snapshot;
    } catch (e) {
      debugPrint('Error loading e-SPPT offline cache: $e');
      return null;
    }
  }

  /// Cek cepat apakah perangkat memiliki cache e-SPPT user yang siap dicetak offline.
  Future<bool> hasCache() async {
    final snapshot = await loadCache();
    return snapshot != null && snapshot.properties.isNotEmpty;
  }

  /// Hapus seluruh cache offline e-SPPT dari perangkat.
  Future<void> clearCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_storageKey);
    } catch (e) {
      debugPrint('Error clearing e-SPPT offline cache: $e');
    }
  }

  /// Cari NOP pada data cache lokal (saat offline).
  Map<String, dynamic>? findCachedByNop(
    EspptOfflineCacheSnapshot snapshot,
    String rawInput,
  ) {
    final cleanTarget = _normalizeNop(rawInput);
    if (cleanTarget.isEmpty) return null;
    for (final prop in snapshot.properties) {
      final propNop = _normalizeNop(prop['nop']?.toString() ?? '');
      if (propNop == cleanTarget) {
        return prop;
      }
    }
    return null;
  }

  String _normalizeNop(String nop) => nop.replaceAll(RegExp(r'[^0-9]'), '');
}
