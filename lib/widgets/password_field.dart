import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:pbb_mobile/theme/admin_design_system.dart';

/// Password field following Enterprise Design System (8px radius, 8pt grid, Lucide icons).
class PasswordField extends StatefulWidget {
  final TextEditingController controller;
  final String label;
  final String hint;
  final String? helperText;
  final String? Function(String?)? validator;

  const PasswordField({
    super.key,
    required this.controller,
    required this.label,
    required this.hint,
    this.helperText,
    this.validator,
  });

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool _obscure = true;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: widget.label,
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
        TextFormField(
          controller: widget.controller,
          obscureText: _obscure,
          validator: widget.validator,
          style: GoogleFonts.inter(
            fontSize: 13,
            fontWeight: FontWeight.w400,
            color: AdminTokens.slate900,
          ),
          decoration: InputDecoration(
            hintText: widget.hint,
            prefixIcon: const Icon(LucideIcons.lock, size: 16, color: AdminTokens.slate500),
            suffixIcon: IconButton(
              onPressed: () => setState(() => _obscure = !_obscure),
              icon: AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: Icon(
                  _obscure ? LucideIcons.eye : LucideIcons.eyeOff,
                  key: ValueKey(_obscure),
                  size: 16,
                  color: AdminTokens.slate500,
                ),
              ),
            ),
          ),
        ),
        if (widget.helperText != null) ...[
          const SizedBox(height: AdminTokens.space8),
          Text(
            widget.helperText!,
            style: GoogleFonts.inter(
              fontSize: 12,
              fontWeight: FontWeight.w400,
              color: AdminTokens.slate500,
            ),
          ),
        ],
      ],
    );
  }
}
