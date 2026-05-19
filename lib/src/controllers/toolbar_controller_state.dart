import 'package:dockable_toolbar/src/models/toolbar_placement.dart';

/// Internal queue backing for [DockableToolbarController] command delivery.
class ToolbarControllerState {
  static final Expando<Map<String, DockableToolbarPlacement>>
  _pendingPlacementsByController =
      Expando<Map<String, DockableToolbarPlacement>>(
        'dockable_toolbar_pending_placements',
      );

  static Map<String, DockableToolbarPlacement> _pendingPlacementsFor(
    Object controller,
  ) {
    final Map<String, DockableToolbarPlacement>? existing =
        _pendingPlacementsByController[controller];
    if (existing != null) {
      return existing;
    }
    final Map<String, DockableToolbarPlacement> next =
        <String, DockableToolbarPlacement>{};
    _pendingPlacementsByController[controller] = next;
    return next;
  }

  static void queuePlacementUpdate({
    required Object controller,
    required String id,
    required DockableToolbarPlacement placement,
  }) {
    _pendingPlacementsFor(controller)[id] = placement;
  }

  static bool hasPendingPlacementUpdates(Object controller) {
    return _pendingPlacementsFor(controller).isNotEmpty;
  }

  static Map<String, DockableToolbarPlacement> takePendingPlacementUpdates(
    Object controller,
  ) {
    final Map<String, DockableToolbarPlacement> queue = _pendingPlacementsFor(
      controller,
    );
    if (queue.isEmpty) {
      return <String, DockableToolbarPlacement>{};
    }
    final Map<String, DockableToolbarPlacement> next =
        Map<String, DockableToolbarPlacement>.from(queue);
    queue.clear();
    return next;
  }
}
