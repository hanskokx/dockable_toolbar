import 'dart:ui';

import 'toolbar_placement.dart';

class DropTarget {
  const DropTarget({required this.edge, required this.rect});

  final DockableToolbarDockEdge edge;
  final Rect rect;
}
