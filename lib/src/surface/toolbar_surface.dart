import 'dart:math' as math;

import 'package:dockable_toolbar/src/controllers/toolbar_controller.dart';
import 'package:dockable_toolbar/src/layout/toolbar_layout.dart';
import 'package:dockable_toolbar/src/models/toolbar_entry.dart';
import 'package:dockable_toolbar/src/models/toolbar_placement.dart';
import 'package:dockable_toolbar/src/surface/dock_strips_painter.dart';
import 'package:dockable_toolbar/src/surface/drop_targets_painter.dart';
import 'package:dockable_toolbar/src/theme/dockable_toolbar_theme.dart';
import 'package:dockable_toolbar/src/ui/dockable_frame.dart';
import 'package:dockable_toolbar/src/ui/panel_frame.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

/// Hosts any number of toolbars that can be dragged about and docked to the
/// edges, around [child].
///
/// Toolbars docked to the same edge sit one after another in the order of
/// [toolbars], and start a new lane further in when the edge is full. The side
/// docks fit between the top and bottom ones. A toolbar longer than the room it
/// has scrolls.
///
/// Toolbars can be added and removed at runtime. One whose
/// [DockableToolbarEntry.id] stays keeps its placement; a new id starts from
/// its [DockableToolbarEntry.initialPlacement].
///
/// ```dart
/// DockableToolbarSurface(
///   toolbars: [
///     DockableToolbarEntry(
///       id: 'tools',
///       builder: (context, orientation) => MyTools(orientation: orientation),
///     ),
///   ],
///   child: const MyCanvas(),
/// )
/// ```
class DockableToolbarSurface extends StatefulWidget {
  const DockableToolbarSurface({
    super.key,
    required this.toolbars,
    this.child,
    this.canvasPadding = const EdgeInsets.all(8),
    this.controller,
    this.onDockedInsetsChanged,
    this.tabbedPanels = false,
    this.resizablePanels = false,
  });

  final List<DockableToolbarEntry> toolbars;

  /// What the toolbars are over. It is laid out in the room the docked
  /// toolbars leave.
  final Widget? child;

  /// The space kept between the toolbars and the edges of the surface.
  final EdgeInsets canvasPadding;

  final DockableToolbarController? controller;

  /// Told the room the docked toolbars take, for hosts that lay their content
  /// out themselves instead of passing [child].
  final ValueChanged<EdgeInsets>? onDockedInsetsChanged;

  /// Whether a panel dropped on the middle of another becomes a tab of it.
  /// While false, placements that name tabs are shown as panels of their own.
  final bool tabbedPanels;

  /// Whether the divider between two docked panels can be dragged.
  final bool resizablePanels;

  @override
  State<DockableToolbarSurface> createState() => _DockableToolbarSurfaceState();
}

