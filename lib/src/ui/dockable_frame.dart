import 'package:dockable_toolbar/src/models/toolbar_placement.dart';
import 'package:flutter/material.dart';

import '../theme/dockable_toolbar_theme.dart';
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
    final DockableToolbarThemeData theme = DockableToolbarTheme.of(context);
    final DockableToolbarFrameThemeData frameTheme = theme.frame!;
    final DockableToolbarGripThemeData gripTheme = theme.grip!;
    final DockableToolbarOrientationToggleThemeData toggleTheme =
        theme.orientationToggle!;
    final DockableToolbarSurfaceThemeData surfaceTheme = theme.surface!;
    final TextDirection textDirection = Directionality.of(context);
    final Color frameColor = frameTheme.backgroundColor!;
    final BorderRadiusGeometry frameBorderRadius = frameTheme.borderRadius!;
    final BorderRadius resolvedFrameBorderRadius = frameBorderRadius.resolve(
      textDirection,
    );
    final Color floatingBorderColor = frameTheme.floatingBorderColor!;
    final double floatingBorderWidth = frameTheme.floatingBorderWidth!;
    final Color gripColor = gripTheme.color!;

    final double frameInnerInset = isFloating
        ? frameTheme.floatingInnerInset!
        : 0;
    final double frameChromeInset = frameTheme.chromeInset!;
    final double gripRailExtent = gripTheme.railExtent!;
    final double toggleRailExtent = toggleTheme.railExtent!;
    final EdgeInsets toggleRailPadding = toggleTheme.railPadding!;
    final double gripHandleExtent = gripTheme.handleExtent!;
    final bool isHorizontal =
        orientation == DockableToolbarOrientation.horizontal;
    final EdgeInsets gripMargin = isHorizontal
        ? (isFloating
              ? gripTheme.floatingHorizontalMargin!
              : gripTheme.dockedHorizontalMargin!)
        : (isFloating
              ? gripTheme.floatingVerticalMargin!
              : gripTheme.dockedVerticalMargin!);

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
                width: gripHandleExtent,
                margin: gripMargin,
                alignment: Alignment.center,
                child: ToolbarGripDots(
                  axis: Axis.vertical,
                  color: gripColor,
                  spacing: gripTheme.dotSpacing!,
                  longExtent: gripTheme.dotLongExtent!,
                  shortExtent: gripTheme.dotShortExtent!,
                ),
              )
            : Container(
                height: gripHandleExtent,
                margin: gripMargin,
                alignment: Alignment.center,
                child: ToolbarGripDots(
                  axis: Axis.horizontal,
                  color: gripColor,
                  spacing: gripTheme.dotSpacing!,
                  longExtent: gripTheme.dotLongExtent!,
                  shortExtent: gripTheme.dotShortExtent!,
                ),
              ),
      ),
    );

    final bool showToggle =
        isFloating &&
        showFloatingOrientationToggle &&
        onFloatingToggleOrientation != null;

    final BorderRadiusGeometry toggleBorderRadius = toggleTheme.borderRadius!;
    final BorderRadius resolvedToggleBorderRadius = toggleBorderRadius.resolve(
      textDirection,
    );

    final Widget orientationToggleButton = IconButton(
      key: floatingOrientationToggleKey,
      onPressed: onFloatingToggleOrientation,
      icon: Icon(
        isHorizontal ? Icons.swap_vert : Icons.swap_horiz,
        size: toggleTheme.iconSize!,
      ),
      style: ButtonStyle(
        visualDensity: VisualDensity.compact,
        minimumSize: WidgetStatePropertyAll<Size>(toggleTheme.buttonSize!),
        maximumSize: WidgetStatePropertyAll<Size>(toggleTheme.buttonSize!),
        padding: const WidgetStatePropertyAll<EdgeInsets>(EdgeInsets.zero),
        backgroundColor: WidgetStateProperty.resolveWith((
          Set<WidgetState> states,
        ) {
          return toggleTheme.backgroundColor!.resolve(states);
        }),
        foregroundColor: WidgetStateProperty.resolveWith((
          Set<WidgetState> states,
        ) {
          return toggleTheme.foregroundColor!.resolve(states);
        }),
        shape: WidgetStatePropertyAll<OutlinedBorder>(
          RoundedRectangleBorder(
            borderRadius: resolvedToggleBorderRadius,
            side: BorderSide.none,
          ),
        ),
        side: WidgetStateProperty.resolveWith((Set<WidgetState> states) {
          return BorderSide(
            color: toggleTheme.borderColor!.resolve(states)!,
            width: toggleTheme.borderWidth!,
          );
        }),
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
      borderRadius: resolvedFrameBorderRadius,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: frameColor,
          border: isFloating
              ? Border.all(
                  color: floatingBorderColor,
                  width: floatingBorderWidth,
                )
              : null,
          borderRadius: frameBorderRadius,
        ),
        child: Stack(
          children: <Widget>[
            Padding(
              padding: contentPadding,
              child: IgnorePointer(
                ignoring: ignoreContentPointer,
                child: ToolbarScrollableViewport(
                  axis: isHorizontal ? Axis.horizontal : Axis.vertical,
                  indicatorColor: surfaceTheme.scrollIndicatorColor!,
                  child: child,
                ),
              ),
            ),
            if (isHorizontal)
              Positioned(
                left: frameChromeInset,
                top: frameChromeInset,
                bottom: frameChromeInset,
                child: grip,
              )
            else
              Positioned(
                left: frameChromeInset,
                right: frameChromeInset,
                top: frameChromeInset,
                child: grip,
              ),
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
