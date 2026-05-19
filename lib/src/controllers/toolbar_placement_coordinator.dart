import 'package:collection/collection.dart';
import 'package:dockable_toolbar/src/drag/toolbar_drag_session.dart';
import 'package:dockable_toolbar/src/models/toolbar_entry.dart';
import 'package:dockable_toolbar/src/models/toolbar_placement.dart';
import 'package:dockable_toolbar/src/models/toolbar_state.dart';
import 'package:dockable_toolbar/src/models/toolbar_state_store.dart';
import 'package:flutter/widgets.dart';

/// Internal coordinator for placement normalization and commit side effects.
class ToolbarPlacementCoordinator {
  ToolbarPlacementCoordinator({
    required ToolbarStateStore toolbarStore,
    required ToolbarDragSession dragSession,
    required List<DockableToolbarEntry> Function() entries,
  }) : _toolbarStore = toolbarStore,
       _dragSession = dragSession,
       _entries = entries;

  final ToolbarStateStore _toolbarStore;
  final ToolbarDragSession _dragSession;
  final List<DockableToolbarEntry> Function() _entries;

  EdgeInsets? _lastEmittedDockedInsets;

  List<String> normalizePlacementsInBounds({
    required Size bounds,
    required DockableToolbarPlacement Function({
      required String id,
      required DockableToolbarEntry entry,
      required DockableToolbarPlacement placement,
      required Size bounds,
    })
    normalizePlacement,
  }) {
    final List<String> changedIds = <String>[];
    for (final DockableToolbarEntry entry in _entries()) {
      final ToolbarState? state = _toolbarStore.stateFor(entry.id);
      if (state == null) {
        continue;
      }
      final DockableToolbarPlacement next = normalizePlacement(
        id: entry.id,
        entry: entry,
        placement: state.placement,
        bounds: bounds,
      );
      if (next != state.placement) {
        state.placement = next;
        changedIds.add(entry.id);
      }
    }

    return changedIds;
  }

  void commitPlacementUpdates({
    required Iterable<String> changedIds,
    bool sizeSyncNeeded = false,
    required void Function() scheduleSizeSync,
    required EdgeInsets canvasPadding,
    required ValueChanged<EdgeInsets>? onDockedInsetsChanged,
  }) {
    if (sizeSyncNeeded) {
      scheduleSizeSync();
    }

    bool emittedPlacement = false;
    for (final String id in changedIds) {
      final ToolbarState? state = _toolbarStore.stateFor(id);
      final DockableToolbarEntry? entry = _entries().firstWhereOrNull(
        (DockableToolbarEntry toolbarEntry) => toolbarEntry.id == id,
      );
      if (state == null || entry == null) {
        continue;
      }
      entry.onPlacementChanged?.call(state.placement);
      emittedPlacement = true;
    }

    if (emittedPlacement || sizeSyncNeeded) {
      emitDockedInsets(
        canvasPadding: canvasPadding,
        onDockedInsetsChanged: onDockedInsetsChanged,
      );
    }
  }

  void emitDockedInsets({
    required EdgeInsets canvasPadding,
    required ValueChanged<EdgeInsets>? onDockedInsetsChanged,
  }) {
    if (onDockedInsetsChanged == null) {
      return;
    }
    final EdgeInsets next = _computeDockedInsets(canvasPadding: canvasPadding);
    if (_lastEmittedDockedInsets == next) {
      return;
    }
    _lastEmittedDockedInsets = next;
    onDockedInsetsChanged(next);
  }

  EdgeInsets _computeDockedInsets({required EdgeInsets canvasPadding}) {
    double consumed(DockableToolbarDockEdge edge) {
      double total = 0;
      for (final DockableToolbarEntry entry in _entries()) {
        if (!entry.dockable) {
          continue;
        }
        final ToolbarState? state = _toolbarStore.stateFor(entry.id);
        if (state == null) {
          continue;
        }
        final bool isDocked =
            state.placement.dockEdge == edge &&
            !_dragSession.isDragging(entry.id);
        if (!isDocked) {
          continue;
        }
        final double dim = switch (edge) {
          DockableToolbarDockEdge.left ||
          DockableToolbarDockEdge.right => state.size.width,
          DockableToolbarDockEdge.top ||
          DockableToolbarDockEdge.bottom => state.size.height,
        };
        final double padding = switch (edge) {
          DockableToolbarDockEdge.left => canvasPadding.left,
          DockableToolbarDockEdge.right => canvasPadding.right,
          DockableToolbarDockEdge.top => canvasPadding.top,
          DockableToolbarDockEdge.bottom => canvasPadding.bottom,
        };
        total += dim + padding;
      }
      return total;
    }

    return EdgeInsets.fromLTRB(
      consumed(DockableToolbarDockEdge.left),
      consumed(DockableToolbarDockEdge.top),
      consumed(DockableToolbarDockEdge.right),
      consumed(DockableToolbarDockEdge.bottom),
    );
  }
}
