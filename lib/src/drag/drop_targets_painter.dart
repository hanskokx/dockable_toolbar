import 'package:dockable_toolbar/src/drag/drop_target.dart';
import 'package:dockable_toolbar/src/models/toolbar_placement.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

class DropTargetsPainter extends CustomPainter {
  const DropTargetsPainter({
    required this.targets,
    required this.edgeColors,
    required this.radius,
  });

  final List<DropTarget> targets;
  final Map<DockableToolbarDockEdge, Color> edgeColors;
  final Radius radius;

  @override
  void paint(Canvas canvas, Size size) {
    if (targets.isEmpty) {
      return;
    }
    for (final DropTarget target in targets) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(target.rect, radius),
        Paint()
          ..style = PaintingStyle.fill
          ..color = edgeColors[target.edge] ?? const Color(0x00000000),
      );
    }
  }

  @override
  bool shouldRepaint(covariant DropTargetsPainter old) {
    return old.targets != targets ||
        old.radius != radius ||
        !mapEquals(old.edgeColors, edgeColors);
  }
}
