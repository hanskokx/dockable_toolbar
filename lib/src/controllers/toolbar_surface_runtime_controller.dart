import 'package:flutter/widgets.dart';

import 'package:dockable_toolbar/src/models/toolbar_entry.dart';
import 'package:dockable_toolbar/src/models/toolbar_state.dart';

/// Internal runtime helper for post-frame scheduling and size synchronization.
class ToolbarSurfaceRuntimeController {
  ToolbarSurfaceRuntimeController({
    required bool Function() isMounted,
    required Size? Function() currentBounds,
    required List<DockableToolbarEntry> Function() entries,
    required ToolbarState? Function(String id) stateFor,
    required void Function(VoidCallback fn) setState,
    required List<String> Function(Size bounds) normalizeInBounds,
    required void Function(Iterable<String> changedIds) commitPlacementUpdates,
    required VoidCallback emitDockedInsets,
  }) : _isMounted = isMounted,
       _currentBounds = currentBounds,
       _entries = entries,
       _stateFor = stateFor,
       _setState = setState,
       _normalizeInBounds = normalizeInBounds,
       _commitPlacementUpdates = commitPlacementUpdates,
       _emitDockedInsets = emitDockedInsets;

  final bool Function() _isMounted;
  final Size? Function() _currentBounds;
  final List<DockableToolbarEntry> Function() _entries;
  final ToolbarState? Function(String id) _stateFor;
  final void Function(VoidCallback fn) _setState;
  final List<String> Function(Size bounds) _normalizeInBounds;
  final void Function(Iterable<String> changedIds) _commitPlacementUpdates;
  final VoidCallback _emitDockedInsets;

  bool _sizeSyncScheduled = false;
  bool _normalizeScheduled = false;

  void scheduleNormalization() {
    if (!_isMounted() || _normalizeScheduled) {
      return;
    }
    _normalizeScheduled = true;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _normalizeScheduled = false;
      if (!_isMounted()) {
        return;
      }

      final Size? bounds = _currentBounds();
      if (bounds == null) {
        return;
      }

      final List<String> changedIds = _normalizeInBounds(bounds);
      if (changedIds.isEmpty) {
        return;
      }

      _setState(() {});
      _commitPlacementUpdates(changedIds);
    });
  }

  void scheduleSizeSync() {
    if (!_isMounted() || _sizeSyncScheduled) {
      return;
    }

    _sizeSyncScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _sizeSyncScheduled = false;
      if (!_isMounted()) {
        return;
      }

      bool changed = false;
      for (final DockableToolbarEntry entry in _entries()) {
        final ToolbarState? state = _stateFor(entry.id);
        if (state == null) {
          continue;
        }
        try {
          final BuildContext? context = state.key.currentContext;
          if (context is Element && context.mounted) {
            final RenderBox? box = context.findRenderObject() as RenderBox?;
            if (box != null && box.attached && box.size != state.size) {
              state.size = box.size;
              changed = true;
            }
          }
        } catch (_) {
          // The keyed element can be inactive during transient rebuilds.
        }
      }

      if (changed && _isMounted()) {
        _setState(() {});
        scheduleNormalization();
      }

      _emitDockedInsets();
    });
  }
}
