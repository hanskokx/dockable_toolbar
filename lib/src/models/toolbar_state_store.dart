import 'package:dockable_toolbar/src/models/toolbar_entry.dart';
import 'package:dockable_toolbar/src/models/toolbar_placement.dart';
import 'package:dockable_toolbar/src/models/toolbar_state.dart';

/// Internal store for per-toolbar runtime state.
class ToolbarStateStore {
  final Map<String, ToolbarState> _states = <String, ToolbarState>{};
  final Map<String, DockableToolbarOrientation> _knownOrientations =
      <String, DockableToolbarOrientation>{};

  void seed(Iterable<DockableToolbarEntry> entries) {
    for (final DockableToolbarEntry entry in entries) {
      _states[entry.id] = ToolbarState(
        initialPlacement: entry.initialPlacement,
      );
    }
  }

  List<String> syncEntries({
    required List<DockableToolbarEntry> oldEntries,
    required List<DockableToolbarEntry> newEntries,
  }) {
    final Set<String> oldIds = oldEntries
        .map((DockableToolbarEntry entry) => entry.id)
        .toSet();
    final Set<String> newIds = newEntries
        .map((DockableToolbarEntry entry) => entry.id)
        .toSet();

    for (final DockableToolbarEntry entry in newEntries) {
      if (!oldIds.contains(entry.id)) {
        _states[entry.id] = ToolbarState(
          initialPlacement: entry.initialPlacement,
        );
      }
    }

    final List<String> removedIds = oldIds.difference(newIds).toList();
    for (final String id in removedIds) {
      _states.remove(id);
      _knownOrientations.remove(id);
    }

    return removedIds;
  }

  ToolbarState? stateFor(String id) => _states[id];

  bool updateKnownOrientation(
    String id,
    DockableToolbarOrientation orientation,
  ) {
    if (_knownOrientations[id] == orientation) {
      return false;
    }
    _knownOrientations[id] = orientation;
    return true;
  }
}
