import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:intl/intl.dart';
import 'package:pbb_mobile/services/pbb_tax_rules.dart';

class EspptPdfService {
  static String formatNop(String? nop) {
    if (nop == null || nop.isEmpty) return '-';
    final clean = nop.replaceAll(RegExp(r'[^0-9]'), '');
    if (clean.length != 18) return nop;
    return '${clean.substring(0, 2)}.${clean.substring(2, 4)}.${clean.substring(4, 7)}.'
        '${clean.substring(7, 10)}.${clean.substring(10, 13)}-${clean.substring(13, 17)}.${clean.substring(17)}';
  }

  static String _formatDate(dynamic dateStr) {
    if (dateStr == null) return '-';
    try {
      final dt = DateTime.parse(dateStr.toString()).toLocal();
      return DateFormat('dd/MM/yyyy', 'id_ID').format(dt);
    } catch (_) {
      return dateStr.toString();
    }
  }

  static String _formatMetode(String? raw) {
    if (raw == null || raw.isEmpty) return '-';
    switch (raw.toLowerCase()) {
      case 'loket_tunai':
      case 'loket':
        return 'Loket Kantor';
      case 'qris':
        return 'QRIS';
      case 'bank_transfer':
      case 'va_bank_aceh':
      case 'va_bsi':
        return 'Transfer/VA';
      case 'ewallet':
      case 'gopay':
      case 'ovo':
      case 'dana':
        return 'E-Wallet';
      default:
        return raw.toUpperCase().replaceAll('_', ' ');
    }
  }

  /// Generate 1 lembar E-SPPT untuk 1 Objek Pajak
  static Future<Uint8List> generateEspptPdf({
    required Map<String, dynamic> objekPajak,
    required String tahunPajak,
    Map<String, dynamic>? tagihan,
  }) async {
    final pdf = pw.Document();
    final currencyFmt =
        NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
    final numFmt = NumberFormat('#,###', 'id_ID');

    pdf.addPage(
      _buildSingleEspptPage(
        objekPajak: objekPajak,
        tahunPajak: tahunPajak,
        tagihan: tagihan,
        currencyFmt: currencyFmt,
        numFmt: numFmt,
      ),
    );

    return pdf.save();
  }

  /// Generate banyak E-SPPT sekaligus di dalam SATU file PDF (Multi-Page)
  /// Setiap item di [tagihanList] merupakan record dari `tagihan_pajak` yang memiliki relasi `objek_pajak`
  static Future<Uint8List> generateBatchEspptPdf({
    required List<Map<String, dynamic>> tagihanList,
    String? filterTitle,
  }) async {
    final pdf = pw.Document();
    final currencyFmt =
        NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
    final numFmt = NumberFormat('#,###', 'id_ID');

    for (int i = 0; i < tagihanList.length; i++) {
      final tagihan = tagihanList[i];
      final op = tagihan['objek_pajak'] as Map<String, dynamic>? ?? {};
      final tahunPajak = tagihan['tahun_pajak']?.toString() ?? '2026';

      pdf.addPage(
        _buildSingleEspptPage(
          objekPajak: op,
          tahunPajak: tahunPajak,
          tagihan: tagihan,
          currencyFmt: currencyFmt,
          numFmt: numFmt,
          pageIndex: i + 1,
          totalPages: tagihanList.length,
          batchTitle: filterTitle,
        ),
      );
    }

    return pdf.save();
  }

