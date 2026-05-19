import 'package:flutter/widgets.dart';

import 'package:dockable_toolbar/src/controllers/toolbar_controller.dart';

/// Internal lifecycle helper for controller binding and apply scheduling.
class ToolbarControllerLifecycle {
  ToolbarControllerLifecycle({
    required bool Function() isMounted,
    required bool Function() hasPendingCommands,
    required void Function(Size bounds) applyWithBounds,
    required void Function() onBoundsChanged,
  }) : _isMounted = isMounted,
       _hasPendingCommands = hasPendingCommands,
       _applyWithBounds = applyWithBounds,
       _onBoundsChanged = onBoundsChanged;

  final bool Function() _isMounted;
  final bool Function() _hasPendingCommands;
  final void Function(Size bounds) _applyWithBounds;
  final void Function() _onBoundsChanged;

  bool _applyScheduled = false;
  Size? _lastLayoutBounds;

  Size? get lastLayoutBounds => _lastLayoutBounds;

  void attach(DockableToolbarController? controller) {
    controller?.addListener(_handleControllerChanged);
  }

  void detach(DockableToolbarController? controller) {
    controller?.removeListener(_handleControllerChanged);
  }

  void replaceController({
    required DockableToolbarController? oldController,
    required DockableToolbarController? newController,
  }) {
    if (oldController == newController) {
      return;
    }
    detach(oldController);
    attach(newController);
  }

  void handleLayoutBoundsChanged(Size bounds) {
    if (_lastLayoutBounds == bounds) {
      return;
    }
    _lastLayoutBounds = bounds;
    _onBoundsChanged();
  }

  void scheduleApply() {
    if (!_isMounted() || _applyScheduled) {
      return;
    }
    _applyScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _applyScheduled = false;
      if (!_isMounted()) {
        return;
      }

      final Size? bounds = _lastLayoutBounds;
      if (bounds == null) {
        if (_hasPendingCommands()) {
          scheduleApply();
        }
        return;
      }

      _applyWithBounds(bounds);
    });
  }

  void _handleControllerChanged() {
    final Size? bounds = _lastLayoutBounds;
    if (bounds != null) {
      _applyWithBounds(bounds);
      return;
    }
    scheduleApply();
  }
}
