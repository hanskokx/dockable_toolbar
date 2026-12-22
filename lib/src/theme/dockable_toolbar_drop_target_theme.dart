import 'dart:ui' show lerpDouble;

import 'package:material_ui/material_ui.dart';

@immutable
class DockableToolbarDropTargetThemeData {
  const DockableToolbarDropTargetThemeData({
    this.color,
    this.radius,
    this.thickness,
  });

  final WidgetStateProperty<Color?>? color;
  final Radius? radius;

  /// How near an edge the pointer has to be for a drag to dock there. Anything
  /// already docked takes a drop all over it, whatever this is.
  final double? thickness;

  DockableToolbarDropTargetThemeData copyWith({
    WidgetStateProperty<Color?>? color,
    Radius? radius,
    double? thickness,
  }) {
    return DockableToolbarDropTargetThemeData(
      color: color ?? this.color,
      radius: radius ?? this.radius,
      thickness: thickness ?? this.thickness,
    );
  }

  DockableToolbarDropTargetThemeData merge(
    DockableToolbarDropTargetThemeData? other,
  ) {
    if (other == null) {
      return this;
    }
    return copyWith(
      color: other.color,
      radius: other.radius,
      thickness: other.thickness,
    );
  }

  static DockableToolbarDropTargetThemeData? lerp(
    DockableToolbarDropTargetThemeData? a,
    DockableToolbarDropTargetThemeData? b,
    double t,
  ) {
    if (a == null && b == null) {
      return null;
    }
    return DockableToolbarDropTargetThemeData(
      color: t < 0.5 ? a?.color : b?.color,
      radius: t < 0.5 ? a?.radius : b?.radius,
      thickness: lerpDouble(a?.thickness, b?.thickness, t),
    );
  }
}
