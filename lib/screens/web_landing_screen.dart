import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pbb_mobile/widgets/app_logo.dart';

class _LandingPalette {
  static const Color bgSoftWhite = Color(0xFFF6F7F6);
  static const Color cardSurface = Color(0xFFFFFFFF);
  static const Color border = Color(0xFFE5E7EB);
  static const Color oxfordNavy = Color(0xFF14213D);
  static const Color navyLight = Color(0xFF1F3258);
  static const Color gold = Color(0xFFFCA311);
  static const Color goldSoft = Color(0xFFFFF4DE);
  static const Color textDark = Color(0xFF111827);
  static const Color textMuted = Color(0xFF6B7280);
  static const Color textOnDark = Color(0xFFF9FAFB);
  static const Color textOnDarkMuted = Color(0xFFCBD5E1);
}

class WebLandingScreen extends StatelessWidget {
  const WebLandingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isDesktop = screenWidth >= 900;

    return Scaffold(
      backgroundColor: _LandingPalette.bgSoftWhite,
      body: Column(
        children: [
          _buildNavbar(context, isDesktop),
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  _buildHeroSection(context, isDesktop),
                  _buildPortalSection(context, isDesktop),
                  _buildFooter(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNavbar(BuildContext context, bool isDesktop) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: _LandingPalette.cardSurface,
        border: Border(
          bottom: BorderSide(color: _LandingPalette.border, width: 1),
        ),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1140),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: isDesktop ? 32 : 20,
              vertical: 16,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const LogoBenerMeriah(width: 40, height: 40),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'PBB-P2 Digital',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: _LandingPalette.oxfordNavy,
                          ),
                        ),
                        Text(
                          'BPKPAD Kabupaten Bener Meriah',
                          style: GoogleFonts.inter(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w500,
                            color: _LandingPalette.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                if (isDesktop)
                  Row(
                    children: [
                      OutlinedButton.icon(
                        onPressed: () => Navigator.pushNamed(context, '/login'),
                        icon: const Icon(LucideIcons.user, size: 16),
                        label: const Text('Wajib Pajak'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: _LandingPalette.oxfordNavy,
                          side: const BorderSide(
                            color: _LandingPalette.oxfordNavy,
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 12,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          textStyle: GoogleFonts.inter(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      ElevatedButton.icon(
                        onPressed: () =>
                            Navigator.pushNamed(context, '/admin-login'),
                        icon: const Icon(LucideIcons.shieldCheck, size: 16),
                        label: const Text('Portal Admin'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _LandingPalette.oxfordNavy,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 12,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          textStyle: GoogleFonts.inter(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                          ),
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

  Widget _buildHeroSection(BuildContext context, bool isDesktop) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [_LandingPalette.oxfordNavy, _LandingPalette.navyLight],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1140),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: isDesktop ? 32 : 20,
              vertical: isDesktop ? 56 : 40,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: _LandingPalette.gold.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: _LandingPalette.gold.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        LucideIcons.landmark,
                        size: 14,
                        color: _LandingPalette.gold,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Layanan Resmi BPKPAD Kabupaten Bener Meriah',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: _LandingPalette.gold,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'Sistem Informasi Pelayanan & Pengelolaan\nPBB-P2 Kabupaten Bener Meriah',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: isDesktop ? 36 : 24,
                    fontWeight: FontWeight.w800,
                    height: 1.25,
                    color: _LandingPalette.textOnDark,
                  ),
                ),
                const SizedBox(height: 14),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 720),
                  child: Text(
                    'Silakan pilih portal layanan sesuai peran Anda untuk mengakses pengelolaan administrasi petugas BPKPAD atau layanan pembayaran serta informasi PBB-P2 bagi Wajib Pajak.',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.inter(
                      fontSize: isDesktop ? 15.5 : 14,
                      height: 1.6,
                      color: _LandingPalette.textOnDarkMuted,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPortalSection(BuildContext context, bool isDesktop) {
    final adminCard = _PortalCard(
      badgeText: 'Khusus Petugas BPKPAD',
      badgeColor: _LandingPalette.gold,
      badgeBg: _LandingPalette.goldSoft,
      icon: LucideIcons.shieldCheck,
      iconBg: _LandingPalette.oxfordNavy,
      iconColor: _LandingPalette.gold,
      title: 'Portal Administrator',
      subtitle:
          'Dashboard operasional untuk pengelolaan data objek pajak, verifikasi pengajuan, cetak e-SPPT, dan rekapitulasi penerimaan daerah.',
      features: const [
        'Kelola Data Objek Pajak & Penetapan SPPT',
        'Verifikasi Pengajuan Objek Baru & Mutasi',
        'Monitoring Riwayat & Rekapitulasi Pendapatan',
        'Pengelolaan Tiket Bantuan Layanan',
      ],
      buttonLabel: 'Masuk Portal Admin',
      buttonBg: _LandingPalette.oxfordNavy,
      buttonFg: Colors.white,
      isHighlighted: true,
      onPressed: () => Navigator.pushNamed(context, '/admin-login'),
    );

    final userCard = _PortalCard(
      badgeText: 'Layanan Masyarakat',
      badgeColor: _LandingPalette.oxfordNavy,
      badgeBg: const Color(0xFFE8EEF8),
      icon: LucideIcons.users,
      iconBg: const Color(0xFFE8EEF8),
      iconColor: _LandingPalette.oxfordNavy,
      title: 'Portal Wajib Pajak',
      subtitle:
          'Akses mandiri bagi Wajib Pajak untuk memeriksa tagihan PBB-P2, melakukan pembayaran digital, mengunduh e-SPPT, dan mengajukan layanan.',
      features: const [
        'Cek Tagihan & Rincian Denda PBB-P2',
        'Pembayaran Online via QRIS & E-Wallet',
        'Unduh & Cetak e-SPPT Resmi',
        'Pengajuan Objek Baru, Mutasi & Lapor Masalah',
      ],
      buttonLabel: 'Masuk sebagai Wajib Pajak',
      buttonBg: _LandingPalette.gold,
      buttonFg: _LandingPalette.oxfordNavy,
      isHighlighted: false,
      onPressed: () => Navigator.pushNamed(context, '/login'),
      secondaryAction: TextButton(
        onPressed: () => Navigator.pushNamed(context, '/daftar'),
        child: Text(
          'Belum punya akun? Daftar Wajib Pajak',
          style: GoogleFonts.inter(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: _LandingPalette.oxfordNavy,
            decoration: TextDecoration.underline,
          ),
        ),
      ),
    );

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1140),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: isDesktop ? 32 : 20,
            vertical: isDesktop ? 44 : 28,
          ),
          child: isDesktop
              ? IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(child: adminCard),
                      const SizedBox(width: 24),
                      Expanded(child: userCard),
                    ],
                  ),
                )
              : Column(
                  children: [
                    adminCard,
                    const SizedBox(height: 20),
                    userCard,
                  ],
                ),
        ),
      ),
    );
  }

  Widget _buildFooter() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      decoration: const BoxDecoration(
        border: Border(
          top: BorderSide(color: _LandingPalette.border, width: 1),
        ),
      ),
      child: Text(
        '© 2026 BPKPAD Kabupaten Bener Meriah • Sistem Informasi PBB-P2 Digital',
        textAlign: TextAlign.center,
        style: GoogleFonts.inter(
          fontSize: 12.5,
          color: _LandingPalette.textMuted,
        ),
      ),
    );
  }
}

