import 'package:dockable_toolbar/src/models/toolbar_entry.dart';
import 'package:dockable_toolbar/src/models/toolbar_placement.dart';
import 'package:dockable_toolbar/src/theme/dockable_toolbar_theme.dart';
import 'package:material_ui/material_ui.dart';

/// The title bar, body and resize grip of a panel.
class DockablePanelFrame extends StatelessWidget {
  const DockablePanelFrame({
    super.key,
    required this.panel,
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

  final DockablePanelEntry panel;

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
      height: 32,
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
                  child: Padding(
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
          if (panel.onClose != null)
            IconButton(
              key: ValueKey<String>('dockable_panel_close_${panel.id}'),
              onPressed: panel.onClose,
              tooltip: _tooltip(panel.closeLabel),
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
                child: panel.builder(
                  context,
                  DockableToolbarOrientation.vertical,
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

  static String? _tooltip(String label) => label.isEmpty ? null : label;
}
