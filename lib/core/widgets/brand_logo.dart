import 'package:flutter/material.dart';

/// The JobConnect logo (symbol + wordmark).
/// Use [onDark] on navy or dark backgrounds (white and cyan version).
class BrandLogo extends StatelessWidget {
  const BrandLogo({super.key, this.height = 40, this.onDark = false});

  final double height;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      onDark ? 'assets/branding/logo_dark.png' : 'assets/branding/logo.png',
      height: height,
      fit: BoxFit.contain,
      semanticLabel: 'JobConnect',
    );
  }
}