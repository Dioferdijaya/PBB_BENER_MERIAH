import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Konfigurasi & Layanan Midtrans Payment Gateway (Mode Sandbox).
class MidtransService {
  MidtransService._();
  static final MidtransService instance = MidtransService._();

  final _supabase = Supabase.instance.client;

  static const bool isSandbox = true;
  static const String snapSandboxBaseUrl =
      'https://app.sandbox.midtrans.com/snap/v2/vtweb';
  static const String sandboxSimulatorUrl =
      'https://simulator.sandbox.midtrans.com/';

  /// Memastikan record tagihan_pajak untuk (objek_pajak_id, tahun_pajak) tersedia di DB
  Future<String?> _ensureTagihanId({
    required Map<String, dynamic>? objekPajak,
    required Map<String, dynamic>? tagihan,
    required double pokokPajak,
    required double denda,
    required int tahunPajak,
  }) async {
    final directId = tagihan?['id']?.toString();
    if (directId != null && directId.isNotEmpty) {
      return directId;
    }

    final objekId = objekPajak?['id']?.toString();
    if (objekId == null || objekId.isEmpty) return null;

    try {
      final existing = await _supabase
          .from('tagihan_pajak')
          .select('id')
          .eq('objek_pajak_id', objekId)
          .eq('tahun_pajak', tahunPajak)
          .maybeSingle();

      if (existing != null && existing['id'] != null) {
        return existing['id'].toString();
      }

      // Jika objek pajak aktif belum memiliki row tagihan tahun ini, buat otomatis agar bisa disinkronkan lunas
      final inserted = await _supabase
          .from('tagihan_pajak')
          .insert({
            'objek_pajak_id': objekId,
            'tahun_pajak': tahunPajak,
            'pokok_pajak': pokokPajak,
            'denda': denda,
            'jatuh_tempo': '$tahunPajak-08-31',
            'status': 'belum_bayar',
          })
          .select('id')
          .maybeSingle();

      return inserted?['id']?.toString();
    } catch (e) {
      debugPrint('MidtransService _ensureTagihanId warning: $e');
      return null;
    }
  }

