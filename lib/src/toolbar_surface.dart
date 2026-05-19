import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'drop_target.dart';
import 'drop_targets_painter.dart';
import 'floating_panel_anchor.dart';
import 'toolbar_entry.dart';
import 'toolbar_placement.dart';
import 'toolbar_state.dart';
import 'ui/dockable_frame.dart';

/// Root widget that hosts and coordinates any number of dockable toolbars.
///
/// Place this inside a [Stack] with [Positioned.fill] so that its layout
/// bounds match the region toolbars should be constrained to (typically a
/// canvas area). Each [DockableToolbarEntry] in [toolbars] becomes an
/// independently draggable panel.
///
/// Toolbars can be added and removed from [toolbars] at runtime. The surface
/// preserves placement for any [DockableToolbarEntry.id] that remains in the
/// list; new ids start from their [DockableToolbarEntry.initialPlacement].
///
/// Drop targets for docking are shown only when at least one
/// [DockableToolbarEntry.dockable] toolbar is actively being dragged.
///
/// ```dart
/// Positioned.fill(
///   child: DockableToolbarSurface(
///     toolbars: [
///       DockableToolbarEntry(
///         id: 'tools',
///         builder: (context, orientation) => MyToolbar(orientation: orientation),
///       ),
///     ],
///     onDockedInsetsChanged: (insets) { /* offset canvas */ },
///   ),
/// )
/// ```
class DockableToolbarSurface extends StatefulWidget {
  const DockableToolbarSurface({
    super.key,
    required this.toolbars,
    this.canvasPadding = const EdgeInsets.all(8),
    this.onDockedInsetsChanged,
  });

  /// The toolbars to manage.
  ///
  /// Order is preserved in rendering (later entries are painted on top).
  final List<DockableToolbarEntry> toolbars;

  /// Padding inset from the surface edges within which toolbars are clamped.
  final EdgeInsets canvasPadding;

  /// Called whenever the aggregate insets required for docked toolbars change.
  ///
  /// Host widgets typically use this to offset the canvas so that docked
  /// toolbars do not overlap the drawable area.
  final ValueChanged<EdgeInsets>? onDockedInsetsChanged;

  @override
  State<DockableToolbarSurface> createState() => _DockableToolbarSurfaceState();
}

// ---------------------------------------------------------------------------
// Internal state helpers
// ---------------------------------------------------------------------------

class _DockableToolbarSurfaceState extends State<DockableToolbarSurface> {
  final Map<String, ToolbarState> _states = {};

  String? _draggingId;
  Offset? _dragPanelOffset;
  Offset? _dragPointerOffset;
  Offset? _dragPointerToPanelDelta;
  DropTarget? _hoveredDropTarget;
  EdgeInsets? _lastEmittedDockedInsets;
  bool _sizeSyncScheduled = false;
  bool _normalizeScheduled = false;
  Size? _pendingNormalizeBounds;

  // Per-toolbar orientation-sync guards so we only reschedule when needed.
  final Map<String, DockableToolbarOrientation> _lastKnownOrientation = {};

  static const double _dockTargetThickness = 52;

  @override
  void initState() {
    super.initState();
    for (final DockableToolbarEntry entry in widget.toolbars) {
      _states[entry.id] = ToolbarState(
        initialPlacement: entry.initialPlacement,
      );
    }
    _scheduleSizeSync();
  }

  @override
  void didUpdateWidget(covariant DockableToolbarSurface oldWidget) {
    super.didUpdateWidget(oldWidget);

    final Set<String> oldIds = oldWidget.toolbars
        .map((DockableToolbarEntry e) => e.id)
        .toSet();
    final Set<String> newIds = widget.toolbars
        .map((DockableToolbarEntry e) => e.id)
        .toSet();

    // Add state for new toolbar ids.
    for (final DockableToolbarEntry entry in widget.toolbars) {
      if (!oldIds.contains(entry.id)) {
        _states[entry.id] = ToolbarState(
          initialPlacement: entry.initialPlacement,
        );
      }
    }

    // Remove state for toolbars that are no longer in the list.
    for (final String id in oldIds.difference(newIds)) {
      _states.remove(id);
      _lastKnownOrientation.remove(id);
      if (_draggingId == id) {
        _draggingId = null;
        _dragPanelOffset = null;
        _dragPointerOffset = null;
        _dragPointerToPanelDelta = null;
        _hoveredDropTarget = null;
      }
    }

    _scheduleSizeSync();
  }

