import 'dart:math' as math;

import 'package:dockable_toolbar/src/models/toolbar_placement.dart';
import 'package:flutter/animation.dart';
import 'package:flutter/rendering.dart';

/// Which side of the surface a floating toolbar keeps its distance to when the
/// surface is resized, on each axis.
class FloatingAnchor {
  const FloatingAnchor({
    required this.fromRight,
    required this.fromBottom,
    required this.distance,
  });

  /// The anchor to the nearer sides for a toolbar at [offset].
  factory FloatingAnchor.of(Offset offset, Size panel, Rect area) {
    final double left = math.max(0, offset.dx - area.left);
    final double right = math.max(0, area.right - offset.dx - panel.width);
    final double top = math.max(0, offset.dy - area.top);
    final double bottom = math.max(0, area.bottom - offset.dy - panel.height);
    return FloatingAnchor(
      fromRight: right < left,
      fromBottom: bottom < top,
      distance: Offset(math.min(left, right), math.min(top, bottom)),
    );
  }

  final bool fromRight;
  final bool fromBottom;
  final Offset distance;

  Offset resolve(Size panel, Rect area) => clampToArea(
    Offset(
      fromRight
          ? area.right - panel.width - distance.dx
          : area.left + distance.dx,
      fromBottom
          ? area.bottom - panel.height - distance.dy
          : area.top + distance.dy,
    ),
    panel,
    area,
  );
}

/// [offset] moved as little as keeps a [panel] inside [area].
Offset clampToArea(Offset offset, Size panel, Rect area) => Offset(
  math.max(area.left, math.min(offset.dx, area.right - panel.width)),
  math.max(area.top, math.min(offset.dy, area.bottom - panel.height)),
);

DockableToolbarOrientation orientationForEdge(DockableToolbarDockEdge edge) =>
    switch (edge) {
      DockableToolbarDockEdge.left ||
      DockableToolbarDockEdge.right => DockableToolbarOrientation.vertical,
      DockableToolbarDockEdge.top ||
      DockableToolbarDockEdge.bottom => DockableToolbarOrientation.horizontal,
    };

/// The edge a toolbar dragged with the pointer at [point] docks to: the nearest
/// of [edges] it is within [thickness] of, on either side. Null when it is near
/// none.
DockableToolbarDockEdge? dockEdgeAt(
  Offset point,
  Rect area,
  double thickness, {
  List<DockableToolbarDockEdge> edges = DockableToolbarDockEdge.values,
}) {
  DockableToolbarDockEdge? best;
  double nearest = thickness;
  for (final DockableToolbarDockEdge edge in edges) {
    final double distance = (switch (edge) {
      DockableToolbarDockEdge.left => point.dx - area.left,
      DockableToolbarDockEdge.right => area.right - point.dx,
      DockableToolbarDockEdge.top => point.dy - area.top,
      DockableToolbarDockEdge.bottom => area.bottom - point.dy,
    }).abs();
    if (distance <= nearest) {
      nearest = distance;
      best = edge;
    }
  }
  return best;
}

/// What the surface keeps about one toolbar.
class ToolbarSlot {
  ToolbarSlot(this.placement) : reported = placement;

  DockableToolbarPlacement placement;

  /// The placement the host was last told of.
  DockableToolbarPlacement reported;

  /// The edge the host was last told of, once [edgeKnown].
  DockableToolbarDockEdge? reportedEdge;
  bool edgeKnown = false;
  FloatingAnchor? anchor;

  /// As of the last layout.
  /// Where it belongs.
  Offset topLeft = Offset.zero;

  /// Where it is drawn, which lags [topLeft] while it glides there from [from].
  Offset? shown;
  Offset? from;
  Size size = Size.zero;

  /// Higher floats above lower.
  int depth = 0;
}

/// The drag in progress.
class ToolbarDrag {
  ToolbarDrag({
    required this.id,
    required this.grab,
    required this.pointer,
    required this.orientation,
  });

  final String id;

  /// Where on the toolbar it was taken hold of.
  final Offset grab;

  /// The orientation it had when the drag started.
  final DockableToolbarOrientation orientation;
  Offset pointer;
  DockableToolbarDockEdge? target;

  /// Where among those docked to [target] it goes.
  int index = 0;

  /// The room it will take when let go, and the line between the neighbors it
  /// goes between. Both are set by layout.
  Rect? highlight;
  Rect? insertion;

