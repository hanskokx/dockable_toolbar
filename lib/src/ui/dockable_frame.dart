import 'package:dockable_toolbar/src/models/toolbar_placement.dart';
import 'package:flutter/material.dart';

import 'scrollable_viewport.dart';
import 'toolbar_grip_dots.dart';

class DockableFrame extends StatelessWidget {
  const DockableFrame({
    super.key,
    required this.orientation,
    required this.isFloating,
    required this.handleKey,
    required this.onPanStart,
    required this.onPanUpdate,
    required this.onPanEnd,
    required this.child,
    required this.showFloatingOrientationToggle,
    required this.orientationToggleTooltip,
    required this.showTooltips,
    required this.ignoreContentPointer,
    this.floatingOrientationToggleKey,
    this.onFloatingToggleOrientation,
  });

  final DockableToolbarOrientation orientation;
  final bool isFloating;
  final Key handleKey;
  final ValueChanged<DragStartDetails> onPanStart;
  final ValueChanged<DragUpdateDetails> onPanUpdate;
  final VoidCallback onPanEnd;
  final Widget child;
  final bool showFloatingOrientationToggle;
  final String orientationToggleTooltip;
  final bool showTooltips;
  final bool ignoreContentPointer;
  final Key? floatingOrientationToggleKey;
  final VoidCallback? onFloatingToggleOrientation;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final Color gripColor = scheme.onSurface.withValues(alpha: 0.58);
    final Color frameColor = scheme.surfaceContainerLow;

    final double frameInnerInset = isFloating ? 4 : 0;
    const double gripRailExtent = 18;
    const double toggleRailExtent = 38;
    const EdgeInsets toggleRailPadding = EdgeInsets.all(6);
    final bool isHorizontal =
        orientation == DockableToolbarOrientation.horizontal;

    final Widget grip = MouseRegion(
      cursor: SystemMouseCursors.move,
      child: GestureDetector(
        key: handleKey,
        behavior: HitTestBehavior.opaque,
        onPanStart: onPanStart,
        onPanUpdate: onPanUpdate,
        onPanEnd: (_) => onPanEnd(),
        child: isHorizontal
            ? Container(
                width: 14,
                margin: EdgeInsets.fromLTRB(
                  4,
                  isFloating ? 10 : 6,
                  0,
                  isFloating ? 10 : 6,
                ),
                alignment: Alignment.center,
                child: ToolbarGripDots(axis: Axis.vertical, color: gripColor),
              )
            : Container(
                height: 14,
                margin: EdgeInsets.fromLTRB(
                  isFloating ? 10 : 8,
                  4,
                  isFloating ? 10 : 8,
                  0,
                ),
                alignment: Alignment.center,
                child: ToolbarGripDots(axis: Axis.horizontal, color: gripColor),
              ),
      ),
    );

    final bool showToggle =
        isFloating &&
        showFloatingOrientationToggle &&
        onFloatingToggleOrientation != null;

    final Widget orientationToggleButton = IconButton(
      key: floatingOrientationToggleKey,
      onPressed: onFloatingToggleOrientation,
      icon: Icon(isHorizontal ? Icons.swap_vert : Icons.swap_horiz, size: 16),
      style: IconButton.styleFrom(
        visualDensity: VisualDensity.compact,
        minimumSize: const Size.square(26),
        maximumSize: const Size.square(26),
        padding: EdgeInsets.zero,
        backgroundColor: scheme.surface.withValues(alpha: 0.08),
        foregroundColor: scheme.onSurface.withValues(alpha: 0.86),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(5),
          side: BorderSide(color: scheme.outline.withValues(alpha: 0.28)),
        ),
      ),
    );
    final Widget orientationToggle = showTooltips
        ? Tooltip(
            message: orientationToggleTooltip,
            child: orientationToggleButton,
          )
        : orientationToggleButton;

    final EdgeInsets contentPadding = EdgeInsets.only(
      left: frameInnerInset + (isHorizontal ? gripRailExtent : 0),
      top: frameInnerInset + (!isHorizontal ? gripRailExtent : 0),
      right:
          frameInnerInset + (isHorizontal && showToggle ? toggleRailExtent : 0),
      bottom:
          frameInnerInset +
          (!isHorizontal && showToggle ? toggleRailExtent : 0),
    );

    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: frameColor,
          border: isFloating
              ? Border.all(color: scheme.outline.withValues(alpha: 0.28))
              : null,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Stack(
          children: <Widget>[
            Padding(
              padding: contentPadding,
              child: IgnorePointer(
                ignoring: ignoreContentPointer,
                child: ToolbarScrollableViewport(
                  axis: isHorizontal ? Axis.horizontal : Axis.vertical,
                  indicatorColor: scheme.onSurface.withValues(alpha: 0.62),
                  child: child,
                ),
              ),
            ),
            if (isHorizontal)
              Positioned(left: 2, top: 2, bottom: 2, child: grip)
            else
              Positioned(left: 2, right: 2, top: 2, child: grip),
            if (showToggle)
              if (isHorizontal)
                Positioned(
                  right: 0,
                  top: 0,
                  bottom: 0,
                  width: toggleRailExtent,
                  child: Padding(
                    padding: toggleRailPadding,
                    child: Align(
                      alignment: Alignment.center,
                      child: orientationToggle,
                    ),
                  ),
                )
              else
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  height: toggleRailExtent,
                  child: Padding(
                    padding: toggleRailPadding,
                    child: Align(
                      alignment: Alignment.center,
                      child: orientationToggle,
                    ),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}
