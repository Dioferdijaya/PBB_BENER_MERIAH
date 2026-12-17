import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:pbb_mobile/screens/lapor_masalah_screen.dart';
import 'package:pbb_mobile/services/pbb_tax_rules.dart';

/// Palet "Black and Gold Elegance" selaras dengan DashboardScreen
/// (latar soft off-white, tanpa #FFFFFF murni).
class _BantuanPalette {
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

// ==========================================
// MODELS UNTUK TUTORIAL & ATURAN
// ==========================================

class TutorialStep {
  final int nomor;
  final String judul;
  final String deskripsi;
  final IconData icon;
  final String? catatanKhusus;

  const TutorialStep({
    required this.nomor,
    required this.judul,
    required this.deskripsi,
    required this.icon,
    this.catatanKhusus,
  });
}

class TutorialItem {
  final String id;
  final String judul;
  final String kategori;
  final String durasi;
  final String ringkasan;
  final IconData icon;
  final List<String> berkasDibutuhkan;
  final List<TutorialStep> langkahLangkah;
  final String tipsPenting;
  final String tombolAksiLabel;
  final String? targetRoute;
  final Widget? targetScreen;

  const TutorialItem({
    required this.id,
    required this.judul,
    required this.kategori,
    required this.durasi,
    required this.ringkasan,
    required this.icon,
    required this.berkasDibutuhkan,
    required this.langkahLangkah,
    required this.tipsPenting,
    required this.tombolAksiLabel,
    this.targetRoute,
    this.targetScreen,
  });
}

class BantuanLayananScreen extends StatefulWidget {
  final int initialTab;
  final bool isTabView;
  final VoidCallback? onBackToHome;

  const BantuanLayananScreen({
    super.key,
    this.initialTab = 0,
    this.isTabView = false,
    this.onBackToHome,
  });

  @override
  State<BantuanLayananScreen> createState() => _BantuanLayananScreenState();
}

class _BantuanLayananScreenState extends State<BantuanLayananScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  final int _currentNavIndex = 2; // 2 = Bantuan

  // Filter Kategori Tutorial
  String _selectedTutorialCategory = 'Semua';
  final List<String> _tutorialCategories = [
    'Semua',
    'Pembayaran',
    'Pendaftaran',
    'Mutasi',
    'e-SPPT',
    'Keringanan',
  ];

  // Simulator Kalkulator PBB State
  final TextEditingController _simulasiTanahController =
      TextEditingController(text: '200');
  final TextEditingController _simulasiNjopTanahController =
      TextEditingController(text: '150000');
  final TextEditingController _simulasiBangunanController =
      TextEditingController(text: '70');
  final TextEditingController _simulasiNjopBangunanController =
      TextEditingController(text: '800000');
  double _simulasiTotalPbb = 0;
  double _simulasiTarifAktif = PbbTaxRules.tarifUmumRendah;
  bool _simulasiLahanPangan = false;

  // FAQ Expanded indices
  final Set<int> _expandedFaqIndices = {};