  /// Membuat transaksi real di Midtrans Sandbox via Supabase Edge Function 'midtrans-snap'
  /// Mendukung pembayaran satuan maupun kolektif (Bayar Semua Sekaligus) melalui [bulkItems].
  Future<MidtransSnapResult> createSandboxTransaction({
    required Map<String, dynamic>? objekPajak,
    required Map<String, dynamic>? tagihan,
    List<BulkTagihanItem>? bulkItems,
    required double pokokBayar,
    required double biayaAdmin,
    required String channelCode, // 'snap', 'bank_transfer', 'qris', 'ewallet'
    required String channelLabel,
  }) async {
    final now = DateTime.now();
    final datePart = DateFormat('yyyyMMdd').format(now);
    final randPart = (100000 + Random().nextInt(900000)).toString();
    final orderId = 'PBB-$datePart-$randPart';
    final totalBayar = (pokokBayar + biayaAdmin).roundToDouble();

    String? wajibPajakId;
    String customerName = 'Wajib Pajak Bener Meriah';
    String customerEmail = 'wajibpajak@benermeriah.go.id';
    String customerPhone = '081200000000';

    try {
      final authUser = _supabase.auth.currentUser;
      if (authUser != null) {
        final userData = await _supabase
            .from('users')
            .select('id, nama_lengkap, email, no_hp')
            .or('auth_id.eq.${authUser.id},id.eq.${authUser.id}')
            .maybeSingle();

        if (userData != null) {
          wajibPajakId = userData['id']?.toString();
          customerName = userData['nama_lengkap']?.toString() ?? customerName;
          customerEmail = userData['email']?.toString() ??
              authUser.email ??
              customerEmail;
          customerPhone = userData['no_hp']?.toString() ?? customerPhone;
        }
      }
    } catch (e) {
      debugPrint('MidtransService user lookup warning: $e');
    }

    // Normalisasi daftar item (kolektif atau satuan)
    final List<BulkTagihanItem> effectiveItems = [];
    if (bulkItems != null && bulkItems.isNotEmpty) {
      effectiveItems.addAll(bulkItems);
    } else if (objekPajak != null || tagihan != null) {
      final tPokok = (num.tryParse(tagihan?['pokok_pajak']?.toString() ?? '') ??
              pokokBayar)
          .toDouble();
      final tDenda =
          (num.tryParse(tagihan?['denda']?.toString() ?? '0') ?? 0).toDouble();
      effectiveItems.add(
        BulkTagihanItem(
          objekPajak: objekPajak ?? <String, dynamic>{},
          tagihan: tagihan,
          pokokPajak: tPokok,
          denda: tDenda,
        ),
      );
    }

    if (wajibPajakId == null && effectiveItems.isNotEmpty) {
      wajibPajakId = effectiveItems.first.objekPajak['wajib_pajak_id']?.toString();
    }

    // Pastikan setiap item memiliki tagihan_id valid di database
    final List<String> resolvedTagihanIds = [];
    final List<Map<String, dynamic>> resolvedEntries = [];

    for (final item in effectiveItems) {
      final itemTahun =
          int.tryParse(item.tagihan?['tahun_pajak']?.toString() ?? '') ??
              now.year;
      final resolvedId = await _ensureTagihanId(
        objekPajak: item.objekPajak,
        tagihan: item.tagihan,
        pokokPajak: item.pokokPajak,
        denda: item.denda,
        tahunPajak: itemTahun,
      );
      if (resolvedId != null && resolvedId.isNotEmpty) {
        resolvedTagihanIds.add(resolvedId);
        resolvedEntries.add({
          'tagihan_id': resolvedId,
          'item': item,
        });
      }
    }

    final String? primaryTagihanId =
        resolvedTagihanIds.isNotEmpty ? resolvedTagihanIds.first : null;
    final bool isBulk = resolvedEntries.length > 1 || effectiveItems.length > 1;

    final List<String> enabledPayments;
    final String dbMetode;
    switch (channelCode) {
      case 'bank_aceh':
      case 'bank_transfer':
        enabledPayments = [
          'bca_va',
          'bni_va',
          'bri_va',
          'permata_va',
          'echannel',
        ];
        dbMetode = 'bank_aceh_va';
        break;
      case 'qris':
      default:
        enabledPayments = ['other_qris', 'gopay', 'shopeepay'];
        dbMetode = 'qris';
        break;
    }

    String? snapToken;
    String? redirectUrl;
    String? errorMessage;
    bool usedEdgeFunction = false;

    try {
      final List<Map<String, dynamic>> itemDetails = [];
      if (isBulk) {
        int sumItems = 0;
        for (int i = 0; i < effectiveItems.length; i++) {
          final item = effectiveItems[i];
          final price = item.totalNominal.round();
          sumItems += price;
          final rawName = 'PBB-P2 ${now.year} (${item.nop})';
          itemDetails.add({
            'id': item.nop.isNotEmpty ? item.nop : 'PBB-${i + 1}',
            'price': price,
            'quantity': 1,
            'name': rawName.length > 50 ? rawName.substring(0, 50) : rawName,
          });
        }
        if (biayaAdmin.round() > 0) {
          sumItems += biayaAdmin.round();
          itemDetails.add({
            'id': 'ADMIN-FEE',
            'price': biayaAdmin.round(),
            'quantity': 1,
            'name': 'Biaya Layanan Admin',
          });
        }
        if (sumItems != totalBayar.toInt()) {
          itemDetails
            ..clear()
            ..add({
              'id': 'PBB-BULK-${effectiveItems.length}',
              'price': totalBayar.toInt(),
              'quantity': 1,
              'name': 'PBB-P2 ${now.year} (${effectiveItems.length} Objek Pajak)',
            });
        }
      } else {
        itemDetails.add({
          'id': objekPajak?['nop']?.toString() ?? 'PBB-P2',
          'price': totalBayar.toInt(),
          'quantity': 1,
          'name': 'PBB-P2 ${now.year} (${objekPajak?['nop'] ?? 'Bener Meriah'})',
        });
      }

      final requestBody = {
        'order_id': orderId,
        'gross_amount': totalBayar.toInt(),
        'enabled_payments': enabledPayments,
        'customer_details': {
          'first_name': customerName,
          'email': customerEmail,
          'phone': customerPhone,
        },
        'item_details': itemDetails,
      };

      dynamic fnRes;
      try {
        fnRes = await _supabase.functions.invoke('smooth-function', body: requestBody);
      } on FunctionException catch (fe) {
        if (fe.status == 404) {
          fnRes = await _supabase.functions.invoke('midtrans-snap', body: requestBody);
        } else {
          rethrow;
        }
      }

      if (fnRes.data is Map) {
        if (fnRes.data['redirect_url'] != null) {
          snapToken = fnRes.data['token']?.toString();
          redirectUrl = fnRes.data['redirect_url']?.toString();
          usedEdgeFunction = true;
        } else if (fnRes.data['error'] != null) {
          errorMessage = fnRes.data['error'].toString();
        }
      }
    } on FunctionException catch (e) {
      errorMessage =
          'Gagal memanggil Edge Function "midtrans-snap" (HTTP ${e.status}): ${e.details ?? e.reasonPhrase ?? e.toString()}';
      debugPrint('Midtrans Edge Function error (${e.status}): ${e.details}');
    } catch (e) {
      errorMessage =
          'Edge Function "midtrans-snap" belum dideploy atau MIDTRANS_SERVER_KEY belum diatur di Supabase. ($e)';
      debugPrint('Midtrans Edge Function error: $e');
    }

    final baseGatewayPayload = {
      'environment': 'sandbox',
      'provider': 'midtrans',
      'order_id': orderId,
      'batch_order_id': orderId,
      'is_bulk': isBulk,
      'bulk_count': resolvedEntries.length,
      'bulk_tagihan_ids': resolvedTagihanIds,
      'channel': channelCode,
      'channel_label': channelLabel,
      'gross_amount': totalBayar.toInt(),
      'snap_token': snapToken,
      'redirect_url': redirectUrl,
      'edge_function_connected': usedEdgeFunction,
      'transaction_status': 'pending',
      'created_at': now.toIso8601String(),
    };

    if (wajibPajakId != null && resolvedEntries.isNotEmpty) {
      for (int i = 0; i < resolvedEntries.length; i++) {
        final entry = resolvedEntries[i];
        final String tId = entry['tagihan_id'] as String;
        final BulkTagihanItem item = entry['item'] as BulkTagihanItem;
        final String itemOrderId =
            resolvedEntries.length == 1 ? orderId : '$orderId-${i + 1}';
        final double itemNominal =
            resolvedEntries.length == 1 ? pokokBayar : item.totalNominal;
        final double itemAdmin = i == 0 ? biayaAdmin : 0;

        final itemPayload = Map<String, dynamic>.from(baseGatewayPayload)
          ..addAll({
            'item_order_id': itemOrderId,
            'bulk_index': i + 1,
            'nop': item.nop,
          });

        try {
          await _supabase.from('transaksi_pembayaran').insert({
            'tagihan_id': tId,
            'wajib_pajak_id': wajibPajakId,
            'nomor_transaksi': itemOrderId,
            'metode_pembayaran': dbMetode,
            'jumlah_dibayar': itemNominal,
            'biaya_admin': itemAdmin,
            'status': 'pending',
            'payment_gateway_response': itemPayload,
          });
        } catch (e) {
          debugPrint('Insert pending transaksi warning ($itemOrderId): $e');
        }
      }
    }

    return MidtransSnapResult(
      orderId: orderId,
      tagihanId: primaryTagihanId,
      tagihanIds: resolvedTagihanIds,
      bulkItems: effectiveItems,
      wajibPajakId: wajibPajakId,
      grossAmount: totalBayar,
      channelCode: channelCode,
      channelLabel: channelLabel,
      snapToken: snapToken,
      redirectUrl: redirectUrl,
      isEdgeFunctionConnected: usedEdgeFunction,
      errorMessage: errorMessage,
    );
  }

