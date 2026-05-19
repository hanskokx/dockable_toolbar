import 'package:flutter/widgets.dart';

import 'floating_panel_anchor.dart';
import 'toolbar_placement.dart';

class ToolbarState {
  ToolbarState({required DockableToolbarPlacement initialPlacement})
    : placement = initialPlacement;

  DockableToolbarPlacement placement;
  Size size = Size.zero;
  FloatingPanelAnchor? floatingAnchor;
  final GlobalKey key = GlobalKey();
}