  @override
  void dispose() {
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.toolbars.isEmpty) {
      return const SizedBox.expand();
    }

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final Size bounds = constraints.biggest;

        // TODO: Side-effects
        _ensurePlacementsInBounds(bounds: bounds);

        // TODO: Move to didChangeDependencies
        // Check whether any orientation changed since the last build and
        // reschedule a size sync if so.
        bool orientationChanged = false;
        for (final DockableToolbarEntry entry in widget.toolbars) {
          final ToolbarState? state = _states[entry.id];
          if (state == null) {
            continue;
          }
          final DockableToolbarOrientation effective = _effectiveOrientation(
            id: entry.id,
            entry: entry,
          );
          if (_lastKnownOrientation[entry.id] != effective) {
            _lastKnownOrientation[entry.id] = effective;
            orientationChanged = true;
          }
        }
        if (orientationChanged) {
          _scheduleSizeSync();
        }

        // Compute drop targets for the active drag (only for dockable panels).
        final List<DropTarget> activeDropTargets =
            _draggingId != null && _isDockable(_draggingId!)
            ? _visibleDropTargets(bounds: bounds)
            : const <DropTarget>[];

        final List<Widget> stackChildren = <Widget>[];

        // Keep this layer mounted to avoid subtree churn while dragging.
        stackChildren.add(
          Positioned.fill(
            key: const ValueKey<String>('dockable_toolbar_drop_targets_layer'),
            child: IgnorePointer(
              child: CustomPaint(
                painter: activeDropTargets.isEmpty
                    ? null
                    : DropTargetsPainter(
                        targets: activeDropTargets,
                        color: Theme.of(
                          context,
                        ).colorScheme.primary.withValues(alpha: 0.14),
                      ),
              ),
            ),
          ),
        );

        // One positioned frame per toolbar.
        final bool dragActive = _draggingId != null;
        for (final DockableToolbarEntry entry in widget.toolbars) {
          final ToolbarState? state = _states[entry.id];
          if (state == null) {
            continue;
          }
          final Offset topLeft = _resolvedTopLeft(id: entry.id, bounds: bounds);
          final DockableToolbarOrientation orientation = _effectiveOrientation(
            id: entry.id,
            entry: entry,
          );
          final bool isDocked =
              state.placement.isDocked && _draggingId != entry.id;

          stackChildren.add(
            Positioned(
              key: ValueKey<String>('dockable_toolbar_positioned_${entry.id}'),
              left: topLeft.dx,
              top: topLeft.dy,
              child: DockableFrame(
                key: state.key,
                orientation: orientation,
                isFloating: !isDocked,
                handleKey: ValueKey<String>(
                  'dockable_toolbar_handle_${entry.id}',
                ),
                floatingOrientationToggleKey: ValueKey<String>(
                  'dockable_toolbar_orientation_toggle_${entry.id}',
                ),
                showFloatingOrientationToggle:
                    entry.showOrientationToggle && !isDocked,
                orientationToggleTooltip: entry.orientationToggleTooltip,
                showTooltips: !dragActive,
                ignoreContentPointer: dragActive,
                onFloatingToggleOrientation: () =>
                    _toggleOrientation(id: entry.id, entry: entry),
                onPanStart: (DragStartDetails details) =>
                    _startDrag(id: entry.id, bounds: bounds, details: details),
                onPanUpdate: (DragUpdateDetails details) =>
                    _updateDrag(details: details, bounds: bounds),
                onPanEnd: () => _endDrag(bounds: bounds),
                child: entry.builder(context, orientation),
              ),
            ),
          );
        }