  /// Generate Laporan Rekapitulasi & Daftar Wajib Pajak (Sudah Bayar & Belum Membayar)
  /// untuk Kecamatan / Desa dalam 1 file PDF A4 Landscape
  static Future<Uint8List> generateLaporanWilayahPdf({
    required List<Map<String, dynamic>> tagihanList,
    required String judulWilayah,
    required String filterStatusLabel,
    required String tahunLabel,
    List<Map<String, dynamic>>? rekapDesaRows,
  }) async {
    final pdf = pw.Document();
    final numFmt = NumberFormat('#,###', 'id_ID');

    double totalPokok = 0;
    double totalDenda = 0;
    double totalTarget = 0;
    double totalLunas = 0;
    double totalBelumLunas = 0;
    int countLunas = 0;
    int countBelumLunas = 0;

    for (final t in tagihanList) {
      final pokok =
          (num.tryParse(t['pokok_pajak']?.toString() ?? '0') ?? 0).toDouble();
      final denda =
          (num.tryParse(t['denda']?.toString() ?? '0') ?? 0).toDouble();
      final total = (num.tryParse(t['total_tagihan']?.toString() ?? '0') ??
              (pokok + denda))
          .toDouble();
      final isLunas =
          (t['status'] ?? '').toString().toLowerCase() == 'lunas';

      totalPokok += pokok;
      totalDenda += denda;
      totalTarget += total;
      if (isLunas) {
        totalLunas += total;
        countLunas++;
      } else {
        totalBelumLunas += total;
        countBelumLunas++;
      }
    }

    final double rasioCapaian =
        totalTarget > 0 ? (totalLunas / totalTarget) * 100.0 : 0.0;

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4.landscape,
        margin: const pw.EdgeInsets.all(28),
        header: (pw.Context context) {
          if (context.pageNumber > 1) {
            return pw.Container(
              margin: const pw.EdgeInsets.only(bottom: 10),
              padding: const pw.EdgeInsets.only(bottom: 6),
              decoration: const pw.BoxDecoration(
                border: pw.Border(
                    bottom:
                        pw.BorderSide(width: 0.5, color: PdfColors.grey400)),
              ),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    'Laporan PBB-P2 BPKPAD Kab. Bener Meriah — $judulWilayah ($tahunLabel)',
                    style: pw.TextStyle(
                        fontSize: 8,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.grey700),
                  ),
                  pw.Text(
                    'Halaman ${context.pageNumber} dari ${context.pagesCount}',
                    style: const pw.TextStyle(
                        fontSize: 8, color: PdfColors.grey700),
                  ),
                ],
              ),
            );
          }
          return pw.SizedBox();
        },
        footer: (pw.Context context) {
          return pw.Container(
            margin: const pw.EdgeInsets.only(top: 8),
            padding: const pw.EdgeInsets.only(top: 6),
            decoration: const pw.BoxDecoration(
              border: pw.Border(
                  top: pw.BorderSide(color: PdfColors.grey300, width: 0.5)),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(
                  'Dokumen Resmi Sistem Informasi PBB-P2 BPKPAD Kabupaten Bener Meriah • Filter: $filterStatusLabel',
                  style: const pw.TextStyle(
                      fontSize: 7, color: PdfColors.grey600),
                ),
                pw.Text(
                  'Dicetak: ${DateFormat('dd/MM/yyyy HH:mm').format(DateTime.now())} WIB • Hal. ${context.pageNumber}/${context.pagesCount}',
                  style: const pw.TextStyle(
                      fontSize: 7, color: PdfColors.grey600),
                ),
              ],
            ),
          );
        },
        build: (pw.Context context) {
          return [
            // ── KOP SURAT LAPORAN ──
            pw.Container(
              padding: const pw.EdgeInsets.only(bottom: 10),
              decoration: const pw.BoxDecoration(
                border: pw.Border(
                    bottom: pw.BorderSide(width: 2, color: PdfColors.black)),
              ),
              child: pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.center,
                children: [
                  pw.Container(
                    width: 44,
                    height: 44,
                    decoration: pw.BoxDecoration(
                      shape: pw.BoxShape.circle,
                      border:
                          pw.Border.all(width: 1.5, color: PdfColors.green800),
                    ),
                    child: pw.Center(
                      child: pw.Text(
                        'PBB',
                        style: pw.TextStyle(
                          fontSize: 12,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColors.green800,
                        ),
                      ),
                    ),
                  ),
                  pw.SizedBox(width: 14),
                  pw.Expanded(
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.center,
                      children: [
                        pw.Text(
                          'PEMERINTAH KABUPATEN BENER MERIAH',
                          style: pw.TextStyle(
                              fontSize: 12, fontWeight: pw.FontWeight.bold),
                        ),
                        pw.Text(
                          'BADAN PENGELOLAAN KEUANGAN, PENDAPATAN DAN ASET DAERAH (BPKPAD)',
                          style: pw.TextStyle(
                              fontSize: 10, fontWeight: pw.FontWeight.bold),
                        ),
                        pw.SizedBox(height: 2),
                        pw.Text(
                          'LAPORAN REKAPITULASI & DAFTAR PEMBAYARAN WAJIB PAJAK PBB-P2',
                          style: pw.TextStyle(
                            fontSize: 11,
                            fontWeight: pw.FontWeight.bold,
                            color: PdfColors.green900,
                          ),
                        ),
                        pw.Text(
                          'CAKUPAN WILAYAH: ${judulWilayah.toUpperCase()} • ${tahunLabel.toUpperCase()} • STATUS: ${filterStatusLabel.toUpperCase()}',
                          style: pw.TextStyle(
                              fontSize: 8.5, fontWeight: pw.FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                  pw.BarcodeWidget(
                    barcode: pw.Barcode.qrCode(),
                    data:
                        'LAPORAN-PAD:BENER_MERIAH:$judulWilayah:$tahunLabel',
                    width: 44,
                    height: 44,
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 10),

            // ── KOTAK RINGKASAN EKSEKUTIF ──
            pw.Row(
              children: [
                pw.Expanded(
                  child: _buildSummaryBox(
                    title: 'TARGET KETETAPAN',
                    value: 'Rp ${numFmt.format(totalTarget.toInt())}',
                    subtitle: '${tagihanList.length} Total SPPT',
                    borderColor: PdfColors.blue700,
                    bgColor: PdfColors.blue50,
                  ),
                ),
                pw.SizedBox(width: 8),
                pw.Expanded(
                  child: _buildSummaryBox(
                    title: 'PAJAK SUDAH LUNAS (BAYAR)',
                    value: 'Rp ${numFmt.format(totalLunas.toInt())}',
                    subtitle: '$countLunas SPPT Sudah Dibayar',
                    borderColor: PdfColors.green700,
                    bgColor: PdfColors.green50,
                  ),
                ),
                pw.SizedBox(width: 8),
                pw.Expanded(
                  child: _buildSummaryBox(
                    title: 'BELUM LUNAS (TUNGGAKAN)',
                    value: 'Rp ${numFmt.format(totalBelumLunas.toInt())}',
                    subtitle: '$countBelumLunas SPPT Belum Dibayar',
                    borderColor: PdfColors.red700,
                    bgColor: PdfColors.red50,
                  ),
                ),
                pw.SizedBox(width: 8),
                pw.Expanded(
                  child: _buildSummaryBox(
                    title: 'PERSENTASE REALISASI PAD',
                    value: '${rasioCapaian.toStringAsFixed(1)}%',
                    subtitle:
                        'Pokok: Rp ${numFmt.format(totalPokok.toInt())} | Denda: Rp ${numFmt.format(totalDenda.toInt())}',
                    borderColor: PdfColors.amber800,
                    bgColor: PdfColors.amber50,
                  ),
                ),
              ],
            ),
            pw.SizedBox(height: 12),

            // ── TABEL REKAPITULASI PER DESA (JIKA ADA) ──
            if (rekapDesaRows != null && rekapDesaRows.isNotEmpty) ...[
              pw.Text(
                'A. RINGKASAN CAPAIAN PENERIMAAN PER DESA / KAMPUNG',
                style: pw.TextStyle(
                    fontSize: 9, fontWeight: pw.FontWeight.bold),
              ),
              pw.SizedBox(height: 4),
              pw.Table(
                border:
                    pw.TableBorder.all(color: PdfColors.grey400, width: 0.5),
                columnWidths: const {
                  0: pw.FixedColumnWidth(26),
                  1: pw.FlexColumnWidth(2.2),
                  2: pw.FlexColumnWidth(1.5),
                  3: pw.FlexColumnWidth(1.0),
                  4: pw.FlexColumnWidth(1.6),
                  5: pw.FlexColumnWidth(1.6),
                  6: pw.FlexColumnWidth(1.6),
                  7: pw.FlexColumnWidth(1.0),
                },
                children: [
                  pw.TableRow(
                    decoration:
                        const pw.BoxDecoration(color: PdfColors.grey200),
                    children: [
                      _pdfTableHeader('NO'),
                      _pdfTableHeader('DESA / KAMPUNG'),
                      _pdfTableHeader('KECAMATAN'),
                      _pdfTableHeader('TOTAL SPPT'),
                      _pdfTableHeader('SUDAH LUNAS (RP)'),
                      _pdfTableHeader('BELUM LUNAS (RP)'),
                      _pdfTableHeader('TARGET TOTAL (RP)'),
                      _pdfTableHeader('CAPAIAN'),
                    ],
                  ),
                  ...rekapDesaRows.asMap().entries.map((entry) {
                    final idx = entry.key + 1;
                    final d = entry.value;
                    final dTarget = (d['totalTarget'] as num? ?? 0).toInt();
                    final dLunas = (d['totalLunas'] as num? ?? 0).toInt();
                    final dBelum = (d['sisaPiutang'] as num? ?? 0).toInt();
                    final cLunas = d['countLunas'] ?? 0;
                    final cBelum = d['countBelumLunas'] ?? 0;
                    final pct = (d['persentase'] as num? ?? 0).toDouble();

                    return pw.TableRow(
                      children: [
                        _pdfTableCell('$idx'),
                        _pdfTableCellLeft(
                            'Kampung ${d['nama']} (${d['kode']})',
                            bold: true),
                        _pdfTableCellLeft('Kec. ${d['kecamatanNama']}'),
                        _pdfTableCell('${d['totalSppt']} SPPT'),
                        _pdfTableCellRight(
                            'Rp ${numFmt.format(dLunas)} ($cLunas SPPT)',
                            color: PdfColors.green900,
                            bold: true),
                        _pdfTableCellRight(
                            'Rp ${numFmt.format(dBelum)} ($cBelum SPPT)',
                            color: dBelum > 0
                                ? PdfColors.red900
                                : PdfColors.grey700),
                        _pdfTableCellRight('Rp ${numFmt.format(dTarget)}'),
                        _pdfTableCell('${pct.toStringAsFixed(1)}%', bold: true),
                      ],
                    );
                  }),
                ],
              ),
              pw.SizedBox(height: 14),
            ],

            // ── TABEL RINCIAN WAJIB PAJAK (SIAPA SAJA YANG SUDAH & BELUM BAYAR) ──
            pw.Text(
              rekapDesaRows != null && rekapDesaRows.isNotEmpty
                  ? 'B. DAFTAR RINCIAN WAJIB PAJAK (SUDAH MEMBAYAR & BELUM MEMBAYAR)'
                  : 'DAFTAR RINCIAN WAJIB PAJAK (SUDAH MEMBAYAR & BELUM MEMBAYAR)',
              style:
                  pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
            ),
            pw.SizedBox(height: 4),
            pw.Table(
              border: pw.TableBorder.all(color: PdfColors.grey400, width: 0.5),
              columnWidths: const {
                0: pw.FixedColumnWidth(24), // No
                1: pw.FlexColumnWidth(1.9), // NOP & Tahun
                2: pw.FlexColumnWidth(2.0), // Nama Wajib Pajak & NIK
                3: pw.FlexColumnWidth(2.2), // Alamat Objek, Desa, Kecamatan
                4: pw.FlexColumnWidth(1.3), // Luas Tanah & Bangunan
                5: pw.FlexColumnWidth(1.5), // Pokok & Denda
                6: pw.FlexColumnWidth(1.4), // Total Tagihan
                7: pw.FlexColumnWidth(1.1), // Status Bayar
                8: pw.FlexColumnWidth(1.8), // Keterangan Bayar / Jatuh Tempo
              },
              children: [
                pw.TableRow(
                  decoration: const pw.BoxDecoration(color: PdfColors.grey200),
                  children: [
                    _pdfTableHeader('NO'),
                    _pdfTableHeader('NOP & THN PAJAK'),
                    _pdfTableHeader('NAMA WAJIB PAJAK & NIK'),
                    _pdfTableHeader('ALAMAT OBJEK & WILAYAH'),
                    _pdfTableHeader('LUAS T/B (M²)'),
                    _pdfTableHeader('POKOK & DENDA'),
                    _pdfTableHeader('TOTAL TAGIHAN'),
                    _pdfTableHeader('STATUS'),
                    _pdfTableHeader('KET. PEMBAYARAN / JATUH TEMPO'),
                  ],
                ),
                ...tagihanList.asMap().entries.map((entry) {
                  final idx = entry.key + 1;
                  final t = entry.value;
                  final op =
                      t['objek_pajak'] as Map<String, dynamic>? ?? {};
                  final wp =
                      op['wajib_pajak'] as Map<String, dynamic>? ?? {};
                  final kec =
                      op['kecamatan'] as Map<String, dynamic>? ?? {};
                  final desa = op['desa'] as Map<String, dynamic>? ?? {};

                  final nop = formatNop(op['nop']?.toString());
                  final tahun = t['tahun_pajak']?.toString() ?? '-';
                  final namaWp =
                      wp['nama_lengkap']?.toString() ?? 'Wajib Pajak';
                  final nikWp = wp['nik']?.toString() ?? '-';
                  final noHp = wp['no_hp']?.toString() ?? '';

                  final alamat = op['alamat_objek']?.toString() ?? '-';
                  final rtRw = (op['rt'] != null &&
                          op['rt'].toString().isNotEmpty)
                      ? 'RT ${op['rt']}/RW ${op['rw'] ?? "-"}'
                      : '';
                  final namaDesa = desa['nama']?.toString() ?? '-';
                  final namaKec = kec['nama']?.toString() ?? '-';

                  final luasT =
                      (num.tryParse(op['luas_tanah']?.toString() ?? '0') ?? 0)
                          .toInt();
                  final luasB = (num.tryParse(
                              op['luas_bangunan']?.toString() ?? '0') ??
                          0)
                      .toInt();

                  final pokok =
                      (num.tryParse(t['pokok_pajak']?.toString() ?? '0') ?? 0)
                          .toInt();
                  final denda =
                      (num.tryParse(t['denda']?.toString() ?? '0') ?? 0)
                          .toInt();
                  final total =
                      (num.tryParse(t['total_tagihan']?.toString() ?? '0') ??
                              (pokok + denda))
                          .toInt();

                  final isLunas =
                      (t['status'] ?? '').toString().toLowerCase() == 'lunas';
                  final txList =
                      (t['transaksi_pembayaran'] as List<dynamic>?) ?? [];
                  final Map<String, dynamic>? tx = txList.isNotEmpty
                      ? Map<String, dynamic>.from(txList.first as Map)
                      : null;

                  String ketBayar;
                  if (isLunas) {
                    if (tx != null) {
                      final tgl = _formatDate(tx['tanggal_pembayaran']);
                      final mtd =
                          _formatMetode(tx['metode_pembayaran']?.toString());
                      final noTrx = tx['nomor_transaksi']?.toString() ?? '-';
                      ketBayar = 'Tgl: $tgl ($mtd)\nNo: $noTrx';
                    } else {
                      ketBayar = 'Telah Lunas Terverifikasi';
                    }
                  } else {
                    ketBayar =
                        'Jatuh Tempo: ${_formatDate(t['jatuh_tempo'])}\nBelum Melakukan Pembayaran';
                  }

                  return pw.TableRow(
                    decoration: pw.BoxDecoration(
                      color: idx.isEven ? PdfColors.grey50 : PdfColors.white,
                    ),
                    children: [
                      _pdfTableCell('$idx'),
                      _pdfTableCellLeft('$nop\nTahun: $tahun', bold: true),
                      _pdfTableCellLeft(
                        '$namaWp\nNIK: $nikWp${noHp.isNotEmpty ? "\nHP: $noHp" : ""}',
                      ),
                      _pdfTableCellLeft(
                        '$alamat ${rtRw.isNotEmpty ? "($rtRw)" : ""}\nKampung $namaDesa, Kec. $namaKec',
                      ),
                      _pdfTableCell('T: ${numFmt.format(luasT)} m²\nB: ${numFmt.format(luasB)} m²'),
                      _pdfTableCellRight(
                        'Pokok: ${numFmt.format(pokok)}\nDenda: ${numFmt.format(denda)}',
                      ),
                      _pdfTableCellRight(
                        'Rp ${numFmt.format(total)}',
                        bold: true,
                        color: isLunas
                            ? PdfColors.green900
                            : PdfColors.red900,
                      ),
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(4),
                        child: pw.Container(
                          padding: const pw.EdgeInsets.symmetric(
                              horizontal: 4, vertical: 2),
                          decoration: pw.BoxDecoration(
                            color: isLunas
                                ? PdfColors.green100
                                : PdfColors.red100,
                            borderRadius: const pw.BorderRadius.all(
                                pw.Radius.circular(3)),
                          ),
                          child: pw.Text(
                            isLunas ? 'SUDAH BAYAR\n(LUNAS)' : 'BELUM BAYAR',
                            textAlign: pw.TextAlign.center,
                            style: pw.TextStyle(
                              fontSize: 6.5,
                              fontWeight: pw.FontWeight.bold,
                              color: isLunas
                                  ? PdfColors.green900
                                  : PdfColors.red900,
                            ),
                          ),
                        ),
                      ),
                      _pdfTableCellLeft(ketBayar),
                    ],
                  );
                }),
                // Baris Total Akumulasi
                pw.TableRow(
                  decoration: const pw.BoxDecoration(color: PdfColors.grey200),
                  children: [
                    _pdfTableCell(''),
                    _pdfTableCellLeft('TOTAL AKUMULASI', bold: true),
                    _pdfTableCellLeft('${tagihanList.length} Wajib Pajak / SPPT',
                        bold: true),
                    _pdfTableCellLeft(
                        'Lunas: $countLunas | Belum: $countBelumLunas',
                        bold: true),
                    _pdfTableCell(''),
                    _pdfTableCellRight(
                      'Pokok: ${numFmt.format(totalPokok.toInt())}\nDenda: ${numFmt.format(totalDenda.toInt())}',
                      bold: true,
                    ),
                    _pdfTableCellRight(
                      'Rp ${numFmt.format(totalTarget.toInt())}',
                      bold: true,
                    ),
                    _pdfTableCell(
                      '${rasioCapaian.toStringAsFixed(1)}%',
                      bold: true,
                    ),
                    _pdfTableCellLeft(
                      'Masuk: Rp ${numFmt.format(totalLunas.toInt())}\nPiutang: Rp ${numFmt.format(totalBelumLunas.toInt())}',
                      bold: true,
                    ),
                  ],
                ),
              ],
            ),
            pw.SizedBox(height: 16),

            // ── BLOK PENGESAHAN LAPORAN ──
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.end,
              children: [
                pw.Container(
                  width: 220,
                  padding: const pw.EdgeInsets.all(8),
                  decoration: pw.BoxDecoration(
                    border:
                        pw.Border.all(color: PdfColors.grey400, width: 0.5),
                    color: PdfColors.grey50,
                  ),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.center,
                    children: [
                      pw.Text(
                        'Redelong, ${DateFormat('dd MMMM yyyy', 'id_ID').format(DateTime.now())}',
                        style: const pw.TextStyle(fontSize: 7.5),
                      ),
                      pw.Text(
                        'Kepala BPKPAD Kabupaten Bener Meriah',
                        style: pw.TextStyle(
                            fontSize: 7.5, fontWeight: pw.FontWeight.bold),
                      ),
                      pw.SizedBox(height: 4),
                      pw.BarcodeWidget(
                        barcode: pw.Barcode.qrCode(),
                        data:
                            'TTE:BSRE:BPKPAD-BM:LAPORAN:$judulWilayah:SAH',
                        width: 38,
                        height: 38,
                      ),
                      pw.SizedBox(height: 4),
                      pw.Text(
                        'DITANDATANGANI SECARA ELEKTRONIK',
                        style: pw.TextStyle(
                            fontSize: 6.5,
                            fontWeight: pw.FontWeight.bold,
                            color: PdfColors.blue900),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ];
        },
      ),
    );

    return pdf.save();
  }

  static pw.Page _buildSingleEspptPage({
    required Map<String, dynamic> objekPajak,
    required String tahunPajak,
    Map<String, dynamic>? tagihan,
    required NumberFormat currencyFmt,
    required NumberFormat numFmt,
    int? pageIndex,
    int? totalPages,
    String? batchTitle,
  }) {
    final nop = formatNop(objekPajak['nop']?.toString());
    final wp = objekPajak['wajib_pajak'] as Map<String, dynamic>? ?? {};
    final namaWp = wp['nama_lengkap']?.toString() ?? 'Wajib Pajak';
    final nikWp = wp['nik']?.toString() ?? '-';
    final alamatWp = wp['alamat_lengkap']?.toString() ??
        objekPajak['alamat_objek']?.toString() ??
        '-';

    final kec = objekPajak['kecamatan'] as Map<String, dynamic>?;
    final desa = objekPajak['desa'] as Map<String, dynamic>?;
    final namaKec = kec?['nama']?.toString() ?? 'Bukit';
    final namaDesa = desa?['nama']?.toString() ?? 'Serule';
    final alamatObjek =
        '${objekPajak['alamat_objek'] ?? '-'}, RT ${objekPajak['rt'] ?? '001'}/RW ${objekPajak['rw'] ?? '001'}';

    final luasTanah =
        (num.tryParse(objekPajak['luas_tanah']?.toString() ?? '0') ?? 0)
            .toDouble();
    final njopTanahM2 =
        (num.tryParse(objekPajak['njop_tanah_per_m2']?.toString() ?? '0') ?? 0)
            .toDouble();
    final njopTanahTotal =
        (num.tryParse(objekPajak['njop_tanah']?.toString() ?? '0') ?? 0)
                    .toDouble() >
                0
            ? (num.tryParse(objekPajak['njop_tanah']?.toString() ?? '0') ?? 0)
                .toDouble()
            : luasTanah * njopTanahM2;

    final luasBangunan =
        (num.tryParse(objekPajak['luas_bangunan']?.toString() ?? '0') ?? 0)
            .toDouble();
    final njopBangunanM2 =
        (num.tryParse(objekPajak['njop_bangunan_per_m2']?.toString() ?? '0') ??
                0)
            .toDouble();
    final njopBangunanTotal =
        (num.tryParse(objekPajak['njop_bangunan']?.toString() ?? '0') ?? 0)
                    .toDouble() >
                0
            ? (num.tryParse(objekPajak['njop_bangunan']?.toString() ?? '0') ??
                    0)
                .toDouble()
            : luasBangunan * njopBangunanM2;

    final totalNjop = njopTanahTotal + njopBangunanTotal;
    const njoptkp = PbbTaxRules.njoptkp;
    final dasarPbb = PbbTaxRules.hitungDasarPengenaan(totalNjop: totalNjop);
    final isPanganTernak = PbbTaxRules.isObjekPanganTernak(objekPajak);
    final tarifEfektif = PbbTaxRules.tentukanTarif(
      totalNjop: totalNjop,
      isPanganTernak: isPanganTernak,
    );
    final tarifLabel = PbbTaxRules.formatTarifLabel(tarifEfektif);

    final pokokPajak = tagihan != null
        ? (num.tryParse(tagihan['pokok_pajak']?.toString() ?? '0') ?? 0)
            .toDouble()
        : PbbTaxRules.hitungPokokPbb(
            totalNjop: totalNjop,
            isPanganTernak: isPanganTernak,
          );
    final denda = tagihan != null
        ? (num.tryParse(tagihan['denda']?.toString() ?? '0') ?? 0).toDouble()
        : 0.0;
    final totalBayar = pokokPajak + denda;
    final statusBayar =
        tagihan?['status']?.toString().toLowerCase() ?? 'belum_bayar';
    final isLunas = statusBayar == 'lunas';
    final jatuhTempo = tagihan?['jatuh_tempo']?.toString() ??
        PbbTaxRules.defaultJatuhTempoIndo(tahunPajak);

    return pw.Page(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(32),
      build: (pw.Context context) {
        return pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            if (pageIndex != null && totalPages != null)
              pw.Container(
                margin: const pw.EdgeInsets.only(bottom: 8),
                padding:
                    const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: const pw.BoxDecoration(color: PdfColors.grey100),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text(
                      batchTitle ?? 'Berkas Gabungan E-SPPT PBB-P2 Bener Meriah',
                      style: pw.TextStyle(
                          fontSize: 7.5,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColors.grey700),
                    ),
                    pw.Text(
                      'Lembar E-SPPT $pageIndex dari $totalPages',
                      style: pw.TextStyle(
                          fontSize: 7.5,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColors.grey800),
                    ),
                  ],
                ),
              ),
            // ── KOP SURAT ──
            pw.Container(
              padding: const pw.EdgeInsets.only(bottom: 12),
              decoration: const pw.BoxDecoration(
                border: pw.Border(
                    bottom: pw.BorderSide(width: 2, color: PdfColors.black)),
              ),
              child: pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.center,
                children: [
                  pw.Container(
                    width: 50,
                    height: 50,
                    decoration: pw.BoxDecoration(
                      shape: pw.BoxShape.circle,
                      border:
                          pw.Border.all(width: 1.5, color: PdfColors.red900),
                    ),
                    child: pw.Center(
                      child: pw.Text(
                        'PBB',
                        style: pw.TextStyle(
                          fontSize: 14,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColors.red900,
                        ),
                      ),
                    ),
                  ),
                  pw.SizedBox(width: 16),
                  pw.Expanded(
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.center,
                      children: [
                        pw.Text(
                          'PEMERINTAH KABUPATEN BENER MERIAH',
                          style: pw.TextStyle(
                              fontSize: 13, fontWeight: pw.FontWeight.bold),
                        ),
                        pw.Text(
                          'BADAN PENGELOLAAN KEUANGAN DAN PENDAPATAN DAERAH',
                          style: pw.TextStyle(
                              fontSize: 10, fontWeight: pw.FontWeight.bold),
                        ),
                        pw.Text(
                          'SURAT PEMBERITAHUAN PAJAK TERUTANG (SPPT)',
                          style: pw.TextStyle(
                            fontSize: 12,
                            fontWeight: pw.FontWeight.bold,
                            color: PdfColors.red900,
                          ),
                        ),
                        pw.Text(
                          'PAJAK BUMI DAN BANGUNAN PERDESAAN DAN PERKOTAAN (PBB-P2) TAHUN $tahunPajak',
                          style: pw.TextStyle(
                              fontSize: 10, fontWeight: pw.FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                  pw.BarcodeWidget(
                    barcode: pw.Barcode.qrCode(),
                    data: 'E-SPPT:$nop:$tahunPajak:BENER_MERIAH:BSRE_VALID',
                    width: 48,
                    height: 48,
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 12),

            // ── IDENTITAS DOKUMEN & WATERMARK STATUS ──
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(
                  'NOMOR OBJEK PAJAK (NOP) : $nop',
                  style: pw.TextStyle(
                      fontSize: 11, fontWeight: pw.FontWeight.bold),
                ),
                pw.Container(
                  padding: const pw.EdgeInsets.symmetric(
                      horizontal: 8, vertical: 3),
                  decoration: pw.BoxDecoration(
                    color: isLunas ? PdfColors.green100 : PdfColors.amber100,
                    borderRadius:
                        const pw.BorderRadius.all(pw.Radius.circular(4)),
                    border: pw.Border.all(
                      color: isLunas ? PdfColors.green800 : PdfColors.amber800,
                      width: 1,
                    ),
                  ),
                  child: pw.Text(
                    isLunas ? 'STATUS: LUNAS' : 'STATUS: BELUM BAYAR',
                    style: pw.TextStyle(
                      fontSize: 9,
                      fontWeight: pw.FontWeight.bold,
                      color: isLunas ? PdfColors.green900 : PdfColors.amber900,
                    ),
                  ),
                ),
              ],
            ),
            pw.SizedBox(height: 10),

            // ── TABEL LETAK OBJEK & SUBJEK PAJAK ──
            pw.Table(
              border: pw.TableBorder.all(color: PdfColors.grey400, width: 0.5),
              columnWidths: const {
                0: pw.FlexColumnWidth(1),
                1: pw.FlexColumnWidth(1),
              },
              children: [
                pw.TableRow(
                  decoration: const pw.BoxDecoration(color: PdfColors.grey200),
                  children: [
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(6),
                      child: pw.Text('LETAK OBJEK PAJAK',
                          style: pw.TextStyle(
                              fontSize: 9, fontWeight: pw.FontWeight.bold)),
                    ),
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(6),
                      child: pw.Text('NAMA & ALAMAT WAJIB PAJAK',
                          style: pw.TextStyle(
                              fontSize: 9, fontWeight: pw.FontWeight.bold)),
                    ),
                  ],
                ),
                pw.TableRow(
                  children: [
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(6),
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          _pdfInfoRow('Alamat', alamatObjek),
                          _pdfInfoRow('Desa/Kel.', namaDesa),
                          _pdfInfoRow('Kecamatan', namaKec),
                          _pdfInfoRow('Kabupaten', 'Bener Meriah'),
                          _pdfInfoRow('Provinsi', 'Aceh'),
                        ],
                      ),
                    ),
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(6),
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          _pdfInfoRow('Nama WP', namaWp),
                          _pdfInfoRow('NIK', nikWp),
                          _pdfInfoRow('Alamat WP', alamatWp),
                          _pdfInfoRow('Status Hak', 'Milik Pribadi'),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
            pw.SizedBox(height: 12),

            // ── TABEL RINCIAN FISIK & PENILAIAN OBJEK ──
            pw.Text('RINCIAN PENILAIAN OBJEK PAJAK',
                style:
                    pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 4),
            pw.Table(
              border: pw.TableBorder.all(color: PdfColors.grey400, width: 0.5),
              columnWidths: const {
                0: pw.FlexColumnWidth(1.4),
                1: pw.FlexColumnWidth(1.2),
                2: pw.FlexColumnWidth(0.8),
                3: pw.FlexColumnWidth(1.4),
                4: pw.FlexColumnWidth(1.6),
              },
              children: [
                pw.TableRow(
                  decoration: const pw.BoxDecoration(color: PdfColors.grey200),
                  children: [
                    _pdfTableHeader('OBJEK PAJAK'),
                    _pdfTableHeader('LUAS (M²)'),
                    _pdfTableHeader('KELAS'),
                    _pdfTableHeader('NJOP PER M² (RP)'),
                    _pdfTableHeader('TOTAL NJOP (RP)'),
                  ],
                ),
                pw.TableRow(
                  children: [
                    _pdfTableCell('BUMI / TANAH'),
                    _pdfTableCell('${numFmt.format(luasTanah.toInt())} m²'),
                    _pdfTableCell(
                        objekPajak['kelas_tanah']?['kode']?.toString() ??
                            'A01'),
                    _pdfTableCell(numFmt.format(njopTanahM2.toInt())),
                    _pdfTableCell(numFmt.format(njopTanahTotal.toInt())),
                  ],
                ),
                pw.TableRow(
                  children: [
                    _pdfTableCell('BANGUNAN'),
                    _pdfTableCell('${numFmt.format(luasBangunan.toInt())} m²'),
                    _pdfTableCell(
                        objekPajak['kelas_bangunan']?['kode']?.toString() ??
                            'B01'),
                    _pdfTableCell(numFmt.format(njopBangunanM2.toInt())),
                    _pdfTableCell(numFmt.format(njopBangunanTotal.toInt())),
                  ],
                ),
                pw.TableRow(
                  decoration: const pw.BoxDecoration(color: PdfColors.grey100),
                  children: [
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(5),
                      child: pw.Text('TOTAL NJOP DASAR PENILAIAN',
                          style: pw.TextStyle(
                              fontSize: 8, fontWeight: pw.FontWeight.bold)),
                    ),
                    _pdfTableCell(''),
                    _pdfTableCell(''),
                    _pdfTableCell(''),
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(5),
                      child: pw.Text('Rp ${numFmt.format(totalNjop.toInt())}',
                          style: pw.TextStyle(
                              fontSize: 8, fontWeight: pw.FontWeight.bold)),
                    ),
                  ],
                ),
              ],
            ),
            pw.SizedBox(height: 12),

            // ── TABEL PERHITUNGAN PBB-P2 ──
            pw.Text('PERHITUNGAN PAJAK BUMI DAN BANGUNAN TERUTANG',
                style:
                    pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 4),
            pw.Container(
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: PdfColors.grey400, width: 0.5),
              ),
              padding: const pw.EdgeInsets.all(8),
              child: pw.Column(
                children: [
                  _pdfCalcRow(
                      '1. Nilai Jual Objek Pajak (NJOP) Bumi & Bangunan',
                      currencyFmt.format(totalNjop)),
                  _pdfCalcRow(
                      '2. Nilai Jual Objek Pajak Tidak Kena Pajak (NJOPTKP)',
                      '- ${currencyFmt.format(njoptkp)}'),
                  _pdfCalcRow('3. Dasar Pengenaan PBB (NJOP - NJOPTKP)',
                      currencyFmt.format(dasarPbb),
                      bold: true),
                  _pdfCalcRow('4. Tarif Pajak Daerah Efektif (PBB-P2)',
                      tarifLabel),
                  _pdfCalcRow('5. Pokok Pajak Terutang (Tahun $tahunPajak)',
                      currencyFmt.format(pokokPajak),
                      bold: true),
                  if (denda > 0)
                    _pdfCalcRow('6. Denda Keterlambatan Berjalan',
                        '+ ${currencyFmt.format(denda)}'),
                  pw.Divider(color: PdfColors.grey400, thickness: 0.5),
                  pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text(
                        'JUMLAH PAJAK YANG HARUS DIBAYAR (RP)',
                        style: pw.TextStyle(
                            fontSize: 10,
                            fontWeight: pw.FontWeight.bold,
                            color: PdfColors.red900),
                      ),
                      pw.Text(
                        currencyFmt.format(totalBayar),
                        style: pw.TextStyle(
                            fontSize: 12,
                            fontWeight: pw.FontWeight.bold,
                            color: PdfColors.red900),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 12),

            // ── JATUH TEMPO & TEMPAT BAYAR ──
            pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Expanded(
                  child: pw.Container(
                    padding: const pw.EdgeInsets.all(8),
                    decoration: pw.BoxDecoration(
                      border:
                          pw.Border.all(color: PdfColors.grey300, width: 0.5),
                      color: PdfColors.grey50,
                    ),
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text('TANGGAL JATUH TEMPO :',
                            style: pw.TextStyle(
                                fontSize: 8, fontWeight: pw.FontWeight.bold)),
                        pw.Text(jatuhTempo,
                            style: pw.TextStyle(
                                fontSize: 9,
                                fontWeight: pw.FontWeight.bold,
                                color: PdfColors.red900)),
                        pw.SizedBox(height: 4),
                        pw.Text('TEMPAT PEMBAYARAN :',
                            style: pw.TextStyle(
                                fontSize: 8, fontWeight: pw.FontWeight.bold)),
                        pw.Text(
                            '• Loket Resmi BPKPAD Kab. Bener Meriah\n• Bank Aceh Syariah / Bank Syariah Indonesia\n• ATM, Mobile Banking, Indomaret, Alfamart, QRIS',
                            style: const pw.TextStyle(fontSize: 7.5)),
                      ],
                    ),
                  ),
                ),
                pw.SizedBox(width: 12),
                pw.Container(
                  width: 220,
                  padding: const pw.EdgeInsets.all(8),
                  decoration: pw.BoxDecoration(
                    border: pw.Border.all(color: PdfColors.grey300, width: 0.5),
                    color: PdfColors.grey50,
                  ),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.center,
                    children: [
                      pw.Text('Kabupaten Bener Meriah',
                          style: const pw.TextStyle(fontSize: 8)),
                      pw.Text('Kepala Badan Pengelolaan Keuangan',
                          style: pw.TextStyle(
                              fontSize: 8, fontWeight: pw.FontWeight.bold)),
                      pw.SizedBox(height: 4),
                      pw.BarcodeWidget(
                        barcode: pw.Barcode.qrCode(),
                        data: 'TTE:BSRE:BPKPAD-BM:$nop:$tahunPajak:SAH',
                        width: 44,
                        height: 44,
                      ),
                      pw.SizedBox(height: 4),
                      pw.Text('DITANDATANGANI SECARA ELEKTRONIK',
                          style: pw.TextStyle(
                              fontSize: 7,
                              fontWeight: pw.FontWeight.bold,
                              color: PdfColors.blue900)),
                      pw.Text(
                          'Sertifikasi Balai Sertifikasi Elektronik (BSrE - BSSN)',
                          style: const pw.TextStyle(
                              fontSize: 6, color: PdfColors.grey700)),
                    ],
                  ),
                ),
              ],
            ),
            pw.Spacer(),

            // ── FOOTER INFORMASI HUKUM ──
            pw.Container(
              padding: const pw.EdgeInsets.only(top: 8),
              decoration: const pw.BoxDecoration(
                border: pw.Border(
                    top: pw.BorderSide(color: PdfColors.grey300, width: 0.5)),
              ),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    'Dokumen ini dicetak sah secara digital dari Sistem Informasi PBB-P2 BPKPAD Kab. Bener Meriah.',
                    style: const pw.TextStyle(
                        fontSize: 7, color: PdfColors.grey600),
                  ),
                  pw.Text(
                    'Dicetak: ${DateFormat('dd/MM/yyyy HH:mm').format(DateTime.now())} WIB',
                    style: const pw.TextStyle(
                        fontSize: 7, color: PdfColors.grey600),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  static pw.Widget _buildSummaryBox({
    required String title,
    required String value,
    required String subtitle,
    required PdfColor borderColor,
    required PdfColor bgColor,
  }) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(8),
      decoration: pw.BoxDecoration(
        color: bgColor,
        border: pw.Border.all(color: borderColor, width: 0.8),
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            title,
            style: pw.TextStyle(
                fontSize: 7,
                fontWeight: pw.FontWeight.bold,
                color: borderColor),
          ),
          pw.SizedBox(height: 2),
          pw.Text(
            value,
            style: pw.TextStyle(
                fontSize: 11,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.black),
          ),
          pw.SizedBox(height: 1),
          pw.Text(
            subtitle,
            style: const pw.TextStyle(fontSize: 6.5, color: PdfColors.grey800),
          ),
        ],
      ),
    );
  }

  static pw.Widget _pdfInfoRow(String label, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 1.5),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.SizedBox(
            width: 65,
            child: pw.Text(label,
                style:
                    const pw.TextStyle(fontSize: 8, color: PdfColors.grey700)),
          ),
          pw.Text(': ',
              style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700)),
          pw.Expanded(
            child: pw.Text(value,
                style:
                    pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  static pw.Widget _pdfTableHeader(String title) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(4),
      child: pw.Text(
        title,
        style: pw.TextStyle(fontSize: 7, fontWeight: pw.FontWeight.bold),
        textAlign: pw.TextAlign.center,
      ),
    );
  }

  static pw.Widget _pdfTableCell(String text, {bool bold = false}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(4),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          fontSize: 7,
          fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
        ),
        textAlign: pw.TextAlign.center,
      ),
    );
  }

  static pw.Widget _pdfTableCellLeft(String text, {bool bold = false}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(4),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          fontSize: 7,
          fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
        ),
        textAlign: pw.TextAlign.left,
      ),
    );
  }

  static pw.Widget _pdfTableCellRight(
    String text, {
    bool bold = false,
    PdfColor color = PdfColors.black,
  }) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(4),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          fontSize: 7,
          fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
          color: color,
        ),
        textAlign: pw.TextAlign.right,
      ),
    );
  }

  static pw.Widget _pdfCalcRow(String title, String value, {bool bold = false}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 2),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            title,
            style: pw.TextStyle(
                fontSize: 8,
                fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal),
          ),
          pw.Text(
            value,
            style: pw.TextStyle(
                fontSize: 8,
                fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal),
          ),
        ],
      ),
    );
  }
}