  // ==========================================
  // DATA TUTORIAL & TATA CARA RESMI
  // ==========================================
  late final List<TutorialItem> _tutorials = [
    TutorialItem(
      id: 'tut-bayar',
      judul: 'Tata Cara Pembayaran PBB Online',
      kategori: 'Pembayaran',
      durasi: '2 - 3 Menit',
      ringkasan:
          'Panduan lengkap melunasi tagihan PBB melalui QRIS, Bank Aceh Action, BSI Mobile, atau E-Wallet tanpa perlu antre ke loket.',
      icon: LucideIcons.creditCard,
      berkasDibutuhkan: [
        'Nomor Objek Pajak (NOP) 18 digit yang valid',
        'Aplikasi Mobile Banking (Bank Aceh, BSI, BCA, Mandiri, BRI, dll) atau E-Wallet (Dana, OVO, Gopay)',
        'Saldo yang mencukupi sesuai nominal tagihan pokok + denda (jika ada)',
      ],
      langkahLangkah: [
        TutorialStep(
          nomor: 1,
          judul: 'Buka Menu Cek & Bayar Tagihan',
          deskripsi:
              'Pada halaman beranda aplikasi PBB Mobile, pilih menu "Bayar Pajak" atau "Cek Tagihan".',
          icon: LucideIcons.search,
        ),
        TutorialStep(
          nomor: 2,
          judul: 'Masukkan NOP 18-Digit & Pilih Tahun',
          deskripsi:
              'Ketik 18 digit NOP tanah/bangunan Anda. Pilih tahun pajak yang ingin dilunasi (misalnya tahun 2026 atau tunggakan tahun sebelumnya).',
          icon: LucideIcons.mapPin,
          catatanKhusus:
              'NOP dapat dilihat pada lembar SPPT fisik tahun sebelumnya di pojok kiri atas.',
        ),
        TutorialStep(
          nomor: 3,
          judul: 'Periksa Rincian Tagihan Pajak',
          deskripsi:
              'Sistem akan menampilkan nama wajib pajak, alamat objek, luas tanah/bangunan, pokok pajak, dan denda keterlambatan (jika ada). Pastikan seluruh data cocok.',
          icon: LucideIcons.receipt,
        ),
        TutorialStep(
          nomor: 4,
          judul: 'Pilih Kanal Pembayaran Resmi',
          deskripsi: 'Pilih metode pembayaran yang Anda inginkan:\n'
              '• QRIS Nasional: Dapat di-scan oleh seluruh mobile banking & dompet digital.\n'
              '• Virtual Account Bank Aceh / BSI: Transfer via ATM atau m-Banking.\n'
              '• E-Wallet: Pembayaran langsung menggunakan nomor ponsel terdaftar.',
          icon: LucideIcons.qrCode,
        ),
        TutorialStep(
          nomor: 5,
          judul: 'Selesaikan Pembayaran & Simpan Resi',
          deskripsi:
              'Lakukan konfirmasi PIN pada aplikasi perbankan Anda. Setelah berhasil, simpan atau unduh Resi Pembayaran Resmi ber-barcode yang sah dari Pemkab Bener Meriah.',
          icon: LucideIcons.checkCircle2,
          catatanKhusus:
              'Status pembayaran terupdate real-time ke sistem SISMIOP BPKPAD dalam hitungan detik.',
        ),
      ],
      tipsPenting:
          'Bayarlah sebelum 30 September setiap tahunnya untuk menghindari denda keterlambatan 1% per bulan!',
      tombolAksiLabel: 'Mulai Bayar Pajak Sekarang',
      targetRoute: '/bayar',
    ),
    TutorialItem(
      id: 'tut-daftar-objek',
      judul: 'Tata Cara Pendaftaran Objek Pajak Baru',
      kategori: 'Pendaftaran',
      durasi: '5 - 10 Menit',
      ringkasan:
          'Panduan mendaftarkan tanah atau bangunan baru di Kabupaten Bener Meriah yang belum memiliki NOP resmi 18 digit.',
      icon: LucideIcons.userCheck,
      berkasDibutuhkan: [
        'KTP Pemohon / Calon Wajib Pajak Asli (Foto/Scan)',
        'Sertifikat Hak Milik (SHM) / Surat Keterangan Tanah (SKT) / Akta Jual Beli / Sporadik',
        'Surat Pengantar Pendaftaran PBB dari Reje Kampung / Kepala Desa setempat',
        'Foto fisik objek tampak depan (tanah kosong atau bangunan)',
      ],
      langkahLangkah: [
        TutorialStep(
          nomor: 1,
          judul: 'Pilih Menu Pengajuan Objek Baru',
          deskripsi:
              'Buka menu "Pengajuan Objek Baru" pada beranda aplikasi PBB Mobile.',
          icon: LucideIcons.filePlus,
        ),
        TutorialStep(
          nomor: 2,
          judul: 'Isi Data Subjek Pajak (Identitas Pemilik)',
          deskripsi:
              'Lengkapi NIK 16-digit, Nama Lengkap sesuai KTP, Nomor WhatsApp aktif untuk konfirmasi, dan alamat domisili pemilik.',
          icon: LucideIcons.user,
        ),
        TutorialStep(
          nomor: 3,
          judul: 'Tentukan Lokasi Objek Pajak',
          deskripsi:
              'Pilih Kecamatan dan Desa/Kampung di Kabupaten Bener Meriah tempat objek berada. Lengkapi nama jalan/dusun, RT/RW, dan patokan lokasi.',
          icon: LucideIcons.map,
        ),
        TutorialStep(
          nomor: 4,
          judul: 'Isi Data Fisik Tanah & Bangunan',
          deskripsi:
              'Masukkan luas tanah (m²), luas bangunan (m² jika ada), jumlah lantai, tahun dibangun, dan kondisi fisik bangunan.',
          icon: LucideIcons.ruler,
        ),
        TutorialStep(
          nomor: 5,
          judul: 'Unggah Berkas Fisik Persyaratan',
          deskripsi:
              'Lampirkan foto KTP, dokumen tanah (SHM/SKT), surat pengantar Reje Kampung, dan foto fisik lokasi objek.',
          icon: LucideIcons.upload,
        ),
        TutorialStep(
          nomor: 6,
          judul: 'Kirim Permohonan & Pantau Nomor Tiket',
          deskripsi:
              'Petugas juru ukur dan verifikator BPKPAD Bener Meriah akan memverifikasi berkas Anda. Pantau status pengajuan pada tab "Riwayat Pengajuan".',
          icon: LucideIcons.badgeCheck,
          catatanKhusus:
              'Setelah disetujui, NOP 18-digit resmi diterbitkan dan SPPT pertama Anda langsung tersedia.',
        ),
      ],
      tipsPenting:
          'Pastikan foto dokumen alas hak tanah terbaca jelas, tidak terpotong, dan memuat batas-batas tanah yang ditandatangani Reje Kampung.',
      tombolAksiLabel: 'Buka Formulir Objek Baru',
      targetRoute: '/pengajuan-objek-baru',
    ),
    TutorialItem(
      id: 'tut-mutasi',
      judul: 'Tata Cara Mutasi PBB / Balik Nama',
      kategori: 'Mutasi',
      durasi: '5 Menit',
      ringkasan:
          'Prosedur pengalihan nama kepemilikan SPPT PBB akibat transaksi jual beli tanah/rumah, pembagian warisan, hibah, atau pemecahan bidang.',
      icon: LucideIcons.arrowLeftRight,
      berkasDibutuhkan: [
        'KTP Pemilik Baru / Pembeli (Foto/Scan)',
        'Sertifikat Tanah Asli (SHM / Girik / Sporadik)',
        'Akta Jual Beli (AJB) PPAT / Surat Keterangan Waris / Akta Hibah',
        'Bukti Lunas PBB Tahun Terakhir (Bebas Tunggakan)',
      ],
      langkahLangkah: [
        TutorialStep(
          nomor: 1,
          judul: 'Buka Menu Mutasi PBB',
          deskripsi:
              'Pilih menu "Mutasi PBB" di aplikasi untuk membuka formulir permohonan balik nama resmi.',
          icon: LucideIcons.arrowLeftRight,
        ),
        TutorialStep(
          nomor: 2,
          judul: 'Pilih Jenis Mutasi yang Sesuai',
          deskripsi:
              'Pilih kategori: Balik Nama (Jual Beli), Balik Nama (Waris/Hibah), Pemecahan Bidang (Splitzing), atau Penggabungan SPPT.',
          icon: LucideIcons.scale,
        ),
        TutorialStep(
          nomor: 3,
          judul: 'Pilih Objek Pajak Terdaftar atau Ketik NOP',
          deskripsi:
              'Pilih objek pajak dari daftar properti Anda atau ketik 18-digit NOP SPPT lama. Data pemilik terdaftar saat ini akan muncul otomatis.',
          icon: LucideIcons.hash,
        ),
        TutorialStep(
          nomor: 4,
          judul: 'Lengkapi Data Pemilik Baru',
          deskripsi:
              'Masukkan NIK 16 digit, Nama Lengkap sesuai KTP pemilik baru, alamat domisili, dan nomor WhatsApp aktif.',
          icon: LucideIcons.userPlus,
        ),
        TutorialStep(
          nomor: 5,
          judul: 'Unggah Berkas AJB, Sertifikat & KTP',
          deskripsi:
              'Lampirkan berkas KTP baru, Sertifikat Tanah, Akta Jual Beli / Surat Waris, dan bukti pelunasan PBB tahun berjalan.',
          icon: LucideIcons.paperclip,
        ),
        TutorialStep(
          nomor: 6,
          judul: 'Kirim Permohonan Mutasi',
          deskripsi:
              'Petugas BPKPAD akan memverifikasi berkas. Setelah disetujui, kepemilikan objek pajak langsung dialihkan dan SPPT berikutnya otomatis terbit atas nama pemilik baru.',
          icon: LucideIcons.send,
        ),
      ],
      tipsPenting:
          'Pastikan seluruh tunggakan PBB tahun-tahun sebelumnya telah lunas sebelum mengajukan permohonan balik nama.',
      tombolAksiLabel: 'Buka Formulir Mutasi PBB',
      targetRoute: '/mutasi',
    ),
    TutorialItem(
      id: 'tut-esppt',
      judul: 'Tata Cara Mengunduh & Mencetak e-SPPT',
      kategori: 'e-SPPT',
      durasi: '1 Menit',
      ringkasan:
          'Langkah mudah mengunduh lembar SPPT elektronik berformat PDF resmi yang dilengkapi barcode autentikasi Pemkab Bener Meriah.',
      icon: LucideIcons.printer,
      berkasDibutuhkan: [
        'Nomor Objek Pajak (NOP) 18 Digit',
        'Penyimpanan perangkat untuk menyimpan file PDF e-SPPT',
      ],
      langkahLangkah: [
        TutorialStep(
          nomor: 1,
          judul: 'Buka Menu Cetak e-SPPT',
          deskripsi:
              'Pilih menu "Cetak e-SPPT" pada dashboard utama aplikasi.',
          icon: LucideIcons.fileText,
        ),
        TutorialStep(
          nomor: 2,
          judul: 'Masukkan NOP dan Pilih Tahun Pajak',
          deskripsi:
              'Masukkan 18 digit NOP Anda lalu pilih tahun ketetapan yang ingin diunduh (misal: 2026, 2025, atau 2024).',
          icon: LucideIcons.calendar,
        ),
        TutorialStep(
          nomor: 3,
          judul: 'Pratinjau Lembar SPPT Digital',
          deskripsi:
              'Sistem akan menampilkan lembar SPPT digital lengkap dengan rincian NJOP Bumi, NJOP Bangunan, tarif, dan total tagihan.',
          icon: LucideIcons.eye,
        ),
        TutorialStep(
          nomor: 4,
          judul: 'Unduh PDF atau Cetak Langsung',
          deskripsi:
              'Tekan tombol "Unduh PDF" untuk menyimpan ke galeri/file manajer, atau tekan "Cetak" untuk menghubungkan langsung ke printer.',
          icon: LucideIcons.download,
          catatanKhusus:
              'Lembar e-SPPT digital ini sah dan berkekuatan hukum sama dengan SPPT cetak fisik dinas BPKPAD.',
        ),
      ],
      tipsPenting:
          'Barcode pada e-SPPT dapat di-scan oleh perbankan atau notaris untuk memverifikasi keaslian dokumen secara online.',
      tombolAksiLabel: 'Buka Cetak e-SPPT',
      targetRoute: '/cetak-esppt',
    ),
    TutorialItem(
      id: 'tut-keringanan',
      judul: 'Tata Cara Pengajuan Keringanan & Pengurangan PBB',
      kategori: 'Keringanan',
      durasi: '3 - 5 Menit',
      ringkasan:
          'Hak bagi wajib pajak orang pribadi berpenghasilan rendah, pensiunan, lahan pertanian yang terkena bencana/hama untuk memperoleh keringanan pajak.',
      icon: LucideIcons.percent,
      berkasDibutuhkan: [
        'Surat Permohonan Pengurangan tertulis kepada Kepala BPKPAD Kabupaten Bener Meriah',
        'Salinan KTP & Kartu Keluarga pemohon',
        'Salinan Kartu Pensiun (khusus pensiunan ASN/TNI/Polri)',
        'Surat Keterangan Tidak Mampu (SKTM) dari Reje Kampung setempat',
        'Surat Keterangan Gagal Panen / Bencana Alam dari instansi berwenang (BPBD/Distan)',
        'SPPT PBB tahun berjalan',
      ],
      langkahLangkah: [
        TutorialStep(
          nomor: 1,
          judul: 'Ketahui Kriteria Penerima Keringanan',
          deskripsi:
              'Keringanan PBB diberikan untuk: Pensiunan/veteran (s/d 50%), Wajib Pajak prasejahtera (s/d 50%), Lahan pertanian gagal panen (s/d 75%), dan Korban bencana alam (s/d 100%).',
          icon: LucideIcons.info,
        ),
        TutorialStep(
          nomor: 2,
          judul: 'Siapkan Berkas & Surat Keterangan Desa',
          deskripsi:
              'Minta surat pengantar/keterangan dari Reje Kampung yang menerangkan kondisi sosial ekonomi atau kondisi gagal panen objek pajak.',
          icon: LucideIcons.fileText,
        ),
        TutorialStep(
          nomor: 3,
          judul: 'Ajukan Permohonan ke Helpdesk / Loket BPKPAD',
          deskripsi:
              'Kirimkan permohonan melalui menu "Lapor Masalah & Pengaduan" di aplikasi dengan kategori "Lainnya" atau bawa berkas fisik ke kantor BPKPAD Bener Meriah.',
          icon: LucideIcons.send,
        ),
        TutorialStep(
          nomor: 4,
          judul: 'Verifikasi Tim Penilai & Terbit SK Pengurangan',
          deskripsi:
              'Tim BPKPAD akan melakukan verifikasi berkas dan peninjauan. Jika disetujui, tagihan SPPT Anda akan disesuaikan sesuai persentase pengurangan.',
          icon: LucideIcons.checkCheck,
          catatanKhusus:
              'Pengajuan paling lambat diajukan 3 (tiga) bulan sejak SPPT diterima.',
        ),
      ],
      tipsPenting:
          'Permohonan pengurangan harus diajukan sebelum tanggal jatuh tempo pembayaran agar tidak terakumulasi denda.',
      tombolAksiLabel: 'Konsultasi ke Helpdesk BPKPAD',
      targetScreen: const LaporMasalahScreen(initialCategoryIndex: 4),
    ),
  ];

