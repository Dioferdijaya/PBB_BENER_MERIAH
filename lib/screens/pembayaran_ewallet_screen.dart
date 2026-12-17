import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

class _EwalletPalette {
  static const Color bgSoftWhite = Color(0xFFF6F7F6);
  static const Color cardSurface = Color(0xFFFAFAFA);
  static const Color tileSoft = Color(0xFFECECEC);
  static const Color platinum = Color(0xFFE5E5E5);
  static const Color oxfordNavy = Color(0xFF14213D);
  static const Color deepBlack = Color(0xFF000000);
  static const Color gold = Color(0xFFFCA311);
  static const Color goldDark = Color(0xFFB87100);
  static const Color textMuted = Color(0xFF6B7280);
  static const Color textOnDark = Color(0xFFF2F2F2);
  static const Color textOnDarkMuted = Color(0xFFB8C0CC);
  static const Color success = Color(0xFF15803D);
  static const Color successSurface = Color(0xFFEDF7F0);
}

class _WalletOption {
  final int id;
  final String name;
  final String subtitle;
  final String balanceLabel;
  final String badge;
  final IconData icon;

  const _WalletOption({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.balanceLabel,
    required this.badge,
    required this.icon,
  });
}

class PembayaranEwalletScreen extends StatefulWidget {
  const PembayaranEwalletScreen({super.key});

  @override
  State<PembayaranEwalletScreen> createState() =>
      _PembayaranEwalletScreenState();
}

class _PembayaranEwalletScreenState extends State<PembayaranEwalletScreen> {
  static const String _dummyNop = '11.17.040.002.008-0142.0';

  static const List<_WalletOption> _connectedWallets = [
    _WalletOption(
      id: 0,
      name: 'GoPay',
      subtitle: 'Terhubung • Verifikasi Instan',
      balanceLabel: 'Saldo Rp 2.450.000',
      badge: 'Rekomendasi',
      icon: LucideIcons.wallet,
    ),
    _WalletOption(
      id: 1,
      name: 'OVO',
      subtitle: 'Terhubung • OVO Cash Aktif',
      balanceLabel: 'Saldo Rp 1.850.000',
      badge: 'Instan',
      icon: LucideIcons.creditCard,
    ),
    _WalletOption(
      id: 2,
      name: 'DANA',
      subtitle: 'Terhubung • Proteksi DANA',
      balanceLabel: 'Saldo Rp 2.120.000',
      badge: 'Bebas Ribet',
      icon: LucideIcons.smartphone,
    ),
  ];

  int _selectedWallet = 0; // 0 = GoPay, 1 = OVO, 2 = DANA
  bool _guideExpanded = true;

  String get _selectedWalletName => _connectedWallets[_selectedWallet].name;

