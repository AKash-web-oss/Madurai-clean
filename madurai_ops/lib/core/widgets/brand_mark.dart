import 'package:flutter/material.dart';

import 'ops_branding.dart';

class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 56});

  final double size;

  @override
  Widget build(BuildContext context) {
    return OpsPrimaryLogo(
      width: size,
      height: size * 0.84,
      crop: OpsLogoCrop.mark,
      borderRadius: size * 0.18,
    );
  }
}
