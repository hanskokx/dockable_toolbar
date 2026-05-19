import 'package:collection/collection.dart';
import 'package:dockable_toolbar/src/drag/drop_target.dart';
import 'package:dockable_toolbar/src/drag/toolbar_drag_session.dart';
import 'package:dockable_toolbar/src/layout/toolbar_geometry.dart';
import 'package:dockable_toolbar/src/models/floating_panel_anchor.dart';
import 'package:dockable_toolbar/src/models/toolbar_entry.dart';
import 'package:dockable_toolbar/src/models/toolbar_placement.dart';
import 'package:dockable_toolbar/src/models/toolbar_state.dart';
import 'package:dockable_toolbar/src/models/toolbar_state_store.dart';
import 'package:flutter/widgets.dart';

/// Internal controller for layout and drop-target calculations.
class ToolbarLayoutController {
  ToolbarLayoutController({
    required ToolbarStateStore toolbarStore,
    required ToolbarDragSession dragSession,
    required List<DockableToolbarEntry> Function() entries,
    required EdgeInsets Function() canvasPadding,
    required double Function() dropTargetThickness,
  }) : _toolbarStore = toolbarStore,
       _dragSession = dragSession,
       _entries = entries,
       _canvasPadding = canvasPadding,
       _dropTargetThickness = dropTargetThickness;

  final ToolbarStateStore _toolbarStore;
  final ToolbarDragSession _dragSession;
  final List<DockableToolbarEntry> Function() _entries;
  final EdgeInsets Function() _canvasPadding;
  final double Function() _dropTargetThickness;

  DockableToolbarOrientation effectiveOrientation({
    required String id,
    required DockableToolbarEntry entry,
  }) {
    if (_dragSession.isDragging(id) &&
        entry.dockable &&
        _dragSession.hoveredDropTarget != null) {
      return DockableToolbarGeometry.orientationForEdge(
        _dragSession.hoveredDropTarget!.edge,
      );
    }
    return _toolbarStore.stateFor(id)?.placement.orientation ??
        entry.initialPlacement.orientation;
  }

  bool isDockable(String id) {
    return _entries()
            .firstWhereOrNull((DockableToolbarEntry entry) => entry.id == id)
            ?.dockable ??
        false;
  }

  Offset resolvedTopLeft({required String id, required Size bounds}) {
    final ToolbarState? state = _toolbarStore.stateFor(id);
    if (state == null) {
      return Offset.zero;
    }

    if (_dragSession.isDragging(id) && _dragSession.panelOffset != null) {
      return _dragSession.panelOffset!;
    }

    final DockableToolbarPlacement placement = state.placement;
    final Size panelSize = state.size;
    final EdgeInsets padding = _canvasPadding();

    if (!placement.isDocked) {
      return DockableToolbarGeometry.clampOffset(
        desired: placement.offset,
        bounds: bounds,
        panelSize: panelSize,
        padding: padding,
      );
    }

    final Offset dockedOffset = switch (placement.dockEdge!) {
      DockableToolbarDockEdge.left => Offset(padding.left, padding.top),
      DockableToolbarDockEdge.right => Offset(
        bounds.width - padding.right - panelSize.width,
        padding.top,
      ),
      DockableToolbarDockEdge.top => Offset(padding.left, padding.top),
      DockableToolbarDockEdge.bottom => Offset(
        padding.left,
        bounds.height - padding.bottom - panelSize.height,
      ),
    };

    return DockableToolbarGeometry.clampOffset(
      desired: dockedOffset,
      bounds: bounds,
      panelSize: panelSize,
      padding: padding,
    );
  }

  DockableToolbarPlacement normalizedPlacement({
    required String id,
    required DockableToolbarEntry entry,
    required DockableToolbarPlacement placement,
    required Size bounds,
  }) {
    if (!entry.dockable && placement.isDocked) {
      return placement.copyWith(clearDock: true, dockLane: 0);
    }

    if (placement.isDocked) {
      final DockableToolbarOrientation edgeOrientation =
          DockableToolbarGeometry.orientationForEdge(placement.dockEdge!);
      return placement.copyWith(orientation: edgeOrientation, dockLane: 0);
    }

    final ToolbarState state = _toolbarStore.stateFor(id)!;
    final EdgeInsets padding = _canvasPadding();
    FloatingPanelAnchor anchor =
        state.floatingAnchor ??
        DockableToolbarGeometry.anchorFromOffset(
          offset: placement.offset,
          panelSize: state.size,
          bounds: bounds,
          padding: padding,
        );
    state.floatingAnchor ??= anchor;

    final Offset anchoredOffset = DockableToolbarGeometry.offsetFromAnchor(
      anchor: anchor,
      panelSize: state.size,
      bounds: bounds,
      padding: padding,
    );
    return placement.copyWith(offset: anchoredOffset);
  }

  List<DropTarget> allDropTargets({required Size bounds}) {
    final EdgeInsets padding = _canvasPadding();
    final double thickness = _dropTargetThickness();
    return DockableToolbarDockEdge.values
        .map(
          (DockableToolbarDockEdge edge) => DropTarget(
            edge: edge,
            rect: DockableToolbarGeometry.dropRectForEdge(
              bounds: bounds,
              edge: edge,
              padding: padding,
              thickness: thickness,
            ),
          ),
        )
        .toList(growable: false);
  }

  List<DropTarget> visibleDropTargets({required Size bounds}) {
    if (_dragSession.draggingId == null || _dragSession.pointerOffset == null) {
      return const <DropTarget>[];
    }
    return visibleDropTargetsForPointer(
      pointerOffset: _dragSession.pointerOffset,
      bounds: bounds,
    );
  }

  List<DropTarget> visibleDropTargetsForPointer({
    required Offset? pointerOffset,
    required Size bounds,
  }) {
    if (pointerOffset == null) {
      return const <DropTarget>[];
    }
    final List<DropTarget> all = allDropTargets(bounds: bounds);
    if (all.isEmpty) {
      return const <DropTarget>[];
    }

    final Map<DockableToolbarDockEdge, double> distances =
        <DockableToolbarDockEdge, double>{};
    for (final DropTarget target in all) {
      distances[target.edge] = DockableToolbarGeometry.distanceToRect(
        pointerOffset,
        target.rect,
      );
    }

    final double minDistance = distances.values.reduce(
      (double a, double b) => a < b ? a : b,
    );
    const double nearEdgeThreshold = 72;
    if (minDistance > nearEdgeThreshold) {
      return const <DropTarget>[];
    }

    const double cornerTolerance = 14;
    final Set<DockableToolbarDockEdge> visibleEdges =
        <DockableToolbarDockEdge>{};
    distances.forEach((DockableToolbarDockEdge edge, double distance) {
      if (distance <= minDistance + cornerTolerance) {
        visibleEdges.add(edge);
      }
    });

    return all
        .where((DropTarget target) => visibleEdges.contains(target.edge))
        .toList(growable: false);
  }

  DropTarget? nearestVisibleDropTarget({
    required Offset pointerOffset,
    required Size bounds,
  }) {
    final List<DropTarget> visible = visibleDropTargetsForPointer(
      pointerOffset: pointerOffset,
      bounds: bounds,
    );
    if (visible.isEmpty) {
      return null;
    }
    DropTarget? best;
    double bestDist = double.infinity;
    for (final DropTarget target in visible) {
      final double distance = DockableToolbarGeometry.distanceToRect(
        pointerOffset,
        target.rect,
      );
      if (distance < bestDist) {
        bestDist = distance;
        best = target;
      }
    }
    return best;
  }
}