  void _copyNop() {
    Clipboard.setData(const ClipboardData(text: _dummyNop));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'NOP $_dummyNop berhasil disalin',
          style: GoogleFonts.inter(
            fontSize: 12.5,
            fontWeight: FontWeight.w500,
            color: _EwalletPalette.textOnDark,
          ),
        ),
        backgroundColor: _EwalletPalette.oxfordNavy,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _showInfoSnackbar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: GoogleFonts.inter(
            fontSize: 12.5,
            fontWeight: FontWeight.w500,
            color: _EwalletPalette.textOnDark,
          ),
        ),
        backgroundColor: _EwalletPalette.oxfordNavy,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _EwalletPalette.bgSoftWhite,
      body: SafeArea(
        child: Column(
          children: [
            _buildTopBar(),
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 680),
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildHeroSummaryCard(),
                        const SizedBox(height: 16),
                        _buildBillBreakdownCard(),
                        const SizedBox(height: 22),
                        _buildSectionHeader(
                          title: 'Pilih Dompet Digital',
                          badgeText: 'Tersertifikasi BI',
                        ),
                        const SizedBox(height: 12),
                        _buildConnectedWalletList(),
                        const SizedBox(height: 12),
                        _buildUnconnectedWalletsCard(),
                        const SizedBox(height: 16),
                        _buildPhoneNumberCard(),
                        const SizedBox(height: 16),
                        _buildSecurityCard(),
                        const SizedBox(height: 16),
                        _buildGuideCard(),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            _buildBottomStickyBar(),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: const BoxDecoration(
        color: _EwalletPalette.cardSurface,
        border: Border(
          bottom: BorderSide(color: _EwalletPalette.platinum, width: 1),
        ),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: Row(
            children: [
              InkWell(
                onTap: () => Navigator.pop(context),
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: _EwalletPalette.tileSoft,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: _EwalletPalette.platinum),
                  ),
                  child: const Icon(
                    LucideIcons.arrowLeft,
                    color: _EwalletPalette.oxfordNavy,
                    size: 18,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Pembayaran E-Wallet',
                      style: GoogleFonts.inter(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: _EwalletPalette.deepBlack,
                      ),
                    ),
                    Text(
                      'BPKPAD Kabupaten Bener Meriah',
                      style: GoogleFonts.inter(
                        fontSize: 11.5,
                        color: _EwalletPalette.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: _EwalletPalette.oxfordNavy,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      LucideIcons.shieldCheck,
                      size: 13,
                      color: _EwalletPalette.gold,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      'Instan',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: _EwalletPalette.textOnDark,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeroSummaryCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_EwalletPalette.oxfordNavy, _EwalletPalette.deepBlack],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: _EwalletPalette.deepBlack.withValues(alpha: 0.14),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: _EwalletPalette.gold.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: _EwalletPalette.gold.withValues(alpha: 0.4),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      LucideIcons.clock,
                      size: 13,
                      color: _EwalletPalette.gold,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Sisa Waktu 00:59:03',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: _EwalletPalette.gold,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: _EwalletPalette.textOnDark.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  'Batas 24 Jam',
                  style: GoogleFonts.inter(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: _EwalletPalette.textOnDark,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            'Total Pembayaran PBB-P2',
            style: GoogleFonts.inter(
              fontSize: 12,
              color: _EwalletPalette.textOnDarkMuted,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Rp 1.602.000',
            style: GoogleFonts.inter(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              color: _EwalletPalette.gold,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: _EwalletPalette.textOnDark.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: _EwalletPalette.textOnDark.withValues(alpha: 0.1),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  LucideIcons.building2,
                  size: 16,
                  color: _EwalletPalette.gold,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'NOP $_dummyNop',
                        style: GoogleFonts.jetBrainsMono(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: _EwalletPalette.textOnDark,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Kec. Bukit, Kabupaten Bener Meriah • Tahun 2026',
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          color: _EwalletPalette.textOnDarkMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                InkWell(
                  onTap: _copyNop,
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: _EwalletPalette.gold.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      LucideIcons.copy,
                      size: 14,
                      color: _EwalletPalette.gold,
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

  Widget _buildBillBreakdownCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _EwalletPalette.cardSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _EwalletPalette.platinum),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _buildIconBadge(LucideIcons.receiptText),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Rincian Tagihan',
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: _EwalletPalette.deepBlack,
                      ),
                    ),
                    Text(
                      'Termasuk biaya layanan e-wallet',
                      style: GoogleFonts.inter(
                        fontSize: 11.5,
                        color: _EwalletPalette.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: _EwalletPalette.successSurface,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  'Cashback 10%',
                  style: GoogleFonts.inter(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: _EwalletPalette.success,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Divider(height: 1, color: _EwalletPalette.platinum),
          const SizedBox(height: 12),
          _buildSummaryRow('Pokok PBB-P2 (2026)', 'Rp 1.600.000'),
          const SizedBox(height: 8),
          _buildSummaryRow('Denda Keterlambatan', 'Rp 0'),
          const SizedBox(height: 8),
          _buildSummaryRow('Biaya Admin E-Wallet', 'Rp 2.000'),
          const SizedBox(height: 12),
          const Divider(height: 1, color: _EwalletPalette.platinum),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Total Dibayar',
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: _EwalletPalette.deepBlack,
                ),
              ),
              Text(
                'Rp 1.602.000',
                style: GoogleFonts.inter(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: _EwalletPalette.oxfordNavy,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 12.5,
            color: _EwalletPalette.textMuted,
          ),
        ),
        Text(
          value,
          style: GoogleFonts.inter(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: _EwalletPalette.deepBlack,
          ),
        ),
      ],
    );
  }

  Widget _buildSectionHeader({
    required String title,
    required String badgeText,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: GoogleFonts.inter(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: _EwalletPalette.deepBlack,
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: _EwalletPalette.gold.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            badgeText,
            style: GoogleFonts.inter(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: _EwalletPalette.goldDark,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildConnectedWalletList() {
    return Column(
      children: _connectedWallets.map((wallet) {
        final isSelected = _selectedWallet == wallet.id;
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: InkWell(
            onTap: () => setState(() => _selectedWallet = wallet.id),
            borderRadius: BorderRadius.circular(16),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: _EwalletPalette.cardSurface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isSelected
                      ? _EwalletPalette.gold
                      : _EwalletPalette.platinum,
                  width: isSelected ? 1.8 : 1,
                ),
                boxShadow: isSelected
                    ? [
                        BoxShadow(
                          color: _EwalletPalette.gold.withValues(alpha: 0.14),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ]
                    : null,
              ),
              child: Row(
                children: [
                  _buildIconBadge(wallet.icon),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              wallet.name,
                              style: GoogleFonts.inter(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: _EwalletPalette.deepBlack,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? _EwalletPalette.oxfordNavy
                                    : _EwalletPalette.tileSoft,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                wallet.badge,
                                style: GoogleFonts.inter(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  color: isSelected
                                      ? _EwalletPalette.gold
                                      : _EwalletPalette.textMuted,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          wallet.subtitle,
                          style: GoogleFonts.inter(
                            fontSize: 11.5,
                            color: _EwalletPalette.textMuted,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          wallet.balanceLabel,
                          style: GoogleFonts.inter(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: _EwalletPalette.success,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isSelected
                          ? _EwalletPalette.oxfordNavy
                          : Colors.transparent,
                      border: Border.all(
                        color: isSelected
                            ? _EwalletPalette.oxfordNavy
                            : _EwalletPalette.platinum,
                        width: 1.8,
                      ),
                    ),
                    child: isSelected
                        ? const Icon(
                            LucideIcons.check,
                            size: 13,
                            color: _EwalletPalette.gold,
                          )
                        : null,
                  ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildUnconnectedWalletsCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _EwalletPalette.cardSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _EwalletPalette.platinum),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Dompet Digital Lainnya',
            style: GoogleFonts.inter(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: _EwalletPalette.deepBlack,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _buildUnconnectedTile(
                  name: 'ShopeePay',
                  icon: LucideIcons.shoppingBag,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildUnconnectedTile(
                  name: 'LinkAja',
                  icon: LucideIcons.link2,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildUnconnectedTile({
    required String name,
    required IconData icon,
  }) {
    return InkWell(
      onTap: () => _showInfoSnackbar(
        'Hubungkan akun $name melalui halaman Profil untuk mengaktifkan pembayaran cepat.',
      ),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: _EwalletPalette.tileSoft,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: _EwalletPalette.platinum),
        ),
        child: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: _EwalletPalette.oxfordNavy,
                borderRadius: BorderRadius.circular(9),
              ),
              child: Icon(icon, size: 15, color: _EwalletPalette.gold),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: GoogleFonts.inter(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: _EwalletPalette.deepBlack,
                    ),
                  ),
                  Text(
                    'Hubungkan',
                    style: GoogleFonts.inter(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: _EwalletPalette.goldDark,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPhoneNumberCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _EwalletPalette.cardSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _EwalletPalette.platinum),
      ),
      child: Row(
        children: [
          _buildIconBadge(LucideIcons.phone),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Nomor Terhubung',
                  style: GoogleFonts.inter(
                    fontSize: 11.5,
                    color: _EwalletPalette.textMuted,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '0812-****-7890',
                  style: GoogleFonts.jetBrainsMono(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: _EwalletPalette.deepBlack,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: _EwalletPalette.successSurface,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  LucideIcons.badgeCheck,
                  size: 13,
                  color: _EwalletPalette.success,
                ),
                const SizedBox(width: 4),
                Text(
                  'Terverifikasi',
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: _EwalletPalette.success,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSecurityCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _EwalletPalette.cardSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _EwalletPalette.platinum),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildIconBadge(LucideIcons.shieldCheck),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Verifikasi Resmi BPKPAD',
                  style: GoogleFonts.inter(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: _EwalletPalette.deepBlack,
                  ),
                ),
                const SizedBox(height: 4),
                RichText(
                  text: TextSpan(
                    style: GoogleFonts.inter(
                      fontSize: 11.5,
                      color: _EwalletPalette.textMuted,
                      height: 1.45,
                    ),
                    children: [
                      const TextSpan(
                        text:
                            'Pembayaran PBB-P2 diteruskan secara instan ke kas daerah Kabupaten Bener Meriah. ',
                      ),
                      TextSpan(
                        text: 'Bukti e-SSPD resmi',
                        style: GoogleFonts.inter(
                          fontWeight: FontWeight.w700,
                          color: _EwalletPalette.deepBlack,
                        ),
                      ),
                      const TextSpan(
                        text:
                            ' dengan kode verifikasi QR langsung terbit tanpa verifikasi manual.',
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

  Widget _buildGuideCard() {
    final steps = [
      'Pastikan saldo $_selectedWalletName Anda mencukupi sekurang-kurangnya Rp 1.602.000.',
      'Tekan tombol "Bayar dengan $_selectedWalletName" di bagian bawah layar.',
      'Aplikasi akan mengarahkan Anda ke halaman otorisasi e-wallet atau konfirmasi PIN/biometrik.',
      'Masukkan PIN transaksi $_selectedWalletName Anda secara aman.',
      'Bukti setor resmi e-SSPD Kabupaten Bener Meriah terbit seketika dan tersimpan di riwayat pembayaran.',
    ];

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: _EwalletPalette.cardSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _EwalletPalette.platinum),
      ),
      child: Column(
        children: [
          InkWell(
            onTap: () => setState(() => _guideExpanded = !_guideExpanded),
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  _buildIconBadge(LucideIcons.bookOpen),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Panduan Pembayaran E-Wallet',
                      style: GoogleFonts.inter(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: _EwalletPalette.deepBlack,
                      ),
                    ),
                  ),
                  Icon(
                    _guideExpanded
                        ? LucideIcons.chevronUp
                        : LucideIcons.chevronDown,
                    size: 18,
                    color: _EwalletPalette.textMuted,
                  ),
                ],
              ),
            ),
          ),
          if (_guideExpanded) ...[
            const Divider(height: 1, color: _EwalletPalette.platinum),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
              child: Column(
                children: List.generate(steps.length, (index) {
                  return Padding(
                    padding: EdgeInsets.only(
                      bottom: index == steps.length - 1 ? 0 : 10,
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 22,
                          height: 22,
                          decoration: const BoxDecoration(
                            color: _EwalletPalette.oxfordNavy,
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            '${index + 1}',
                            style: GoogleFonts.inter(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: _EwalletPalette.gold,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            steps[index],
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              color: _EwalletPalette.deepBlack,
                              height: 1.45,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildBottomStickyBar() {
    final ewalletName = _selectedWalletName;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 18),
      decoration: BoxDecoration(
        color: _EwalletPalette.cardSurface,
        border: const Border(
          top: BorderSide(color: _EwalletPalette.platinum, width: 1),
        ),
        boxShadow: [
          BoxShadow(
            color: _EwalletPalette.deepBlack.withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Total Tagihan',
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: _EwalletPalette.textMuted,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Rp 1.602.000',
                        style: GoogleFonts.inter(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: _EwalletPalette.deepBlack,
                        ),
                      ),
                    ],
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: _EwalletPalette.gold.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      'Via $ewalletName',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: _EwalletPalette.goldDark,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: () =>
                      _showInfoSnackbar('Membuka aplikasi $ewalletName...'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _EwalletPalette.gold,
                    foregroundColor: _EwalletPalette.deepBlack,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(LucideIcons.lock, size: 16),
                      const SizedBox(width: 8),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 180),
                        child: Text(
                          'Bayar dengan $ewalletName',
                          key: ValueKey(ewalletName),
                          style: GoogleFonts.inter(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: _EwalletPalette.deepBlack,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Icon(LucideIcons.externalLink, size: 15),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              InkWell(
                onTap: () => Navigator.pop(context),
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  child: Text(
                    'Ganti Metode Pembayaran Lain',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: _EwalletPalette.textMuted,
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

  Widget _buildIconBadge(IconData icon) {
    return Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        color: _EwalletPalette.oxfordNavy,
        borderRadius: BorderRadius.circular(11),
      ),
      child: Icon(icon, size: 18, color: _EwalletPalette.gold),
    );
  }
}
