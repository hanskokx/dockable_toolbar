import 'dart:ui' show lerpDouble;

import 'package:material_ui/material_ui.dart';

@immutable
class DockableToolbarOrientationToggleThemeData {
  const DockableToolbarOrientationToggleThemeData({
    this.railExtent,
    this.railPadding,
    this.iconSize,
    this.buttonSize,
    this.backgroundColor,
    this.foregroundColor,
    this.borderColor,
    this.borderWidth,
    this.borderRadius,
  });

  final double? railExtent;
  final EdgeInsets? railPadding;
  final double? iconSize;
  final Size? buttonSize;
  final WidgetStateProperty<Color?>? backgroundColor;
  final WidgetStateProperty<Color?>? foregroundColor;
  final WidgetStateProperty<Color?>? borderColor;
  final double? borderWidth;
  final BorderRadiusGeometry? borderRadius;

  DockableToolbarOrientationToggleThemeData copyWith({
    double? railExtent,
    EdgeInsets? railPadding,
    double? iconSize,
    Size? buttonSize,
    WidgetStateProperty<Color?>? backgroundColor,
    WidgetStateProperty<Color?>? foregroundColor,
    WidgetStateProperty<Color?>? borderColor,
    double? borderWidth,
    BorderRadiusGeometry? borderRadius,
  }) {
    return DockableToolbarOrientationToggleThemeData(
      railExtent: railExtent ?? this.railExtent,
      railPadding: railPadding ?? this.railPadding,
      iconSize: iconSize ?? this.iconSize,
      buttonSize: buttonSize ?? this.buttonSize,
      backgroundColor: backgroundColor ?? this.backgroundColor,
      foregroundColor: foregroundColor ?? this.foregroundColor,
      borderColor: borderColor ?? this.borderColor,
      borderWidth: borderWidth ?? this.borderWidth,
      borderRadius: borderRadius ?? this.borderRadius,
    );
  }

  DockableToolbarOrientationToggleThemeData merge(
    DockableToolbarOrientationToggleThemeData? other,
  ) {
    if (other == null) {
      return this;
    }
    return copyWith(
      railExtent: other.railExtent,
      railPadding: other.railPadding,
      iconSize: other.iconSize,
      buttonSize: other.buttonSize,
      backgroundColor: other.backgroundColor,
      foregroundColor: other.foregroundColor,
      borderColor: other.borderColor,
      borderWidth: other.borderWidth,
      borderRadius: other.borderRadius,
    );
  }

  static DockableToolbarOrientationToggleThemeData? lerp(
    DockableToolbarOrientationToggleThemeData? a,
    DockableToolbarOrientationToggleThemeData? b,
    double t,
  ) {
    if (a == null && b == null) {
      return null;
    }
    return DockableToolbarOrientationToggleThemeData(
      railExtent: lerpDouble(a?.railExtent, b?.railExtent, t),
      railPadding: EdgeInsets.lerp(a?.railPadding, b?.railPadding, t),
      iconSize: lerpDouble(a?.iconSize, b?.iconSize, t),
      buttonSize: Size.lerp(a?.buttonSize, b?.buttonSize, t),
      backgroundColor: t < 0.5 ? a?.backgroundColor : b?.backgroundColor,
      foregroundColor: t < 0.5 ? a?.foregroundColor : b?.foregroundColor,
      borderColor: t < 0.5 ? a?.borderColor : b?.borderColor,
      borderWidth: lerpDouble(a?.borderWidth, b?.borderWidth, t),
      borderRadius: BorderRadiusGeometry.lerp(
        a?.borderRadius,
        b?.borderRadius,
        t,
      ),
    );
  }
}