class _PortalCard extends StatelessWidget {
  final String badgeText;
  final Color badgeColor;
  final Color badgeBg;
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String title;
  final String subtitle;
  final List<String> features;
  final String buttonLabel;
  final Color buttonBg;
  final Color buttonFg;
  final bool isHighlighted;
  final VoidCallback onPressed;
  final Widget? secondaryAction;

  const _PortalCard({
    required this.badgeText,
    required this.badgeColor,
    required this.badgeBg,
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.features,
    required this.buttonLabel,
    required this.buttonBg,
    required this.buttonFg,
    required this.isHighlighted,
    required this.onPressed,
    this.secondaryAction,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: _LandingPalette.cardSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isHighlighted
              ? _LandingPalette.oxfordNavy.withValues(alpha: 0.35)
              : _LandingPalette.border,
          width: isHighlighted ? 1.6 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: iconBg,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(icon, color: iconColor, size: 26),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: badgeBg,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      badgeText,
                      style: GoogleFonts.inter(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: badgeColor == _LandingPalette.gold
                            ? const Color(0xFF9A5B00)
                            : badgeColor,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Text(
                title,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: _LandingPalette.textDark,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                subtitle,
                style: GoogleFonts.inter(
                  fontSize: 13.5,
                  height: 1.55,
                  color: _LandingPalette.textMuted,
                ),
              ),
              const SizedBox(height: 20),
              ...features.map(
                (item) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(top: 2),
                        child: Icon(
                          LucideIcons.circleCheck,
                          size: 16,
                          color: _LandingPalette.oxfordNavy,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          item,
                          style: GoogleFonts.inter(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w500,
                            color: _LandingPalette.textDark,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          Column(
            children: [
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  onPressed: onPressed,
                  icon: const Icon(LucideIcons.arrowRight, size: 18),
                  iconAlignment: IconAlignment.end,
                  label: Text(buttonLabel),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: buttonBg,
                    foregroundColor: buttonFg,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    textStyle: GoogleFonts.inter(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              if (secondaryAction != null) ...[
                const SizedBox(height: 8),
                Center(child: secondaryAction!),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