  /// The panel it becomes a tab of if let go now.
  String? tabTarget;

  /// Where among that panel's tabs it lands.
  int tabIndex = 0;

  /// That panel's title bar, and the line where the tab goes in.
  Rect? tabBar;
  Rect? tabLine;
}

/// The height of a panel's title bar.
const double panelHeaderExtent = 32;

/// Splits [available] between panels: by [flex] where the user has set any,
/// else evenly, save that each gets what it [needs] while all of those fit.
List<double> shareHeights(
  double available,
  List<double?> flex,
  List<double> needs,
) {
  final int count = flex.length;
  final Iterable<double> set = flex.nonNulls;
  if (set.isNotEmpty) {
    final double mean = set.reduce((double a, double b) => a + b) / set.length;
    final List<double> weights = <double>[
      for (final double? weight in flex) weight ?? mean,
    ];
    final double total = weights.reduce((double a, double b) => a + b);
    return <double>[
      for (final double weight in weights)
        total > 0 ? available * weight / total : available / count,
    ];
  }
  final List<double?> heights = List<double?>.filled(count, null);
  double left = available;
  int open = count;
  if (needs.fold(0.0, (double a, double b) => a + b) <= available) {
    bool again = true;
    while (again && open > 0) {
      again = false;
      final double share = left / open;
      for (int i = 0; i < count; i++) {
        if (heights[i] != null || needs[i] <= share) continue;
        heights[i] = needs[i];
        left -= needs[i];
        open--;
        again = true;
      }
    }
  }
  return <double>[
    for (final double? height in heights)
      height ?? math.max(0, left / math.max(1, open)),
  ];
}

/// The ids docked to [edge], in the order they sit, leaving out [skip].
List<String> dockedIds(
  DockableToolbarDockEdge edge, {
  required List<String> ids,
  required Map<String, ToolbarSlot> slots,
  required bool Function(String id) include,
  String? skip,
}) {
  final List<(int, int, String)> found = <(int, int, String)>[
    for (final (int order, String id) in ids.indexed)
      if (id != skip && include(id) && slots[id]!.placement.dockEdge == edge)
        (slots[id]!.placement.dockIndex, order, id),
  ];
  found.sort(
    ((int, int, String) a, (int, int, String) b) =>
        a.$1 != b.$1 ? a.$1.compareTo(b.$1) : a.$2.compareTo(b.$2),
  );
  return <String>[for (final (int, int, String) item in found) item.$3];
}

/// The least length an expanding toolbar is given before it starts a new lane.
const double _leastExpanded = 96;

/// The id of the layer behind the docks.
const String stripsLayoutId = 'strips';

/// The id of the content the docked toolbars make room around.
const String contentLayoutId = 'content';

/// The id of the layer that shows where a toolbar can be dropped.
const String targetsLayoutId = 'targets';

/// The id of the toolbar [id].
String toolbarLayoutId(String id) => 'toolbar:$id';

/// Lays the toolbars out in one pass: the top and bottom docks, the sides
/// between them, the floating toolbars, and the content in what is left.
class ToolbarLayoutDelegate extends MultiChildLayoutDelegate {
  ToolbarLayoutDelegate({
    required this.ids,
    required this.expanding,
    required this.strips,
    required this.panels,
    required this.needs,
    required this.slots,
    required this.drag,
    required this.padding,
    required this.dockPadding,
    required this.spacing,
    required this.onLayout,
    required this.motion,
  }) : super(relayout: motion);

  /// How far what moved has got, from 0 to 1.
  final Animation<double> motion;

  /// The toolbars, in the order they are docked in.
  final List<String> ids;

  /// The ids among [ids] that fill the room left in their row or column.
  final Set<String> expanding;

  /// Filled with the room along each edge that the docks take.
  final List<Rect> strips;

  /// The ids among [ids] that are panels, with the size each starts with.
  final Map<String, Size> panels;

  /// The height each panel needs for its content to be whole, 0 if any will do.
  final Map<String, double> needs;
  final Map<String, ToolbarSlot> slots;
  final ToolbarDrag? drag;
  final EdgeInsets padding;

  /// The space between the docks and the edges.
  final EdgeInsets dockPadding;

  /// The space between docked neighbors.
  final double spacing;

  /// Told the room the docks take, after every layout.
  final void Function(EdgeInsets insets) onLayout;

