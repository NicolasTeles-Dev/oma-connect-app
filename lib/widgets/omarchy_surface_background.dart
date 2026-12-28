import 'package:flutter/material.dart';

/// Provides the same flat, theme-driven surface used by Omarchy panels.
class OmarchySurfaceBackground extends StatelessWidget {
  const OmarchySurfaceBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: Theme.of(context).scaffoldBackgroundColor,
    child: child,
  );
}

class OmarchyWordmark extends StatelessWidget {
  const OmarchyWordmark({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final style = Theme.of(context).textTheme.labelLarge?.copyWith(
      fontFamily: 'monospace',
      letterSpacing: 1.1,
      fontWeight: FontWeight.w700,
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('[', style: style?.copyWith(color: colors.primary)),
        Text(' OMA ', style: style?.copyWith(color: colors.onSurface)),
        Text('//', style: style?.copyWith(color: colors.primary)),
        Text(' CONNECT ', style: style?.copyWith(color: colors.onSurface)),
        Text(']', style: style?.copyWith(color: colors.primary)),
      ],
    );
  }
}
