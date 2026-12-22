import 'dart:ui' show lerpDouble;

import 'package:material_ui/material_ui.dart';

/// How a floating toolbar or panel looks. A value left null is the one of the
/// frame theme.
@immutable
class DockableToolbarFloatingThemeData {
  const DockableToolbarFloatingThemeData({
    this.backgroundColor,
    this.borderRadius,
    this.border,
  });

  final Color? backgroundColor;
  final BorderRadiusGeometry? borderRadius;
  final BorderSide? border;

  DockableToolbarFloatingThemeData merge(
    DockableToolbarFloatingThemeData? other,
  ) => DockableToolbarFloatingThemeData(
    backgroundColor: other?.backgroundColor ?? backgroundColor,
    borderRadius: other?.borderRadius ?? borderRadius,
    border: other?.border ?? border,
  );

  static DockableToolbarFloatingThemeData? lerp(
    DockableToolbarFloatingThemeData? a,
    DockableToolbarFloatingThemeData? b,
    double t,
  ) {
    if (a == null && b == null) {
      return null;
    }
    return DockableToolbarFloatingThemeData(
      backgroundColor: Color.lerp(a?.backgroundColor, b?.backgroundColor, t),
      borderRadius: BorderRadiusGeometry.lerp(
        a?.borderRadius,
        b?.borderRadius,
        t,
      ),
      border: BorderSide.lerp(
        a?.border ?? BorderSide.none,
        b?.border ?? BorderSide.none,
        t,
      ),
    );
  }
}

/// How docked toolbars and panels look and sit. A value left null is the one of
/// the frame theme.
@immutable
class DockableToolbarDockedThemeData {
  const DockableToolbarDockedThemeData({
    this.backgroundColor,
    this.borderRadius,
    this.border,
    this.padding,
    this.spacing,
    this.stripColor,
    this.hideGripUntilHover,
  });

  final Color? backgroundColor;
  final BorderRadiusGeometry? borderRadius;
  final BorderSide? border;

  /// The space between the docks and the edges of the surface. Null uses the
  /// surface's canvas padding, which floating ones keep to.
  final EdgeInsets? padding;

  /// The space between docked neighbors. Defaults to 4.
  final double? spacing;

  /// The color an edge with a docked toolbar or panel is filled with, from end
  /// to end. Defaults to the docked background color.
  final Color? stripColor;

  /// Whether a docked toolbar's grip shows only while the pointer is over the
  /// toolbar. Defaults to false. It always shows where there is no mouse.
  final bool? hideGripUntilHover;

  DockableToolbarDockedThemeData merge(DockableToolbarDockedThemeData? other) =>
      DockableToolbarDockedThemeData(
        backgroundColor: other?.backgroundColor ?? backgroundColor,
        borderRadius: other?.borderRadius ?? borderRadius,
        border: other?.border ?? border,
        padding: other?.padding ?? padding,
        spacing: other?.spacing ?? spacing,
        stripColor: other?.stripColor ?? stripColor,
        hideGripUntilHover: other?.hideGripUntilHover ?? hideGripUntilHover,
      );

  static DockableToolbarDockedThemeData? lerp(
    DockableToolbarDockedThemeData? a,
    DockableToolbarDockedThemeData? b,
    double t,
  ) {
    if (a == null && b == null) {
      return null;
    }
    return DockableToolbarDockedThemeData(
      backgroundColor: Color.lerp(a?.backgroundColor, b?.backgroundColor, t),
      borderRadius: BorderRadiusGeometry.lerp(
        a?.borderRadius,
        b?.borderRadius,
        t,
      ),
      border: BorderSide.lerp(
        a?.border ?? BorderSide.none,
        b?.border ?? BorderSide.none,
        t,
      ),
      padding: EdgeInsets.lerp(a?.padding, b?.padding, t),
      spacing: lerpDouble(a?.spacing, b?.spacing, t),
      stripColor: Color.lerp(a?.stripColor, b?.stripColor, t),
      hideGripUntilHover: t < 0.5
          ? a?.hideGripUntilHover
          : b?.hideGripUntilHover,
    );
  }
}
