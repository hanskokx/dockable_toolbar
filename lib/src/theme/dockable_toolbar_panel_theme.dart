import 'dart:ui' show lerpDouble;

import 'package:dockable_toolbar/src/models/toolbar_entry.dart';
import 'package:material_ui/material_ui.dart';

/// The buttons of a panel's title bar.
enum DockablePanelButton { collapse, expand, close }

/// Draws the tab of [panel] in place of the default one.
typedef DockablePanelTabBuilder =
    Widget Function(
      BuildContext context,
      DockablePanelEntry panel,
      bool selected,
    );

/// Draws a title bar [button] in place of the default one. [label] is the
/// entry's tooltip for it, which may be empty.
typedef DockablePanelButtonBuilder =
    Widget Function(
      BuildContext context,
      DockablePanelButton button,
      String label,
      VoidCallback onPressed,
    );

/// How a panel's title bar, tabs and buttons look. A value left null is taken
/// from the app's [ThemeData].
@immutable
class DockableToolbarPanelThemeData {
  const DockableToolbarPanelThemeData({
    this.headerHeight,
    this.headerColor,
    this.titleStyle,
    this.tabStyle,
    this.selectedTabStyle,
    this.indicatorColor,
    this.iconColor,
    this.tabBuilder,
    this.buttonBuilder,
  });

  /// Defaults to 32.
  final double? headerHeight;

  /// Behind the title bar. Defaults to the panel's own color.
  final Color? headerColor;

  /// The title of a panel without tabs.
  final TextStyle? titleStyle;
  final TextStyle? tabStyle;
  final TextStyle? selectedTabStyle;

  /// The line under the tab shown.
  final Color? indicatorColor;
  final Color? iconColor;

  /// Draws the whole of a tab. The package still handles tapping and dragging
  /// it, so build nothing that takes those.
  final DockablePanelTabBuilder? tabBuilder;

  /// Draws the collapse, expand and close buttons.
  final DockablePanelButtonBuilder? buttonBuilder;

  DockableToolbarPanelThemeData merge(DockableToolbarPanelThemeData? other) =>
      DockableToolbarPanelThemeData(
        headerHeight: other?.headerHeight ?? headerHeight,
        headerColor: other?.headerColor ?? headerColor,
        titleStyle: other?.titleStyle ?? titleStyle,
        tabStyle: other?.tabStyle ?? tabStyle,
        selectedTabStyle: other?.selectedTabStyle ?? selectedTabStyle,
        indicatorColor: other?.indicatorColor ?? indicatorColor,
        iconColor: other?.iconColor ?? iconColor,
        tabBuilder: other?.tabBuilder ?? tabBuilder,
        buttonBuilder: other?.buttonBuilder ?? buttonBuilder,
      );

  static DockableToolbarPanelThemeData? lerp(
    DockableToolbarPanelThemeData? a,
    DockableToolbarPanelThemeData? b,
    double t,
  ) {
    if (a == null && b == null) {
      return null;
    }
    return DockableToolbarPanelThemeData(
      headerHeight: lerpDouble(a?.headerHeight, b?.headerHeight, t),
      headerColor: Color.lerp(a?.headerColor, b?.headerColor, t),
      titleStyle: TextStyle.lerp(a?.titleStyle, b?.titleStyle, t),
      tabStyle: TextStyle.lerp(a?.tabStyle, b?.tabStyle, t),
      selectedTabStyle: TextStyle.lerp(
        a?.selectedTabStyle,
        b?.selectedTabStyle,
        t,
      ),
      indicatorColor: Color.lerp(a?.indicatorColor, b?.indicatorColor, t),
      iconColor: Color.lerp(a?.iconColor, b?.iconColor, t),
      tabBuilder: t < 0.5 ? a?.tabBuilder : b?.tabBuilder,
      buttonBuilder: t < 0.5 ? a?.buttonBuilder : b?.buttonBuilder,
    );
  }
}