  /// Cek status langsung ke Midtrans Sandbox API (via Edge Function) & database Supabase
  Future<String> checkTransactionStatus(String orderId) async {
    try {
      final fnRes = await _supabase.functions.invoke(
        'midtrans-status',
        body: {'order_id': orderId},
      );
      if (fnRes.data is Map && fnRes.data['status'] != null) {
        return fnRes.data['status'].toString();
      }
    } catch (e) {
      debugPrint('Edge Function midtrans-status fallback to DB: $e');
    }

    try {
      final rows = await _supabase
          .from('transaksi_pembayaran')
          .select('status')
          .or('nomor_transaksi.eq.$orderId,nomor_transaksi.like.$orderId-%');

      final list = List<Map<String, dynamic>>.from(rows);
      if (list.isEmpty) return 'pending';

      final statuses =
          list.map((r) => (r['status'] ?? 'pending').toString()).toList();
      if (statuses.every((s) => s == 'berhasil' || s == 'lunas')) {
        return 'berhasil';
      }
      if (statuses.any((s) => s == 'menunggu_verifikasi')) {
        return 'menunggu_verifikasi';
      }
      return statuses.first;
    } catch (e) {
      debugPrint('Error checking Midtrans tx status: $e');
      return 'pending';
    }
  }

  /// Melakukan pelunasan transaksi sandbox secara in-app ke Supabase database
  /// Mendukung pelunasan satuan maupun kolektif (Bayar Semua Sekaligus).
  Future<bool> settleSandboxPayment({
    required String orderId,
    required String? tagihanId,
    List<String>? tagihanIds,
    List<BulkTagihanItem>? bulkItems,
    required String channelCode, // 'qris' or 'bank_aceh'
    required double grossAmount,
    required double biayaAdmin,
    required Map<String, dynamic>? objekPajak,
  }) async {
    final now = DateTime.now();
    try {
      final String dbMetode = (channelCode == 'bank_aceh' || channelCode == 'bank_transfer')
          ? 'bank_aceh_va'
          : 'qris';

      // 1. Cari semua transaksi yang terkait (baik satuan maupun kolektif orderId-1, orderId-2, ...)
      final existingRowsRaw = await _supabase
          .from('transaksi_pembayaran')
          .select('id, tagihan_id, nomor_transaksi')
          .or('nomor_transaksi.eq.$orderId,nomor_transaksi.like.$orderId-%');
      final existingRows = List<Map<String, dynamic>>.from(existingRowsRaw);

      final Set<String> allTagihanIds = {};
      if (tagihanId != null && tagihanId.isNotEmpty) {
        allTagihanIds.add(tagihanId);
      }
      if (tagihanIds != null) {
        for (final id in tagihanIds) {
          if (id.isNotEmpty) allTagihanIds.add(id);
        }
      }

      if (existingRows.isNotEmpty) {
        for (final row in existingRows) {
          final tid = row['tagihan_id']?.toString();
          if (tid != null && tid.isNotEmpty) {
            allTagihanIds.add(tid);
          }
        }

        await _supabase
            .from('transaksi_pembayaran')
            .update({
              'status': 'berhasil',
              'tanggal_pembayaran': now.toIso8601String(),
              'metode_pembayaran': dbMetode,
            })
            .or('nomor_transaksi.eq.$orderId,nomor_transaksi.like.$orderId-%');
      } else {
        // Cari Wajib Pajak ID
        String? wpId;
        final authUser = _supabase.auth.currentUser;
        if (authUser != null) {
          final userData = await _supabase
              .from('users')
              .select('id')
              .or('auth_id.eq.${authUser.id},id.eq.${authUser.id}')
              .maybeSingle();
          wpId = userData?['id']?.toString();
        }
        if (wpId == null && objekPajak != null) {
          wpId = objekPajak['wajib_pajak_id']?.toString();
        }
        if (wpId == null && bulkItems != null && bulkItems.isNotEmpty) {
          wpId = bulkItems.first.objekPajak['wajib_pajak_id']?.toString();
        }

        if (bulkItems != null && bulkItems.isNotEmpty) {
          for (int i = 0; i < bulkItems.length; i++) {
            final item = bulkItems[i];
            final itemTahun =
                int.tryParse(item.tagihan?['tahun_pajak']?.toString() ?? '') ??
                    now.year;
            final resolvedId = await _ensureTagihanId(
              objekPajak: item.objekPajak,
              tagihan: item.tagihan,
              pokokPajak: item.pokokPajak,
              denda: item.denda,
              tahunPajak: itemTahun,
            );
            if (resolvedId != null && resolvedId.isNotEmpty) {
              allTagihanIds.add(resolvedId);
              if (wpId != null) {
                final itemOrderId =
                    bulkItems.length == 1 ? orderId : '$orderId-${i + 1}';
                final itemAdmin = i == 0 ? biayaAdmin : 0.0;
                await _supabase.from('transaksi_pembayaran').insert({
                  'tagihan_id': resolvedId,
                  'wajib_pajak_id': wpId,
                  'nomor_transaksi': itemOrderId,
                  'metode_pembayaran': dbMetode,
                  'jumlah_dibayar': item.totalNominal,
                  'biaya_admin': itemAdmin,
                  'status': 'berhasil',
                  'tanggal_pembayaran': now.toIso8601String(),
                  'payment_gateway_response': {
                    'environment': 'sandbox',
                    'provider': 'midtrans',
                    'order_id': orderId,
                    'batch_order_id': orderId,
                    'is_bulk': bulkItems.length > 1,
                    'bulk_count': bulkItems.length,
                    'bulk_index': i + 1,
                    'nop': item.nop,
                  },
                });
              }
            }
          }
        } else {
          String? resolvedTagihanId = tagihanId;
          if ((resolvedTagihanId == null || resolvedTagihanId.isEmpty) &&
              objekPajak != null &&
              objekPajak['id'] != null) {
            resolvedTagihanId = await _ensureTagihanId(
              objekPajak: objekPajak,
              tagihan: null,
              pokokPajak: (grossAmount - biayaAdmin),
              denda: 0,
              tahunPajak: now.year,
            );
          }

          if (resolvedTagihanId != null && resolvedTagihanId.isNotEmpty) {
            allTagihanIds.add(resolvedTagihanId);
            if (wpId != null) {
              await _supabase.from('transaksi_pembayaran').insert({
                'tagihan_id': resolvedTagihanId,
                'wajib_pajak_id': wpId,
                'nomor_transaksi': orderId,
                'metode_pembayaran': dbMetode,
                'jumlah_dibayar': (grossAmount - biayaAdmin),
                'biaya_admin': biayaAdmin,
                'status': 'berhasil',
                'tanggal_pembayaran': now.toIso8601String(),
              });
            }
          }
        }
      }

      // Pastikan semua item bulk yang belum tercantum di allTagihanIds juga tersinkron
      if (bulkItems != null && bulkItems.isNotEmpty) {
        for (final item in bulkItems) {
          final itemTahun =
              int.tryParse(item.tagihan?['tahun_pajak']?.toString() ?? '') ??
                  now.year;
          final ensuredId = await _ensureTagihanId(
            objekPajak: item.objekPajak,
            tagihan: item.tagihan,
            pokokPajak: item.pokokPajak,
            denda: item.denda,
            tahunPajak: itemTahun,
          );
          if (ensuredId != null && ensuredId.isNotEmpty) {
            allTagihanIds.add(ensuredId);
          }
        }
      }

      // 2. Update status semua tagihan_pajak menjadi 'lunas'
      if (allTagihanIds.isNotEmpty) {
        await _supabase
            .from('tagihan_pajak')
            .update({'status': 'lunas'})
            .inFilter('id', allTagihanIds.toList());
        return true;
      } else if (objekPajak != null && objekPajak['id'] != null) {
        await _supabase
            .from('tagihan_pajak')
            .update({'status': 'lunas'})
            .eq('objek_pajak_id', objekPajak['id'])
            .eq('tahun_pajak', now.year);
        return true;
      }

      debugPrint('settleSandboxPayment: Tidak ada tagihan_id yang ditemukan untuk dilunasi.');
      return false;
    } catch (e) {
      debugPrint('Error settleSandboxPayment: $e');
      return false;
    }
  }

