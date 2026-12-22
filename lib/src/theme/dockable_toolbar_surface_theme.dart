import 'package:material_ui/material_ui.dart';

@immutable
class DockableToolbarSurfaceThemeData {
  const DockableToolbarSurfaceThemeData({
    this.canvasPadding,
    this.scrollIndicatorColor,
  });

  final EdgeInsets? canvasPadding;
  final Color? scrollIndicatorColor;

  DockableToolbarSurfaceThemeData copyWith({
    EdgeInsets? canvasPadding,
    Color? scrollIndicatorColor,
  }) {
    return DockableToolbarSurfaceThemeData(
      canvasPadding: canvasPadding ?? this.canvasPadding,
      scrollIndicatorColor: scrollIndicatorColor ?? this.scrollIndicatorColor,
    );
  }

  DockableToolbarSurfaceThemeData merge(
    DockableToolbarSurfaceThemeData? other,
  ) {
    if (other == null) {
      return this;
    }
    return copyWith(
      canvasPadding: other.canvasPadding,
      scrollIndicatorColor: other.scrollIndicatorColor,
    );
  }

  static DockableToolbarSurfaceThemeData? lerp(
    DockableToolbarSurfaceThemeData? a,
    DockableToolbarSurfaceThemeData? b,
    double t,
  ) {
    if (a == null && b == null) {
      return null;
    }
    return DockableToolbarSurfaceThemeData(
      canvasPadding: EdgeInsets.lerp(a?.canvasPadding, b?.canvasPadding, t),
      scrollIndicatorColor: Color.lerp(
        a?.scrollIndicatorColor,
        b?.scrollIndicatorColor,
        t,
      ),
    );
  }
}