  // ==========================================
  // DATA ATURAN & REGULASI RESMI
  // ==========================================
  final List<Map<String, dynamic>> _regulasiList = [
    {
      'judul': 'Dasar Hukum & Payung Regulasi Resmi',
      'icon': LucideIcons.scale,
      'konten': [
        '1. Undang-Undang Republik Indonesia Nomor 1 Tahun 2022 tentang Hubungan Keuangan antara Pemerintah Pusat dan Pemerintahan Daerah (UU HKPD).',
        '2. Peraturan Pemerintah Nomor 35 Tahun 2023 tentang Ketentuan Umum Pajak Daerah dan Retribusi Daerah.',
        '3. Qanun Kabupaten Bener Meriah Nomor 1 Tahun 2024 tentang Pajak Kabupaten dan Retribusi Kabupaten sebagaimana telah diubah dengan Qanun Nomor 3 Tahun 2025.',
        '4. Peraturan Bupati Bener Meriah Nomor 1 Tahun 2025 tentang Tata Cara Pemungutan Pajak Bumi dan Bangunan Perkotaan dan Perdesaan (PBB-P2).',
      ],
      'ringkasan':
          'Seluruh pemungutan dan pengelolaan PBB-P2 oleh BPKPA/BPKPAD Kabupaten Bener Meriah memiliki dasar hukum resmi dan terbaru.',
    },
    {
      'judul': 'Batas NJOP-TKP & Struktur Tarif Resmi',
      'icon': LucideIcons.barChart3,
      'konten': [
        '• Batas NJOPTKP (Nilai Jual Objek Pajak Tidak Kena Pajak): Rp 10.000.000,- per Wajib Pajak (hanya diberikan untuk 1 objek pajak bernilai paling besar apabila Wajib Pajak memiliki lebih dari satu objek).',
        '• Dasar Pengenaan Pajak: Ditetapkan antara 20% hingga 100% dari (NJOP - NJOPTKP) sesuai klasterisasi dan ketentuan Peraturan Bupati.',
        '• Tarif Umum PBB-P2 Kabupaten Bener Meriah:\n  - NJOP sampai dengan Rp 1.000.000.000,- : 0,10%\n  - NJOP di atas Rp 1.000.000.000,- : 0,20%',
        '• Tarif Khusus Sektor Pangan & Peternakan:\n  - Lahan produksi pangan dan ternak dikenakan tarif khusus sebesar 0,08% sesuai Qanun Kabupaten Bener Meriah.',
      ],
      'ringkasan':
          'Objek pajak dengan NJOP sampai dengan Rp 10 juta dibebaskan dari kewajiban pembayaran pokok PBB; layanan pendaftaran, mutasi, dan cetak SPPT gratis (Rp 0).',
    },
    {
      'judul': 'Batas Waktu Jatuh Tempo & Ketentuan Denda',
      'icon': LucideIcons.calendarX,
      'konten': [
        '• Batas Waktu Jatuh Tempo Pembayaran: Setiap tanggal 30 September tahun berjalan sesuai ketetapan SPPT.',
        '• Sanksi Bunga Keterlambatan: Sesuai UU HKPD & PP No. 35 Tahun 2023, keterlambatan pembayaran setelah jatuh tempo dikenakan sanksi administratif berupa bunga sebesar 1% per bulan dari pokok pajak terutang.',
        '• Batas Maksimal Akumulasi Denda: Dihitung paling lama 24 bulan (akumulasi maksimal 24%); bagian dari bulan dihitung penuh 1 bulan.',
      ],
      'ringkasan':
          'Hindari tunggakan bunga bulanan 1% dengan melunasi SPPT sebelum tanggal 30 September.',
    },
    {
      'judul': 'Hak & Kewajiban Wajib Pajak',
      'icon': LucideIcons.users,
      'konten': [
        'HAK WAJIB PAJAK:\n'
            '• Memperoleh lembar e-SPPT secara digital dan gratis.\n'
            '• Mengajukan pembetulan jika terdapat kesalahan penulisan nama, luas tanah, atau luas bangunan.\n'
            '• Mengajukan permohonan pengurangan atau keberatan atas ketetapan pajak paling lambat 3 bulan setelah SPPT diterima.\n'
            '• Menerima tanda bukti pembayaran / resi yang sah dan tercatat di SISMIOP.',
        '\nKEWAJIBAN WAJIB PAJAK:\n'
            '• Mendaftarkan objek tanah dan/atau bangunan yang dimiliki atau dikuasai.\n'
            '• Mengisi formulir SPOP dengan data fisik dan letak yang jujur, jelas, dan benar.\n'
            '• Membayar PBB-P2 terutang tepat waktu sebelum batas akhir jatuh tempo.',
      ],
      'ringkasan':
          'Pajak yang Anda bayarkan digunakan langsung untuk pembangunan jalan, jembatan, sarana kesehatan, dan fasilitas publik di Bener Meriah.',
    },
  ];

