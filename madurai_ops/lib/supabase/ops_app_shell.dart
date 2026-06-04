import 'package:flutter/material.dart';

import '../features/role_selection/role_selection_screen.dart';

class OpsBrandedEntry extends StatelessWidget {
  const OpsBrandedEntry({super.key, this.initializationError});

  final String? initializationError;

  @override
  Widget build(BuildContext context) {
    return const RoleSelectionScreen();
  }
}
