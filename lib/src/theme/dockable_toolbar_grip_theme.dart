import 'dart:ui' show lerpDouble;

import 'package:material_ui/material_ui.dart';

@immutable
class DockableToolbarGripThemeData {
  const DockableToolbarGripThemeData({
    this.color,
    this.railExtent,
    this.handleExtent,
    this.floatingHorizontalMargin,
    this.dockedHorizontalMargin,
    this.floatingVerticalMargin,
    this.dockedVerticalMargin,
    this.dotSpacing,
    this.dotLongExtent,
    this.dotShortExtent,
  });

  final Color? color;
  final double? railExtent;
  final double? handleExtent;
  final EdgeInsets? floatingHorizontalMargin;
  final EdgeInsets? dockedHorizontalMargin;
  final EdgeInsets? floatingVerticalMargin;
  final EdgeInsets? dockedVerticalMargin;
  final double? dotSpacing;
  final double? dotLongExtent;
  final double? dotShortExtent;

  DockableToolbarGripThemeData copyWith({
    Color? color,
    double? railExtent,
    double? handleExtent,
    EdgeInsets? floatingHorizontalMargin,
    EdgeInsets? dockedHorizontalMargin,
    EdgeInsets? floatingVerticalMargin,
    EdgeInsets? dockedVerticalMargin,
    double? dotSpacing,
    double? dotLongExtent,
    double? dotShortExtent,
  }) {
    return DockableToolbarGripThemeData(
      color: color ?? this.color,
      railExtent: railExtent ?? this.railExtent,
      handleExtent: handleExtent ?? this.handleExtent,
      floatingHorizontalMargin:
          floatingHorizontalMargin ?? this.floatingHorizontalMargin,
      dockedHorizontalMargin:
          dockedHorizontalMargin ?? this.dockedHorizontalMargin,
      floatingVerticalMargin:
          floatingVerticalMargin ?? this.floatingVerticalMargin,
      dockedVerticalMargin: dockedVerticalMargin ?? this.dockedVerticalMargin,
      dotSpacing: dotSpacing ?? this.dotSpacing,
      dotLongExtent: dotLongExtent ?? this.dotLongExtent,
      dotShortExtent: dotShortExtent ?? this.dotShortExtent,
    );
  }

  DockableToolbarGripThemeData merge(DockableToolbarGripThemeData? other) {
    if (other == null) {
      return this;
    }
    return copyWith(
      color: other.color,
      railExtent: other.railExtent,
      handleExtent: other.handleExtent,
      floatingHorizontalMargin: other.floatingHorizontalMargin,
      dockedHorizontalMargin: other.dockedHorizontalMargin,
      floatingVerticalMargin: other.floatingVerticalMargin,
      dockedVerticalMargin: other.dockedVerticalMargin,
      dotSpacing: other.dotSpacing,
      dotLongExtent: other.dotLongExtent,
      dotShortExtent: other.dotShortExtent,
    );
  }

  static DockableToolbarGripThemeData? lerp(
    DockableToolbarGripThemeData? a,
    DockableToolbarGripThemeData? b,
    double t,
  ) {
    if (a == null && b == null) {
      return null;
    }
    return DockableToolbarGripThemeData(
      color: Color.lerp(a?.color, b?.color, t),
      railExtent: lerpDouble(a?.railExtent, b?.railExtent, t),
      handleExtent: lerpDouble(a?.handleExtent, b?.handleExtent, t),
      floatingHorizontalMargin: EdgeInsets.lerp(
        a?.floatingHorizontalMargin,
        b?.floatingHorizontalMargin,
        t,
      ),
      dockedHorizontalMargin: EdgeInsets.lerp(
        a?.dockedHorizontalMargin,
        b?.dockedHorizontalMargin,
        t,
      ),
      floatingVerticalMargin: EdgeInsets.lerp(
        a?.floatingVerticalMargin,
        b?.floatingVerticalMargin,
        t,
      ),
      dockedVerticalMargin: EdgeInsets.lerp(
        a?.dockedVerticalMargin,
        b?.dockedVerticalMargin,
        t,
      ),
      dotSpacing: lerpDouble(a?.dotSpacing, b?.dotSpacing, t),
      dotLongExtent: lerpDouble(a?.dotLongExtent, b?.dotLongExtent, t),
      dotShortExtent: lerpDouble(a?.dotShortExtent, b?.dotShortExtent, t),
    );
  }
}
