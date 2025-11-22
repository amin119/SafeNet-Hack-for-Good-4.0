import 'dart:io';

import 'package:flutter/material.dart';

/// AppLogo attempts to load `assets/logo.png` (or other provided asset) and
/// falls back to the previous circular icon when the asset is missing.
class AppLogo extends StatelessWidget {
  final double size;
  final Color? color;
  final String assetPath;

  const AppLogo({Key? key, this.size = 40, this.color, this.assetPath = 'assets/logo.png'}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final themeColor = color ?? Theme.of(context).primaryColor;
    // Use Image.asset if available; if asset is missing the framework will
    // still throw at runtime — but we provide a safe fallback by catching
    // errors using an Image widget with errorBuilder.
    return SizedBox(
      width: size,
      height: size,
      child: Image.asset(
        assetPath,
        fit: BoxFit.contain,
        errorBuilder: (ctx, err, stack) {
          return Container(
            decoration: BoxDecoration(color: Theme.of(context).cardColor, shape: BoxShape.circle),
            padding: EdgeInsets.all(size * 0.12),
            child: Icon(Icons.report, color: themeColor, size: size * 0.55),
          );
        },
      ),
    );
  }
}
