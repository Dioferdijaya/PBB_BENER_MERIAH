import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:pbb_mobile/widgets/logo_data.dart';

class LogoBenerMeriah extends StatelessWidget {
  final double width;
  final double height;
  final BoxFit fit;
  final BorderRadius? borderRadius;

  static final Uint8List _imageBytes = base64Decode(kLogoBenerMeriahBase64);

  const LogoBenerMeriah({
    super.key,
    this.width = 44,
    this.height = 44,
    this.fit = BoxFit.contain,
    this.borderRadius,
  });

  @override
  Widget build(BuildContext context) {
    Widget imageWidget = Image.memory(
      _imageBytes,
      width: width,
      height: height,
      fit: fit,
      errorBuilder: (context, error, stackTrace) {
        return SizedBox(
          width: width,
          height: height,
          child: const Icon(Icons.account_balance, color: Color(0xFFDC2626)),
        );
      },
    );

    if (borderRadius != null) {
      return ClipRRect(
        borderRadius: borderRadius!,
        child: imageWidget,
      );
    }
    return imageWidget;
  }
}
