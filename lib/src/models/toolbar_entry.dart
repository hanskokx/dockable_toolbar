import 'package:collection/collection.dart';
import 'package:flutter/widgets.dart';

import 'package:dockable_toolbar/src/models/toolbar_placement.dart';

/// Descriptor for a single toolbar managed by [DockableToolbarSurface].
///
/// Each entry has a stable [id] that the surface uses to track placement across
/// rebuilds. Entries can be added to and removed from the surface's toolbar
/// list at runtime; the surface preserves placement for any id that persists.
@immutable
class DockableToolbarEntry {
  const DockableToolbarEntry({
    required this.id,
    required this.builder,
    this.dockable = true,
    this.initialPlacement = const DockableToolbarPlacement(
      offset: Offset(16, 16),
      orientation: DockableToolbarOrientation.horizontal,
    ),
    this.onPlacementChanged,
    this.showOrientationToggle = true,
    this.orientationToggleTooltip = '',
  });

  /// Stable identifier used to track placement state across rebuilds.
  ///
  /// Toolbars with the same id retain their placement when the list is updated.
  /// A toolbar with a new id always starts from [initialPlacement].
  final String id;

  /// Builds the toolbar content for the given [orientation].
  ///
  /// The surface calls this builder whenever it lays out the toolbar, passing
  /// the current resolved orientation so the content can adapt its layout axis.
  final Widget Function(
    BuildContext context,
    DockableToolbarOrientation orientation,
  )
  builder;

  /// Whether this toolbar can be docked to a surface edge.
  ///
  /// Non-dockable toolbars float freely and do not participate in edge
  /// snapping. Drop targets are shown only when at least one dockable toolbar
  /// is being dragged.
  final bool dockable;

  /// Placement applied when this toolbar id first appears in the list.
  ///
  /// Subsequent list updates that preserve the same [id] keep the current
  /// live placement rather than resetting to this value.
  final DockableToolbarPlacement initialPlacement;

  /// Called whenever the toolbar's placement changes (drag, dock, resize).
  final ValueChanged<DockableToolbarPlacement>? onPlacementChanged;

  /// Whether to show a floating orientation toggle button on this toolbar.
  ///
  /// The toggle is hidden automatically when the toolbar is docked.
  final bool showOrientationToggle;

  /// Tooltip shown on the orientation toggle button.
  final String orientationToggleTooltip;
}

extension GetEntry on List<DockableToolbarEntry> {
  DockableToolbarEntry? withId(String id) {
    return firstWhereOrNull((DockableToolbarEntry e) => e.id == id);
  }
}