  /// Mengirim bukti transfer manual Bank Aceh untuk diverifikasi petugas BPKPAD
  /// Mendukung pembayaran satuan maupun kolektif (Bayar Semua Sekaligus).
  Future<bool> submitBankAcehTransferProof({
    required String orderId,
    required String? tagihanId,
    List<String>? tagihanIds,
    List<BulkTagihanItem>? bulkItems,
    required double grossAmount,
    required double biayaAdmin,
    required Map<String, dynamic>? objekPajak,
    required String base64Proof,
    required String fileName,
  }) async {
    final now = DateTime.now();
    try {
      final existingRowsRaw = await _supabase
          .from('transaksi_pembayaran')
          .select('id, tagihan_id, nomor_transaksi, payment_gateway_response')
          .or('nomor_transaksi.eq.$orderId,nomor_transaksi.like.$orderId-%');
      final existingRows = List<Map<String, dynamic>>.from(existingRowsRaw);

      if (existingRows.isNotEmpty) {
        for (final row in existingRows) {
          Map<String, dynamic> responsePayload = {};
          if (row['payment_gateway_response'] is Map) {
            responsePayload =
                Map<String, dynamic>.from(row['payment_gateway_response']);
          }
          responsePayload.addAll({
            'batch_order_id': orderId,
            'bukti_transfer_base64': base64Proof,
            'bukti_transfer_nama': fileName,
            'waktu_upload': now.toIso8601String(),
            'status_verifikasi': 'menunggu_verifikasi',
          });

          await _supabase.from('transaksi_pembayaran').update({
            'status': 'menunggu_verifikasi',
            'metode_pembayaran': 'bank_aceh_va',
            'payment_gateway_response': responsePayload,
          }).eq('id', row['id']);
        }
        return true;
      }

      String? wpId;
      final authUser = _supabase.auth.currentUser;
      if (authUser != null) {
        final userData = await _supabase
            .from('users')
            .select('id')
            .or('auth_id.eq.${authUser.id},id.eq.${authUser.id}')
            .maybeSingle();
        wpId = userData?['id']?.toString();
      }
      if (wpId == null && objekPajak != null) {
        wpId = objekPajak['wajib_pajak_id']?.toString();
      }
      if (wpId == null && bulkItems != null && bulkItems.isNotEmpty) {
        wpId = bulkItems.first.objekPajak['wajib_pajak_id']?.toString();
      }

      if (wpId == null) return false;

      int insertedCount = 0;

      if (bulkItems != null && bulkItems.isNotEmpty) {
        final List<String> resolvedIds = [];
        for (int i = 0; i < bulkItems.length; i++) {
          final item = bulkItems[i];
          final itemTahun =
              int.tryParse(item.tagihan?['tahun_pajak']?.toString() ?? '') ??
                  now.year;
          final resolvedId = await _ensureTagihanId(
            objekPajak: item.objekPajak,
            tagihan: item.tagihan,
            pokokPajak: item.pokokPajak,
            denda: item.denda,
            tahunPajak: itemTahun,
          );
          if (resolvedId != null && resolvedId.isNotEmpty) {
            resolvedIds.add(resolvedId);
            final itemOrderId =
                bulkItems.length == 1 ? orderId : '$orderId-${i + 1}';
            final itemAdmin = i == 0 ? biayaAdmin : 0.0;
            await _supabase.from('transaksi_pembayaran').insert({
              'tagihan_id': resolvedId,
              'wajib_pajak_id': wpId,
              'nomor_transaksi': itemOrderId,
              'metode_pembayaran': 'bank_aceh_va',
              'jumlah_dibayar': item.totalNominal,
              'biaya_admin': itemAdmin,
              'status': 'menunggu_verifikasi',
              'tanggal_pembayaran': now.toIso8601String(),
              'payment_gateway_response': {
                'batch_order_id': orderId,
                'is_bulk': bulkItems.length > 1,
                'bulk_count': bulkItems.length,
                'bulk_index': i + 1,
                'nop': item.nop,
                'bukti_transfer_base64': base64Proof,
                'bukti_transfer_nama': fileName,
                'waktu_upload': now.toIso8601String(),
                'status_verifikasi': 'menunggu_verifikasi',
              },
            });
            insertedCount++;
          }
        }
        return insertedCount > 0;
      }

      String? resolvedTagihanId = tagihanId;
      if ((resolvedTagihanId == null || resolvedTagihanId.isEmpty) &&
          objekPajak != null &&
          objekPajak['id'] != null) {
        resolvedTagihanId = await _ensureTagihanId(
          objekPajak: objekPajak,
          tagihan: null,
          pokokPajak: (grossAmount - biayaAdmin),
          denda: 0,
          tahunPajak: now.year,
        );
      }

      if (resolvedTagihanId != null && resolvedTagihanId.isNotEmpty) {
        await _supabase.from('transaksi_pembayaran').insert({
          'tagihan_id': resolvedTagihanId,
          'wajib_pajak_id': wpId,
          'nomor_transaksi': orderId,
          'metode_pembayaran': 'bank_aceh_va',
          'jumlah_dibayar': (grossAmount - biayaAdmin),
          'biaya_admin': biayaAdmin,
          'status': 'menunggu_verifikasi',
          'tanggal_pembayaran': now.toIso8601String(),
          'payment_gateway_response': {
            'batch_order_id': orderId,
            'bukti_transfer_base64': base64Proof,
            'bukti_transfer_nama': fileName,
            'waktu_upload': now.toIso8601String(),
            'status_verifikasi': 'menunggu_verifikasi',
          },
        });
        return true;
      }

      return false;
    } catch (e) {
      debugPrint('Error submitBankAcehTransferProof: $e');
      return false;
    }
  }

