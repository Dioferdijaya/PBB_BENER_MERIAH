import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:pbb_mobile/theme/admin_design_system.dart';

/// Custom dropdown field following Enterprise Design System (8px radius, 8pt grid).
class CustomDropdown extends StatelessWidget {
  final String label;
  final String hint;
  final String? value;
  final List<DropdownMenuItem<String>> items;
  final ValueChanged<String?> onChanged;
  final String? Function(String?)? validator;

  const CustomDropdown({
    super.key,
    required this.label,
    required this.hint,
    required this.value,
    required this.items,
    required this.onChanged,
    this.validator,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: label,
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: AdminTokens.slate800,
                ),
              ),
              TextSpan(
                text: ' *',
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AdminTokens.primary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AdminTokens.space8),
        DropdownButtonFormField<String>(
          initialValue: value,
          isExpanded: true,
          hint: Text(
            hint,
            style: GoogleFonts.inter(
              fontSize: 13,
              fontWeight: FontWeight.w400,
              color: AdminTokens.slate400,
            ),
            overflow: TextOverflow.ellipsis,
          ),
          items: items,
          onChanged: onChanged,
          validator: validator,
          icon: const Icon(
            LucideIcons.chevronDown,
            size: 16,
            color: AdminTokens.slate500,
          ),
          dropdownColor: AdminTokens.surfaceWhite,
          style: GoogleFonts.inter(
            fontSize: 13,
            fontWeight: FontWeight.w400,
            color: AdminTokens.slate900,
          ),
          decoration: const InputDecoration(
            prefixIcon: Icon(LucideIcons.idCard, size: 16, color: AdminTokens.slate500),
          ),
          borderRadius: AdminTokens.radiusLg,
        ),
      ],
    );
  }
}
