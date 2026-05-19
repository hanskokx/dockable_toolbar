import 'package:collection/collection.dart';
import 'package:dockable_toolbar/src/drag/drop_target.dart';
import 'package:dockable_toolbar/src/drag/toolbar_drag_session.dart';
import 'package:dockable_toolbar/src/layout/toolbar_geometry.dart';
import 'package:dockable_toolbar/src/models/toolbar_entry.dart';
import 'package:dockable_toolbar/src/models/toolbar_state.dart';
import 'package:dockable_toolbar/src/models/toolbar_state_store.dart';
import 'package:flutter/widgets.dart';

/// Internal controller for drag gesture state transitions.
class ToolbarDragController {
  ToolbarDragController({
    required ToolbarStateStore toolbarStore,
    required ToolbarDragSession dragSession,
    required List<DockableToolbarEntry> Function() entries,
  }) : _toolbarStore = toolbarStore,
       _dragSession = dragSession,
       _entries = entries;

  final ToolbarStateStore _toolbarStore;
  final ToolbarDragSession _dragSession;
  final List<DockableToolbarEntry> Function() _entries;

  bool startDrag({
    required String id,
    required Size bounds,
    required Offset startTopLeft,
    required Offset? pointerOffset,
    required EdgeInsets canvasPadding,
  }) {
    if (_dragSession.isActive) {
      return false;
    }
    final ToolbarState? state = _toolbarStore.stateFor(id);
    if (state == null) {
      return false;
    }

    _dragSession.begin(
      id: id,
      startTopLeft: startTopLeft,
      pointerOffset: pointerOffset,
    );
    if (state.placement.isDocked) {
      state.placement = state.placement.copyWith(
        clearDock: true,
        offset: startTopLeft,
      );
      state.floatingAnchor = DockableToolbarGeometry.anchorFromOffset(
        offset: startTopLeft,
        panelSize: state.size,
        bounds: bounds,
        padding: canvasPadding,
      );
    }
    return true;
  }

  bool updateDrag({
    required Size bounds,
    required Offset pointerOffset,
    required bool Function(String id) isDockable,
    required DropTarget? Function({
      required Offset pointerOffset,
      required Size bounds,
    })
    nearestVisibleDropTarget,
    required EdgeInsets canvasPadding,
  }) {
    final String? draggingId = _dragSession.draggingId;
    if (draggingId == null) {
      return false;
    }
    final ToolbarState? state = _toolbarStore.stateFor(draggingId);
    if (state == null) {
      return false;
    }

    final Offset desired = _dragSession.pointerToPanelDelta == null
        ? pointerOffset
        : (pointerOffset - _dragSession.pointerToPanelDelta!);
    final Offset clamped = DockableToolbarGeometry.clampOffset(
      desired: desired,
      bounds: bounds,
      panelSize: state.size,
      padding: canvasPadding,
    );

    final DropTarget? hovered = isDockable(draggingId)
        ? nearestVisibleDropTarget(pointerOffset: pointerOffset, bounds: bounds)
        : null;

    _dragSession.update(
      pointerOffset: pointerOffset,
      panelOffset: clamped,
      hoveredDropTarget: hovered,
    );
    state.placement = state.placement.copyWith(
      clearDock: true,
      offset: clamped,
    );
    state.floatingAnchor = DockableToolbarGeometry.anchorFromOffset(
      offset: clamped,
      panelSize: state.size,
      bounds: bounds,
      padding: canvasPadding,
    );
    return true;
  }

  List<String> endDrag({
    required Size bounds,
    required bool Function(String id) isDockable,
    required List<DropTarget> Function(Size bounds) allDropTargets,
    required EdgeInsets canvasPadding,
  }) {
    final String? draggingId = _dragSession.draggingId;
    if (draggingId == null) {
      return const <String>[];
    }
    final String id = draggingId;
    final ToolbarState? state = _toolbarStore.stateFor(id);
    if (state == null) {
      _dragSession.clear();
      return const <String>[];
    }

    final Offset currentOffset =
        _dragSession.panelOffset ?? state.placement.offset;
    final Rect panelRect = Rect.fromLTWH(
      currentOffset.dx,
      currentOffset.dy,
      state.size.width,
      state.size.height,
    );

    final DropTarget? target = isDockable(id)
        ? _dropTargetUnderPanelRect(
            panelRect: panelRect,
            targets: allDropTargets(bounds),
          )
        : null;

    if (target != null) {
      state.placement = state.placement.copyWith(
        dockEdge: target.edge,
        dockLane: 0,
        orientation: DockableToolbarGeometry.orientationForEdge(target.edge),
      );
      state.floatingAnchor = null;
    } else {
      state.placement = state.placement.copyWith(
        clearDock: true,
        offset: DockableToolbarGeometry.clampOffset(
          desired: currentOffset,
          bounds: bounds,
          panelSize: state.size,
          padding: canvasPadding,
        ),
      );
    }
    _dragSession.clear();

    return _entries().firstWhereOrNull(
              (DockableToolbarEntry entry) => entry.id == id,
            ) ==
            null
        ? const <String>[]
        : <String>[id];
  }

  DropTarget? _dropTargetUnderPanelRect({
    required Rect panelRect,
    required List<DropTarget> targets,
  }) {
    DropTarget? best;
    double bestArea = 0;
    for (final DropTarget target in targets) {
      final Rect overlap = panelRect.intersect(target.rect);
      final double area = overlap.width * overlap.height;
      if (area > bestArea) {
        bestArea = area;
        best = target;
      }
    }
    return best;
  }
}