  /// Verifikasi atau tolak bukti pembayaran oleh Admin BPKPAD
  /// Jika transaksi merupakan bagian dari pembayaran kolektif (batch), seluruh item dalam batch ikut disahkan/ditolak.
  Future<bool> adminVerifyTransaction({
    required String orderId,
    required String? tagihanId,
    required bool approve,
    String? catatanPetugas,
  }) async {
    final now = DateTime.now();
    try {
      final tx = await _supabase
          .from('transaksi_pembayaran')
          .select('id, tagihan_id, nomor_transaksi, payment_gateway_response')
          .eq('nomor_transaksi', orderId)
          .maybeSingle();

      final Map<String, dynamic> txResp =
          tx != null && tx['payment_gateway_response'] is Map
              ? Map<String, dynamic>.from(tx['payment_gateway_response'])
              : <String, dynamic>{};

      final bool isBulk = txResp['is_bulk'] == true;
      final String? batchOrderId = txResp['batch_order_id']?.toString();

      List<Map<String, dynamic>> targetRows = [];
      if (isBulk && batchOrderId != null && batchOrderId.isNotEmpty) {
        final batchRows = await _supabase
            .from('transaksi_pembayaran')
            .select('id, tagihan_id, nomor_transaksi, payment_gateway_response')
            .or('nomor_transaksi.eq.$batchOrderId,nomor_transaksi.like.$batchOrderId-%');
        targetRows = List<Map<String, dynamic>>.from(batchRows);
      } else if (tx != null) {
        targetRows = [Map<String, dynamic>.from(tx)];
      }

      final Set<String> tagihanIdsToLunas = {};
      if (tagihanId != null && tagihanId.isNotEmpty) {
        tagihanIdsToLunas.add(tagihanId);
      }

      for (final row in targetRows) {
        final rowTagihanId = row['tagihan_id']?.toString();
        if (rowTagihanId != null && rowTagihanId.isNotEmpty) {
          tagihanIdsToLunas.add(rowTagihanId);
        }

        Map<String, dynamic> responsePayload = {};
        if (row['payment_gateway_response'] is Map) {
          responsePayload =
              Map<String, dynamic>.from(row['payment_gateway_response']);
        }
        responsePayload.addAll({
          'status_verifikasi': approve ? 'disetujui' : 'ditolak',
          'waktu_verifikasi': now.toIso8601String(),
          ...?catatanPetugas != null ? {'catatan_petugas': catatanPetugas} : null,
        });

        await _supabase.from('transaksi_pembayaran').update({
          'status': approve ? 'berhasil' : 'gagal',
          'tanggal_pembayaran': now.toIso8601String(),
          'payment_gateway_response': responsePayload,
        }).eq('id', row['id']);
      }

      if (targetRows.isEmpty) {
        // Fallback jika row tidak ditemukan dengan eq(nomor_transaksi)
        await _supabase.from('transaksi_pembayaran').update({
          'status': approve ? 'berhasil' : 'gagal',
          'tanggal_pembayaran': now.toIso8601String(),
        }).eq('nomor_transaksi', orderId);
      }

      // 2. Jika disetujui, update semua tagihan_pajak terkait menjadi lunas
      if (approve && tagihanIdsToLunas.isNotEmpty) {
        await _supabase
            .from('tagihan_pajak')
            .update({'status': 'lunas'})
            .inFilter('id', tagihanIdsToLunas.toList());
      }

      return true;
    } catch (e) {
      debugPrint('Error adminVerifyTransaction: $e');
      return false;
    }
  }
}

