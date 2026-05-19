import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

@immutable
class DockableToolbarFrameThemeData {
  const DockableToolbarFrameThemeData({
    this.backgroundColor,
    this.borderRadius,
    this.floatingBorderColor,
    this.floatingBorderWidth,
    this.floatingInnerInset,
    this.chromeInset,
  });

  final Color? backgroundColor;
  final BorderRadiusGeometry? borderRadius;
  final Color? floatingBorderColor;
  final double? floatingBorderWidth;
  final double? floatingInnerInset;
  final double? chromeInset;

  DockableToolbarFrameThemeData copyWith({
    Color? backgroundColor,
    BorderRadiusGeometry? borderRadius,
    Color? floatingBorderColor,
    double? floatingBorderWidth,
    double? floatingInnerInset,
    double? chromeInset,
  }) {
    return DockableToolbarFrameThemeData(
      backgroundColor: backgroundColor ?? this.backgroundColor,
      borderRadius: borderRadius ?? this.borderRadius,
      floatingBorderColor: floatingBorderColor ?? this.floatingBorderColor,
      floatingBorderWidth: floatingBorderWidth ?? this.floatingBorderWidth,
      floatingInnerInset: floatingInnerInset ?? this.floatingInnerInset,
      chromeInset: chromeInset ?? this.chromeInset,
    );
  }

  DockableToolbarFrameThemeData merge(DockableToolbarFrameThemeData? other) {
    if (other == null) {
      return this;
    }
    return copyWith(
      backgroundColor: other.backgroundColor,
      borderRadius: other.borderRadius,
      floatingBorderColor: other.floatingBorderColor,
      floatingBorderWidth: other.floatingBorderWidth,
      floatingInnerInset: other.floatingInnerInset,
      chromeInset: other.chromeInset,
    );
  }

  static DockableToolbarFrameThemeData? lerp(
    DockableToolbarFrameThemeData? a,
    DockableToolbarFrameThemeData? b,
    double t,
  ) {
    if (a == null && b == null) {
      return null;
    }
    return DockableToolbarFrameThemeData(
      backgroundColor: Color.lerp(a?.backgroundColor, b?.backgroundColor, t),
      borderRadius: BorderRadiusGeometry.lerp(
        a?.borderRadius,
        b?.borderRadius,
        t,
      ),
      floatingBorderColor: Color.lerp(
        a?.floatingBorderColor,
        b?.floatingBorderColor,
        t,
      ),
      floatingBorderWidth: lerpDouble(
        a?.floatingBorderWidth,
        b?.floatingBorderWidth,
        t,
      ),
      floatingInnerInset: lerpDouble(
        a?.floatingInnerInset,
        b?.floatingInnerInset,
        t,
      ),
      chromeInset: lerpDouble(a?.chromeInset, b?.chromeInset, t),
    );
  }
}
