import 'package:dockable_toolbar/src/controllers/toolbar_command_controller.dart';
import 'package:dockable_toolbar/src/controllers/toolbar_controller.dart';
import 'package:dockable_toolbar/src/controllers/toolbar_controller_lifecycle.dart';
import 'package:dockable_toolbar/src/controllers/toolbar_controller_state.dart';
import 'package:dockable_toolbar/src/controllers/toolbar_interaction_controller.dart';
import 'package:dockable_toolbar/src/controllers/toolbar_layout_controller.dart';
import 'package:dockable_toolbar/src/controllers/toolbar_placement_coordinator.dart';
import 'package:dockable_toolbar/src/controllers/toolbar_surface_runtime_controller.dart';
import 'package:dockable_toolbar/src/drag/drop_target.dart';
import 'package:dockable_toolbar/src/drag/toolbar_drag_controller.dart';
import 'package:dockable_toolbar/src/drag/toolbar_drag_session.dart';
import 'package:dockable_toolbar/src/models/toolbar_entry.dart';
import 'package:dockable_toolbar/src/models/toolbar_placement.dart';
import 'package:dockable_toolbar/src/models/toolbar_state.dart';
import 'package:dockable_toolbar/src/models/toolbar_state_store.dart';
import 'package:dockable_toolbar/src/surface/toolbar_surface_stack_builder.dart';
import 'package:dockable_toolbar/src/theme/dockable_toolbar_theme.dart';
import 'package:flutter/material.dart';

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
  EdgeInsets _effectiveCanvasPadding = const EdgeInsets.all(8);
  double _effectiveDropTargetThickness = 52;
  late final ToolbarCommandController _commandController;
  late final ToolbarControllerLifecycle _controllerLifecycle;
  late final ToolbarDragController _dragController;
  late final ToolbarInteractionController _interactionController;
  late final ToolbarLayoutController _layoutController;
  late final ToolbarPlacementCoordinator _placementCoordinator;
  late final ToolbarSurfaceRuntimeController _runtimeController;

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
      hasPendingCommands: () => widget.controller == null
          ? false
          : ToolbarControllerState.hasPendingPlacementUpdates(
              widget.controller!,
            ),
      applyWithBounds: (Size bounds) =>
          _applyControllerPlacements(bounds: bounds),
      onBoundsChanged: () {
        _runtimeController.scheduleNormalization();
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
      canvasPadding: () => _effectiveCanvasPadding,
      dropTargetThickness: () => _effectiveDropTargetThickness,
    );
    _interactionController = ToolbarInteractionController(
      toolbarStore: _toolbarStore,
      dragController: _dragController,
      layoutController: _layoutController,
      canvasPadding: () => _effectiveCanvasPadding,
    );
    _placementCoordinator = ToolbarPlacementCoordinator(
      toolbarStore: _toolbarStore,
      dragSession: _dragSession,
      entries: () => widget.toolbars,
    );
    _runtimeController = ToolbarSurfaceRuntimeController(
      isMounted: () => mounted,
      currentBounds: () => _controllerLifecycle.lastLayoutBounds,
      entries: () => widget.toolbars,
      stateFor: _toolbarStore.stateFor,
      setState: setState,
      normalizeInBounds: (Size bounds) =>
          _placementCoordinator.normalizePlacementsInBounds(
            bounds: bounds,
            normalizePlacement: _layoutController.normalizedPlacement,
          ),
      commitPlacementUpdates: (Iterable<String> changedIds) =>
          _commitPlacementUpdates(changedIds: changedIds),
      emitDockedInsets: () {
        _placementCoordinator.emitDockedInsets(
          canvasPadding: _effectiveCanvasPadding,
          onDockedInsetsChanged: widget.onDockedInsetsChanged,
        );
      },
    );
    _controllerLifecycle.attach(widget.controller);
    _controllerLifecycle.scheduleApply();
    _runtimeController.scheduleSizeSync();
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

    _runtimeController.scheduleSizeSync();
    _runtimeController.scheduleNormalization();
    _controllerLifecycle.scheduleApply();
  }

  @override
  void dispose() {
    _controllerLifecycle.detach(widget.controller);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final DockableToolbarThemeData resolvedTheme = DockableToolbarTheme.of(
      context,
    );
    final DockableToolbarThemeData? maybeTheme = DockableToolbarTheme.maybeOf(
      context,
    );
    _effectiveCanvasPadding =
        maybeTheme?.surface?.canvasPadding ?? widget.canvasPadding;
    _effectiveDropTargetThickness = resolvedTheme.dropTarget!.thickness!;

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
          _runtimeController.scheduleSizeSync();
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
          hoveredDropEdge: _dragSession.hoveredDropTarget?.edge,
          stateFor: _toolbarStore.stateFor,
          resolveTopLeft: (String id, Size panelBounds) =>
              _layoutController.resolvedTopLeft(id: id, bounds: panelBounds),
          effectiveOrientation: (String id, DockableToolbarEntry entry) =>
              _layoutController.effectiveOrientation(id: id, entry: entry),
          isDragging: _dragSession.isDragging,
          onToggleOrientation: _toggleOrientation,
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
        widget.controller == null
        ? <String, DockableToolbarPlacement>{}
        : ToolbarControllerState.takePendingPlacementUpdates(
            widget.controller!,
          );
    if (requestedPlacements.isEmpty) {
      return;
    }

    ToolbarCommandApplyResult applyResult = ToolbarCommandApplyResult.empty;

    setState(() {
      applyResult = _commandController.applyRequestedPlacements(
        requestedPlacements: requestedPlacements,
        bounds: bounds,
        canvasPadding: _effectiveCanvasPadding,
        normalizePlacement: _layoutController.normalizedPlacement,
      );
    });

    _commitPlacementUpdates(
      changedIds: applyResult.changedIds,
      sizeSyncNeeded: applyResult.sizeSyncNeeded,
    );
  }

  void _toggleOrientation(String id) {
    bool changed = false;
    setState(() {
      changed = _interactionController.toggleFloatingOrientation(id);
    });
    if (!changed) {
      return;
    }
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
    final Offset? pointerOffset = _globalToLocal(details.globalPosition);

    setState(() {
      _interactionController.startDrag(
        id: id,
        bounds: bounds,
        pointerOffset: pointerOffset,
      );
    });
  }

  void _updateDrag({required DragUpdateDetails details, required Size bounds}) {
    final Offset? pointerOffset = _globalToLocal(details.globalPosition);
    if (pointerOffset == null) {
      return;
    }

    setState(() {
      _interactionController.updateDrag(
        bounds: bounds,
        pointerOffset: pointerOffset,
      );
    });
  }

  void _endDrag({required Size bounds}) {
    List<String> changedIds = const <String>[];

    setState(() {
      changedIds = _interactionController.endDrag(bounds: bounds);
    });

    if (changedIds.isNotEmpty) {
      _commitPlacementUpdates(changedIds: changedIds);
    }
  }

  void _commitPlacementUpdates({
    required Iterable<String> changedIds,
    bool sizeSyncNeeded = false,
  }) {
    _placementCoordinator.commitPlacementUpdates(
      changedIds: changedIds,
      sizeSyncNeeded: sizeSyncNeeded,
      scheduleSizeSync: _runtimeController.scheduleSizeSync,
      canvasPadding: _effectiveCanvasPadding,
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