/// Item tagihan untuk pembayaran kolektif (Bayar Semua Sekaligus)
class BulkTagihanItem {
  final Map<String, dynamic> objekPajak;
  final Map<String, dynamic>? tagihan;
  final double pokokPajak;
  final double denda;

  const BulkTagihanItem({
    required this.objekPajak,
    this.tagihan,
    required this.pokokPajak,
    this.denda = 0,
  });

  double get totalNominal => pokokPajak + denda;
  String? get tagihanId => tagihan?['id']?.toString();
  String? get objekPajakId => objekPajak['id']?.toString();
  String get nop => objekPajak['nop']?.toString() ?? '-';
  String get alamat => objekPajak['alamat_objek']?.toString() ?? '-';
}

class MidtransSnapResult {
  final String orderId;
  final String? tagihanId;
  final List<String> tagihanIds;
  final List<BulkTagihanItem> bulkItems;
  final String? wajibPajakId;
  final double grossAmount;
  final String channelCode;
  final String channelLabel;
  final String? snapToken;
  final String? redirectUrl;
  final bool isEdgeFunctionConnected;
  final String? errorMessage;

  bool get isBulk => bulkItems.length > 1 || tagihanIds.length > 1;

  const MidtransSnapResult({
    required this.orderId,
    this.tagihanId,
    this.tagihanIds = const [],
    this.bulkItems = const [],
    this.wajibPajakId,
    required this.grossAmount,
    required this.channelCode,
    required this.channelLabel,
    this.snapToken,
    this.redirectUrl,
    required this.isEdgeFunctionConnected,
    this.errorMessage,
  });
}
