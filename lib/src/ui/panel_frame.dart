import 'dart:math' as math;

import 'package:dockable_toolbar/src/layout/toolbar_layout.dart';
import 'package:dockable_toolbar/src/models/toolbar_entry.dart';
import 'package:dockable_toolbar/src/models/toolbar_placement.dart';
import 'package:dockable_toolbar/src/theme/dockable_toolbar_theme.dart';
import 'package:dockable_toolbar/src/ui/scrollable_viewport.dart';
import 'package:material_ui/material_ui.dart';

/// The title bar, body and resize grip of a panel.
class DockablePanelFrame extends StatelessWidget {
  const DockablePanelFrame({
    super.key,
    required this.panel,
    required this.tabs,
    required this.active,
    required this.onSelectTab,
    required this.onTabPointerDown,
    required this.onSplitStart,
    required this.onSplit,
    required this.dockEdge,
    required this.collapsed,
    required this.ignoreContentPointer,
    required this.onPanStart,
    required this.onPanUpdate,
    required this.onPanEnd,
    required this.onToggleCollapsed,
    required this.onResizeStart,
    required this.onResize,
  });

  /// The panel that has the place, which [tabs] starts with.
  final DockablePanelEntry panel;
  final List<DockablePanelEntry> tabs;

  /// The tab shown.
  final DockablePanelEntry active;
  final ValueChanged<String> onSelectTab;
  final void Function(String id, PointerDownEvent event) onTabPointerDown;

  /// Null when no open panel is docked below.
  final VoidCallback? onSplitStart;
  final ValueChanged<double>? onSplit;

  /// Null while floating.
  final DockableToolbarDockEdge? dockEdge;
  final bool collapsed;
  final bool ignoreContentPointer;
  final GestureDragStartCallback onPanStart;
  final GestureDragUpdateCallback onPanUpdate;
  final VoidCallback onPanEnd;
  final VoidCallback onToggleCollapsed;
  final VoidCallback onResizeStart;
  final ValueChanged<Offset> onResize;

  @override
  Widget build(BuildContext context) {
    final DockableToolbarThemeData theme = DockableToolbarTheme.of(context);
    final DockableToolbarFrameThemeData frame = theme.frame!;
    final bool floating = dockEdge == null;

    final Widget header = SizedBox(
      height: panelHeaderExtent,
      child: Row(
        children: <Widget>[
          Expanded(
            child: Semantics(
              label: panel.dragHandleLabel.isEmpty
                  ? null
                  : panel.dragHandleLabel,
              child: MouseRegion(
                cursor: SystemMouseCursors.move,
                child: GestureDetector(
                  key: ValueKey<String>('dockable_toolbar_handle_${panel.id}'),
                  behavior: HitTestBehavior.opaque,
                  onPanStart: onPanStart,
                  onPanUpdate: onPanUpdate,
                  onPanEnd: (_) => onPanEnd(),
                  child: tabs.length > 1
                      ? _tabStrip(context)
                      : Padding(
                          padding: const EdgeInsetsDirectional.only(start: 10),
                          child: Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: Text(
                              panel.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                          ),
                        ),
                ),
              ),
            ),
          ),
          IconButton(
            key: ValueKey<String>('dockable_panel_collapse_${panel.id}'),
            onPressed: onToggleCollapsed,
            tooltip: _tooltip(
              collapsed ? panel.expandLabel : panel.collapseLabel,
            ),
            iconSize: 16,
            visualDensity: VisualDensity.compact,
            icon: Icon(collapsed ? Icons.expand_more : Icons.expand_less),
          ),
          if (active.onClose != null)
            IconButton(
              key: ValueKey<String>('dockable_panel_close_${active.id}'),
              onPressed: active.onClose,
              tooltip: _tooltip(active.closeLabel),
              iconSize: 16,
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.close),
            ),
        ],
      ),
    );