class _DockableToolbarSurfaceState extends State<DockableToolbarSurface>
    with SingleTickerProviderStateMixin {
  final Map<String, ToolbarSlot> _slots = <String, ToolbarSlot>{};
  ToolbarDrag? _drag;
  EdgeInsets _insets = EdgeInsets.zero;
  EdgeInsets? _reportedInsets;
  bool _reportScheduled = false;
  int _topDepth = 0;
  EdgeInsets _padding = EdgeInsets.zero;

  double get _headerHeight =>
      DockableToolbarTheme.of(context).panel?.headerHeight ?? panelHeaderExtent;

  /// On each panel's tab, or title, to find where another lands among them.
  final Map<String, GlobalKey> _tabKeys = <String, GlobalKey>{};

  GlobalKey _tabKey(String id) => _tabKeys.putIfAbsent(id, GlobalKey.new);

  /// The tab last pressed. Its drag is recognized here, since the tab itself
  /// goes away when it is torn off.
  String? _pressedTab;
  late final PanGestureRecognizer _tabPan = PanGestureRecognizer()
    ..onStart = _tearOff
    ..onUpdate = ((DragUpdateDetails details) => _updateDrag(details, _padding))
    ..onEnd = ((DragEndDetails _) => _endDrag())
    ..onCancel = _endDrag;

  late final AnimationController _motion = AnimationController(
    vsync: this,
    value: 1,
  );
  late CurvedAnimation _curved = CurvedAnimation(
    parent: _motion,
    curve: Curves.easeOutCubic,
  );
  Duration _duration = Duration.zero;

  /// Call before changing where things sit, so they glide from where they are.
  void _animate() {
    if (_duration == Duration.zero) return;
    for (final ToolbarSlot slot in _slots.values) {
      slot.from = slot.shown;
    }
    _motion.forward(from: 0);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final DockableToolbarThemeData theme = DockableToolbarTheme.of(context);
    _duration = MediaQuery.maybeDisableAnimationsOf(context) ?? false
        ? Duration.zero
        : theme.animationDuration!;
    _motion.duration = _duration;
    if (_curved.curve != theme.animationCurve) {
      _curved.dispose();
      _curved = CurvedAnimation(parent: _motion, curve: theme.animationCurve!);
    }
  }

  @override
  void initState() {
    super.initState();
    _syncSlots();
    widget.controller?.addListener(_handleController);
    _applyCommands();
  }

  @override
  void didUpdateWidget(DockableToolbarSurface oldWidget) {
    super.didUpdateWidget(oldWidget);
    // A toolbar added or removed moves its neighbors.
    final List<String> before = <String>[
      for (final DockableToolbarEntry entry in oldWidget.toolbars) entry.id,
    ];
    final List<String> after = <String>[
      for (final DockableToolbarEntry entry in widget.toolbars) entry.id,
    ];
    if (!listEquals(before, after)) _animate();
    _syncSlots();
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller?.removeListener(_handleController);
      widget.controller?.addListener(_handleController);
      _applyCommands();
    }
  }

  @override
  void dispose() {
    widget.controller?.removeListener(_handleController);
    _tabPan.dispose();
    _curved.dispose();
    _motion.dispose();
    super.dispose();
  }

  void _syncSlots() {
    final Set<String> ids = <String>{};
    for (final DockableToolbarEntry entry in widget.toolbars) {
      final bool unique = ids.add(entry.id);
      assert(unique, 'Two toolbars have the id "${entry.id}".');
      final ToolbarSlot slot = _slots.putIfAbsent(
        entry.id,
        () => ToolbarSlot(entry.initialPlacement),
      );
      slot.placement = _allowed(entry, slot.placement);
    }
    // A panel that goes leaves its tabs behind, in its place.
    for (final String id in <String>[..._slots.keys]) {
      if (!ids.contains(id)) _promote(id);
    }
    _slots.removeWhere((String id, ToolbarSlot _) => !ids.contains(id));
    if (_drag != null && !ids.contains(_drag!.id)) _drag = null;
  }

  DockablePanelEntry? _panelEntry(String id) {
    for (final DockableToolbarEntry entry in widget.toolbars) {
      if (entry.id == id && entry is DockablePanelEntry) return entry;
    }
    return null;
  }

  /// The panel [entry] is a tab of, or null when it stands alone.
  String? _hostOf(DockableToolbarEntry entry) {
    final String? host = _slots[entry.id]?.placement.tabOf;
    if (!widget.tabbedPanels ||
        host == null ||
        host == entry.id ||
        entry is! DockablePanelEntry) {
      return null;
    }
    if (_panelEntry(host) == null) return null;
    return _slots[host]?.placement.tabOf == null ? host : null;
  }

  /// Those that take a place of their own: all but the tabs of other panels.
  Iterable<DockableToolbarEntry> get _shown => widget.toolbars.where(
    (DockableToolbarEntry entry) => _hostOf(entry) == null,
  );

  /// The panels that are tabs of [host], in order.
  List<DockablePanelEntry> _members(String host) {
    final List<DockablePanelEntry> members = <DockablePanelEntry>[
      for (final DockableToolbarEntry entry in widget.toolbars)
        if (entry is DockablePanelEntry &&
            entry.id != host &&
            _slots[entry.id]?.placement.tabOf == host)
          entry,
    ];
    return members..sort(
      (DockablePanelEntry a, DockablePanelEntry b) => _slots[a.id]!
          .placement
          .tabIndex
          .compareTo(_slots[b.id]!.placement.tabIndex),
    );
  }

  /// Hands the place of [host] to the first of its tabs.
  void _promote(String host) {
    final List<DockablePanelEntry> members = _members(host);
    if (members.isEmpty) return;
    final DockableToolbarPlacement from = _slots[host]!.placement;
    final String next = members.first.id;
    _slots[next]!
      ..placement = from.copyWith(clearTab: true, activeTab: from.activeTab)
      ..anchor = null
      ..topLeft = _slots[host]!.topLeft
      ..size = _slots[host]!.size;
    for (final (int index, DockablePanelEntry member)
        in members.skip(1).indexed) {
      _slots[member.id]!.placement = _slots[member.id]!.placement.copyWith(
        tabOf: next,
        tabIndex: index + 1,
      );
    }
  }

  /// Puts [id] and its tabs among the tabs of [host], [at] that position,
  /// showing what [id] showed. The first of the tabs has the panel's place.
  void _join(String id, String host, int at) {
    final List<String> moved = <String>[
      id,
      for (final DockablePanelEntry member in _members(id)) member.id,
    ];
    final String active = moved.contains(_slots[id]!.placement.activeTab)
        ? _slots[id]!.placement.activeTab!
        : id;
    final List<String> order = <String>[
      host,
      for (final DockablePanelEntry member in _members(host)) member.id,
    ];
    order.insertAll(math.min(at, order.length), moved);

    final ToolbarSlot from = _slots[host]!;
    final String first = order.first;
    final DockableToolbarPlacement place = from.placement.copyWith(
      clearTab: true,
      activeTab: active,
      collapsed: false,
    );
    _slots[first]!
      ..placement = place
      ..anchor = null
      ..topLeft = from.topLeft
      ..size = from.size
      ..depth = from.depth;
    for (final (int index, String tab) in order.indexed.skip(1)) {
      _slots[tab]!.placement = _slots[tab]!.placement.copyWith(
        clearDock: true,
        dockLane: 0,
        tabOf: first,
        tabIndex: index,
      );
    }
  }

  /// Sets where among the tabs of [host] a panel dropped at [pointer] lands.
  void _aimTab(ToolbarDrag drag, String host, Offset pointer) {
    final ToolbarSlot slot = _slots[host]!;
    final Rect bar = slot.topLeft & Size(slot.size.width, _headerHeight);
    final bool leftToRight = Directionality.of(context) == TextDirection.ltr;
    final List<Rect> tabs = <Rect>[
      for (final String id in <String>[
        host,
        for (final DockablePanelEntry member in _members(host)) member.id,
      ])
        if (_tabKeys[id]?.currentContext?.findRenderObject()
            case final RenderBox box)
          _local(box.localToGlobal(Offset.zero)) & box.size,
    ];
    final int index = tabs
        .where(
          (Rect tab) => leftToRight
              ? tab.center.dx < pointer.dx
              : tab.center.dx > pointer.dx,
        )
        .length;
    drag
      ..tabIndex = index
      ..tabBar = bar
      ..tabLine = null;
    if (tabs.isEmpty) return;
    final double x = index == 0
        ? (leftToRight ? tabs.first.left : tabs.first.right)
        : index == tabs.length
        ? (leftToRight ? tabs.last.right : tabs.last.left)
        : (tabs[index - 1].center.dx +
                  tabs[index].center.dx +
                  (leftToRight ? 1 : -1) *
                      (tabs[index - 1].width - tabs[index].width) /
                      2) /
              2;
    drag.tabLine = Rect.fromLTWH(
      x.clamp(bar.left, bar.right - 3),
      bar.top + 4,
      3,
      bar.height - 8,
    );
  }

  /// Takes the pressed tab out of its panel and starts dragging it.
  void _tearOff(DragStartDetails details) {
    final DockablePanelEntry? entry = _panelEntry(_pressedTab ?? '');
    if (entry == null || _drag != null) return;
    final String id = entry.id;
    final String host = _hostOf(entry) ?? id;
    final ToolbarSlot from = _slots[host]!;
    final Offset pointer = _local(details.globalPosition);
    final Size size = Size(
      from.size.width,
      math.min(from.size.height, entry.initialSize.height),
    );
    final Offset at =
        pointer - Offset(math.min(60, size.width / 2), _headerHeight / 2);
    if (host == id) _promote(id);
    final ToolbarSlot slot = _slots[id]!;
    slot
      ..placement = slot.placement.copyWith(
        clearTab: true,
        clearDock: true,
        size: size,
        offset: at,
        collapsed: false,
      )
      ..anchor = null
      ..topLeft = at
      ..shown = at
      ..size = size
      ..depth = ++_topDepth;
    _startDrag(id, details);
  }

  void _selectTab(String host, String id) {
    final ToolbarSlot slot = _slots[host]!;
    if (slot.placement.collapsed) _toggleCollapsed(host);
    setState(() => slot.placement = slot.placement.copyWith(activeTab: id));
  }

  /// The panel whose title bar is under [pointer], which the dragged [id]
  /// would join as a tab: the topmost, where they overlap.
  String? _tabUnder(Offset pointer, String id) {
    String? found;
    int depth = -1;
    for (final DockableToolbarEntry entry in _shown) {
      if (entry is! DockablePanelEntry || entry.id == id) continue;
      final ToolbarSlot slot = _slots[entry.id]!;
      final Rect bar = slot.topLeft & Size(slot.size.width, _headerHeight);
      final int over = slot.placement.isDocked ? 0 : slot.depth + 1;
      if (over > depth && bar.contains(pointer)) {
        found = entry.id;
        depth = over;
      }
    }
    return found;
  }

  /// The open panels of [edge]'s column, top to bottom.
  List<String> _openColumn(DockableToolbarDockEdge edge) => <String>[
    for (final String id in _docked(edge, panel: true))
      if (!_slots[id]!.placement.collapsed) id,
  ];

  // Takes the heights on screen as the shares, so a divider starts where it is.
  void _startSplit(DockableToolbarDockEdge edge) => setState(() {
    for (final String id in _openColumn(edge)) {
      final ToolbarSlot slot = _slots[id]!;
      slot.placement = slot.placement.copyWith(flex: slot.size.height);
    }
  });

  /// Moves the divider between [above] and [below] by [delta].
  void _split(
    DockablePanelEntry above,
    DockablePanelEntry below,
    double delta,
  ) {
    final ToolbarSlot a = _slots[above.id]!;
    final ToolbarSlot b = _slots[below.id]!;
    final double first = a.placement.flex ?? a.size.height;
    final double second = b.placement.flex ?? b.size.height;
    final double least = math.min(0, above.minSize.height - first);
    final double most = math.max(0, second - below.minSize.height);
    final double moved = delta.clamp(least, most);
    setState(() {
      a.placement = a.placement.copyWith(flex: first + moved);
      b.placement = b.placement.copyWith(flex: second - moved);
    });
  }

  /// [placement] as [entry] can have it.
  DockableToolbarPlacement _allowed(
    DockableToolbarEntry entry,
    DockableToolbarPlacement placement,
  ) {
    if (!placement.isDocked) return placement;
    final bool sideOnly =
        entry is DockablePanelEntry &&
        orientationForEdge(placement.dockEdge!) ==
            DockableToolbarOrientation.horizontal;
    if (!entry.dockable || sideOnly) {
      return placement.copyWith(clearDock: true, dockLane: 0);
    }
    return placement.copyWith(
      orientation: orientationForEdge(placement.dockEdge!),
    );
  }

  void _handleController() {
    _animate();
    setState(_applyCommands);
  }

  void _applyCommands() {
    final Map<String, DockableToolbarPlacement> commands =
        widget.controller?.takePending() ??
        const <String, DockableToolbarPlacement>{};
    for (final DockableToolbarEntry entry in widget.toolbars) {
      final DockableToolbarPlacement? placement = commands[entry.id];
      if (placement == null) continue;
      if (_drag?.id == entry.id) _drag = null;
      _slots[entry.id]!
        ..placement = _allowed(entry, placement)
        ..anchor = null;
    }
  }

  // Layout can't call back into the host, so it is told after the frame.
  void _handleLayout(EdgeInsets insets) {
    _insets = insets;
    if (_reportScheduled) return;
    _reportScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) => _report());
  }

  void _report() {
    _reportScheduled = false;
    if (!mounted) return;
    for (final DockableToolbarEntry entry in widget.toolbars) {
      final ToolbarSlot? slot = _slots[entry.id];
      if (slot == null || _drag?.id == entry.id) continue;
      if (slot.placement != slot.reported) {
        slot.reported = slot.placement;
        entry.onPlacementChanged?.call(slot.placement);
      }
      _reportEdge(entry, slot);
    }
    if (_insets != _reportedInsets) {
      _reportedInsets = _insets;
      widget.onDockedInsetsChanged?.call(_insets);
    }
  }

  void _reportEdge(DockableToolbarEntry entry, ToolbarSlot slot) {
    // A tab is docked where the panel holding it is.
    final String? host = _hostOf(entry);
    if (host != null && host == _drag?.id) return;
    final DockableToolbarDockEdge? edge =
        _slots[host ?? entry.id]!.placement.dockEdge;
    final bool known = slot.edgeKnown;
    final DockableToolbarDockEdge? before = slot.reportedEdge;
    slot
      ..edgeKnown = true
      ..reportedEdge = edge;
    if (!known || edge == before) return;
    if (edge == null) {
      entry.onUndocked?.call();
    } else {
      entry.onDocked?.call(edge);
    }
  }

  /// The room along each edge the docks take, as of the last layout.
  final List<Rect> _strips = <Rect>[];

  // Not context.size, which refuses while a layout is pending.
  RenderBox get _box => context.findRenderObject()! as RenderBox;

  Offset _local(Offset global) => _box.globalToLocal(global);

  void _startDrag(String id, DragStartDetails details) {
    if (_drag != null) return;
    final ToolbarSlot slot = _slots[id]!;
    final Offset pointer = _local(details.globalPosition);
    final Offset at = slot.shown ?? slot.topLeft;
    // What is held follows the pointer, without lag.
    slot.from = null;
    setState(() {
      _drag = ToolbarDrag(
        id: id,
        grab: pointer - at,
        pointer: pointer,
        orientation: slot.placement.orientation,
      );
      slot.placement = slot.placement.copyWith(
        clearDock: true,
        dockLane: 0,
        offset: at,
      );
    });
  }

  void _updateDrag(DragUpdateDetails details, EdgeInsets padding) {
    final ToolbarDrag? drag = _drag;
    if (drag == null) return;
    final Offset pointer = _local(details.globalPosition);
    final DockableToolbarEntry entry = widget.toolbars.firstWhere(
      (DockableToolbarEntry entry) => entry.id == drag.id,
    );
    final Rect area = padding.deflateRect(Offset.zero & _box.size);
    final DockableToolbarThemeData theme = DockableToolbarTheme.of(context);
    final bool panel = entry is DockablePanelEntry;
    final String? tab = panel && widget.tabbedPanels
        ? _tabUnder(pointer, drag.id)
        : null;
    final DockableToolbarDockEdge? target = !entry.dockable || tab != null
        ? null
        : _dockUnder(pointer, panel: panel) ??
              dockEdgeAt(
                pointer,
                area,
                theme.dropTarget!.thickness!,
                edges: panel
                    ? const <DockableToolbarDockEdge>[
                        DockableToolbarDockEdge.left,
                        DockableToolbarDockEdge.right,
                      ]
                    : DockableToolbarDockEdge.values,
              );
    final int index = target == null ? 0 : _dropIndex(target, pointer, panel);
    if (target != drag.target || index != drag.index) {
      _animate();
    } else if (target == null) {
      _slots[drag.id]!.from = null;
    }
    setState(() {
      if (tab != null) _aimTab(drag, tab, pointer);
      drag
        ..tabTarget = tab
        ..pointer = pointer
        ..target = target
        ..index = index;
    });
  }

  List<String> _docked(DockableToolbarDockEdge edge, {required bool panel}) =>
      dockedIds(
        edge,
        ids: <String>[
          for (final DockableToolbarEntry entry in _shown) entry.id,
        ],
        slots: _slots,
        include: (String id) => widget.toolbars.any(
          (DockableToolbarEntry entry) =>
              entry.id == id && (entry is DockablePanelEntry) == panel,
        ),
        skip: _drag?.id,
      );

  /// The edge whose docked row or column the pointer is over. All of it takes a
  /// drop, however little of it is filled.
  DockableToolbarDockEdge? _dockUnder(Offset pointer, {required bool panel}) {
    // The top and bottom docks run over the ends of the side ones.
    for (final DockableToolbarDockEdge edge in const <DockableToolbarDockEdge>[
      DockableToolbarDockEdge.top,
      DockableToolbarDockEdge.bottom,
      DockableToolbarDockEdge.left,
      DockableToolbarDockEdge.right,
    ]) {
      Rect? covered;
      for (final String id in _docked(edge, panel: panel)) {
        final Rect rect = _slots[id]!.topLeft & _slots[id]!.size;
        covered = covered?.expandToInclude(rect) ?? rect;
      }
      if (covered == null) continue;
      final bool over =
          orientationForEdge(edge) == DockableToolbarOrientation.horizontal
          ? pointer.dy >= covered.top && pointer.dy <= covered.bottom
          : pointer.dx >= covered.left && pointer.dx <= covered.right;
      if (over) return edge;
    }
    return null;
  }

  /// How many of those docked to [edge] come before the pointer.
  int _dropIndex(DockableToolbarDockEdge edge, Offset pointer, bool panel) {
    int index = 0;
    for (final String id in _docked(edge, panel: panel)) {
      final Rect rect = _slots[id]!.topLeft & _slots[id]!.size;
      final bool before = panel
          ? rect.center.dy < pointer.dy
          : switch (edge) {
              // In an earlier lane, or earlier in this one.
              DockableToolbarDockEdge.top =>
                rect.bottom < pointer.dy ||
                    (rect.top <= pointer.dy && rect.center.dx < pointer.dx),
              DockableToolbarDockEdge.bottom =>
                rect.top > pointer.dy ||
                    (rect.bottom >= pointer.dy && rect.center.dx < pointer.dx),
              DockableToolbarDockEdge.left =>
                rect.right < pointer.dx ||
                    (rect.left <= pointer.dx && rect.center.dy < pointer.dy),
              DockableToolbarDockEdge.right =>
                rect.left > pointer.dx ||
                    (rect.right >= pointer.dx && rect.center.dy < pointer.dy),
            };
      if (before) index++;
    }
    return index;
  }

  void _endDrag() {
    final ToolbarDrag? drag = _drag;
    if (drag == null) return;
    final ToolbarSlot slot = _slots[drag.id]!;
    _animate();
    final String? tabTarget = drag.tabTarget;
    if (tabTarget != null) {
      setState(() {
        _drag = null;
        slot.anchor = null;
        _join(drag.id, tabTarget, drag.tabIndex);
      });
      return;
    }
    // Let go in the open, it stays put.
    if (drag.target == null) slot.from = null;
    setState(() {
      final DockableToolbarDockEdge? target = drag.target;
      if (target != null) {
        final bool panel = widget.toolbars.any(
          (DockableToolbarEntry entry) =>
              entry.id == drag.id && entry is DockablePanelEntry,
        );
        // Number the whole edge, so the order holds between runs.
        final List<String> order = _docked(target, panel: panel);
        order.insert(math.min(drag.index, order.length), drag.id);
        for (final (int index, String id) in order.indexed) {
          _slots[id]!.placement = _slots[id]!.placement.copyWith(
            dockIndex: index,
          );
        }
      }
      _drag = null;
      slot
        ..anchor = null
        ..placement = drag.target == null
            // From the pointer: a quick drag can end before a layout.
            ? slot.placement.copyWith(
                offset: drag.pointer - drag.grab,
                dockIndex: 0,
                dockLane: 0,
                orientation: drag.orientation,
              )
            : slot.placement.copyWith(
                dockEdge: drag.target,
                orientation: orientationForEdge(drag.target!),
              );
    });
  }

  void _raise(String id) {
    final ToolbarSlot slot = _slots[id]!;
    if (slot.depth == _topDepth && _topDepth > 0) return;
    setState(() => slot.depth = ++_topDepth);
  }

  void _toggleCollapsed(String id) {
    final ToolbarSlot slot = _slots[id]!;
    _animate();
    setState(() {
      slot
        ..anchor = null
        ..placement = slot.placement.copyWith(
          collapsed: !slot.placement.collapsed,
          offset: slot.topLeft,
        );
    });
  }

  // Takes the size on screen, so the first movement starts from what is seen.
  void _startResize(String id) {
    final ToolbarSlot slot = _slots[id]!;
    setState(() {
      slot
        ..anchor = null
        ..placement = slot.placement.copyWith(
          size: slot.size,
          offset: slot.topLeft,
        );
    });
  }

  /// A docked panel is resized by the inner edge of its column, which changes
  /// the width of every panel in it. A floating one is resized by its corner.
  void _resize(DockablePanelEntry panel, Offset delta) {
    final ToolbarSlot slot = _slots[panel.id]!;
    final DockableToolbarDockEdge? edge = slot.placement.dockEdge;
    final Size from = slot.placement.size ?? slot.size;
    setState(() {
      if (edge == null) {
        slot
          ..anchor = null
          ..placement = slot.placement.copyWith(
            size: Size(
              math.max(panel.minSize.width, from.width + delta.dx),
              math.max(panel.minSize.height, from.height + delta.dy),
            ),
          );
        return;
      }
      final double width = math.max(
        panel.minSize.width,
        from.width +
            (edge == DockableToolbarDockEdge.left ? delta.dx : -delta.dx),
      );
      for (final DockableToolbarEntry other in widget.toolbars) {
        final ToolbarSlot peer = _slots[other.id]!;
        if (other is! DockablePanelEntry || peer.placement.dockEdge != edge) {
          continue;
        }
        peer.placement = peer.placement.copyWith(
          size: Size(width, (peer.placement.size ?? other.initialSize).height),
        );
      }
    });
  }

  void _toggleOrientation(String id) {
    final ToolbarSlot slot = _slots[id]!;
    _animate();
    setState(() {
      slot
        ..anchor = null
        ..placement = slot.placement.copyWith(
          orientation:
              slot.placement.orientation ==
                  DockableToolbarOrientation.horizontal
              ? DockableToolbarOrientation.vertical
              : DockableToolbarOrientation.horizontal,
        );
    });
  }

  Widget _panelFrame(
    DockablePanelEntry host,
    ToolbarSlot slot, {
    required EdgeInsets padding,
    required bool docked,
    required bool dragging,
  }) {
    final List<DockablePanelEntry> tabs = <DockablePanelEntry>[
      host,
      if (widget.tabbedPanels) ..._members(host.id),
    ];
    final DockableToolbarDockEdge? edge = docked
        ? slot.placement.dockEdge
        : null;
    DockablePanelEntry? below;
    if (widget.resizablePanels &&
        edge != null &&
        !dragging &&
        !slot.placement.collapsed) {
      final List<String> column = _openColumn(edge);
      final int next = column.indexOf(host.id) + 1;
      if (next > 0 && next < column.length) below = _panelEntry(column[next]);
    }
    final DockablePanelEntry? under = below;
    return DockablePanelFrame(
      panel: host,
      tabs: tabs,
      active: tabs.firstWhere(
        (DockablePanelEntry tab) => tab.id == slot.placement.activeTab,
        orElse: () => host,
      ),
      tabKey: _tabKey,
      onSelectTab: (String id) => _selectTab(host.id, id),
      onTabPointerDown: (String id, PointerDownEvent event) {
        _pressedTab = id;
        _tabPan.addPointer(event);
      },
      dockEdge: edge,
      collapsed: slot.placement.collapsed,
      ignoreContentPointer: dragging,
      onPanStart: (DragStartDetails details) => _startDrag(host.id, details),
      onPanUpdate: (DragUpdateDetails details) => _updateDrag(details, padding),
      onPanEnd: _endDrag,
      onToggleCollapsed: () => _toggleCollapsed(host.id),
      onResizeStart: () => _startResize(host.id),
      onResize: (Offset delta) => _resize(host, delta),
      onSplitStart: under == null ? null : () => _startSplit(edge!),
      onSplit: under == null
          ? null
          : (double delta) => _split(host, under, delta),
    );
  }

  @override
  Widget build(BuildContext context) {
    final DockableToolbarThemeData theme = DockableToolbarTheme.of(context);
    final EdgeInsets padding =
        DockableToolbarTheme.maybeOf(context)?.surface?.canvasPadding ??
        widget.canvasPadding;
    _padding = padding;
    final ToolbarDrag? drag = _drag;
    final List<DockableToolbarEntry> shown = _shown.toList();
    final List<Widget> bars = <Widget>[];
    final List<(int, Widget)> floating = <(int, Widget)>[];
    Widget? dragged;

    for (final DockableToolbarEntry entry in shown) {
      final ToolbarSlot slot = _slots[entry.id]!;
      final bool dragging = drag?.id == entry.id;
      // A toolbar held over a dock already has its docked shape there.
      final bool docked = dragging
          ? drag!.target != null && entry is! DockablePanelEntry
          : slot.placement.isDocked;
      final DockableToolbarOrientation orientation =
          dragging && drag!.target != null
          ? orientationForEdge(drag.target!)
          : slot.placement.orientation;
      final Widget bar = LayoutId(
        key: ValueKey<String>('dockable_toolbar_positioned_${entry.id}'),
        id: toolbarLayoutId(entry.id),
        child: entry is DockablePanelEntry
            ? Listener(
                onPointerDown: (_) => _raise(entry.id),
                // Seen through over a drop, so what shows where shows.
                child: Opacity(
                  opacity:
                      dragging &&
                          (drag!.target != null || drag.tabTarget != null)
                      ? 0.6
                      : 1,
                  child: _panelFrame(
                    entry,
                    slot,
                    padding: padding,
                    docked: docked,
                    dragging: drag != null,
                  ),
                ),
              )
            : Opacity(
                // Held over a dock, its tint shows through.
                opacity: dragging && drag!.target != null ? 0.75 : 1,
                child: DockableFrame(
                  orientation: orientation,
                  isFloating: !docked,
                  handleKey: ValueKey<String>(
                    'dockable_toolbar_handle_${entry.id}',
                  ),
                  handleLabel: entry.dragHandleLabel,
                  handle: entry.dragHandleBuilder?.call(context, orientation),
                  floatingOrientationToggleKey: ValueKey<String>(
                    'dockable_toolbar_orientation_toggle_${entry.id}',
                  ),
                  showFloatingOrientationToggle:
                      entry.showOrientationToggle && !docked,
                  orientationToggleTooltip: entry.orientationToggleTooltip,
                  showTooltips: drag == null,
                  ignoreContentPointer: drag != null,
                  onFloatingToggleOrientation: () =>
                      _toggleOrientation(entry.id),
                  onPanStart: (DragStartDetails details) =>
                      _startDrag(entry.id, details),
                  onPanUpdate: (DragUpdateDetails details) =>
                      _updateDrag(details, padding),
                  onPanEnd: _endDrag,
                  child: entry.builder(context, orientation),
                ),
              ),
      );
      if (dragging) {
        dragged = bar;
      } else {
        // What floats is over everything docked, panels over toolbars.
        if (docked) {
          bars.add(bar);
        } else {
          floating.add((entry is DockablePanelEntry ? slot.depth : -1, bar));
        }
      }
    }
    floating.sort(((int, Widget) a, (int, Widget) b) => a.$1.compareTo(b.$1));

    final Widget targets = LayoutId(
      key: const ValueKey<String>('dockable_toolbar_drop_targets_layer'),
      id: targetsLayoutId,
      child: IgnorePointer(
        child: CustomPaint(
          painter: drag?.target == null && drag?.tabTarget == null
              ? null
              : DropTargetsPainter(
                  drag: drag!,
                  color:
                      theme.dropTarget!.color!.resolve(<WidgetState>{
                        WidgetState.dragged,
                        WidgetState.selected,
                      }) ??
                      const Color(0x00000000),
                  radius: theme.dropTarget!.radius!,
                ),
        ),
      ),
    );

    return CustomMultiChildLayout(
      delegate: ToolbarLayoutDelegate(
        ids: <String>[for (final DockableToolbarEntry entry in shown) entry.id],
        expanding: <String>{
          for (final DockableToolbarEntry entry in widget.toolbars)
            if (entry.expand) entry.id,
        },
        strips: _strips,
        panels: <String, Size>{
          for (final DockableToolbarEntry entry in shown)
            if (entry is DockablePanelEntry) entry.id: entry.initialSize,
        },
        needs: <String, double>{
          for (final DockableToolbarEntry entry in shown)
            if (entry is DockablePanelEntry)
              entry.id:
                  <DockablePanelEntry>[
                    entry,
                    if (widget.tabbedPanels) ..._members(entry.id),
                  ].fold(
                    0,
                    (double need, DockablePanelEntry tab) => math.max(
                      need,
                      tab.contentHeight == null
                          ? 0
                          : tab.contentHeight! + _headerHeight,
                    ),
                  ),
        },
        slots: _slots,
        drag: drag,
        padding: padding,
        dockPadding: theme.docked?.padding ?? padding,
        spacing: theme.docked?.spacing ?? 4,
        onLayout: _handleLayout,
        motion: _curved,
      ),
      children: <Widget>[
        if (widget.child != null)
          LayoutId(id: contentLayoutId, child: widget.child!),
        LayoutId(
          key: const ValueKey<String>('dockable_toolbar_dock_strips_layer'),
          id: stripsLayoutId,
          child: IgnorePointer(
            child: CustomPaint(
              painter: DockStripsPainter(
                strips: _strips,
                color:
                    theme.docked?.stripColor ??
                    theme.docked?.backgroundColor ??
                    theme.frame!.backgroundColor!,
              ),
            ),
          ),
        ),
        ...bars,
        for (final (int _, Widget over) in floating) over,
        if (drag?.tabTarget == null) targets,
        ?dragged,
        if (drag?.tabTarget != null) targets,
      ],
    );
  }
}
