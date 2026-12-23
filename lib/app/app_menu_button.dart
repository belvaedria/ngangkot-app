import 'package:flutter/material.dart';

import '../features/routes/presentation/route_colors.dart';

class AppMenuButton extends StatelessWidget {
  const AppMenuButton({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final radius = BorderRadius.circular(13);
    return Material(
      color: theme.colorScheme.surfaceContainerHighest,
      borderRadius: radius,
      child: InkWell(
        onTap: onPressed,
        borderRadius: radius,
        child: SizedBox.square(
          dimension: 46,
          child: Icon(
            Icons.menu_rounded,
            color: theme.colorScheme.onSurface,
            size: 25,
            semanticLabel: 'Buka menu',
          ),
        ),
      ),
    );
  }
}