  // ==========================================
  // DATA FAQ TANYA JAWAB
  // ==========================================
  final List<Map<String, String>> _allFaqItems = [
    {
      'question': 'Bagaimana cara membayar PBB lewat aplikasi PBB Mobile?',
      'answer':
          'Buka menu "Bayar Pajak" pada halaman utama, masukkan 18 digit NOP Anda, pilih tahun pajak yang akan dibayar, lalu pilih kanal pembayaran seperti QRIS (bisa scan dari semua bank/e-wallet), Virtual Account Bank Aceh, BSI, atau dompet digital. Simpan resi pembayaran setelah transaksi selesai.',
      'category': 'Pembayaran',
    },
    {
      'question': 'Berapa denda keterlambatan PBB di Kabupaten Bener Meriah?',
      'answer':
          'Sesuai UU No. 1 Tahun 2022 (HKPD), PP No. 35 Tahun 2023, Qanun Kabupaten Bener Meriah No. 1 Tahun 2024 jo. No. 3 Tahun 2025, dan Perbup No. 1 Tahun 2025, sanksi keterlambatan pembayaran PBB adalah bunga sebesar 1% per bulan dari pokok pajak terutang, dengan batas maksimal 24 bulan (24%). Denda dihitung otomatis sejak tanggal 1 Oktober.',
      'category': 'Denda & Ketentuan',
    },
    {
      'question': 'Kenapa tagihan saya tidak muncul saat memasukkan NOP?',
      'answer':
          'Hal ini umumnya disebabkan oleh beberapa hal: kesalahan memasukkan 18 digit NOP, data objek pajak baru yang masih dalam proses verifikasi oleh BPKPAD, atau sistem perbankan sedang mengalami sinkronisasi berkala. Anda dapat memeriksa kembali NOP di SPPT fisik lama atau menggunakan menu "Lapor Masalah".',
      'category': 'Tagihan',
    },
    {
      'question':
          'Bagaimana cara mendapatkan dan mencetak lembar e-SPPT resmi?',
      'answer':
          'Pilih menu "Cetak e-SPPT" pada beranda, masukkan NOP Anda dan pilih tahun pajak, lalu klik "Unduh PDF". Lembar e-SPPT resmi yang dilengkapi barcode autentikasi Pemkab Bener Meriah akan tersimpan di perangkat Anda dan dapat dicetak kapan saja.',
      'category': 'e-SPPT',
    },
    {
      'question': 'Bagaimana cara mengurus Balik Nama SPPT PBB (Mutasi)?',
      'answer':
          'Masuk ke menu "Mutasi PBB" di aplikasi, pilih jenis mutasi (Balik Nama Jual Beli / Waris), lengkapi data pemilik baru, dan lampirkan foto KTP pemohon, Sertifikat Tanah, serta Akta Jual Beli (AJB) atau Surat Keterangan Waris. Petugas BPKPAD akan memproses dan mengalihkan kepemilikan objek pajak.',
      'category': 'Mutasi',
    },
    {
      'question':
          'Apakah saya bisa mengajukan keringanan PBB jika pensiunan atau gagal panen?',
      'answer':
          'Bisa. Wajib pajak pensiunan, prasejahtera, atau pemilik lahan tani yang mengalami gagal panen/hama berhak mengajukan permohonan pengurangan pajak hingga 50%-75% dengan melampirkan Surat Pengantar Reje Kampung dan SK Pensiun/Keterangan Bencana ke BPKPAD paling lambat 3 bulan sejak SPPT terbit.',
      'category': 'Keringanan',
    },
    {
      'question':
          'Saldo m-banking saya sudah terpotong tapi status tagihan masih belum lunas?',
      'answer':
          'Sinkronisasi bank ke server daerah membutuhkan waktu sekitar 5-15 menit. Jika status tidak berubah setelah 1 jam, laporkan melalui menu "Lapor Masalah" pada kategori "Masalah Pembayaran" dengan melampirkan bukti mutasi/struk bank agar diverifikasi manual oleh petugas loket BPKPAD.',
      'category': 'Pembayaran',
    },
    {
      'question': 'Bagaimana cara mencari NOP jika SPPT lama hilang?',
      'answer':
          'Anda dapat melihat NOP pada arsip Sertifikat Tanah (bagian surat ukur), menanyakan kepada Reje Kampung yang mengelola buku DHKP desa, atau menghubungi Helpdesk BPKPAD Bener Meriah dengan menyertakan NIK dan alamat objek pajak Anda.',
      'category': 'Lupa NOP',
    },
  ];

  @override
  void initState() {
    super.initState();
    final safeInitialTab = widget.initialTab.clamp(0, 2);
    _tabController =
        TabController(length: 3, vsync: this, initialIndex: safeInitialTab);
    _tabController.addListener(() {
      if (mounted) setState(() {});
    });

    _searchController.addListener(() {
      if (mounted) {
        setState(
            () => _searchQuery = _searchController.text.trim().toLowerCase());
      }
    });

    _hitungSimulasiPbb();
    _simulasiTanahController.addListener(_hitungSimulasiPbb);
    _simulasiNjopTanahController.addListener(_hitungSimulasiPbb);
    _simulasiBangunanController.addListener(_hitungSimulasiPbb);
    _simulasiNjopBangunanController.addListener(_hitungSimulasiPbb);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    _simulasiTanahController.dispose();
    _simulasiNjopTanahController.dispose();
    _simulasiBangunanController.dispose();
    _simulasiNjopBangunanController.dispose();
    super.dispose();
  }

  void _hitungSimulasiPbb() {
    final luasTanah = double.tryParse(_simulasiTanahController.text) ?? 0;
    final njopTanahPerM2 =
        double.tryParse(_simulasiNjopTanahController.text) ?? 0;
    final luasBangunan = double.tryParse(_simulasiBangunanController.text) ?? 0;
    final njopBangunanPerM2 =
        double.tryParse(_simulasiNjopBangunanController.text) ?? 0;

    final totalNjopTanah = luasTanah * njopTanahPerM2;
    final totalNjopBangunan = luasBangunan * njopBangunanPerM2;
    final totalNjop = totalNjopTanah + totalNjopBangunan;

    final tarif = PbbTaxRules.tentukanTarif(
      totalNjop: totalNjop,
      isPanganTernak: _simulasiLahanPangan,
    );
    final totalPbb = PbbTaxRules.hitungPokokPbb(
      totalNjop: totalNjop,
      isPanganTernak: _simulasiLahanPangan,
    );

    if (mounted) {
      setState(() {
        _simulasiTarifAktif = tarif;
        _simulasiTotalPbb = totalPbb;
      });
    } else {
      _simulasiTarifAktif = tarif;
      _simulasiTotalPbb = totalPbb;
    }
  }

  List<TutorialItem> get _filteredTutorials {
    List<TutorialItem> list = _tutorials;
    if (_selectedTutorialCategory != 'Semua') {
      list =
          list.where((t) => t.kategori == _selectedTutorialCategory).toList();
    }
    if (_searchQuery.isNotEmpty) {
      list = list.where((t) {
        return t.judul.toLowerCase().contains(_searchQuery) ||
            t.ringkasan.toLowerCase().contains(_searchQuery) ||
            t.kategori.toLowerCase().contains(_searchQuery);
      }).toList();
    }
    return list;
  }

  List<Map<String, dynamic>> get _filteredRegulasi {
    if (_searchQuery.isEmpty) return _regulasiList;
    return _regulasiList.where((reg) {
      final judul = (reg['judul'] as String).toLowerCase();
      final ringkasan = (reg['ringkasan'] as String).toLowerCase();
      final konten = (reg['konten'] as List<String>).join(' ').toLowerCase();
      return judul.contains(_searchQuery) ||
          ringkasan.contains(_searchQuery) ||
          konten.contains(_searchQuery);
    }).toList();
  }

  List<Map<String, String>> get _filteredFaqs {
    if (_searchQuery.isEmpty) return _allFaqItems;
    return _allFaqItems.where((item) {
      final q = item['question']!.toLowerCase();
      final a = item['answer']!.toLowerCase();
      final c = (item['category'] ?? '').toLowerCase();
      return q.contains(_searchQuery) ||
          a.contains(_searchQuery) ||
          c.contains(_searchQuery);
    }).toList();
  }