        return Stack(children: stackChildren);
      },
    );
  }

  // -------------------------------------------------------------------------
  // Orientation
  // -------------------------------------------------------------------------

  DockableToolbarOrientation _effectiveOrientation({
    required String id,
    required DockableToolbarEntry entry,
  }) {
    // Preview the dock-edge orientation while the user is hovering a target.
    if (_draggingId == id && entry.dockable && _hoveredDropTarget != null) {
      return _orientationForEdge(_hoveredDropTarget!.edge);
    }
    return _states[id]?.placement.orientation ??
        entry.initialPlacement.orientation;
  }

  void _toggleOrientation({
    required String id,
    required DockableToolbarEntry entry,
  }) {
    final ToolbarState? state = _states[id];
    if (state == null || state.placement.isDocked) {
      return;
    }
    final DockableToolbarOrientation next =
        state.placement.orientation == DockableToolbarOrientation.horizontal
        ? DockableToolbarOrientation.vertical
        : DockableToolbarOrientation.horizontal;
    setState(() {
      state.placement = state.placement.copyWith(orientation: next);
      state.floatingAnchor = null;
    });
    _scheduleSizeSync();
    _emitPlacementChange(id: id, state: state, entry: entry);
  }

  // -------------------------------------------------------------------------
  // Drag
  // -------------------------------------------------------------------------

  void _startDrag({
    required String id,
    required Size bounds,
    required DragStartDetails details,
  }) {
    if (_draggingId != null) {
      return;
    }
    final ToolbarState? state = _states[id];
    if (state == null) {
      return;
    }
    final Offset startTopLeft = _resolvedTopLeft(id: id, bounds: bounds);
    final Offset? pointerOffset = _globalToLocal(details.globalPosition);

    setState(() {
      _draggingId = id;
      _dragPanelOffset = startTopLeft;
      _dragPointerOffset = pointerOffset;
      _dragPointerToPanelDelta = pointerOffset == null
          ? null
          : (pointerOffset - startTopLeft);
      _hoveredDropTarget = null;
      if (state.placement.isDocked) {
        state.placement = state.placement.copyWith(
          clearDock: true,
          offset: startTopLeft,
        );
        state.floatingAnchor = _anchorFromOffset(
          offset: startTopLeft,
          panelSize: state.size,
          bounds: bounds,
          padding: widget.canvasPadding,
        );
      }
    });
  }

  void _updateDrag({required DragUpdateDetails details, required Size bounds}) {
    if (_draggingId == null) {
      return;
    }
    final ToolbarState? state = _states[_draggingId!];
    if (state == null) {
      return;
    }

    final Offset? pointerOffset = _globalToLocal(details.globalPosition);
    if (pointerOffset == null) {
      return;
    }

    final Offset desired = _dragPointerToPanelDelta == null
        ? pointerOffset
        : (pointerOffset - _dragPointerToPanelDelta!);
    final Offset clamped = _clampOffset(
      desired: desired,
      bounds: bounds,
      paletteSize: state.size,
      padding: widget.canvasPadding,
    );

    final DropTarget? hovered = _isDockable(_draggingId!)
        ? _nearestVisibleDropTarget(
            pointerOffset: pointerOffset,
            bounds: bounds,
          )
        : null;

    setState(() {
      _dragPointerOffset = pointerOffset;
      _hoveredDropTarget = hovered;
      _dragPanelOffset = clamped;
      state.placement = state.placement.copyWith(
        clearDock: true,
        offset: clamped,
      );
      state.floatingAnchor = _anchorFromOffset(
        offset: clamped,
        panelSize: state.size,
        bounds: bounds,
        padding: widget.canvasPadding,
      );
    });
  }

  void _endDrag({required Size bounds}) {
    if (_draggingId == null) {
      return;
    }
    final String id = _draggingId!;
    final ToolbarState? state = _states[id];
    if (state == null) {
      _draggingId = null;
      return;
    }
    final DockableToolbarEntry? entry = _entryForId(id);

    final Offset currentOffset = _dragPanelOffset ?? state.placement.offset;
    final Rect panelRect = Rect.fromLTWH(
      currentOffset.dx,
      currentOffset.dy,
      state.size.width,
      state.size.height,
    );

    final DropTarget? target = _isDockable(id)
        ? _dropTargetUnderPanelRect(
            panelRect: panelRect,
            targets: _allDropTargets(bounds: bounds),
          )
        : null;

    setState(() {
      if (target != null) {
        state.placement = state.placement.copyWith(
          dockEdge: target.edge,
          dockLane: 0,
          orientation: _orientationForEdge(target.edge),
        );
        state.floatingAnchor = null;
      } else {
        state.placement = state.placement.copyWith(
          clearDock: true,
          offset: _clampOffset(
            desired: currentOffset,
            bounds: bounds,
            paletteSize: state.size,
            padding: widget.canvasPadding,
          ),
        );
      }
      _draggingId = null;
      _dragPanelOffset = null;
      _dragPointerOffset = null;
      _dragPointerToPanelDelta = null;
      _hoveredDropTarget = null;
    });

    if (entry != null) {
      _emitPlacementChange(id: id, state: state, entry: entry);
    }
    _emitDockedInsets();
  }

  // -------------------------------------------------------------------------
  // Position resolution
  // -------------------------------------------------------------------------

  Offset _resolvedTopLeft({required String id, required Size bounds}) {
    final ToolbarState? state = _states[id];
    if (state == null) {
      return Offset.zero;
    }

    if (_draggingId == id && _dragPanelOffset != null) {
      return _dragPanelOffset!;
    }

    final DockableToolbarPlacement placement = state.placement;
    final Size panelSize = state.size;

    if (!placement.isDocked) {
      return _clampOffset(
        desired: placement.offset,
        bounds: bounds,
        paletteSize: panelSize,
        padding: widget.canvasPadding,
      );
    }

    // Docked position.
    final Offset dockedOffset = switch (placement.dockEdge!) {
      DockableToolbarDockEdge.left => Offset(
        widget.canvasPadding.left,
        widget.canvasPadding.top,
      ),
      DockableToolbarDockEdge.right => Offset(
        bounds.width - widget.canvasPadding.right - panelSize.width,
        widget.canvasPadding.top,
      ),
      DockableToolbarDockEdge.top => Offset(
        widget.canvasPadding.left,
        widget.canvasPadding.top,
      ),
      DockableToolbarDockEdge.bottom => Offset(
        widget.canvasPadding.left,
        bounds.height - widget.canvasPadding.bottom - panelSize.height,
      ),
    };

    return _clampOffset(
      desired: dockedOffset,
      bounds: bounds,
      paletteSize: panelSize,
      padding: widget.canvasPadding,
    );
  }

  // -------------------------------------------------------------------------
  // Bounds enforcement & anchor normalization
  // -------------------------------------------------------------------------

  void _ensurePlacementsInBounds({required Size bounds}) {
    _pendingNormalizeBounds = bounds;
    if (!mounted || _normalizeScheduled) {
      return;
    }
    _normalizeScheduled = true;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _normalizeScheduled = false;
      if (!mounted) {
        return;
      }

      final Size applyBounds = _pendingNormalizeBounds ?? bounds;
      _pendingNormalizeBounds = null;

      bool changed = false;
      for (final DockableToolbarEntry entry in widget.toolbars) {
        final ToolbarState? state = _states[entry.id];
        if (state == null) {
          continue;
        }
        final DockableToolbarPlacement next = _normalizedPlacement(
          id: entry.id,
          entry: entry,
          placement: state.placement,
          bounds: applyBounds,
        );
        if (next != state.placement) {
          state.placement = next;
          changed = true;
        }
      }

      if (!changed) {
        return;
      }

      setState(() {});
      _emitAllPlacementChanges();
    });
  }

  DockableToolbarPlacement _normalizedPlacement({
    required String id,
    required DockableToolbarEntry entry,
    required DockableToolbarPlacement placement,
    required Size bounds,
  }) {
    // Non-dockable toolbars must always be floating.
    if (!entry.dockable && placement.isDocked) {
      return placement.copyWith(clearDock: true, dockLane: 0);
    }

    if (placement.isDocked) {
      // Ensure orientation matches the docked edge.
      final DockableToolbarOrientation edgeOrientation = _orientationForEdge(
        placement.dockEdge!,
      );
      return placement.copyWith(orientation: edgeOrientation, dockLane: 0);
    }

    // Floating: maintain or compute anchor so the panel tracks the edge it
    // is closest to during resize.
    final ToolbarState state = _states[id]!;
    FloatingPanelAnchor anchor =
        state.floatingAnchor ??
        _anchorFromOffset(
          offset: placement.offset,
          panelSize: state.size,
          bounds: bounds,
          padding: widget.canvasPadding,
        );
    state.floatingAnchor ??= anchor;

    final Offset anchoredOffset = _offsetFromAnchor(
      anchor: anchor,
      panelSize: state.size,
      bounds: bounds,
      padding: widget.canvasPadding,
    );
    return placement.copyWith(offset: anchoredOffset);
  }

  // -------------------------------------------------------------------------
  // Drop targets
  // -------------------------------------------------------------------------

  bool _isDockable(String id) {
    return _entryForId(id)?.dockable ?? false;
  }

  List<DropTarget> _allDropTargets({required Size bounds}) {
    return DockableToolbarDockEdge.values
        .map(
          (DockableToolbarDockEdge edge) => DropTarget(
            edge: edge,
            rect: _dropRectForEdge(
              bounds: bounds,
              edge: edge,
              padding: widget.canvasPadding,
            ),
          ),
        )
        .toList(growable: false);
  }

  List<DropTarget> _visibleDropTargets({required Size bounds}) {
    if (_draggingId == null || _dragPointerOffset == null) {
      return const <DropTarget>[];
    }
    return _visibleDropTargetsForPointer(
      pointerOffset: _dragPointerOffset,
      bounds: bounds,
    );
  }

  List<DropTarget> _visibleDropTargetsForPointer({
    required Offset? pointerOffset,
    required Size bounds,
  }) {
    if (pointerOffset == null) {
      return const <DropTarget>[];
    }
    final List<DropTarget> all = _allDropTargets(bounds: bounds);
    if (all.isEmpty) {
      return const <DropTarget>[];
    }

    final Map<DockableToolbarDockEdge, double> distances =
        <DockableToolbarDockEdge, double>{};
    for (final DropTarget target in all) {
      distances[target.edge] = _distanceToRect(pointerOffset, target.rect);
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
        .where((DropTarget t) => visibleEdges.contains(t.edge))
        .toList(growable: false);
  }

  DropTarget? _nearestVisibleDropTarget({
    required Offset pointerOffset,
    required Size bounds,
  }) {
    final List<DropTarget> visible = _visibleDropTargetsForPointer(
      pointerOffset: pointerOffset,
      bounds: bounds,
    );
    if (visible.isEmpty) {
      return null;
    }
    DropTarget? best;
    double bestDist = double.infinity;
    for (final DropTarget t in visible) {
      final double d = _distanceToRect(pointerOffset, t.rect);
      if (d < bestDist) {
        bestDist = d;
        best = t;
      }
    }
    return best;
  }

  DropTarget? _dropTargetUnderPanelRect({
    required Rect panelRect,
    required List<DropTarget> targets,
  }) {
    DropTarget? best;
    double bestArea = 0;
    for (final DropTarget t in targets) {
      final Rect overlap = panelRect.intersect(t.rect);
      final double area = overlap.width * overlap.height;
      if (area > bestArea) {
        bestArea = area;
        best = t;
      }
    }
    return best;
  }

  // -------------------------------------------------------------------------
  // Inset computation & emission
  // -------------------------------------------------------------------------

  void _emitDockedInsets() {
    if (widget.onDockedInsetsChanged == null) {
      return;
    }
    final EdgeInsets next = _computeDockedInsets();
    if (_lastEmittedDockedInsets == next) {
      return;
    }
    _lastEmittedDockedInsets = next;
    widget.onDockedInsetsChanged?.call(next);
  }

  EdgeInsets _computeDockedInsets() {
    double consumed(DockableToolbarDockEdge edge) {
      double total = 0;
      for (final DockableToolbarEntry entry in widget.toolbars) {
        if (!entry.dockable) {
          continue;
        }
        final ToolbarState? state = _states[entry.id];
        if (state == null) {
          continue;
        }
        final bool isDocked =
            state.placement.dockEdge == edge && _draggingId != entry.id;
        if (!isDocked) {
          continue;
        }
        final double dim = switch (edge) {
          DockableToolbarDockEdge.left ||
          DockableToolbarDockEdge.right => state.size.width,
          DockableToolbarDockEdge.top ||
          DockableToolbarDockEdge.bottom => state.size.height,
        };
        final double padding = switch (edge) {
          DockableToolbarDockEdge.left => widget.canvasPadding.left,
          DockableToolbarDockEdge.right => widget.canvasPadding.right,
          DockableToolbarDockEdge.top => widget.canvasPadding.top,
          DockableToolbarDockEdge.bottom => widget.canvasPadding.bottom,
        };
        total += dim + padding;
      }
      return total;
    }

    return EdgeInsets.fromLTRB(
      consumed(DockableToolbarDockEdge.left),
      consumed(DockableToolbarDockEdge.top),
      consumed(DockableToolbarDockEdge.right),
      consumed(DockableToolbarDockEdge.bottom),
    );
  }

  void _emitPlacementChange({
    required String id,
    required ToolbarState state,
    required DockableToolbarEntry entry,
  }) {
    entry.onPlacementChanged?.call(state.placement);
    _emitDockedInsets();
  }

  void _emitAllPlacementChanges() {
    for (final DockableToolbarEntry entry in widget.toolbars) {
      final ToolbarState? state = _states[entry.id];
      if (state != null) {
        entry.onPlacementChanged?.call(state.placement);
      }
    }
    _emitDockedInsets();
  }

  // -------------------------------------------------------------------------
  // Size sync
  // -------------------------------------------------------------------------

  void _scheduleSizeSync() {
    if (!mounted || _sizeSyncScheduled) {
      return;
    }
    _sizeSyncScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _sizeSyncScheduled = false;
      if (!mounted) {
        return;
      }
      _syncSizes();
    });
  }

  void _syncSizes() {
    bool changed = false;
    for (final DockableToolbarEntry entry in widget.toolbars) {
      final ToolbarState? state = _states[entry.id];
      if (state == null) {
        continue;
      }
      try {
        final BuildContext? ctx = state.key.currentContext;
        if (ctx is Element && ctx.mounted) {
          final RenderBox? box = ctx.findRenderObject() as RenderBox?;
          if (box != null && box.attached && box.size != state.size) {
            state.size = box.size;
            changed = true;
          }
        }
      } catch (_) {
        // The keyed element can be inactive during transient rebuilds.
      }
    }
    if (changed && mounted) {
      setState(() {});
    }
    _emitDockedInsets();
  }

  // -------------------------------------------------------------------------
  // Geometry helpers
  // -------------------------------------------------------------------------

  DockableToolbarEntry? _entryForId(String id) {
    for (final DockableToolbarEntry e in widget.toolbars) {
      if (e.id == id) {
        return e;
      }
    }
    return null;
  }

  Offset? _globalToLocal(Offset globalPosition) {
    try {
      final RenderBox? box = context.findRenderObject() as RenderBox?;
      if (box == null || !box.attached) {
        return null;
      }
      return box.globalToLocal(globalPosition);
    } catch (_) {
      return null;
    }
  }

  static DockableToolbarOrientation _orientationForEdge(
    DockableToolbarDockEdge edge,
  ) {
    return switch (edge) {
      DockableToolbarDockEdge.left ||
      DockableToolbarDockEdge.right => DockableToolbarOrientation.vertical,
      DockableToolbarDockEdge.top ||
      DockableToolbarDockEdge.bottom => DockableToolbarOrientation.horizontal,
    };
  }

  static FloatingPanelAnchor _anchorFromOffset({
    required Offset offset,
    required Size panelSize,
    required Size bounds,
    required EdgeInsets padding,
  }) {
    final double leftDist = (offset.dx - padding.left).clamp(
      0,
      double.infinity,
    );
    final double rightDist =
        (bounds.width - padding.right - (offset.dx + panelSize.width)).clamp(
          0,
          double.infinity,
        );
    final bool fromRight = rightDist < leftDist;

    final double topDist = (offset.dy - padding.top).clamp(0, double.infinity);
    final double bottomDist =
        (bounds.height - padding.bottom - (offset.dy + panelSize.height)).clamp(
          0,
          double.infinity,
        );
    final bool fromBottom = bottomDist < topDist;

    return FloatingPanelAnchor(
      horizontal: FloatingAxisAnchor(
        fromEnd: fromRight,
        distance: fromRight ? rightDist : leftDist,
      ),
      vertical: FloatingAxisAnchor(
        fromEnd: fromBottom,
        distance: fromBottom ? bottomDist : topDist,
      ),
    );
  }

  static Offset _offsetFromAnchor({
    required FloatingPanelAnchor anchor,
    required Size panelSize,
    required Size bounds,
    required EdgeInsets padding,
  }) {
    final double rawX = anchor.horizontal.fromEnd
        ? bounds.width -
              padding.right -
              panelSize.width -
              anchor.horizontal.distance
        : padding.left + anchor.horizontal.distance;
    final double rawY = anchor.vertical.fromEnd
        ? bounds.height -
              padding.bottom -
              panelSize.height -
              anchor.vertical.distance
        : padding.top + anchor.vertical.distance;

    return _clampOffset(
      desired: Offset(rawX, rawY),
      bounds: bounds,
      paletteSize: panelSize,
      padding: padding,
    );
  }

  static Offset _clampOffset({
    required Offset desired,
    required Size bounds,
    required Size paletteSize,
    required EdgeInsets padding,
  }) {
    final double minX = padding.left;
    final double minY = padding.top;
    final double maxX =
        bounds.width -
        padding.right -
        (paletteSize.width == 0 ? 1 : paletteSize.width);
    final double maxY =
        bounds.height -
        padding.bottom -
        (paletteSize.height == 0 ? 1 : paletteSize.height);
    final double x = minX <= maxX ? desired.dx.clamp(minX, maxX) : minX;
    final double y = minY <= maxY ? desired.dy.clamp(minY, maxY) : minY;
    return Offset(x, y);
  }

  static Rect _dropRectForEdge({
    required Size bounds,
    required DockableToolbarDockEdge edge,
    required EdgeInsets padding,
  }) {
    return switch (edge) {
      DockableToolbarDockEdge.left => Rect.fromLTWH(
        padding.left,
        padding.top,
        _dockTargetThickness,
        bounds.height - padding.top - padding.bottom,
      ),
      DockableToolbarDockEdge.right => Rect.fromLTWH(
        bounds.width - padding.right - _dockTargetThickness,
        padding.top,
        _dockTargetThickness,
        bounds.height - padding.top - padding.bottom,
      ),
      DockableToolbarDockEdge.top => Rect.fromLTWH(
        padding.left,
        padding.top,
        bounds.width - padding.left - padding.right,
        _dockTargetThickness,
      ),
      DockableToolbarDockEdge.bottom => Rect.fromLTWH(
        padding.left,
        bounds.height - padding.bottom - _dockTargetThickness,
        bounds.width - padding.left - padding.right,
        _dockTargetThickness,
      ),
    };
  }

  static double _distanceToRect(Offset point, Rect rect) {
    final double dx = point.dx < rect.left
        ? rect.left - point.dx
        : (point.dx > rect.right ? point.dx - rect.right : 0);
    final double dy = point.dy < rect.top
        ? rect.top - point.dy
        : (point.dy > rect.bottom ? point.dy - rect.bottom : 0);
    return math.sqrt(dx * dx + dy * dy);
  }
}
