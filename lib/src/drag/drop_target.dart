import 'dart:ui';

import 'package:dockable_toolbar/src/models/toolbar_placement.dart';

class DropTarget {
  const DropTarget({required this.edge, required this.rect});

  final DockableToolbarDockEdge edge;
  final Rect rect;
}
