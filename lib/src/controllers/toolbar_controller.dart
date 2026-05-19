import 'package:dockable_toolbar/src/controllers/toolbar_controller_state.dart';
import 'package:dockable_toolbar/src/models/toolbar_placement.dart';
import 'package:flutter/foundation.dart';

/// Imperative controller for a [DockableToolbarSurface].
///
/// Hosts can use this to intentionally reposition an already-mounted toolbar
/// by id without rebuilding the toolbar list. Commands are applied by the
/// attached surface on the next frame.
class DockableToolbarController extends ChangeNotifier {
  /// Queues a placement update for the toolbar with [id].
  ///
  /// If no mounted toolbar currently matches [id], the command is ignored.
  /// When multiple updates are queued for the same id before the surface
  /// processes them, only the latest placement is applied.
  void setPlacement({
    required String id,
    required DockableToolbarPlacement placement,
  }) {
    ToolbarControllerState.queuePlacementUpdate(
      controller: this,
      id: id,
      placement: placement,
    );
    notifyListeners();
  }
}
