import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Admin Design System Tokens & Atomic Specifications
/// Mengikuti standar Enterprise / Modern SaaS (60-30-10, 8pt Grid, Strict Typography & Lucide Iconography)
abstract class AdminTokens {
  // 60% Neutral / Surface (Slate Scale)
  static const Color slate50 = Color(0xFFF8FAFC);
  static const Color slate100 = Color(0xFFF1F5F9);
  static const Color slate200 = Color(0xFFE2E8F0);
  static const Color slate300 = Color(0xFFCBD5E1);
  static const Color slate400 = Color(0xFF94A3B8);
  static const Color slate500 = Color(0xFF64748B);
  static const Color slate600 = Color(0xFF475569);
  static const Color slate700 = Color(0xFF334155);
  static const Color slate800 = Color(0xFF1E293B);
  static const Color slate900 = Color(0xFF0F172A);
  static const Color surfaceWhite = Color(0xFFFFFFFF);

  // 10% Primary Accent (Solid Enterprise Crimson BPKPAD)
  static const Color primary = Color(0xFFDC2626); // Red 600
  static const Color primaryHover = Color(0xFFB91C1C); // Red 700
  static const Color primarySurface = Color(0xFFFEF2F2); // Red 50
  static const Color primaryBorder = Color(0xFFFECACA); // Red 200

  // Semantic Status Tokens
  // Success
  static const Color success = Color(0xFF16A34A); // Green 600
  static const Color successSurface = Color(0xFFF0FDF4); // Green 50
  static const Color successBorder = Color(0xFFBBF7D0); // Green 200

  // Warning
  static const Color warning = Color(0xFFD97706); // Amber 600
  static const Color warningSurface = Color(0xFFFFFBEB); // Amber 50
  static const Color warningBorder = Color(0xFFFDE68A); // Amber 200

  // Danger
  static const Color danger = Color(0xFFDC2626); // Red 600
  static const Color dangerSurface = Color(0xFFFEF2F2); // Red 50
  static const Color dangerBorder = Color(0xFFFECACA); // Red 200

  // Info
  static const Color info = Color(0xFF2563EB); // Blue 600
  static const Color infoSurface = Color(0xFFEFF6FF); // Blue 50
  static const Color infoBorder = Color(0xFFBFDBFE); // Blue 200

  // 8pt Grid Spacing Scale (Strict 4, 8, 12, 16, 24, 32, 48px)
  static const double space4 = 4.0;
  static const double space6 = 6.0;
  static const double space8 = 8.0;
  static const double space10 = 10.0;
  static const double space12 = 12.0;
  static const double space16 = 16.0;
  static const double space20 = 20.0;
  static const double space24 = 24.0;
  static const double space32 = 32.0;
  static const double space48 = 48.0;

  // Strict Border Radius Tokens
  static final BorderRadius radiusMd = BorderRadius.circular(6.0); // Badge / Tag
  static final BorderRadius radiusLg = BorderRadius.circular(8.0); // Button / Input
  static final BorderRadius radiusXl = BorderRadius.circular(12.0); // Card / Container
  static final BorderRadius radiusFull = BorderRadius.circular(9999.0); // Pill Counter

  // Standard 1px Subtle Border (30% Secondary Layer)
  static final Border borderSubtle = Border.all(color: slate200, width: 1.0);
  static final Border borderFocused = Border.all(color: primary, width: 1.0);

  // Subtle SaaS Shadow (Minimal, non-glossy)
  static final List<BoxShadow> shadowSubtle = [
    BoxShadow(
      color: slate900.withValues(alpha: 0.04),
      blurRadius: 4,
      offset: const Offset(0, 1),
    ),
  ];

  static final List<BoxShadow> shadowCard = [
    BoxShadow(
      color: slate900.withValues(alpha: 0.05),
      blurRadius: 8,
      offset: const Offset(0, 2),
    ),
  ];

  // Strict Typography Scale (Inter, 3 Weights Only: 400, 500, 600)
  static TextStyle pageTitle = GoogleFonts.inter(
    fontSize: 24,
    fontWeight: FontWeight.w600,
    color: slate900,
    letterSpacing: -0.4,
  );

