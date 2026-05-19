/// Public API for the `dockable_toolbar` package.
///
/// Provides a generic [DockableToolbarSurface] that hosts any number of
/// independently draggable and optionally dockable toolbars, along with the
/// [DockableToolbarEntry] descriptor, [DockableToolbarPlacement] value
/// type for persisting toolbar positions, and [DockableToolbarController]
/// for imperative live placement updates.
library;

export 'src/controllers/toolbar_controller.dart';
export 'src/models/toolbar_entry.dart';
export 'src/models/toolbar_placement.dart';
export 'src/surface/toolbar_surface.dart';
export 'src/theme/dockable_toolbar_theme.dart';
