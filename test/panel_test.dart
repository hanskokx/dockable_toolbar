import 'package:dockable_toolbar/dockable_toolbar.dart';
import 'package:dockable_toolbar/src/surface/drop_targets_painter.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

DockablePanelEntry _panel(
  String id, {
  Offset offset = const Offset(100, 100),
  DockableToolbarDockEdge? edge,
  VoidCallback? onClose,
  ValueChanged<DockableToolbarPlacement>? onPlacementChanged,
}) => DockablePanelEntry(
  id: id,
  title: id,
  onClose: onClose,
  onPlacementChanged: onPlacementChanged,
  initialPlacement: DockableToolbarPlacement(
    offset: offset,
    orientation: DockableToolbarOrientation.vertical,
    dockEdge: edge,
  ),
  builder: (_, _) => ColoredBox(
    key: ValueKey<String>('body_$id'),
    color: Colors.teal,
    child: const SizedBox.expand(),
  ),
);

Future<void> _pump(
  WidgetTester tester,
  List<DockableToolbarEntry> entries,
) async {
  tester.view.physicalSize = const Size(800, 600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: DockableToolbarSurface(
          toolbars: entries,
          child: const SizedBox.expand(key: ValueKey<String>('canvas')),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Finder _key(String key) => find.byKey(ValueKey<String>(key));

Rect _rect(WidgetTester tester, String id) =>
    tester.getRect(_key('dockable_toolbar_positioned_$id'));

Future<void> _drag(WidgetTester tester, Finder from, Offset to) async {
  final TestGesture gesture = await tester.startGesture(tester.getCenter(from));
  await gesture.moveBy(const Offset(30, 30));
  await tester.pump();
  await gesture.moveTo(to);
  await tester.pump();
  await gesture.up();
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('docked panels share the height and the child makes room', (
    WidgetTester tester,
  ) async {
    await _pump(tester, <DockableToolbarEntry>[
      _panel('a', edge: DockableToolbarDockEdge.right),
      _panel('b', edge: DockableToolbarDockEdge.right),
    ]);

    expect(_rect(tester, 'a').height, _rect(tester, 'b').height);
    expect(_rect(tester, 'b').top, greaterThan(_rect(tester, 'a').bottom));
    expect(_rect(tester, 'b').bottom, 592);
    expect(tester.getRect(_key('canvas')).right, _rect(tester, 'a').left);
  });

  testWidgets('a collapsed panel gives its room to the others', (
    WidgetTester tester,
  ) async {
    await _pump(tester, <DockableToolbarEntry>[
      _panel('a', edge: DockableToolbarDockEdge.right),
      _panel('b', edge: DockableToolbarDockEdge.right),
    ]);

    await tester.tap(_key('dockable_panel_collapse_a'));
    await tester.pumpAndSettle();

    expect(_key('body_a'), findsNothing);
    expect(_rect(tester, 'a').height, lessThan(50));
    expect(_rect(tester, 'b').height, greaterThan(500));
  });

  testWidgets('resizing a docked column widens every panel in it', (
    WidgetTester tester,
  ) async {
    await _pump(tester, <DockableToolbarEntry>[
      _panel('a', edge: DockableToolbarDockEdge.right),
      _panel('b', edge: DockableToolbarDockEdge.right),
    ]);
    final double before = _rect(tester, 'a').width;

    await tester.drag(_key('dockable_panel_resize_a'), const Offset(-80, 0));
    await tester.pumpAndSettle();

    expect(_rect(tester, 'a').width, greaterThan(before));
    expect(_rect(tester, 'b').width, _rect(tester, 'a').width);
  });

  testWidgets('a floating panel resizes by its corner, down to its minimum', (
    WidgetTester tester,
  ) async {
    DockableToolbarPlacement? last;
    await _pump(tester, <DockableToolbarEntry>[
      _panel('a', onPlacementChanged: (DockableToolbarPlacement p) => last = p),
    ]);

    await tester.drag(
      _key('dockable_panel_resize_a'),
      const Offset(-500, -500),
    );
    await tester.pumpAndSettle();

    expect(_rect(tester, 'a').size, const Size(180, 120));
    expect(_rect(tester, 'a').topLeft, const Offset(100, 100));
    expect(last!.size, const Size(180, 120));
  });

  testWidgets('panels dock to the sides only', (WidgetTester tester) async {
    DockableToolbarPlacement? last;
    await _pump(tester, <DockableToolbarEntry>[
      _panel('a', onPlacementChanged: (DockableToolbarPlacement p) => last = p),
    ]);

    await _drag(
      tester,
      _key('dockable_toolbar_handle_a'),
      const Offset(400, 5),
    );
    expect(last!.isDocked, isFalse);

    await _drag(
      tester,
      _key('dockable_toolbar_handle_a'),
      const Offset(795, 300),
    );
    expect(last!.dockEdge, DockableToolbarDockEdge.right);
  });

  testWidgets('a panel dropped between two lands where the line shows', (
    WidgetTester tester,
  ) async {
    final Map<String, DockableToolbarPlacement> saved =
        <String, DockableToolbarPlacement>{};
    await _pump(tester, <DockableToolbarEntry>[
      _panel('a', edge: DockableToolbarDockEdge.right),
      _panel('b', edge: DockableToolbarDockEdge.right),
      _panel('c', onPlacementChanged: (p) => saved['c'] = p),
    ]);
    final Rect a = _rect(tester, 'a');
    final Rect b = _rect(tester, 'b');

    final TestGesture gesture = await tester.startGesture(
      tester.getCenter(_key('dockable_toolbar_handle_c')),
    );
    await gesture.moveBy(const Offset(30, 30));
    await tester.pump();
    // The inner half of the column, well away from the edge of the surface.
    await gesture.moveTo(Offset(a.left + 20, a.bottom - 20));
    await tester.pump();

    final DropTargetsPainter painter =
        tester
                .widget<CustomPaint>(
                  find.descendant(
                    of: _key('dockable_toolbar_drop_targets_layer'),
                    matching: find.byType(CustomPaint),
                  ),
                )
                .painter!
            as DropTargetsPainter;
    expect(painter.drag.highlight!.width, a.width);
    expect(painter.drag.highlight!.right, a.right);
    expect(painter.drag.insertion!.width, a.width);
    expect(painter.drag.insertion!.center.dy, (a.bottom + b.top) / 2);

    await gesture.up();
    await tester.pumpAndSettle();

    expect(_rect(tester, 'c').top, greaterThan(_rect(tester, 'a').bottom));
    expect(_rect(tester, 'c').bottom, lessThan(_rect(tester, 'b').top));
    expect(saved['c']!.dockIndex, 1);
    expect(DockableToolbarPlacement.fromJson(saved['c']!.toJson()), saved['c']);
  });

  testWidgets('close asks the host, and the clicked panel comes to the front', (
    WidgetTester tester,
  ) async {
    int closed = 0;
    await _pump(tester, <DockableToolbarEntry>[
      _panel('a', onClose: () => closed++),
      _panel('b', offset: const Offset(200, 150)),
    ]);

    // b covers the middle of a until a is clicked.
    expect(_key('body_a').hitTestable(), findsNothing);
    await tester.tapAt(const Offset(120, 300));
    await tester.pump();
    expect(_key('body_a').hitTestable(), findsOneWidget);

    await _pump(tester, <DockableToolbarEntry>[
      _panel('a', onClose: () => closed++),
    ]);
    await tester.tap(_key('dockable_panel_close_a'));
    expect(closed, 1);
  });

  test('size and collapsed survive JSON', () {
    const DockableToolbarPlacement placement = DockableToolbarPlacement(
      offset: Offset(1, 2),
      orientation: DockableToolbarOrientation.vertical,
      size: Size(300, 200),
      collapsed: true,
    );

    expect(DockableToolbarPlacement.fromJson(placement.toJson()), placement);
  });
}
