import 'package:collection/collection.dart';
import 'package:dockable_toolbar/src/drag/toolbar_drag_session.dart';
import 'package:dockable_toolbar/src/layout/toolbar_geometry.dart';
import 'package:dockable_toolbar/src/models/toolbar_entry.dart';
import 'package:dockable_toolbar/src/models/toolbar_placement.dart';
import 'package:dockable_toolbar/src/models/toolbar_state.dart';
import 'package:dockable_toolbar/src/models/toolbar_state_store.dart';
import 'package:flutter/widgets.dart';

class ToolbarCommandApplyResult {
  const ToolbarCommandApplyResult({
    required this.changedIds,
    required this.sizeSyncNeeded,
  });

  final List<String> changedIds;
  final bool sizeSyncNeeded;

  static const ToolbarCommandApplyResult empty = ToolbarCommandApplyResult(
    changedIds: <String>[],
    sizeSyncNeeded: false,
  );
}

/// Internal controller that applies queued external placement commands.
class ToolbarCommandController {
  ToolbarCommandController({
    required ToolbarStateStore toolbarStore,
    required ToolbarDragSession dragSession,
    required List<DockableToolbarEntry> Function() entries,
  }) : _toolbarStore = toolbarStore,
       _dragSession = dragSession,
       _entries = entries;

  final ToolbarStateStore _toolbarStore;
  final ToolbarDragSession _dragSession;
  final List<DockableToolbarEntry> Function() _entries;

  ToolbarCommandApplyResult applyRequestedPlacements({
    required Map<String, DockableToolbarPlacement> requestedPlacements,
    required Size bounds,
    required EdgeInsets canvasPadding,
    required DockableToolbarPlacement Function({
      required String id,
      required DockableToolbarEntry entry,
      required DockableToolbarPlacement placement,
      required Size bounds,
    })
    normalizePlacement,
  }) {
    if (requestedPlacements.isEmpty) {
      return ToolbarCommandApplyResult.empty;
    }

    final List<String> changedIds = <String>[];
    bool sizeSyncNeeded = false;

    if (_dragSession.isActive) {
      _dragSession.clear();
    }

    for (final MapEntry<String, DockableToolbarPlacement> request
        in requestedPlacements.entries) {
      final ToolbarState? state = _toolbarStore.stateFor(request.key);
      final DockableToolbarEntry? entry = _entries().firstWhereOrNull(
        (DockableToolbarEntry toolbarEntry) => toolbarEntry.id == request.key,
      );
      if (state == null || entry == null) {
        continue;
      }

      final DockableToolbarPlacement previous = state.placement;
      if (request.value.isDocked) {
        state.floatingAnchor = null;
      } else {
        state.floatingAnchor = DockableToolbarGeometry.anchorFromOffset(
          offset: request.value.offset,
          panelSize: state.size,
          bounds: bounds,
          padding: canvasPadding,
        );
      }

      final DockableToolbarPlacement normalized = normalizePlacement(
        id: request.key,
        entry: entry,
        placement: request.value,
        bounds: bounds,
      );
      if (normalized == previous) {
        continue;
      }

      state.placement = normalized;
      if (normalized.isDocked) {
        state.floatingAnchor = null;
      }
      changedIds.add(request.key);
      if (normalized.orientation != previous.orientation ||
          normalized.isDocked != previous.isDocked) {
        sizeSyncNeeded = true;
      }
    }

    return ToolbarCommandApplyResult(
      changedIds: changedIds,
      sizeSyncNeeded: sizeSyncNeeded,
    );
  }
}
