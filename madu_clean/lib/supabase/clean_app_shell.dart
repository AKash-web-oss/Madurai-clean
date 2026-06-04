import 'package:flutter/material.dart';

import '../presentation/screens/shared/role_selection_screen.dart';

class CleanBrandedEntry extends StatelessWidget {
  const CleanBrandedEntry({super.key, this.initializationError});

  final String? initializationError;

  @override
  Widget build(BuildContext context) {
    return const RoleSelectionScreen();
  }
}
