import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'package:dockable_toolbar/src/models/floating_panel_anchor.dart';
import 'package:dockable_toolbar/src/models/toolbar_placement.dart';

/// Internal pure geometry helpers for dockable toolbar placement.
class DockableToolbarGeometry {
  static const double dockTargetThickness = 52;

  static DockableToolbarOrientation orientationForEdge(
    DockableToolbarDockEdge edge,
  ) {
    return switch (edge) {
      DockableToolbarDockEdge.left ||
      DockableToolbarDockEdge.right => DockableToolbarOrientation.vertical,
      DockableToolbarDockEdge.top ||
      DockableToolbarDockEdge.bottom => DockableToolbarOrientation.horizontal,
    };
  }

  static FloatingPanelAnchor anchorFromOffset({
    required Offset offset,
    required Size panelSize,
    required Size bounds,
    required EdgeInsets padding,
  }) {
    final double leftDist = (offset.dx - padding.left).clamp(
      0,
      double.infinity,
    );
    final double rightDist =
        (bounds.width - padding.right - (offset.dx + panelSize.width)).clamp(
          0,
          double.infinity,
        );
    final bool fromRight = rightDist < leftDist;

    final double topDist = (offset.dy - padding.top).clamp(0, double.infinity);
    final double bottomDist =
        (bounds.height - padding.bottom - (offset.dy + panelSize.height))
            .clamp(0, double.infinity);
    final bool fromBottom = bottomDist < topDist;

    return FloatingPanelAnchor(
      horizontal: FloatingAxisAnchor(
        fromEnd: fromRight,
        distance: fromRight ? rightDist : leftDist,
      ),
      vertical: FloatingAxisAnchor(
        fromEnd: fromBottom,
        distance: fromBottom ? bottomDist : topDist,
      ),
    );
  }

  static Offset offsetFromAnchor({
    required FloatingPanelAnchor anchor,
    required Size panelSize,
    required Size bounds,
    required EdgeInsets padding,
  }) {
    final double rawX = anchor.horizontal.fromEnd
        ? bounds.width -
              padding.right -
              panelSize.width -
              anchor.horizontal.distance
        : padding.left + anchor.horizontal.distance;
    final double rawY = anchor.vertical.fromEnd
        ? bounds.height -
              padding.bottom -
              panelSize.height -
              anchor.vertical.distance
        : padding.top + anchor.vertical.distance;

    return clampOffset(
      desired: Offset(rawX, rawY),
      bounds: bounds,
      panelSize: panelSize,
      padding: padding,
    );
  }

  static Offset clampOffset({
    required Offset desired,
    required Size bounds,
    required Size panelSize,
    required EdgeInsets padding,
  }) {
    final double minX = padding.left;
    final double minY = padding.top;
    final double maxX =
        bounds.width - padding.right - (panelSize.width == 0 ? 1 : panelSize.width);
    final double maxY = bounds.height -
        padding.bottom -
        (panelSize.height == 0 ? 1 : panelSize.height);
    final double x = minX <= maxX ? desired.dx.clamp(minX, maxX) : minX;
    final double y = minY <= maxY ? desired.dy.clamp(minY, maxY) : minY;
    return Offset(x, y);
  }

  static Rect dropRectForEdge({
    required Size bounds,
    required DockableToolbarDockEdge edge,
    required EdgeInsets padding,
  }) {
    return switch (edge) {
      DockableToolbarDockEdge.left => Rect.fromLTWH(
        padding.left,
        padding.top,
        dockTargetThickness,
        bounds.height - padding.top - padding.bottom,
      ),
      DockableToolbarDockEdge.right => Rect.fromLTWH(
        bounds.width - padding.right - dockTargetThickness,
        padding.top,
        dockTargetThickness,
        bounds.height - padding.top - padding.bottom,
      ),
      DockableToolbarDockEdge.top => Rect.fromLTWH(
        padding.left,
        padding.top,
        bounds.width - padding.left - padding.right,
        dockTargetThickness,
      ),
      DockableToolbarDockEdge.bottom => Rect.fromLTWH(
        padding.left,
        bounds.height - padding.bottom - dockTargetThickness,
        bounds.width - padding.left - padding.right,
        dockTargetThickness,
      ),
    };
  }

  static double distanceToRect(Offset point, Rect rect) {
    final double dx = point.dx < rect.left
        ? rect.left - point.dx
        : (point.dx > rect.right ? point.dx - rect.right : 0);
    final double dy = point.dy < rect.top
        ? rect.top - point.dy
        : (point.dy > rect.bottom ? point.dy - rect.bottom : 0);
    return math.sqrt(dx * dx + dy * dy);
  }
}