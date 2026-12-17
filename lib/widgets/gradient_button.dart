import 'package:flutter/material.dart';
import 'package:pbb_mobile/theme/admin_design_system.dart';

/// Enterprise Solid Primary CTA Button (with Default, Hover, Active, Disabled states).
/// Follows 60-30-10 color rule (Solid Red 600), 8pt grid, 8px border radius.
class GradientButton extends StatefulWidget {
  final VoidCallback? onPressed;
  final bool isLoading;
  final Widget child;

  const GradientButton({
    super.key,
    required this.onPressed,
    required this.child,
    this.isLoading = false,
  });

  @override
  State<GradientButton> createState() => _GradientButtonState();
}

class _GradientButtonState extends State<GradientButton> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final bool isDisabled = widget.onPressed == null || widget.isLoading;

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      cursor: isDisabled ? SystemMouseCursors.forbidden : SystemMouseCursors.click,
      child: Material(
        color: isDisabled
            ? AdminTokens.slate300
            : (_isHovered ? AdminTokens.primaryHover : AdminTokens.primary),
        borderRadius: AdminTokens.radiusLg,
        child: InkWell(
          onTap: isDisabled ? null : widget.onPressed,
          borderRadius: AdminTokens.radiusLg,
          splashColor: Colors.white.withValues(alpha: 0.12),
          highlightColor: Colors.white.withValues(alpha: 0.08),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(
              horizontal: AdminTokens.space16,
              vertical: AdminTokens.space12,
            ),
            alignment: Alignment.center,
            child: widget.isLoading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      color: AdminTokens.surfaceWhite,
                      strokeWidth: 2,
                    ),
                  )
                : widget.child,
          ),
        ),
      ),
    );
  }
}
