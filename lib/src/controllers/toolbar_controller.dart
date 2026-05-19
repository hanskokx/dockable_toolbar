import 'package:dockable_toolbar/src/models/toolbar_placement.dart';
import 'package:flutter/foundation.dart';

/// Imperative controller for a [DockableToolbarSurface].
///
/// Hosts can use this to intentionally reposition an already-mounted toolbar
/// by id without rebuilding the toolbar list. Commands are applied by the
/// attached surface on the next frame.
class DockableToolbarController extends ChangeNotifier {
  final Map<String, DockableToolbarPlacement> _pendingPlacements =
      <String, DockableToolbarPlacement>{};

  /// Queues a placement update for the toolbar with [id].
  ///
  /// If no mounted toolbar currently matches [id], the command is ignored.
  /// When multiple updates are queued for the same id before the surface
  /// processes them, only the latest placement is applied.
  void setPlacement({
    required String id,
    required DockableToolbarPlacement placement,
  }) {
    _pendingPlacements[id] = placement;
    notifyListeners();
  }

  /// Internal surface handshake used to determine when queued commands exist.
  ///
  /// This is not part of the supported host API.
  @internal
  bool get hasPendingPlacements => _pendingPlacements.isNotEmpty;

  /// Internal surface handshake used to drain queued placement commands.
  ///
  /// This is not part of the supported host API.
  @internal
  Map<String, DockableToolbarPlacement> takePendingPlacements() {
    if (_pendingPlacements.isEmpty) {
      return <String, DockableToolbarPlacement>{};
    }
    final Map<String, DockableToolbarPlacement> next =
        Map<String, DockableToolbarPlacement>.from(_pendingPlacements);
    _pendingPlacements.clear();
    return next;
  }
}
