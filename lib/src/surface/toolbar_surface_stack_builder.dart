import 'package:dockable_toolbar/src/drag/drop_target.dart';
import 'package:dockable_toolbar/src/drag/drop_targets_painter.dart';
import 'package:dockable_toolbar/src/models/toolbar_entry.dart';
import 'package:dockable_toolbar/src/models/toolbar_placement.dart';
import 'package:dockable_toolbar/src/models/toolbar_state.dart';
import 'package:dockable_toolbar/src/theme/dockable_toolbar_theme.dart';
import 'package:dockable_toolbar/src/ui/dockable_frame.dart';
import 'package:flutter/material.dart';

/// Internal render builder for the toolbar surface stack layers.
class ToolbarSurfaceStackBuilder extends StatelessWidget {
  const ToolbarSurfaceStackBuilder({
    super.key,
    required this.bounds,
    required this.toolbars,
    required this.activeDropTargets,
    required this.dragActive,
    required this.hoveredDropEdge,
    required this.stateFor,
    required this.resolveTopLeft,
    required this.effectiveOrientation,
    required this.isDragging,
    required this.onToggleOrientation,
    required this.onPanStart,
    required this.onPanUpdate,
    required this.onPanEnd,
  });

  final Size bounds;
  final List<DockableToolbarEntry> toolbars;
  final List<DropTarget> activeDropTargets;
  final bool dragActive;
  final DockableToolbarDockEdge? hoveredDropEdge;
  final ToolbarState? Function(String id) stateFor;
  final Offset Function(String id, Size bounds) resolveTopLeft;
  final DockableToolbarOrientation Function(
    String id,
    DockableToolbarEntry entry,
  )
  effectiveOrientation;
  final bool Function(String id) isDragging;
  final void Function(String id) onToggleOrientation;
  final void Function(String id, DragStartDetails details) onPanStart;
  final void Function(DragUpdateDetails details) onPanUpdate;
  final VoidCallback onPanEnd;

  @override
  Widget build(BuildContext context) {
    final DockableToolbarThemeData theme = DockableToolbarTheme.of(context);
    final DockableToolbarDropTargetThemeData dropTargetTheme =
        theme.dropTarget!;
    final List<Widget> stackChildren = <Widget>[];
    final Map<DockableToolbarDockEdge, Color> dropTargetColors =
        <DockableToolbarDockEdge, Color>{};
    for (final DropTarget target in activeDropTargets) {
      final Set<WidgetState> states = <WidgetState>{
        if (dragActive) WidgetState.dragged,
        if (hoveredDropEdge == target.edge) WidgetState.selected,
      };
      dropTargetColors[target.edge] =
          dropTargetTheme.color!.resolve(states) ?? Colors.transparent;
    }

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
                    edgeColors: dropTargetColors,
                    radius: dropTargetTheme.radius!,
                  ),
          ),
        ),
      ),
    );

    for (final DockableToolbarEntry entry in toolbars) {
      final ToolbarState? state = stateFor(entry.id);
      if (state == null) {
        continue;
      }
      final Offset topLeft = resolveTopLeft(entry.id, bounds);
      final DockableToolbarOrientation orientation = effectiveOrientation(
        entry.id,
        entry,
      );
      final bool isDocked = state.placement.isDocked && !isDragging(entry.id);

      stackChildren.add(
        Positioned(
          key: ValueKey<String>('dockable_toolbar_positioned_${entry.id}'),
          left: topLeft.dx,
          top: topLeft.dy,
          child: DockableFrame(
            key: state.key,
            orientation: orientation,
            isFloating: !isDocked,
            handleKey: ValueKey<String>('dockable_toolbar_handle_${entry.id}'),
            floatingOrientationToggleKey: ValueKey<String>(
              'dockable_toolbar_orientation_toggle_${entry.id}',
            ),
            showFloatingOrientationToggle:
                entry.showOrientationToggle && !isDocked,
            orientationToggleTooltip: entry.orientationToggleTooltip,
            showTooltips: !dragActive,
            ignoreContentPointer: dragActive,
            onFloatingToggleOrientation: () => onToggleOrientation(entry.id),
            onPanStart: (DragStartDetails details) =>
                onPanStart(entry.id, details),
            onPanUpdate: onPanUpdate,
            onPanEnd: onPanEnd,
            child: entry.builder(context, orientation),
          ),
        ),
      );
    }

    return Stack(children: stackChildren);
  }
}
