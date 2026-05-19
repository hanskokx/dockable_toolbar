import 'package:flutter/widgets.dart';

import 'package:dockable_toolbar/src/drag/drop_target.dart';

/// Internal mutable drag-session state for a single active toolbar drag.
class ToolbarDragSession {
  String? _draggingId;
  Offset? _panelOffset;
  Offset? _pointerOffset;
  Offset? _pointerToPanelDelta;
  DropTarget? _hoveredDropTarget;

  bool get isActive => _draggingId != null;

  String? get draggingId => _draggingId;

  Offset? get panelOffset => _panelOffset;

  Offset? get pointerOffset => _pointerOffset;

  Offset? get pointerToPanelDelta => _pointerToPanelDelta;

  DropTarget? get hoveredDropTarget => _hoveredDropTarget;

  bool isDragging(String id) => _draggingId == id;

  void begin({
    required String id,
    required Offset startTopLeft,
    required Offset? pointerOffset,
  }) {
    _draggingId = id;
    _panelOffset = startTopLeft;
    _pointerOffset = pointerOffset;
    _pointerToPanelDelta = pointerOffset == null
        ? null
        : (pointerOffset - startTopLeft);
    _hoveredDropTarget = null;
  }

  void update({
    required Offset pointerOffset,
    required Offset panelOffset,
    required DropTarget? hoveredDropTarget,
  }) {
    _pointerOffset = pointerOffset;
    _panelOffset = panelOffset;
    _hoveredDropTarget = hoveredDropTarget;
  }

  void clearIfDragging(String id) {
    if (_draggingId == id) {
      clear();
    }
  }

  void clear() {
    _draggingId = null;
    _panelOffset = null;
    _pointerOffset = null;
    _pointerToPanelDelta = null;
    _hoveredDropTarget = null;
  }
}
