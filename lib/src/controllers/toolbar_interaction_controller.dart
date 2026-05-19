import 'package:flutter/widgets.dart';

import 'package:dockable_toolbar/src/drag/toolbar_drag_controller.dart';
import 'package:dockable_toolbar/src/controllers/toolbar_layout_controller.dart';
import 'package:dockable_toolbar/src/models/toolbar_placement.dart';
import 'package:dockable_toolbar/src/models/toolbar_state.dart';
import 'package:dockable_toolbar/src/models/toolbar_state_store.dart';

/// Internal controller for user interaction mutations.
class ToolbarInteractionController {
  ToolbarInteractionController({
    required ToolbarStateStore toolbarStore,
    required ToolbarDragController dragController,
    required ToolbarLayoutController layoutController,
    required EdgeInsets Function() canvasPadding,
  }) : _toolbarStore = toolbarStore,
       _dragController = dragController,
       _layoutController = layoutController,
       _canvasPadding = canvasPadding;

  final ToolbarStateStore _toolbarStore;
  final ToolbarDragController _dragController;
  final ToolbarLayoutController _layoutController;
  final EdgeInsets Function() _canvasPadding;

  bool toggleFloatingOrientation(String id) {
    final ToolbarState? state = _toolbarStore.stateFor(id);
    if (state == null || state.placement.isDocked) {
      return false;
    }

    final DockableToolbarOrientation next =
        state.placement.orientation == DockableToolbarOrientation.horizontal
        ? DockableToolbarOrientation.vertical
        : DockableToolbarOrientation.horizontal;
    state.placement = state.placement.copyWith(orientation: next);
    state.floatingAnchor = null;
    return true;
  }

  bool startDrag({
    required String id,
    required Size bounds,
    required Offset? pointerOffset,
  }) {
    final Offset startTopLeft = _layoutController.resolvedTopLeft(
      id: id,
      bounds: bounds,
    );

    return _dragController.startDrag(
      id: id,
      bounds: bounds,
      startTopLeft: startTopLeft,
      pointerOffset: pointerOffset,
      canvasPadding: _canvasPadding(),
    );
  }

  bool updateDrag({required Size bounds, required Offset pointerOffset}) {
    return _dragController.updateDrag(
      bounds: bounds,
      pointerOffset: pointerOffset,
      isDockable: _layoutController.isDockable,
      nearestVisibleDropTarget: _layoutController.nearestVisibleDropTarget,
      canvasPadding: _canvasPadding(),
    );
  }

  List<String> endDrag({required Size bounds}) {
    return _dragController.endDrag(
      bounds: bounds,
      isDockable: _layoutController.isDockable,
      allDropTargets: (Size b) => _layoutController.allDropTargets(bounds: b),
      canvasPadding: _canvasPadding(),
    );
  }
}
