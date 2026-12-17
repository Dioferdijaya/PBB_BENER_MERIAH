import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:pbb_mobile/theme/admin_design_system.dart';

/// Atomic Section Card Container following Enterprise 60-30-10 Design System.
/// 12px radius, 1px subtle Slate 200 border, 8pt grid spacing.
class SectionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final List<Widget> children;

  const SectionCard({
    super.key,
    required this.icon,
    required this.title,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AdminTokens.space16),
      decoration: BoxDecoration(
        color: AdminTokens.surfaceWhite,
        borderRadius: AdminTokens.radiusXl,
        border: AdminTokens.borderSubtle,
        boxShadow: AdminTokens.shadowSubtle,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Section Header
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: AdminTokens.slate100,
                  borderRadius: AdminTokens.radiusLg,
                  border: AdminTokens.borderSubtle,
                ),
                child: Icon(icon, size: 16, color: AdminTokens.slate700),
              ),
              const SizedBox(width: AdminTokens.space12),
              Expanded(
                child: Text(
                  title,
                  style: GoogleFonts.inter(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AdminTokens.slate900,
                    letterSpacing: -0.2,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AdminTokens.space12),
          const Divider(height: 1, color: AdminTokens.slate200),
          const SizedBox(height: AdminTokens.space16),
          ...children,
        ],
      ),
    );
  }
}
