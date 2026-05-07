import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

/// Layout orientation for a toolbar managed by [DockableToolbarSurface].
enum DockableToolbarOrientation { horizontal, vertical }

/// Edge to which a dockable toolbar can be snapped.
enum DockableToolbarDockEdge { left, right, top, bottom }

/// Serializable placement state for a single toolbar in a
/// [DockableToolbarSurface].
@immutable
class DockableToolbarPlacement {
  const DockableToolbarPlacement({
    required this.offset,
    required this.orientation,
    this.dockEdge,
    this.dockLane = 0,
  });

  /// Top-left offset relative to the surface when the toolbar is floating.
  ///
  /// When the toolbar is docked, the surface ignores this value and computes
  /// the position from [dockEdge] and [dockLane].
  final Offset offset;

  /// Current layout orientation.
  final DockableToolbarOrientation orientation;

  /// The edge this toolbar is docked to, or `null` when floating.
  final DockableToolbarDockEdge? dockEdge;

  /// Lane index along the docked edge (reserved for multi-lane layouts;
  /// currently always 0).
  final int dockLane;

  /// Whether this placement represents a docked (edge-snapped) toolbar.
  bool get isDocked => dockEdge != null;

  /// Returns a copy with the provided fields replaced.
  ///
  /// Pass [clearDock] as `true` to reset [dockEdge] to `null`.
  DockableToolbarPlacement copyWith({
    Offset? offset,
    DockableToolbarOrientation? orientation,
    DockableToolbarDockEdge? dockEdge,
    int? dockLane,
    bool clearDock = false,
  }) {
    return DockableToolbarPlacement(
      offset: offset ?? this.offset,
      orientation: orientation ?? this.orientation,
      dockEdge: clearDock ? null : (dockEdge ?? this.dockEdge),
      dockLane: dockLane ?? this.dockLane,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is DockableToolbarPlacement &&
        other.offset == offset &&
        other.orientation == orientation &&
        other.dockEdge == dockEdge &&
        other.dockLane == dockLane;
  }

  @override
  int get hashCode => Object.hash(offset, orientation, dockEdge, dockLane);
}
