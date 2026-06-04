import 'package:flutter/material.dart';

import 'clean_branding.dart';

class BrandLogo extends StatelessWidget {
  const BrandLogo({
    super.key,
    this.size = 56,
    this.showShadow = false,
  });

  final double size;
  final bool showShadow;

  @override
  Widget build(BuildContext context) {
    final logo = CleanPrimaryLogo(
      width: size,
      height: size * 0.84,
      crop: CleanLogoCrop.mark,
      borderRadius: size * 0.16,
    );

    if (!showShadow) {
      return logo;
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.22),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.14),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: logo,
    );
  }
}
