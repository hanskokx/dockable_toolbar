import 'package:dockable_toolbar/dockable_toolbar.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const DockableToolbarPlacement _base = DockableToolbarPlacement(
  offset: Offset(1, 2),
  orientation: DockableToolbarOrientation.horizontal,
);

void main() {
  test('a saved placement reads back as it was', () {
    const DockableToolbarPlacement placement = DockableToolbarPlacement(
      offset: Offset(10, 20),
      orientation: DockableToolbarOrientation.vertical,
      dockEdge: DockableToolbarDockEdge.right,
      dockIndex: 2,
      size: Size(200, 300),
      collapsed: true,
      flex: 250,
      tabOf: 'host',
      tabIndex: 2,
      activeTab: 'other',
    );
    final DockableToolbarPlacement? read = DockableToolbarPlacement.fromJson(
      placement.toJson(),
    );

    expect(read, placement);
    expect(read.hashCode, placement.hashCode);
  });

  test('what is not a placement reads as null', () {
    for (final Object? json in <Object?>[
      null,
      'text',
      <String, Object?>{'x': 1, 'y': 2},
      <String, Object?>{'x': 1, 'y': 2, 'orientation': 'sideways'},
      <String, Object?>{'x': 'one', 'y': 2, 'orientation': 'vertical'},
    ]) {
      expect(DockableToolbarPlacement.fromJson(json), isNull, reason: '$json');
    }
  });

  test('placements differ by any one field', () {
    for (final DockableToolbarPlacement other in <DockableToolbarPlacement>[
      _base.copyWith(offset: Offset.zero),
      _base.copyWith(orientation: DockableToolbarOrientation.vertical),
      _base.copyWith(dockEdge: DockableToolbarDockEdge.top),
      _base.copyWith(dockLane: 1),
      _base.copyWith(dockIndex: 1),
      _base.copyWith(size: const Size(1, 1)),
      _base.copyWith(collapsed: true),
      _base.copyWith(flex: 1),
      _base.copyWith(tabOf: 'host'),
      _base.copyWith(tabIndex: 1),
      _base.copyWith(activeTab: 'other'),
    ]) {
      expect(other, isNot(_base));
    }
    expect(_base.copyWith(), _base);
  });
}
