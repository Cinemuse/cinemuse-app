import 'package:flutter/material.dart';

/// No-op on platforms without a custom frameless window.
class AppWindowButtons extends StatelessWidget {
  const AppWindowButtons({super.key});

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