  static TextStyle sectionTitle = GoogleFonts.inter(
    fontSize: 18,
    fontWeight: FontWeight.w600,
    color: slate900,
    letterSpacing: -0.3,
  );

  static TextStyle cardTitle = GoogleFonts.inter(
    fontSize: 15,
    fontWeight: FontWeight.w600,
    color: slate900,
    letterSpacing: -0.2,
  );

  static TextStyle body = GoogleFonts.inter(
    fontSize: 13,
    fontWeight: FontWeight.w400,
    color: slate600,
    height: 1.5,
  );

  static TextStyle bodyMedium = GoogleFonts.inter(
    fontSize: 13,
    fontWeight: FontWeight.w500,
    color: slate800,
    height: 1.5,
  );

  static TextStyle caption = GoogleFonts.inter(
    fontSize: 12,
    fontWeight: FontWeight.w400,
    color: slate500,
  );

  static TextStyle captionMedium = GoogleFonts.inter(
    fontSize: 12,
    fontWeight: FontWeight.w500,
    color: slate600,
  );

  static TextStyle kpiLabel = GoogleFonts.inter(
    fontSize: 11,
    fontWeight: FontWeight.w600,
    color: slate500,
    letterSpacing: 0.6,
  );

  static TextStyle kpiValue = GoogleFonts.inter(
    fontSize: 22,
    fontWeight: FontWeight.w600,
    color: slate900,
    letterSpacing: -0.5,
  );

  static TextStyle badge = GoogleFonts.inter(
    fontSize: 11,
    fontWeight: FontWeight.w600,
    height: 1.2,
  );
}

/// Reusable Semantic Badge
class AdminStatusBadge extends StatelessWidget {
  final String label;
  final Color textColor;
  final Color backgroundColor;
  final Color borderColor;
  final Widget? leading;

  const AdminStatusBadge({
    super.key,
    required this.label,
    required this.textColor,
    required this.backgroundColor,
    required this.borderColor,
    this.leading,
  });

  factory AdminStatusBadge.success(String label, {Widget? leading}) {
    return AdminStatusBadge(
      label: label,
      textColor: AdminTokens.success,
      backgroundColor: AdminTokens.successSurface,
      borderColor: AdminTokens.successBorder,
      leading: leading,
    );
  }

  factory AdminStatusBadge.warning(String label, {Widget? leading}) {
    return AdminStatusBadge(
      label: label,
      textColor: AdminTokens.warning,
      backgroundColor: AdminTokens.warningSurface,
      borderColor: AdminTokens.warningBorder,
      leading: leading,
    );
  }

  factory AdminStatusBadge.danger(String label, {Widget? leading}) {
    return AdminStatusBadge(
      label: label,
      textColor: AdminTokens.danger,
      backgroundColor: AdminTokens.dangerSurface,
      borderColor: AdminTokens.dangerBorder,
      leading: leading,
    );
  }

  factory AdminStatusBadge.neutral(String label, {Widget? leading}) {
    return AdminStatusBadge(
      label: label,
      textColor: AdminTokens.slate600,
      backgroundColor: AdminTokens.slate100,
      borderColor: AdminTokens.slate200,
      leading: leading,
    );
  }

  factory AdminStatusBadge.info(String label, {Widget? leading}) {
    return AdminStatusBadge(
      label: label,
      textColor: AdminTokens.info,
      backgroundColor: AdminTokens.infoSurface,
      borderColor: AdminTokens.infoBorder,
      leading: leading,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AdminTokens.space8,
        vertical: AdminTokens.space4,
      ),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: AdminTokens.radiusMd,
        border: Border.all(color: borderColor, width: 1.0),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (leading != null) ...[
            leading!,
            const SizedBox(width: AdminTokens.space4),
          ],
          Text(
            label,
            style: AdminTokens.badge.copyWith(color: textColor),
          ),
        ],
      ),
    );
  }
}

/// Global Aliases for System-wide Consistency (Admin & User)
typedef AppTokens = AdminTokens;
typedef AppStatusBadge = AdminStatusBadge;

