import 'package:flutter/widgets.dart';

import 'package:dockable_toolbar/src/drag/drop_target.dart';

class DropTargetsPainter extends CustomPainter {
  const DropTargetsPainter({required this.targets, required this.color});

  final List<DropTarget> targets;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (targets.isEmpty) {
      return;
    }
    Path merged = Path();
    bool hasPath = false;
    for (final DropTarget target in targets) {
      final Path next = Path()
        ..addRRect(
          RRect.fromRectAndRadius(target.rect, const Radius.circular(10)),
        );
      if (!hasPath) {
        merged = next;
        hasPath = true;
      } else {
        merged = Path.combine(PathOperation.union, merged, next);
      }
    }
    canvas.drawPath(
      merged,
      Paint()
        ..style = PaintingStyle.fill
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(covariant DropTargetsPainter old) {
    return old.targets != targets || old.color != color;
  }
}
