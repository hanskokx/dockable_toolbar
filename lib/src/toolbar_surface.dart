import 'package:flutter/material.dart';

import 'drop_target.dart';
import 'toolbar_command_controller.dart';
import 'toolbar_controller.dart';
import 'toolbar_controller_lifecycle.dart';
import 'toolbar_drag_controller.dart';
import 'toolbar_drag_session.dart';
import 'toolbar_entry.dart';
import 'toolbar_layout_controller.dart';
import 'toolbar_placement.dart';
import 'toolbar_placement_coordinator.dart';
import 'toolbar_state.dart';
import 'toolbar_state_store.dart';
import 'toolbar_surface_stack_builder.dart';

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
/// An optional [controller] can reposition an already-mounted toolbar by id
/// without changing the toolbar list. This is useful for restoring a saved
/// layout after first mount or responding to other host-side commands.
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
    this.controller,
    this.onDockedInsetsChanged,
  });

  /// The toolbars to manage.
  ///
  /// Order is preserved in rendering (later entries are painted on top).
  final List<DockableToolbarEntry> toolbars;

  /// Padding inset from the surface edges within which toolbars are clamped.
  final EdgeInsets canvasPadding;

  /// Optional imperative controller for updating live toolbar placement.
  final DockableToolbarController? controller;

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
  final ToolbarStateStore _toolbarStore = ToolbarStateStore();
  final ToolbarDragSession _dragSession = ToolbarDragSession();
  late final ToolbarCommandController _commandController;
  late final ToolbarControllerLifecycle _controllerLifecycle;
  late final ToolbarDragController _dragController;
  late final ToolbarLayoutController _layoutController;
  late final ToolbarPlacementCoordinator _placementCoordinator;

  bool _sizeSyncScheduled = false;
  bool _normalizeScheduled = false;

  @override
  void initState() {
    super.initState();
    _toolbarStore.seed(widget.toolbars);
    _commandController = ToolbarCommandController(
      toolbarStore: _toolbarStore,
      dragSession: _dragSession,
      entries: () => widget.toolbars,
    );
    _controllerLifecycle = ToolbarControllerLifecycle(
      isMounted: () => mounted,
      hasPendingCommands: () =>
          widget.controller?.hasPendingPlacements ?? false,
      applyWithBounds: (Size bounds) =>
          _applyControllerPlacements(bounds: bounds),
      onBoundsChanged: () {
        _scheduleNormalization();
        _controllerLifecycle.scheduleApply();
      },
    );
    _dragController = ToolbarDragController(
      toolbarStore: _toolbarStore,
      dragSession: _dragSession,
      entries: () => widget.toolbars,
    );
    _layoutController = ToolbarLayoutController(
      toolbarStore: _toolbarStore,
      dragSession: _dragSession,
      entries: () => widget.toolbars,
      canvasPadding: () => widget.canvasPadding,
    );
    _placementCoordinator = ToolbarPlacementCoordinator(
      toolbarStore: _toolbarStore,
      dragSession: _dragSession,
      entries: () => widget.toolbars,
    );
    _controllerLifecycle.attach(widget.controller);
    _controllerLifecycle.scheduleApply();
    _scheduleSizeSync();
  }

  @override
  void didUpdateWidget(covariant DockableToolbarSurface oldWidget) {
    super.didUpdateWidget(oldWidget);

    _controllerLifecycle.replaceController(
      oldController: oldWidget.controller,
      newController: widget.controller,
    );

    final List<String> removedIds = _toolbarStore.syncEntries(
      oldEntries: oldWidget.toolbars,
      newEntries: widget.toolbars,
    );
    for (final String id in removedIds) {
      _dragSession.clearIfDragging(id);
    }

    _scheduleSizeSync();
    _scheduleNormalization();
    _controllerLifecycle.scheduleApply();
  }

  @override
  void dispose() {
    _controllerLifecycle.detach(widget.controller);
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
        _controllerLifecycle.handleLayoutBoundsChanged(bounds);

        // Check whether any orientation changed since the last build and
        // reschedule a size sync if so.
        bool orientationChanged = false;
        for (final DockableToolbarEntry entry in widget.toolbars) {
          final ToolbarState? state = _toolbarStore.stateFor(entry.id);
          if (state == null) {
            continue;
          }
          final DockableToolbarOrientation effective = _layoutController
              .effectiveOrientation(id: entry.id, entry: entry);
          if (_toolbarStore.updateKnownOrientation(entry.id, effective)) {
            orientationChanged = true;
          }
        }
        if (orientationChanged) {
          _scheduleSizeSync();
        }

        // Compute drop targets for the active drag (only for dockable panels).
        final List<DropTarget> activeDropTargets =
            _dragSession.draggingId != null &&
                _layoutController.isDockable(_dragSession.draggingId!)
            ? _layoutController.visibleDropTargets(bounds: bounds)
            : const <DropTarget>[];

        return ToolbarSurfaceStackBuilder(
          bounds: bounds,
          toolbars: widget.toolbars,
          activeDropTargets: activeDropTargets,
          dragActive: _dragSession.isActive,
          stateFor: _toolbarStore.stateFor,
          resolveTopLeft: (String id, Size panelBounds) =>
              _layoutController.resolvedTopLeft(id: id, bounds: panelBounds),
          effectiveOrientation: (String id, DockableToolbarEntry entry) =>
              _layoutController.effectiveOrientation(id: id, entry: entry),
          isDragging: _dragSession.isDragging,
          onToggleOrientation: (String id) {
            final DockableToolbarEntry? entry = widget.toolbars.withId(id);
            if (entry == null) {
              return;
            }
            _toggleOrientation(id: id, entry: entry);
          },
          onPanStart: (String id, DragStartDetails details) =>
              _startDrag(id: id, bounds: bounds, details: details),
          onPanUpdate: (DragUpdateDetails details) =>
              _updateDrag(details: details, bounds: bounds),
          onPanEnd: () => _endDrag(bounds: bounds),
        );
      },
    );
  }

  // -------------------------------------------------------------------------
  // Controller
  // -------------------------------------------------------------------------

  void _applyControllerPlacements({required Size bounds}) {
    final Map<String, DockableToolbarPlacement> requestedPlacements =
        widget.controller?.takePendingPlacements() ??
        <String, DockableToolbarPlacement>{};
    if (requestedPlacements.isEmpty) {
      return;
    }

    ToolbarCommandApplyResult applyResult = ToolbarCommandApplyResult.empty;

    setState(() {
      applyResult = _commandController.applyRequestedPlacements(
        requestedPlacements: requestedPlacements,
        bounds: bounds,
        canvasPadding: widget.canvasPadding,
        normalizePlacement: _normalizedPlacement,
      );
    });

    _commitPlacementUpdates(
      changedIds: applyResult.changedIds,
      sizeSyncNeeded: applyResult.sizeSyncNeeded,
    );
  }

  void _toggleOrientation({
    required String id,
    required DockableToolbarEntry entry,
  }) {
    final ToolbarState? state = _toolbarStore.stateFor(id);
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
    _commitPlacementUpdates(changedIds: <String>[id], sizeSyncNeeded: true);
  }

  // -------------------------------------------------------------------------
  // Drag
  // -------------------------------------------------------------------------

  void _startDrag({
    required String id,
    required Size bounds,
    required DragStartDetails details,
  }) {
    final Offset startTopLeft = _layoutController.resolvedTopLeft(
      id: id,
      bounds: bounds,
    );
    final Offset? pointerOffset = _globalToLocal(details.globalPosition);

    setState(() {
      _dragController.startDrag(
        id: id,
        bounds: bounds,
        startTopLeft: startTopLeft,
        pointerOffset: pointerOffset,
        canvasPadding: widget.canvasPadding,
      );
    });
  }

  void _updateDrag({required DragUpdateDetails details, required Size bounds}) {
    final Offset? pointerOffset = _globalToLocal(details.globalPosition);
    if (pointerOffset == null) {
      return;
    }

    setState(() {
      _dragController.updateDrag(
        bounds: bounds,
        pointerOffset: pointerOffset,
        isDockable: _layoutController.isDockable,
        nearestVisibleDropTarget: _layoutController.nearestVisibleDropTarget,
        canvasPadding: widget.canvasPadding,
      );
    });
  }

  void _endDrag({required Size bounds}) {
    List<String> changedIds = const <String>[];

    setState(() {
      changedIds = _dragController.endDrag(
        bounds: bounds,
        isDockable: _layoutController.isDockable,
        allDropTargets: (Size b) => _layoutController.allDropTargets(bounds: b),
        canvasPadding: widget.canvasPadding,
      );
    });

    if (changedIds.isNotEmpty) {
      _commitPlacementUpdates(changedIds: changedIds);
    }
  }

  // -------------------------------------------------------------------------
  // Bounds enforcement & anchor normalization
  // -------------------------------------------------------------------------

  void _scheduleNormalization() {
    if (!mounted || _normalizeScheduled) {
      return;
    }
    _normalizeScheduled = true;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _normalizeScheduled = false;
      if (!mounted) {
        return;
      }
      final Size? applyBounds = _controllerLifecycle.lastLayoutBounds;
      if (applyBounds == null) {
        return;
      }

      _normalizePlacementsInBounds(bounds: applyBounds);
    });
  }

  void _normalizePlacementsInBounds({required Size bounds}) {
    final List<String> changedIds = _placementCoordinator
        .normalizePlacementsInBounds(
          bounds: bounds,
          normalizePlacement: _normalizedPlacement,
        );

    if (changedIds.isEmpty) {
      return;
    }

    setState(() {});
    _commitPlacementUpdates(changedIds: changedIds);
  }

  DockableToolbarPlacement _normalizedPlacement({
    required String id,
    required DockableToolbarEntry entry,
    required DockableToolbarPlacement placement,
    required Size bounds,
  }) {
    return _layoutController.normalizedPlacement(
      id: id,
      entry: entry,
      placement: placement,
      bounds: bounds,
    );
  }

  void _commitPlacementUpdates({
    required Iterable<String> changedIds,
    bool sizeSyncNeeded = false,
  }) {
    _placementCoordinator.commitPlacementUpdates(
      changedIds: changedIds,
      sizeSyncNeeded: sizeSyncNeeded,
      scheduleSizeSync: _scheduleSizeSync,
      canvasPadding: widget.canvasPadding,
      onDockedInsetsChanged: widget.onDockedInsetsChanged,
    );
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
      final ToolbarState? state = _toolbarStore.stateFor(entry.id);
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
      _scheduleNormalization();
    }
    _placementCoordinator.emitDockedInsets(
      canvasPadding: widget.canvasPadding,
      onDockedInsetsChanged: widget.onDockedInsetsChanged,
    );
  }

  // -------------------------------------------------------------------------
  // Geometry helpers
  // -------------------------------------------------------------------------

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
}
