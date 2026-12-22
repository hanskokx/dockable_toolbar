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
    this.dockIndex = 0,
    this.size,
    this.collapsed = false,
    this.flex,
    this.tabOf,
    this.tabIndex = 0,
    this.activeTab,
  });

  /// Reads what [toJson] wrote, or returns null when [json] isn't that.
  static DockableToolbarPlacement? fromJson(Object? json) {
    if (json case {
      'x': final num x,
      'y': final num y,
      'orientation': final String orientation,
    }) {
      final DockableToolbarOrientation? parsed = DockableToolbarOrientation
          .values
          .asNameMap()[orientation];
      if (parsed == null) return null;
      final Object? width = json['width'];
      final Object? height = json['height'];
      final Object? index = json['dockIndex'];
      return DockableToolbarPlacement(
        dockIndex: index is int ? index : 0,
        size: width is num && height is num
            ? Size(width.toDouble(), height.toDouble())
            : null,
        collapsed: json['collapsed'] == true,
        flex: switch (json['flex']) {
          final num flex => flex.toDouble(),
          _ => null,
        },
        tabOf: switch (json['tabOf']) {
          final String id => id,
          _ => null,
        },
        tabIndex: switch (json['tabIndex']) {
          final int tab => tab,
          _ => 0,
        },
        activeTab: switch (json['activeTab']) {
          final String id => id,
          _ => null,
        },
        offset: Offset(x.toDouble(), y.toDouble()),
        orientation: parsed,
        dockEdge: DockableToolbarDockEdge.values.asNameMap()[json['dockEdge']],
      );
    }
    return null;
  }

  /// The placement as a JSON map, to keep between runs.
  Map<String, Object?> toJson() => <String, Object?>{
    'x': offset.dx,
    'y': offset.dy,
    'orientation': orientation.name,
    'dockEdge': ?dockEdge?.name,
    if (dockIndex != 0) 'dockIndex': dockIndex,
    'width': ?size?.width,
    'height': ?size?.height,
    if (collapsed) 'collapsed': true,
    'flex': ?flex,
    'tabOf': ?tabOf,
    if (tabIndex != 0) 'tabIndex': tabIndex,
    'activeTab': ?activeTab,
  };

  /// Top-left offset relative to the surface when the toolbar is floating.
  ///
  /// When the toolbar is docked, the surface ignores this value and computes
  /// the position from [dockEdge] and [dockLane].
  final Offset offset;

  /// Current layout orientation.
  final DockableToolbarOrientation orientation;

  /// The edge this toolbar is docked to, or `null` when floating.
  final DockableToolbarDockEdge? dockEdge;

  /// The lane of the docked edge the surface laid the toolbar out in, counted
  /// from the edge. It follows from the room there is, so it is not kept.
  final int dockLane;

  /// Where it sits among those docked to the same edge, lowest first. Ties
  /// keep the order of the surface's list.
  final int dockIndex;

  /// The size the user gave a panel, or null for the size it starts with.
  /// Toolbars are as big as their content and ignore it.
  final Size? size;

  /// Whether a panel shows only its title bar.
  final bool collapsed;

  /// A docked panel's share of its column's height, against the others in it.
  /// Null until the user drags a divider.
  final double? flex;

  /// The id of the panel this one is a tab of, or null when it stands alone.
  /// A tab takes its place, size and collapsed state from that panel.
  final String? tabOf;

  /// Where among the tabs of [tabOf] it sits, lowest first.
  final int tabIndex;

  /// The id of the tab a panel with tabs shows. Null shows the panel itself.
  final String? activeTab;

  /// Whether this placement represents a docked (edge-snapped) toolbar.
  bool get isDocked => dockEdge != null;

  /// Returns a copy with the provided fields replaced.
  ///
  /// Pass [clearDock] as `true` to reset [dockEdge] to `null`, and [clearTab]
  /// to reset [tabOf].
  DockableToolbarPlacement copyWith({
    Offset? offset,
    DockableToolbarOrientation? orientation,
    DockableToolbarDockEdge? dockEdge,
    int? dockLane,
    int? dockIndex,
    Size? size,
    bool? collapsed,
    bool clearDock = false,
    double? flex,
    String? tabOf,
    int? tabIndex,
    String? activeTab,
    bool clearTab = false,
  }) {
    return DockableToolbarPlacement(
      offset: offset ?? this.offset,
      orientation: orientation ?? this.orientation,
      dockEdge: clearDock ? null : (dockEdge ?? this.dockEdge),
      dockLane: dockLane ?? this.dockLane,
      dockIndex: dockIndex ?? this.dockIndex,
      size: size ?? this.size,
      collapsed: collapsed ?? this.collapsed,
      flex: flex ?? this.flex,
      tabOf: clearTab ? null : (tabOf ?? this.tabOf),
      tabIndex: clearTab ? 0 : (tabIndex ?? this.tabIndex),
      activeTab: activeTab ?? this.activeTab,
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
        other.dockLane == dockLane &&
        other.dockIndex == dockIndex &&
        other.size == size &&
        other.collapsed == collapsed &&
        other.flex == flex &&
        other.tabOf == tabOf &&
        other.tabIndex == tabIndex &&
        other.activeTab == activeTab;
  }

  @override
  int get hashCode => Object.hash(
    offset,
    orientation,
    dockEdge,
    dockLane,
    dockIndex,
    size,
    collapsed,
    flex,
    tabOf,
    tabIndex,
    activeTab,
  );
}
