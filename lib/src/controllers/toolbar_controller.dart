import 'package:dockable_toolbar/src/models/toolbar_placement.dart';
import 'package:flutter/foundation.dart';

/// Moves toolbars of a `DockableToolbarSurface` from code.
class DockableToolbarController extends ChangeNotifier {
  final Map<String, DockableToolbarPlacement> _pending =
      <String, DockableToolbarPlacement>{};

  /// Moves, docks, floats or turns the toolbar with [id].
  ///
  /// A command given before a surface is attached waits for one. An [id] the
  /// surface doesn't have is ignored. The latest command for an id wins.
  void setPlacement({
    required String id,
    required DockableToolbarPlacement placement,
  }) {
    _pending[id] = placement;
    notifyListeners();
  }

  /// The commands not yet applied, which are dropped from the controller.
  @internal
  Map<String, DockableToolbarPlacement> takePending() {
    final Map<String, DockableToolbarPlacement> taken =
        Map<String, DockableToolbarPlacement>.of(_pending);
    _pending.clear();
    return taken;
  }
}