  @override
  void performLayout(Size size) {
    final Rect area = padding.deflateRect(Offset.zero & size);
    final Rect docks = dockPadding.deflateRect(Offset.zero & size);
    final double top = _dock(DockableToolbarDockEdge.top, docks);
    final double bottom = _dock(DockableToolbarDockEdge.bottom, docks);
    final Rect sides = Rect.fromLTRB(
      docks.left,
      docks.top + (top > 0 ? top + spacing : 0),
      docks.right,
      docks.bottom - (bottom > 0 ? bottom + spacing : 0),
    );
    final double left = _dock(DockableToolbarDockEdge.left, sides);
    final double right = _dock(DockableToolbarDockEdge.right, sides);

    // The panel columns go inside the docked toolbars.
    final Rect inner = Rect.fromLTRB(
      sides.left + (left > 0 ? left + spacing : 0),
      sides.top,
      sides.right - (right > 0 ? right + spacing : 0),
      sides.bottom,
    );
    final double leftPanels = _column(DockableToolbarDockEdge.left, inner);
    final double rightPanels = _column(DockableToolbarDockEdge.right, inner);

    for (final String id in ids) {
      final ToolbarSlot slot = slots[id]!;
      if (slot.placement.isDocked && drag?.id != id) continue;
      if (drag?.id == id && drag!.target != null && _snaps(id)) continue;
      _float(id, slot, area);
    }
    final ToolbarDrag? dragged = drag;
    if (dragged != null) {
      _preview(dragged, inner: inner);
    }

    final EdgeInsets insets = EdgeInsets.fromLTRB(
      _inset(left, leftPanels, dockPadding.left),
      top > 0 ? top + dockPadding.top : 0,
      _inset(right, rightPanels, dockPadding.right),
      bottom > 0 ? bottom + dockPadding.bottom : 0,
    );
    final double between = math.max(
      0,
      size.height - insets.top - insets.bottom,
    );
    strips
      ..clear()
      ..addAll(<Rect>[
        Rect.fromLTWH(0, 0, size.width, insets.top),
        Rect.fromLTWH(
          0,
          size.height - insets.bottom,
          size.width,
          insets.bottom,
        ),
        Rect.fromLTWH(0, insets.top, insets.left, between),
        Rect.fromLTWH(
          size.width - insets.right,
          insets.top,
          insets.right,
          between,
        ),
      ]);
    if (hasChild(stripsLayoutId)) {
      layoutChild(stripsLayoutId, BoxConstraints.tight(size));
      positionChild(stripsLayoutId, Offset.zero);
    }
    if (hasChild(contentLayoutId)) {
      final Size content = insets.deflateSize(size);
      layoutChild(contentLayoutId, BoxConstraints.tight(content));
      positionChild(contentLayoutId, Offset(insets.left, insets.top));
    }
    if (hasChild(targetsLayoutId)) {
      layoutChild(targetsLayoutId, BoxConstraints.tight(size));
      positionChild(targetsLayoutId, Offset.zero);
    }
    onLayout(insets);
  }

  void _position(String id, Offset target) {
    final ToolbarSlot slot = slots[id]!;
    final Offset? from = slot.from;
    final Offset at = from == null
        ? target
        : Offset.lerp(from, target, motion.value)!;
    slot.shown = at;
    positionChild(toolbarLayoutId(id), at);
  }

  /// Whether the dragged [id] takes its docked place while still held. A panel
  /// is too big for that, and follows the pointer.
  bool _snaps(String id) => !panels.containsKey(id);

  /// Works out where the dragged one lands if let go now.
  void _preview(ToolbarDrag drag, {required Rect inner}) {
    drag
      ..highlight = null
      ..insertion = null;
    if (drag.tabTarget != null) {
      drag
        ..highlight = drag.tabBar
        ..insertion = drag.tabLine;
      return;
    }
    final DockableToolbarDockEdge? edge = drag.target;
    if (edge == null) return;
    if (_snaps(drag.id)) {
      final ToolbarSlot slot = slots[drag.id]!;
      drag.highlight = slot.topLeft & slot.size;
      return;
    }
    final List<String> others = dockedIds(
      edge,
      ids: ids,
      slots: slots,
      include: panels.containsKey,
      skip: drag.id,
    );
    final List<Rect> rects = <Rect>[
      for (final String id in others) slots[id]!.topLeft & slots[id]!.size,
    ];
    final int index = math.min(drag.index, others.length);
    const double line = 3;

    // The column is as wide as the widest panel that will be in it.
    final double width = math.min(
      rects.fold(
        slots[drag.id]!.size.width,
        (double widest, Rect rect) => math.max(widest, rect.width),
      ),
      (inner.width - spacing) / 2,
    );
    final double left = edge == DockableToolbarDockEdge.left
        ? inner.left
        : inner.right - width;
    drag.highlight = Rect.fromLTWH(left, inner.top, width, inner.height);
    if (rects.isEmpty) return;
    final double y = index == 0
        ? rects.first.top
        : index == rects.length
        ? rects.last.bottom
        : (rects[index - 1].bottom + rects[index].top) / 2;
    final double top = (y - line / 2).clamp(inner.top, inner.bottom - line);
    drag.insertion = Rect.fromLTWH(left, top, width, line);
  }

