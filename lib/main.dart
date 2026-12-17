import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:pbb_mobile/theme/app_theme.dart';
import 'package:pbb_mobile/screens/login_screen.dart';
import 'package:pbb_mobile/screens/admin_login_screen.dart';
import 'package:pbb_mobile/screens/web_landing_screen.dart';
import 'package:pbb_mobile/screens/daftar_screen.dart';
import 'package:pbb_mobile/screens/dashboard_screen.dart';
import 'package:pbb_mobile/screens/bantuan_layanan_screen.dart';
import 'package:pbb_mobile/screens/lokasi_bayar_screen.dart';
import 'package:pbb_mobile/screens/lapor_masalah_screen.dart';
import 'package:pbb_mobile/screens/bayar_screen.dart';
import 'package:pbb_mobile/screens/rincian_denda_screen.dart';
import 'package:pbb_mobile/screens/pembayaran_qris_screen.dart';
import 'package:pbb_mobile/screens/metode_pembayaran_screen.dart';
import 'package:pbb_mobile/screens/pembayaran_ewallet_screen.dart';
import 'package:pbb_mobile/screens/admin_objek_pajak_screen.dart';
import 'package:pbb_mobile/screens/admin_cetak_esppt_screen.dart';
import 'package:pbb_mobile/screens/admin_profil_screen.dart';
import 'package:pbb_mobile/screens/cetak_esppt_screen.dart';
import 'package:pbb_mobile/screens/riwayat_screen.dart';
import 'package:pbb_mobile/screens/profil_user_screen.dart';
import 'package:pbb_mobile/screens/layanan_hub_screen.dart';
import 'package:pbb_mobile/screens/admin_bantuan_layanan_screen.dart';

import 'package:pbb_mobile/screens/admin_riwayat_pembayaran_screen.dart';
import 'package:pbb_mobile/screens/admin_rekapitulasi_pendapatan_screen.dart';
import 'package:pbb_mobile/screens/admin_tambah_objek_pajak_screen.dart';
import 'package:pbb_mobile/screens/admin_pengajuan_objek_baru_screen.dart';
import 'package:pbb_mobile/screens/pengajuan_objek_baru_screen.dart';
import 'package:pbb_mobile/screens/mutasi_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('id_ID', null);
  
  // Inisialisasi Supabase
  await Supabase.initialize(
    url: 'https://hldghdteouvqprafbxop.supabase.co',
    anonKey: 'sb_publishable_hYdnC6skkJ08fdc22oey4w_xmIp5LhK',
  );

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
    ),
  );
  runApp(const PBBMobileApp());
}

class PBBMobileApp extends StatelessWidget {
  const PBBMobileApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: kIsWeb ? 'PBB-P2 BPKPAD Kabupaten Bener Meriah' : 'PBB Mobile',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      initialRoute: '/',
      routes: {
        '/': (context) =>
            kIsWeb ? const WebLandingScreen() : const LoginScreen(),
        '/admin': (context) => const AdminLoginScreen(),
        '/admin-login': (context) => const AdminLoginScreen(),
        '/login': (context) => const LoginScreen(),
        '/daftar': (context) => const DaftarScreen(),
        '/dashboard': (context) => const DashboardScreen(),
        '/bantuan-layanan': (context) => const BantuanLayananScreen(),
        '/lokasi-bayar': (context) => const LokasiBayarScreen(),
        '/lapor-masalah': (context) => const LaporMasalahScreen(),
        '/mutasi': (context) => const MutasiScreen(),
        '/bayar': (context) => const BayarScreen(),
        '/rincian-denda': (context) => const RincianDendaScreen(),
        '/pembayaran-qris': (context) => const PembayaranQrisScreen(),
        '/metode-pembayaran': (context) => const MetodePembayaranScreen(),
        '/pembayaran-ewallet': (context) => const PembayaranEwalletScreen(),
        '/pengajuan-objek-baru': (context) => const PengajuanObjekBaruScreen(),
        '/admin/objek-pajak': (context) => const AdminObjekPajakScreen(),
        '/admin/tambah-objek-pajak': (context) => const AdminTambahObjekPajakScreen(),
        '/admin/pengajuan-objek-baru': (context) => const AdminPengajuanObjekBaruScreen(),
        '/admin/bantuan-layanan': (context) => const AdminBantuanLayananScreen(),
        '/admin/riwayat-pembayaran': (context) => const AdminRiwayatPembayaranScreen(),
        '/admin/rekapitulasi-pendapatan': (context) => const AdminRekapitulasiPendapatanScreen(),
        '/admin/cetak-esppt': (context) => const AdminCetakEspptScreen(),
        '/admin/profil': (context) => const AdminProfilScreen(),
        '/cetak-esppt': (context) => const CetakEspptScreen(),
        '/riwayat': (context) => const RiwayatScreen(),
        '/layanan': (context) => const LayananHubScreen(),
        '/profil': (context) => const ProfilUserScreen(),
      },
    );
  }
}

