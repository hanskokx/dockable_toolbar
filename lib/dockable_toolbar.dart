/// Public API for the `dockable_toolbar` package.
///
/// Provides a generic [DockableToolbarSurface] that hosts any number of
/// independently draggable and optionally dockable toolbars, along with the
/// [DockableToolbarEntry] descriptor, [DockableToolbarPlacement] value
/// type for persisting toolbar positions, and [DockableToolbarController]
/// for imperative live placement updates.
library;

export 'src/toolbar_controller.dart';
export 'src/toolbar_entry.dart';
export 'src/toolbar_placement.dart';
export 'src/toolbar_surface.dart';