  /// The room a side takes for its docked [bars] and [panels].
  double _inset(double bars, double panels, double padding) {
    if (bars == 0 && panels == 0) return 0;
    final double gap = bars > 0 && panels > 0 ? spacing : 0;
    return padding + bars + gap + panels;
  }

  Size _panelSize(String id, ToolbarSlot slot, Rect area) {
    final Size size = slot.placement.size ?? panels[id]!;
    return Size(
      math.max(0, math.min(size.width, area.width)),
      math.max(0, math.min(size.height, area.height)),
    );
  }

  /// Stacks the panels docked to [edge] in a column of [area]: collapsed ones
  /// take their title bar and the rest share what is left. Returns its width.
  double _column(DockableToolbarDockEdge edge, Rect area) {
    final List<String> docked = dockedIds(
      edge,
      ids: ids,
      slots: slots,
      include: panels.containsKey,
      skip: drag?.id,
    );
    if (docked.isEmpty) return 0;
    // Half each, so two columns never cross.
    final double width = math.max(
      0,
      math.min(
        docked
            .map((String id) => _panelSize(id, slots[id]!, area).width)
            .reduce(math.max),
        (area.width - spacing) / 2,
      ),
    );
    final Map<String, Size> sizes = <String, Size>{};
    double taken = spacing * (docked.length - 1);
    for (final String id in docked) {
      if (!slots[id]!.placement.collapsed) continue;
      sizes[id] = layoutChild(
        toolbarLayoutId(id),
        BoxConstraints.tightFor(width: width),
      );
      taken += sizes[id]!.height;
    }
    final List<String> open = <String>[
      for (final String id in docked)
        if (!sizes.containsKey(id)) id,
    ];
    final Map<String, double> heights = open.isEmpty
        ? const <String, double>{}
        : Map<String, double>.fromIterables(
            open,
            shareHeights(
              math.max(0, area.height - taken),
              <double?>[
                for (final String id in open) slots[id]!.placement.flex,
              ],
              <double>[for (final String id in open) needs[id] ?? 0],
            ),
          );
    double y = area.top;
    for (final String id in docked) {
      final Size size = sizes[id] ??= layoutChild(
        toolbarLayoutId(id),
        BoxConstraints.tight(Size(width, heights[id]!)),
      );
      final Offset topLeft = Offset(
        edge == DockableToolbarDockEdge.left ? area.left : area.right - width,
        y,
      );
      _position(id, topLeft);
      slots[id]!
        ..topLeft = topLeft
        ..size = size;
      y += size.height + spacing;
    }
    return width;
  }

  /// A toolbar no longer than [area] along its axis, so it scrolls instead of
  /// running off, and as thick as it likes.
  Size _measure(String id, DockableToolbarOrientation orientation, Rect area) {
    final bool horizontal =
        orientation == DockableToolbarOrientation.horizontal;
    return layoutChild(
      toolbarLayoutId(id),
      BoxConstraints(
        maxWidth: horizontal ? math.max(0, area.width) : double.infinity,
        maxHeight: horizontal ? double.infinity : math.max(0, area.height),
      ),
    );
  }

