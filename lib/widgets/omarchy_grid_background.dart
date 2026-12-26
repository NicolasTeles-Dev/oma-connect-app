import 'package:flutter/material.dart';

class OmarchyGridBackground extends StatelessWidget {
  const OmarchyGridBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      CustomPaint(
        painter: _OmarchyGridPainter(
          gridColor: Theme.of(context).colorScheme.outline
              .withValues(alpha: 0.12),
          accentColor: Theme.of(context).colorScheme.primary
              .withValues(alpha: 0.12),
        ),
      ),
      child,
    ],
  );
}

class _OmarchyGridPainter extends CustomPainter {
  const _OmarchyGridPainter({
    required this.gridColor,
    required this.accentColor,
  });

  final Color gridColor;
  final Color accentColor;

  @override
  void paint(Canvas canvas, Size size) {
    const spacing = 28.0;
    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 0.6;

    for (var x = 0.0; x <= size.width; x += spacing) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (var y = 0.0; y <= size.height; y += spacing) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final geometryPaint = Paint()
      ..color = accentColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    final origin = Offset(size.width - 24, 112);
    final diamond = Path()
      ..moveTo(origin.dx, origin.dy - 42)
      ..lineTo(origin.dx + 34, origin.dy)
      ..lineTo(origin.dx, origin.dy + 42)
      ..lineTo(origin.dx - 34, origin.dy)
      ..close();
    canvas.drawPath(diamond, geometryPaint);
    canvas.drawCircle(origin, 12, geometryPaint);
  }

  @override
  bool shouldRepaint(_OmarchyGridPainter oldDelegate) =>
      oldDelegate.gridColor != gridColor ||
      oldDelegate.accentColor != accentColor;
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