    final Widget box = Material(
      color:
          (floating
              ? theme.floating?.backgroundColor
              : theme.docked?.backgroundColor) ??
          frame.backgroundColor,
      clipBehavior: Clip.antiAlias,
      animationDuration: MediaQuery.maybeDisableAnimationsOf(context) ?? false
          ? Duration.zero
          : theme.animationDuration!,
      shape: RoundedRectangleBorder(
        borderRadius:
            (floating
                ? theme.floating?.borderRadius
                : theme.docked?.borderRadius) ??
            frame.borderRadius!,
        side:
            (floating ? theme.floating?.border : theme.docked?.border) ??
            BorderSide.none,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          header,
          if (!collapsed)
            Expanded(
              child: IgnorePointer(
                ignoring: ignoreContentPointer,
                child: KeyedSubtree(
                  key: ValueKey<String>('dockable_panel_body_${active.id}'),
                  child: _body(context, theme),
                ),
              ),
            ),
        ],
      ),
    );

    if (collapsed && floating) return box;
    final bool left = dockEdge == DockableToolbarDockEdge.left;
    return Stack(
      fit: StackFit.passthrough,
      children: <Widget>[
        box,
        if (onSplit != null)
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 6,
            child: MouseRegion(
              cursor: SystemMouseCursors.resizeUpDown,
              child: GestureDetector(
                key: ValueKey<String>('dockable_panel_split_${panel.id}'),
                behavior: HitTestBehavior.opaque,
                onVerticalDragStart: (_) => onSplitStart!(),
                onVerticalDragUpdate: (DragUpdateDetails details) =>
                    onSplit!(details.delta.dy),
              ),
            ),
          ),
        Positioned(
          right: floating || left ? 0 : null,
          left: floating || left ? null : 0,
          top: floating ? null : 0,
          bottom: 0,
          width: floating ? 14 : 6,
          height: floating ? 14 : null,
          child: MouseRegion(
            cursor: floating
                ? SystemMouseCursors.resizeUpLeftDownRight
                : SystemMouseCursors.resizeLeftRight,
            child: GestureDetector(
              key: ValueKey<String>('dockable_panel_resize_${panel.id}'),
              behavior: HitTestBehavior.opaque,
              onPanStart: (_) => onResizeStart(),
              onPanUpdate: (DragUpdateDetails details) =>
                  onResize(details.delta),
            ),
          ),
        ),
      ],
    );
  }

  Widget _body(BuildContext context, DockableToolbarThemeData theme) {
    Widget content(BuildContext context) =>
        active.builder(context, DockableToolbarOrientation.vertical);
    final double? height = active.contentHeight;
    if (height == null) return Builder(builder: content);
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) =>
          ToolbarScrollableViewport(
            axis: Axis.vertical,
            indicatorColor: theme.surface!.scrollIndicatorColor!,
            child: SizedBox(
              height: math.max(height, constraints.maxHeight),
              child: Builder(builder: content),
            ),
          ),
    );
  }

  Widget _tabStrip(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          for (final DockablePanelEntry tab in tabs)
            Flexible(
              child: Listener(
                onPointerDown: (PointerDownEvent event) =>
                    onTabPointerDown(tab.id, event),
                child: Semantics(
                  button: true,
                  selected: tab.id == active.id,
                  child: MouseRegion(
                    cursor: SystemMouseCursors.click,
                    child: GestureDetector(
                      key: ValueKey<String>('dockable_panel_tab_${tab.id}'),
                      behavior: HitTestBehavior.opaque,
                      onTap: () => onSelectTab(tab.id),
                      child: Container(
                        height: panelHeaderExtent,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        decoration: BoxDecoration(
                          border: Border(
                            bottom: BorderSide(
                              width: 2,
                              color: tab.id == active.id
                                  ? theme.colorScheme.primary
                                  : Colors.transparent,
                            ),
                          ),
                        ),
                        child: Center(
                          widthFactor: 1,
                          child: Text(
                            tab.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: tab.id == active.id
                                ? theme.textTheme.titleSmall
                                : theme.textTheme.bodySmall,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  static String? _tooltip(String label) => label.isEmpty ? null : label;
}