  /// Docks the toolbars of [edge] one after another in [area], starting a new
  /// lane further in when one is full. Returns the thickness of the lanes.
  double _dock(DockableToolbarDockEdge edge, Rect area) {
    final DockableToolbarOrientation orientation = orientationForEdge(edge);
    final bool horizontal =
        orientation == DockableToolbarOrientation.horizontal;
    final double length = horizontal ? area.width : area.height;
    final List<String> docked = dockedIds(
      edge,
      ids: ids,
      slots: slots,
      include: (String id) => !panels.containsKey(id),
      skip: drag?.id,
    );
    final ToolbarDrag? dragged = drag;
    if (dragged != null && dragged.target == edge && _snaps(dragged.id)) {
      docked.insert(math.min(dragged.index, docked.length), dragged.id);
    }

    // Those that expand are sized once it is known what the others leave, so
    // until then they count only for the least they are given.
    final Map<String, Size> sizes = <String, Size>{
      for (final String id in docked)
        if (!expanding.contains(id)) id: _measure(id, orientation, area),
    };
    final List<List<String>> lanes = <List<String>>[];
    double along = 0;
    for (final String id in docked) {
      final Size? size = sizes[id];
      final double extent = size == null
          ? math.min(_leastExpanded, length)
          : (horizontal ? size.width : size.height);
      if (lanes.isEmpty || along + extent > length) {
        lanes.add(<String>[]);
        along = 0;
      }
      lanes.last.add(id);
      along += extent + spacing;
    }

    double depth = 0;
    for (final (int lane, List<String> row) in lanes.indexed) {
      final List<String> wide = <String>[
        for (final String id in row)
          if (expanding.contains(id)) id,
      ];
      if (wide.isNotEmpty) {
        final double taken = row.fold(
          spacing * (row.length - 1),
          (double sum, String id) => sizes[id] == null
              ? sum
              : sum + (horizontal ? sizes[id]!.width : sizes[id]!.height),
        );
        final double share = math.max(0, (length - taken) / wide.length);
        for (final String id in wide) {
          sizes[id] = layoutChild(
            toolbarLayoutId(id),
            horizontal
                ? BoxConstraints.tightFor(width: share)
                : BoxConstraints.tightFor(height: share),
          );
        }
      }
      double at = 0;
      double thickest = 0;
      for (final String id in row) {
        final ToolbarSlot slot = slots[id]!;
        final Size panel = sizes[id]!;
        final Offset topLeft = switch (edge) {
          DockableToolbarDockEdge.top => Offset(
            area.left + at,
            area.top + depth,
          ),
          DockableToolbarDockEdge.bottom => Offset(
            area.left + at,
            area.bottom - depth - panel.height,
          ),
          DockableToolbarDockEdge.left => Offset(
            area.left + depth,
            area.top + at,
          ),
          DockableToolbarDockEdge.right => Offset(
            area.right - depth - panel.width,
            area.top + at,
          ),
        };
        _position(id, topLeft);
        slot
          ..topLeft = topLeft
          ..size = panel;
        if (drag?.id != id) {
          slot.placement = slot.placement.copyWith(dockLane: lane);
        }
        at += (horizontal ? panel.width : panel.height) + spacing;
        thickest = math.max(thickest, horizontal ? panel.height : panel.width);
      }
      depth += thickest + (lane == lanes.length - 1 ? 0 : spacing);
    }
    return depth;
  }

  void _float(String id, ToolbarSlot slot, Rect area) {
    final ToolbarDrag? drag = this.drag?.id == id ? this.drag : null;
    final DockableToolbarOrientation orientation = drag?.target != null
        ? orientationForEdge(drag!.target!)
        : slot.placement.orientation;
    final Size panel;
    if (panels.containsKey(id)) {
      final Size size = _panelSize(id, slot, area);
      panel = layoutChild(
        toolbarLayoutId(id),
        slot.placement.collapsed
            ? BoxConstraints.tightFor(width: size.width)
            : BoxConstraints.tight(size),
      );
    } else {
      panel = _measure(id, orientation, area);
    }
    final Offset topLeft;
    if (drag != null) {
      // Turned over a dock, the toolbar can be shorter than where it was held.
      final Offset grab = Offset(
        math.min(drag.grab.dx, panel.width),
        math.min(drag.grab.dy, panel.height),
      );
      topLeft = clampToArea(drag.pointer - grab, panel, area);
    } else {
      slot.anchor ??= FloatingAnchor.of(slot.placement.offset, panel, area);
      topLeft = slot.anchor!.resolve(panel, area);
      slot.placement = slot.placement.copyWith(offset: topLeft);
    }
    _position(id, topLeft);
    slot
      ..topLeft = topLeft
      ..size = panel;
  }

  @override
  bool shouldRelayout(ToolbarLayoutDelegate oldDelegate) => true;
}
