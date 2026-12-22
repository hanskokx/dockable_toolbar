import 'package:dockable_toolbar/src/models/toolbar_placement.dart';
import 'package:flutter/widgets.dart';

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
    this.onDocked,
    this.onUndocked,
    this.showOrientationToggle = true,
    this.orientationToggleTooltip = '',
    this.dragHandleLabel = '',
    this.dragHandleBuilder,
    this.expand = false,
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

  /// Called when this comes to be docked to an edge: dropped there, moved by a
  /// controller, or joining a docked panel as a tab. Not for one that starts
  /// there, nor when it is picked up and put back on the same edge.
  final ValueChanged<DockableToolbarDockEdge>? onDocked;

  /// Called when this comes to float after having been docked.
  final VoidCallback? onUndocked;

  /// Whether to show a floating orientation toggle button on this toolbar.
  ///
  /// The toggle is hidden automatically when the toolbar is docked.
  final bool showOrientationToggle;

  /// Tooltip shown on the orientation toggle button.
  final String orientationToggleTooltip;

  /// What screen readers call the grip the toolbar is dragged by.
  final String dragHandleLabel;

  /// Builds what is shown in place of the grip's dots, for the toolbar's
  /// [orientation]. Panels, which are dragged by their title bar, have none.
  final Widget Function(
    BuildContext context,
    DockableToolbarOrientation orientation,
  )?
  dragHandleBuilder;

  /// Whether the toolbar, while docked, takes the room left in its row or
  /// column, sharing it with others that do.
  final bool expand;
}

/// A panel of a [DockableToolbarSurface], such as a list of layers: a titled box
/// that floats or docks to the left or right, and can be resized, collapsed
/// and closed.
///
/// [builder] is given a bounded box to fill, and always
/// [DockableToolbarOrientation.vertical]. It is not built while the panel is
/// collapsed, so keep state that has to last outside it.
@immutable
class DockablePanelEntry extends DockableToolbarEntry {
  const DockablePanelEntry({
    required super.id,
    required super.builder,
    required this.title,
    super.dockable,
    super.initialPlacement = const DockableToolbarPlacement(
      offset: Offset(16, 16),
      orientation: DockableToolbarOrientation.vertical,
    ),
    super.onPlacementChanged,
    super.onDocked,
    super.onUndocked,
    super.dragHandleLabel,
    this.initialSize = const Size(260, 280),
    this.minSize = const Size(180, 120),
    this.contentHeight,
    this.onClose,
    this.closeLabel = '',
    this.collapseLabel = '',
    this.expandLabel = '',
  }) : super(showOrientationToggle: false);

  final String title;

  /// The size until the user resizes the panel.
  final Size initialSize;

  /// The smallest size the user can resize the panel to.
  final Size minSize;

  /// The height the content needs to be whole. A shorter panel scrolls it, and
  /// a docked column gives it this much while there is room for every panel's.
  /// Null fits the content to the panel.
  final double? contentHeight;

  /// Shows a close button that calls this. The host closes the panel by
  /// leaving it out of the list.
  final VoidCallback? onClose;

  /// Tooltips of the title bar buttons.
  final String closeLabel;
  final String collapseLabel;
  final String expandLabel;
}
