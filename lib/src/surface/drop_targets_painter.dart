import 'package:dockable_toolbar/src/layout/toolbar_layout.dart';
import 'package:flutter/rendering.dart';

/// Shows where the dragged toolbar or panel lands when let go.
class DropTargetsPainter extends CustomPainter {
  const DropTargetsPainter({
    required this.drag,
    required this.color,
    required this.radius,
  });

  /// Filled in by layout, which runs before painting.
  final ToolbarDrag drag;
  final Color color;
  final Radius radius;

  @override
  void paint(Canvas canvas, Size size) {
    final Rect? highlight = drag.highlight;
    if (highlight == null) return;
    canvas.drawRRect(
      RRect.fromRectAndRadius(highlight, radius),
      Paint()..color = color,
    );
    final Rect? insertion = drag.insertion;
    if (insertion == null) return;
    canvas.drawRect(insertion, Paint()..color = color.withValues(alpha: 1));
  }

  @override
  bool shouldRepaint(DropTargetsPainter oldDelegate) => true;
}