  // ==========================================
  // HELPERS KONTAK
  // ==========================================
  Future<void> _launchWhatsApp() async {
    const phone = '6285260001234';
    final message = Uri.encodeComponent(
      'Halo Helpdesk BPKPAD Bener Meriah, saya ingin berkonsultasi mengenai panduan layanan PBB.',
    );
    final url = Uri.parse('https://wa.me/$phone?text=$message');
    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    } else {
      _showCopyContactDialog('085260001234', 'WhatsApp Resmi BPKPAD');
    }
  }

  Future<void> _launchCall() async {
    final url = Uri.parse('tel:064321123');
    if (await canLaunchUrl(url)) {
      await launchUrl(url);
    } else {
      _showCopyContactDialog('(0643) 21123', 'Call Center BPKPAD Bener Meriah');
    }
  }

  void _showCopyContactDialog(String phone, String title) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _BantuanPalette.cardSurface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(
          title,
          style: GoogleFonts.inter(
            fontSize: 15.5,
            fontWeight: FontWeight.w700,
            color: _BantuanPalette.deepBlack,
          ),
        ),
        content: Text(
          'Nomor kontak: $phone\nJam Kerja: Senin - Jumat (08:00 - 16:30 WIB)',
          style: GoogleFonts.inter(
            fontSize: 13,
            color: _BantuanPalette.textMuted,
            height: 1.45,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: phone));
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  backgroundColor: _BantuanPalette.oxfordNavy,
                  content: Text(
                    'Nomor kontak berhasil disalin!',
                    style: GoogleFonts.inter(
                      color: _BantuanPalette.textOnDark,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              );
            },
            child: Text(
              'Salin Nomor',
              style: GoogleFonts.inter(
                fontWeight: FontWeight.w700,
                color: _BantuanPalette.oxfordNavy,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx),
            style: ElevatedButton.styleFrom(
              backgroundColor: _BantuanPalette.gold,
              foregroundColor: _BantuanPalette.deepBlack,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: Text(
              'Tutup',
              style: GoogleFonts.inter(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // MODAL DETAIL TUTORIAL LENGKAP (BLACK & GOLD)
  // ==========================================
  void _showTutorialDetailSheet(TutorialItem tutorial) {
    final Set<int> checkedRequirements = {};

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setSheetState) {
          return Container(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.90,
            ),
            decoration: const BoxDecoration(
              color: _BantuanPalette.cardSurface,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: Column(
              children: [
                // Drag handle
                Container(
                  margin: const EdgeInsets.only(top: 12, bottom: 8),
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: _BantuanPalette.platinum,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),

                // Content scrollable
                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 10,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Header Badge, Icon & Close
                        Row(
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: _BantuanPalette.oxfordNavy,
                                borderRadius: BorderRadius.circular(11),
                              ),
                              child: Icon(
                                tutorial.icon,
                                size: 19,
                                color: _BantuanPalette.gold,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: _BantuanPalette.gold
                                    .withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: _BantuanPalette.gold
                                      .withValues(alpha: 0.45),
                                ),
                              ),
                              child: Text(
                                tutorial.kategori.toUpperCase(),
                                style: GoogleFonts.inter(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: _BantuanPalette.goldDark,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Row(
                              children: [
                                const Icon(
                                  LucideIcons.clock,
                                  size: 14,
                                  color: _BantuanPalette.textMuted,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  tutorial.durasi,
                                  style: GoogleFonts.inter(
                                    fontSize: 11.5,
                                    color: _BantuanPalette.textMuted,
                                  ),
                                ),
                              ],
                            ),
                            const Spacer(),
                            GestureDetector(
                              onTap: () => Navigator.pop(ctx),
                              child: Container(
                                width: 34,
                                height: 34,
                                decoration: BoxDecoration(
                                  color: _BantuanPalette.tileSoft,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: _BantuanPalette.platinum,
                                  ),
                                ),
                                child: const Icon(
                                  LucideIcons.x,
                                  size: 16,
                                  color: _BantuanPalette.oxfordNavy,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),

                        // Judul & Ringkasan
                        Text(
                          tutorial.judul,
                          style: GoogleFonts.inter(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: _BantuanPalette.deepBlack,
                            height: 1.3,
                            letterSpacing: -0.2,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          tutorial.ringkasan,
                          style: GoogleFonts.inter(
                            fontSize: 12.5,
                            color: _BantuanPalette.textMuted,
                            height: 1.5,
                          ),
                        ),
                        const SizedBox(height: 18),

                        // Checklist Dokumen & Syarat
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: _BantuanPalette.tileSoft,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: _BantuanPalette.platinum),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 28,
                                    height: 28,
                                    decoration: BoxDecoration(
                                      color: _BantuanPalette.oxfordNavy,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: const Icon(
                                      LucideIcons.listChecks,
                                      color: _BantuanPalette.gold,
                                      size: 15,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      'Berkas & Syarat yang Disiapkan',
                                      style: GoogleFonts.inter(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color: _BantuanPalette.deepBlack,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              ...List.generate(
                                tutorial.berkasDibutuhkan.length,
                                (idx) {
                                  final isChecked =
                                      checkedRequirements.contains(idx);
                                  return GestureDetector(
                                    onTap: () {
                                      setSheetState(() {
                                        if (isChecked) {
                                          checkedRequirements.remove(idx);
                                        } else {
                                          checkedRequirements.add(idx);
                                        }
                                      });
                                    },
                                    child: Padding(
                                      padding: const EdgeInsets.only(bottom: 9),
                                      child: Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Icon(
                                            isChecked
                                                ? LucideIcons.checkSquare
                                                : LucideIcons.square,
                                            size: 19,
                                            color: isChecked
                                                ? _BantuanPalette.oxfordNavy
                                                : _BantuanPalette.textMuted,
                                          ),
                                          const SizedBox(width: 10),
                                          Expanded(
                                            child: Text(
                                              tutorial.berkasDibutuhkan[idx],
                                              style: GoogleFonts.inter(
                                                fontSize: 12,
                                                color: isChecked
                                                    ? _BantuanPalette.textMuted
                                                    : _BantuanPalette.deepBlack,
                                                decoration: isChecked
                                                    ? TextDecoration.lineThrough
                                                    : null,
                                                height: 1.4,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),

                        // Langkah demi Langkah
                        Row(
                          children: [
                            Container(
                              width: 4,
                              height: 16,
                              decoration: BoxDecoration(
                                color: _BantuanPalette.gold,
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Langkah demi Langkah',
                              style: GoogleFonts.inter(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w700,
                                color: _BantuanPalette.deepBlack,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),

                        ...tutorial.langkahLangkah.map((step) {
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  width: 30,
                                  height: 30,
                                  decoration: BoxDecoration(
                                    color: _BantuanPalette.oxfordNavy,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Center(
                                    child: Text(
                                      '${step.nomor}',
                                      style: GoogleFonts.inter(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w700,
                                        color: _BantuanPalette.gold,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        step.judul,
                                        style: GoogleFonts.inter(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                          color: _BantuanPalette.deepBlack,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        step.deskripsi,
                                        style: GoogleFonts.inter(
                                          fontSize: 12,
                                          color: _BantuanPalette.textMuted,
                                          height: 1.5,
                                        ),
                                      ),
                                      if (step.catatanKhusus != null) ...[
                                        const SizedBox(height: 8),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 7,
                                          ),
                                          decoration: BoxDecoration(
                                            color: _BantuanPalette.gold
                                                .withValues(alpha: 0.14),
                                            borderRadius:
                                                BorderRadius.circular(10),
                                            border: Border.all(
                                              color: _BantuanPalette.gold
                                                  .withValues(alpha: 0.4),
                                            ),
                                          ),
                                          child: Row(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              const Icon(
                                                LucideIcons.info,
                                                size: 15,
                                                color: _BantuanPalette.goldDark,
                                              ),
                                              const SizedBox(width: 8),
                                              Expanded(
                                                child: Text(
                                                  step.catatanKhusus!,
                                                  style: GoogleFonts.inter(
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.w500,
                                                    color: _BantuanPalette
                                                        .oxfordNavy,
                                                    height: 1.35,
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
                              ],
                            ),
                          );
                        }),

                        // Box Tips Penting (Oxford Navy accent)
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                _BantuanPalette.oxfordNavy,
                                _BantuanPalette.deepBlack,
                              ],
                            ),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(
                                LucideIcons.sparkles,
                                color: _BantuanPalette.gold,
                                size: 18,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'Tips Penting: ${tutorial.tipsPenting}',
                                  style: GoogleFonts.inter(
                                    fontSize: 12,
                                    color: _BantuanPalette.textOnDark,
                                    height: 1.45,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],
                    ),
                  ),
                ),

                // Bottom Action Button
                Container(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 18),
                  decoration: const BoxDecoration(
                    color: _BantuanPalette.cardSurface,
                    border: Border(
                      top: BorderSide(color: _BantuanPalette.platinum),
                    ),
                  ),
                  child: SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.pop(ctx);
                        if (tutorial.targetRoute != null) {
                          Navigator.pushNamed(context, tutorial.targetRoute!);
                        } else if (tutorial.targetScreen != null) {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => tutorial.targetScreen!,
                            ),
                          );
                        } else {
                          _launchWhatsApp();
                        }
                      },
                      icon: const Icon(LucideIcons.arrowRight, size: 18),
                      label: Text(tutorial.tombolAksiLabel),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _BantuanPalette.gold,
                        foregroundColor: _BantuanPalette.deepBlack,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        textStyle: GoogleFonts.inter(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  // ==========================================
  // WIDGET BUILDERS UTAMA
  // ==========================================

  @override
  Widget build(BuildContext context) {
    final content = SafeArea(
      child: Column(
        children: [
          _buildTopHeader(),
          const SizedBox(height: 6),
          _buildSearchBar(),
          const SizedBox(height: 12),
          _buildSegmentedTabBar(),
          const SizedBox(height: 8),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildTutorialTab(),
                _buildRegulasiTab(),
                _buildFaqTab(),
              ],
            ),
          ),
        ],
      ),
    );

    if (widget.isTabView) {
      return ColoredBox(
        color: _BantuanPalette.bgSoftWhite,
        child: content,
      );
    }

    return Scaffold(
      backgroundColor: _BantuanPalette.bgSoftWhite,
      body: content,
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  // ══════════════════════════════════════════
  // ── 1. Top Minimal Header (Gaya Dashboard) ──
  // ══════════════════════════════════════════
  Widget _buildTopHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Row(
        children: [
          GestureDetector(
            onTap: () {
              if (widget.isTabView && widget.onBackToHome != null) {
                widget.onBackToHome!();
              } else if (Navigator.canPop(context)) {
                Navigator.pop(context);
              } else {
                Navigator.pushReplacementNamed(context, '/dashboard');
              }
            },
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: _BantuanPalette.cardSurface,
                shape: BoxShape.circle,
                border: Border.all(color: _BantuanPalette.platinum, width: 1),
              ),
              child: const Icon(
                LucideIcons.arrowLeft,
                size: 18,
                color: _BantuanPalette.oxfordNavy,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Bantuan & Aturan PBB',
                  style: GoogleFonts.inter(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: _BantuanPalette.deepBlack,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  'Panduan, Qanun & Helpdesk BPKPAD',
                  style: GoogleFonts.inter(
                    fontSize: 11.5,
                    color: _BantuanPalette.textMuted,
                  ),
                ),
              ],
            ),
          ),
          Tooltip(
            message: 'WhatsApp Helpdesk BPKPAD',
            child: GestureDetector(
              onTap: _launchWhatsApp,
              child: Container(
                width: 40,
                height: 40,
                decoration: const BoxDecoration(
                  color: _BantuanPalette.oxfordNavy,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  LucideIcons.messageSquare,
                  size: 18,
                  color: _BantuanPalette.gold,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════
  // ── 2. Search Bar (Gaya Pill Dashboard) ──
  // ══════════════════════════════════════════
  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        height: 46,
        decoration: BoxDecoration(
          color: _BantuanPalette.cardSurface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _BantuanPalette.platinum, width: 1),
        ),
        child: TextField(
          controller: _searchController,
          style: GoogleFonts.inter(
            fontSize: 13,
            color: _BantuanPalette.deepBlack,
          ),
          decoration: InputDecoration(
            isDense: true,
            hintText: 'Cari tata cara, aturan, NOP, atau FAQ...',
            hintStyle: GoogleFonts.inter(
              fontSize: 12.5,
              color: _BantuanPalette.textMuted,
            ),
            prefixIcon: const Icon(
              LucideIcons.search,
              size: 17,
              color: _BantuanPalette.textMuted,
            ),
            suffixIcon: _searchQuery.isNotEmpty
                ? IconButton(
                    icon: const Icon(
                      LucideIcons.x,
                      size: 16,
                      color: _BantuanPalette.textMuted,
                    ),
                    onPressed: () => _searchController.clear(),
                  )
                : null,
            border: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(vertical: 13),
          ),
        ),
      ),
    );
  }

  // ══════════════════════════════════════════
  // ── 3. Segmented Pill Tab Switcher ──
  // ══════════════════════════════════════════
  Widget _buildSegmentedTabBar() {
    final tabs = [
      (LucideIcons.graduationCap, 'Tutorial'),
      (LucideIcons.scale, 'Aturan'),
      (LucideIcons.lifeBuoy, 'FAQ'),
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: _BantuanPalette.tileSoft,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _BantuanPalette.platinum),
        ),
        child: Row(
          children: List.generate(tabs.length, (index) {
            final bool isActive = _tabController.index == index;
            return Expanded(
              child: GestureDetector(
                onTap: () => _tabController.animateTo(index),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(vertical: 9),
                  decoration: BoxDecoration(
                    color: isActive
                        ? _BantuanPalette.oxfordNavy
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        tabs[index].$1,
                        size: 15,
                        color: isActive
                            ? _BantuanPalette.gold
                            : _BantuanPalette.oxfordNavy,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        tabs[index].$2,
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight:
                              isActive ? FontWeight.w700 : FontWeight.w600,
                          color: isActive
                              ? _BantuanPalette.textOnDark
                              : _BantuanPalette.oxfordNavy,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }

  // ==========================================
  // TAB 1: TUTORIAL & TATA CARA
  // ==========================================
  Widget _buildTutorialTab() {
    final list = _filteredTutorials;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Hero Banner Dark
          Container(
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  _BantuanPalette.oxfordNavy,
                  _BantuanPalette.deepBlack,
                ],
              ),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: _BantuanPalette.deepBlack.withValues(alpha: 0.14),
                  blurRadius: 16,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Stack(
                children: [
                  Positioned(
                    right: -28,
                    top: -28,
                    child: Container(
                      width: 120,
                      height: 120,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _BantuanPalette.gold.withValues(alpha: 0.14),
                      ),
                    ),
                  ),
                  Positioned(
                    right: 16,
                    top: 18,
                    child: Icon(
                      LucideIcons.bookOpen,
                      size: 52,
                      color: _BantuanPalette.gold.withValues(alpha: 0.14),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: _BantuanPalette.gold.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color:
                                  _BantuanPalette.gold.withValues(alpha: 0.4),
                            ),
                          ),
                          child: Text(
                            'PANDUAN INTERAKTIF',
                            style: GoogleFonts.inter(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w700,
                              color: _BantuanPalette.gold,
                              letterSpacing: 0.6,
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Tata Cara Layanan PBB-P2',
                          style: GoogleFonts.inter(
                            fontSize: 16.5,
                            fontWeight: FontWeight.w700,
                            color: _BantuanPalette.textOnDark,
                            letterSpacing: -0.2,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          'Pilih salah satu panduan di bawah untuk melihat checklist berkas syarat dan langkah lengkap layanan.',
                          style: GoogleFonts.inter(
                            fontSize: 11.5,
                            color: _BantuanPalette.textOnDarkMuted,
                            height: 1.45,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Category Filter Pills
          SizedBox(
            height: 36,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _tutorialCategories.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final kat = _tutorialCategories[index];
                final isSelected = _selectedTutorialCategory == kat;
                return GestureDetector(
                  onTap: () => setState(() => _selectedTutorialCategory = kat),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: isSelected
                          ? _BantuanPalette.oxfordNavy
                          : _BantuanPalette.tileSoft,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: isSelected
                            ? _BantuanPalette.oxfordNavy
                            : _BantuanPalette.platinum,
                      ),
                    ),
                    child: Text(
                      kat,
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight:
                            isSelected ? FontWeight.w700 : FontWeight.w600,
                        color: isSelected
                            ? _BantuanPalette.gold
                            : _BantuanPalette.oxfordNavy,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 16),

          if (list.isEmpty)
            _buildEmptySearchCard(
              'Tutorial tidak ditemukan',
              'Coba gunakan kata kunci lain atau pilih kategori "Semua".',
            )
          else
            ...list.map((item) => _buildTutorialCard(item)),
        ],
      ),
    );
  }

  Widget _buildTutorialCard(TutorialItem item) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: _BantuanPalette.cardSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _BantuanPalette.platinum),
        boxShadow: [
          BoxShadow(
            color: _BantuanPalette.deepBlack.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => _showTutorialDetailSheet(item),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Ikon biru gelap garis kuning emas
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: _BantuanPalette.oxfordNavy,
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: Icon(
                        item.icon,
                        color: _BantuanPalette.gold,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2.5,
                                ),
                                decoration: BoxDecoration(
                                  color: _BantuanPalette.gold
                                      .withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(
                                    color: _BantuanPalette.gold
                                        .withValues(alpha: 0.4),
                                  ),
                                ),
                                child: Text(
                                  item.kategori,
                                  style: GoogleFonts.inter(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: _BantuanPalette.goldDark,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                '• ${item.durasi}',
                                style: GoogleFonts.inter(
                                  fontSize: 11,
                                  color: _BantuanPalette.textMuted,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 5),
                          Text(
                            item.judul,
                            style: GoogleFonts.inter(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: _BantuanPalette.deepBlack,
                              height: 1.25,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  item.ringkasan,
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    color: _BantuanPalette.textMuted,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 12),
                Container(height: 1, color: _BantuanPalette.platinum),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          LucideIcons.listChecks,
                          size: 14,
                          color: _BantuanPalette.oxfordNavy,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          '${item.langkahLangkah.length} Langkah Panduan',
                          style: GoogleFonts.inter(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: _BantuanPalette.oxfordNavy,
                          ),
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: _BantuanPalette.oxfordNavy,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Pelajari',
                            style: GoogleFonts.inter(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: _BantuanPalette.gold,
                            ),
                          ),
                          const SizedBox(width: 4),
                          const Icon(
                            LucideIcons.arrowRight,
                            size: 13,
                            color: _BantuanPalette.gold,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ==========================================
  // TAB 2: ATURAN & REGULASI RESMI
  // ==========================================
  Widget _buildRegulasiTab() {
    final currencyFormatter = NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    );
    final regulasiList = _filteredRegulasi;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Hero Banner Qanun Bener Meriah
          Container(
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  _BantuanPalette.oxfordNavy,
                  _BantuanPalette.deepBlack,
                ],
              ),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: _BantuanPalette.deepBlack.withValues(alpha: 0.14),
                  blurRadius: 16,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Stack(
                children: [
                  Positioned(
                    right: -28,
                    top: -28,
                    child: Container(
                      width: 120,
                      height: 120,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _BantuanPalette.gold.withValues(alpha: 0.14),
                      ),
                    ),
                  ),
                  Positioned(
                    right: 16,
                    top: 18,
                    child: Icon(
                      LucideIcons.shieldCheck,
                      size: 52,
                      color: _BantuanPalette.gold.withValues(alpha: 0.14),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: _BantuanPalette.gold.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color:
                                  _BantuanPalette.gold.withValues(alpha: 0.4),
                            ),
                          ),
                          child: Text(
                            'PAYUNG HUKUM RESMI',
                            style: GoogleFonts.inter(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w700,
                              color: _BantuanPalette.gold,
                              letterSpacing: 0.6,
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Regulasi PBB-P2 Bener Meriah',
                          style: GoogleFonts.inter(
                            fontSize: 16.5,
                            fontWeight: FontWeight.w700,
                            color: _BantuanPalette.textOnDark,
                            letterSpacing: -0.2,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          'Mengacu pada UU No. 1/2022 (HKPD), PP No. 35/2023, Qanun Bener Meriah No. 1/2024 jo. No. 3/2025, dan Perbup No. 1/2025.',
                          style: GoogleFonts.inter(
                            fontSize: 11.5,
                            color: _BantuanPalette.textOnDarkMuted,
                            height: 1.45,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),

          // Mini Kalkulator Simulator PBB
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: _BantuanPalette.cardSurface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: _BantuanPalette.platinum),
              boxShadow: [
                BoxShadow(
                  color: _BantuanPalette.deepBlack.withValues(alpha: 0.03),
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
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: _BantuanPalette.oxfordNavy,
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: const Icon(
                        LucideIcons.calculator,
                        color: _BantuanPalette.gold,
                        size: 19,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Simulasi Hitung PBB-P2',
                            style: GoogleFonts.inter(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                              color: _BantuanPalette.deepBlack,
                            ),
                          ),
                          Text(
                            'Estimasi tagihan berdasarkan Qanun resmi',
                            style: GoogleFonts.inter(
                              fontSize: 11,
                              color: _BantuanPalette.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 14),
                  child: Divider(height: 1, color: _BantuanPalette.platinum),
                ),

                // Inputs
                Row(
                  children: [
                    Expanded(
                      child: _buildSimulasiInputField(
                        controller: _simulasiTanahController,
                        label: 'Luas Tanah (m²)',
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildSimulasiInputField(
                        controller: _simulasiNjopTanahController,
                        label: 'NJOP Tanah/m² (Rp)',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _buildSimulasiInputField(
                        controller: _simulasiBangunanController,
                        label: 'Luas Bangunan (m²)',
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildSimulasiInputField(
                        controller: _simulasiNjopBangunanController,
                        label: 'NJOP Bangunan/m² (Rp)',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                InkWell(
                  onTap: () {
                    setState(() {
                      _simulasiLahanPangan = !_simulasiLahanPangan;
                    });
                    _hitungSimulasiPbb();
                  },
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: _BantuanPalette.tileSoft,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: _simulasiLahanPangan
                            ? _BantuanPalette.gold
                            : _BantuanPalette.platinum,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          _simulasiLahanPangan
                              ? LucideIcons.checkSquare
                              : LucideIcons.square,
                          size: 16,
                          color: _BantuanPalette.oxfordNavy,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Lahan Produksi Pangan / Ternak (Tarif Khusus 0,08%)',
                            style: GoogleFonts.inter(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: _BantuanPalette.deepBlack,
                            ),
                          ),
                        ),
                        Text(
                          PbbTaxRules.formatTarifLabel(_simulasiTarifAktif),
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: _BantuanPalette.goldDark,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                // Hasil Simulasi Card (Dark Oxford Navy → Deep Black + Gold)
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        _BantuanPalette.oxfordNavy,
                        _BantuanPalette.deepBlack,
                      ],
                    ),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Estimasi PBB Terutang',
                              style: GoogleFonts.inter(
                                fontSize: 11,
                                color: _BantuanPalette.textOnDarkMuted,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              currencyFormatter.format(_simulasiTotalPbb),
                              style: GoogleFonts.inter(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: _BantuanPalette.gold,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: _BantuanPalette.gold.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: _BantuanPalette.gold.withValues(alpha: 0.4),
                          ),
                        ),
                        child: Text(
                          'NJOP-TKP Rp 10 Jt',
                          style: GoogleFonts.inter(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: _BantuanPalette.gold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Section Title Daftar Regulasi
          Row(
            children: [
              Container(
                width: 4,
                height: 16,
                decoration: BoxDecoration(
                  color: _BantuanPalette.gold,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'Ketentuan & Regulasi PBB-P2',
                style: GoogleFonts.inter(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: _BantuanPalette.deepBlack,
                  letterSpacing: -0.2,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          if (regulasiList.isEmpty)
            _buildEmptySearchCard(
              'Regulasi tidak ditemukan',
              'Coba kata kunci lain untuk mencari aturan PBB.',
            )
          else
            ...regulasiList.map((reg) {
              return Container(
                margin: const EdgeInsets.only(bottom: 14),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: _BantuanPalette.cardSurface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: _BantuanPalette.platinum),
                  boxShadow: [
                    BoxShadow(
                      color: _BantuanPalette.deepBlack.withValues(alpha: 0.03),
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
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: _BantuanPalette.oxfordNavy,
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: Icon(
                            reg['icon'] as IconData,
                            color: _BantuanPalette.gold,
                            size: 18,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            reg['judul'] as String,
                            style: GoogleFonts.inter(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: _BantuanPalette.deepBlack,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    ...(reg['konten'] as List<String>).map((text) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Text(
                          text,
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            color: _BantuanPalette.deepBlack
                                .withValues(alpha: 0.78),
                            height: 1.5,
                          ),
                        ),
                      );
                    }),
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        color: _BantuanPalette.tileSoft,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: _BantuanPalette.platinum),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 3,
                            height: 28,
                            margin: const EdgeInsets.only(top: 2, right: 9),
                            decoration: BoxDecoration(
                              color: _BantuanPalette.gold,
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                          Expanded(
                            child: Text(
                              'Poin Inti: ${reg['ringkasan']}',
                              style: GoogleFonts.inter(
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                                color: _BantuanPalette.oxfordNavy,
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
            }),
        ],
      ),
    );
  }

  Widget _buildSimulasiInputField({
    required TextEditingController controller,
    required String label,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: _BantuanPalette.oxfordNavy,
          ),
        ),
        const SizedBox(height: 5),
        TextFormField(
          controller: controller,
          keyboardType: TextInputType.number,
          style: GoogleFonts.inter(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: _BantuanPalette.deepBlack,
          ),
          decoration: InputDecoration(
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 11,
              vertical: 10,
            ),
            filled: true,
            fillColor: _BantuanPalette.tileSoft,
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: _BantuanPalette.platinum),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: _BantuanPalette.oxfordNavy,
                width: 1.4,
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ==========================================
  // TAB 3: FAQ & HELPDESK
  // ==========================================
  Widget _buildFaqTab() {
    final faqs = _filteredFaqs;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Quick Ticket Hero Action Card
          GestureDetector(
            onTap: () => Navigator.pushNamed(context, '/lapor-masalah'),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    _BantuanPalette.oxfordNavy,
                    _BantuanPalette.deepBlack,
                  ],
                ),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: _BantuanPalette.deepBlack.withValues(alpha: 0.14),
                    blurRadius: 16,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: _BantuanPalette.gold.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: _BantuanPalette.gold.withValues(alpha: 0.4),
                      ),
                    ),
                    child: const Icon(
                      LucideIcons.clipboardList,
                      color: _BantuanPalette.gold,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Pusat Pengaduan & Tiket',
                          style: GoogleFonts.inter(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: _BantuanPalette.textOnDark,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Ajukan keluhan atau pantau tindak lanjut pengaduan oleh BPKPAD',
                          style: GoogleFonts.inter(
                            fontSize: 11.5,
                            color: _BantuanPalette.textOnDarkMuted,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    width: 32,
                    height: 32,
                    decoration: const BoxDecoration(
                      color: _BantuanPalette.gold,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      LucideIcons.chevronRight,
                      size: 16,
                      color: _BantuanPalette.deepBlack,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),

          // FAQ Section Header
          Row(
            children: [
              Container(
                width: 4,
                height: 16,
                decoration: BoxDecoration(
                  color: _BantuanPalette.gold,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'Pertanyaan Sering Diajukan (FAQ)',
                style: GoogleFonts.inter(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: _BantuanPalette.deepBlack,
                  letterSpacing: -0.2,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          if (faqs.isEmpty)
            _buildEmptySearchCard(
              'Pertanyaan tidak ditemukan',
              'Coba gunakan kata kunci pencarian lain.',
            )
          else
            ...List.generate(faqs.length, (index) {
              final faq = faqs[index];
              final isExpanded = _expandedFaqIndices.contains(index);

              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                decoration: BoxDecoration(
                  color: _BantuanPalette.cardSurface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isExpanded
                        ? _BantuanPalette.oxfordNavy.withValues(alpha: 0.35)
                        : _BantuanPalette.platinum,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: _BantuanPalette.deepBlack.withValues(alpha: 0.025),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () {
                      setState(() {
                        if (isExpanded) {
                          _expandedFaqIndices.remove(index);
                        } else {
                          _expandedFaqIndices.add(index);
                        }
                      });
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(15),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    if (faq['category'] != null) ...[
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 7,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: _BantuanPalette.gold
                                              .withValues(alpha: 0.16),
                                          borderRadius:
                                              BorderRadius.circular(6),
                                        ),
                                        child: Text(
                                          faq['category']!,
                                          style: GoogleFonts.inter(
                                            fontSize: 9.5,
                                            fontWeight: FontWeight.w700,
                                            color: _BantuanPalette.goldDark,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                    ],
                                    Text(
                                      faq['question']!,
                                      style: GoogleFonts.inter(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color: _BantuanPalette.deepBlack,
                                        height: 1.35,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 10),
                              Container(
                                width: 28,
                                height: 28,
                                decoration: BoxDecoration(
                                  color: isExpanded
                                      ? _BantuanPalette.oxfordNavy
                                      : _BantuanPalette.tileSoft,
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  isExpanded
                                      ? LucideIcons.chevronUp
                                      : LucideIcons.chevronDown,
                                  size: 15,
                                  color: isExpanded
                                      ? _BantuanPalette.gold
                                      : _BantuanPalette.oxfordNavy,
                                ),
                              ),
                            ],
                          ),
                          if (isExpanded) ...[
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 10),
                              child: Divider(
                                height: 1,
                                color: _BantuanPalette.platinum,
                              ),
                            ),
                            Text(
                              faq['answer']!,
                              style: GoogleFonts.inter(
                                fontSize: 12.2,
                                color: _BantuanPalette.textMuted,
                                height: 1.5,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }),

          const SizedBox(height: 20),

          // Kanal Kontak Helpdesk
          Row(
            children: [
              Container(
                width: 4,
                height: 16,
                decoration: BoxDecoration(
                  color: _BantuanPalette.gold,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'Kontak Helpdesk Resmi BPKPAD',
                style: GoogleFonts.inter(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: _BantuanPalette.deepBlack,
                  letterSpacing: -0.2,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _launchWhatsApp,
                  icon: const Icon(LucideIcons.messageSquare, size: 17),
                  label: const Text('WhatsApp Resmi'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _BantuanPalette.gold,
                    foregroundColor: _BantuanPalette.deepBlack,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    textStyle: GoogleFonts.inter(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _launchCall,
                  icon: const Icon(
                    LucideIcons.phone,
                    size: 17,
                    color: _BantuanPalette.gold,
                  ),
                  label: const Text('(0643) 21123'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _BantuanPalette.oxfordNavy,
                    foregroundColor: _BantuanPalette.textOnDark,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    textStyle: GoogleFonts.inter(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Info Kantor Fisik
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: _BantuanPalette.cardSurface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: _BantuanPalette.platinum),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: _BantuanPalette.oxfordNavy,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: const Icon(
                    LucideIcons.mapPin,
                    size: 18,
                    color: _BantuanPalette.gold,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Kantor BPKPAD Kabupaten Bener Meriah',
                        style: GoogleFonts.inter(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: _BantuanPalette.deepBlack,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Komplek Perkantoran Pemkab Bener Meriah, Serule Kayu, Kec. Bukit, Kab. Bener Meriah, Aceh (Jam Layanan: 08:00 - 16:30 WIB)',
                        style: GoogleFonts.inter(
                          fontSize: 11.5,
                          color: _BantuanPalette.textMuted,
                          height: 1.45,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptySearchCard(String title, String subtitle) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
      decoration: BoxDecoration(
        color: _BantuanPalette.cardSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _BantuanPalette.platinum),
      ),
      child: Column(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: _BantuanPalette.oxfordNavy,
              borderRadius: BorderRadius.circular(13),
            ),
            child: const Icon(
              LucideIcons.searchX,
              size: 22,
              color: _BantuanPalette.gold,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            style: GoogleFonts.inter(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: _BantuanPalette.deepBlack,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              fontSize: 12,
              color: _BantuanPalette.textMuted,
            ),
          ),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════
  // ── 4. Bottom Navigation Bar (Active Pill Style - Dashboard) ──
  // ══════════════════════════════════════════
  Widget _buildBottomNav() {
    return Container(
      decoration: const BoxDecoration(
        color: _BantuanPalette.cardSurface,
        border: Border(
          top: BorderSide(color: _BantuanPalette.platinum, width: 1.0),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildNavItem(0, LucideIcons.home, 'Beranda', () {
                if (Navigator.canPop(context)) {
                  Navigator.pop(context);
                } else {
                  Navigator.pushReplacementNamed(context, '/dashboard');
                }
              }),
              _buildNavItem(1, LucideIcons.receipt, 'Tagihan', () {
                Navigator.pushReplacementNamed(context, '/bayar');
              }),
              _buildNavItem(2, LucideIcons.headphones, 'Bantuan', () {}),
              _buildNavItem(3, LucideIcons.user, 'Akun', () {
                Navigator.pushReplacementNamed(context, '/profil');
              }),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(
    int index,
    IconData icon,
    String label,
    VoidCallback onTap,
  ) {
    final bool isActive = _currentNavIndex == index;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
        decoration: BoxDecoration(
          color: isActive ? _BantuanPalette.oxfordNavy : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 19,
              color:
                  isActive ? _BantuanPalette.gold : _BantuanPalette.textMuted,
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 10.5,
                fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                color: isActive
                    ? _BantuanPalette.textOnDark
                    : _BantuanPalette.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
