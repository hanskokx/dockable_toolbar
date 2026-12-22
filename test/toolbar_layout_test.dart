import 'package:dockable_toolbar/dockable_toolbar.dart';
import 'package:dockable_toolbar/src/surface/drop_targets_painter.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

DockableToolbarEntry _entry(
  String id, {
  DockableToolbarDockEdge? edge,
  Offset offset = const Offset(100, 100),
  double length = 200,
  bool expand = false,
  Widget Function(BuildContext, DockableToolbarOrientation)? dragHandle,
  ValueChanged<DockableToolbarPlacement>? onPlacementChanged,
}) {
  return DockableToolbarEntry(
    id: id,
    dragHandleLabel: 'Move $id',
    expand: expand,
    dragHandleBuilder: dragHandle,
    onPlacementChanged: onPlacementChanged,
    initialPlacement: DockableToolbarPlacement(
      offset: offset,
      orientation: DockableToolbarOrientation.horizontal,
      dockEdge: edge,
    ),
    builder: (BuildContext context, DockableToolbarOrientation orientation) {
      final bool horizontal =
          orientation == DockableToolbarOrientation.horizontal;
      return SizedBox(
        key: ValueKey<String>('content_$id'),
        width: horizontal ? length : 40,
        height: horizontal ? 40 : length,
      );
    },
  );
}

Future<void> _pump(
  WidgetTester tester,
  List<DockableToolbarEntry> toolbars, {
  DockableToolbarController? controller,
  Widget? child,
  ThemeData? theme,
}) async {
  tester.view.physicalSize = const Size(800, 600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: theme,
      home: Scaffold(
        body: DockableToolbarSurface(
          toolbars: toolbars,
          controller: controller,
          child: child,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// The frame of the toolbar [id].
Rect _bar(WidgetTester tester, String id) => tester.getRect(
  find.byKey(ValueKey<String>('dockable_toolbar_positioned_$id')),
);

Finder _grip(String id) =>
    find.byKey(ValueKey<String>('dockable_toolbar_handle_$id'));

void main() {
  for (final DockableToolbarDockEdge edge in DockableToolbarDockEdge.values) {
    testWidgets('a drop on the ${edge.name} edge lands before or after what is '
        'there', (WidgetTester tester) async {
      final bool horizontal =
          edge == DockableToolbarDockEdge.top ||
          edge == DockableToolbarDockEdge.bottom;
      for (final bool before in <bool>[true, false]) {
        DockableToolbarPlacement? last;
        await tester.pumpWidget(const SizedBox());
        await _pump(tester, <DockableToolbarEntry>[
          _entry('a', edge: edge, length: 150),
          _entry(
            'b',
            offset: const Offset(300, 250),
            length: 150,
            onPlacementChanged: (DockableToolbarPlacement p) => last = p,
          ),
        ]);
        final Rect a = _bar(tester, 'a');
        final Offset end = horizontal
            ? Offset(before ? a.left + 2 : a.right + 100, a.center.dy)
            : Offset(a.center.dx, before ? a.top + 2 : a.bottom + 100);

        final TestGesture gesture = await tester.startGesture(
          tester.getCenter(_grip('b')),
        );
        await gesture.moveTo(const Offset(400, 300));
        await tester.pump();
        await gesture.moveTo(end);
        await tester.pumpAndSettle();
        await gesture.up();
        await tester.pumpAndSettle();

        expect(last!.dockEdge, edge);
        final double first = horizontal
            ? _bar(tester, 'a').left
            : _bar(tester, 'a').top;
        final double second = horizontal
            ? _bar(tester, 'b').left
            : _bar(tester, 'b').top;
        expect(second < first, before, reason: 'before: $before');
      }
    });
  }

  testWidgets('the turn button turns a floating toolbar, and back', (
    WidgetTester tester,
  ) async {
    await _pump(tester, <DockableToolbarEntry>[_entry('a')]);
    final Finder button = find.byKey(
      const ValueKey<String>('dockable_toolbar_orientation_toggle_a'),
    );

    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(_bar(tester, 'a').height, greaterThan(_bar(tester, 'a').width));

    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(_bar(tester, 'a').width, greaterThan(_bar(tester, 'a').height));
  });

  testWidgets('a controller given later moves the toolbar, and the one before '
      'it no longer does', (WidgetTester tester) async {
    final DockableToolbarController first = DockableToolbarController();
    final DockableToolbarController second = DockableToolbarController();
    final List<DockableToolbarEntry> toolbars = <DockableToolbarEntry>[
      _entry('a'),
    ];
    await _pump(tester, toolbars, controller: first);
    await _pump(tester, toolbars, controller: second);
    final Rect before = _bar(tester, 'a');
    const DockableToolbarPlacement moved = DockableToolbarPlacement(
      offset: Offset(300, 300),
      orientation: DockableToolbarOrientation.horizontal,
    );

    first.setPlacement(id: 'a', placement: moved);
    await tester.pumpAndSettle();
    expect(_bar(tester, 'a'), before);

    second.setPlacement(id: 'a', placement: moved);
    await tester.pumpAndSettle();
    expect(_bar(tester, 'a').topLeft, const Offset(300, 300));
  });

  testWidgets('a floating toolbar is over what is docked', (
    WidgetTester tester,
  ) async {
    await _pump(tester, <DockableToolbarEntry>[
      _entry('a', offset: const Offset(600, 200)),
      DockablePanelEntry(
        id: 'p',
        title: 'Panel',
        initialPlacement: const DockableToolbarPlacement(
          offset: Offset.zero,
          orientation: DockableToolbarOrientation.vertical,
          dockEdge: DockableToolbarDockEdge.right,
        ),
        builder: (_, _) => const SizedBox.expand(),
      ),
    ]);

    expect(_grip('a').hitTestable(), findsOneWidget);
  });

  testWidgets('an expanding toolbar fills what its row has left', (
    WidgetTester tester,
  ) async {
    await _pump(tester, <DockableToolbarEntry>[
      _entry('a', edge: DockableToolbarDockEdge.top, expand: true),
      _entry('b', edge: DockableToolbarDockEdge.top),
    ]);
    final double width = tester
        .getSize(find.byType(DockableToolbarSurface))
        .width;
    final double margin = _bar(tester, 'a').left;

    expect(_bar(tester, 'b').right, moreOrLessEquals(width - margin));
    expect(_bar(tester, 'a').width, greaterThan(_bar(tester, 'b').width));
    expect(_bar(tester, 'a').top, _bar(tester, 'b').top);
  });

  testWidgets('expanding toolbars share a row, and fill a side', (
    WidgetTester tester,
  ) async {
    await _pump(tester, <DockableToolbarEntry>[
      _entry('a', edge: DockableToolbarDockEdge.top, expand: true),
      _entry('b', edge: DockableToolbarDockEdge.top, expand: true),
      _entry('c', edge: DockableToolbarDockEdge.left, expand: true),
    ]);

    expect(_bar(tester, 'a').width, moreOrLessEquals(_bar(tester, 'b').width));
    expect(
      _bar(tester, 'c').bottom,
      moreOrLessEquals(600 - _bar(tester, 'a').left),
    );
  });

  testWidgets('a docked edge is filled from end to end', (
    WidgetTester tester,
  ) async {
    await _pump(tester, <DockableToolbarEntry>[
      _entry('a', edge: DockableToolbarDockEdge.top),
    ]);
    expect(
      find.byKey(const ValueKey<String>('dockable_toolbar_dock_strips_layer')),
      paints..rect(rect: Rect.fromLTWH(0, 0, 800, _bar(tester, 'a').bottom)),
    );
  });

  testWidgets('a custom drag handle is built for the orientation', (
    WidgetTester tester,
  ) async {
    Widget handle(BuildContext context, DockableToolbarOrientation facing) =>
        SizedBox(
          key: ValueKey<DockableToolbarOrientation>(facing),
          width: 6,
          height: 14,
        );
    Finder built(DockableToolbarOrientation facing) =>
        find.byKey(ValueKey<DockableToolbarOrientation>(facing));

    await _pump(tester, <DockableToolbarEntry>[
      _entry('a', edge: DockableToolbarDockEdge.top, dragHandle: handle),
    ]);
    expect(
      tester.getSize(built(DockableToolbarOrientation.horizontal)),
      const Size(6, 14),
    );

    await _pump(tester, <DockableToolbarEntry>[
      _entry('b', edge: DockableToolbarDockEdge.left, dragHandle: handle),
    ]);
    expect(built(DockableToolbarOrientation.vertical), findsOneWidget);
    expect(built(DockableToolbarOrientation.horizontal), findsNothing);
  });

  testWidgets('toolbars on one edge sit beside each other', (
    WidgetTester tester,
  ) async {
    await _pump(tester, <DockableToolbarEntry>[
      _entry('a', edge: DockableToolbarDockEdge.top),
      _entry('b', edge: DockableToolbarDockEdge.top),
    ]);

    expect(_bar(tester, 'a').top, _bar(tester, 'b').top);
    expect(_bar(tester, 'b').left, greaterThan(_bar(tester, 'a').right));
  });

  testWidgets('a full edge starts a second lane', (WidgetTester tester) async {
    final List<DockableToolbarPlacement> placements =
        <DockableToolbarPlacement>[];
    await _pump(tester, <DockableToolbarEntry>[
      _entry('a', edge: DockableToolbarDockEdge.top, length: 500),
      _entry(
        'b',
        edge: DockableToolbarDockEdge.top,
        length: 500,
        onPlacementChanged: placements.add,
      ),
    ]);

    expect(_bar(tester, 'b').left, _bar(tester, 'a').left);
    expect(_bar(tester, 'b').top, greaterThan(_bar(tester, 'a').bottom));
    expect(placements.last.dockLane, 1);
  });

  testWidgets('side docks fit between the top and bottom ones', (
    WidgetTester tester,
  ) async {
    await _pump(tester, <DockableToolbarEntry>[
      _entry('left', edge: DockableToolbarDockEdge.left),
      _entry('top', edge: DockableToolbarDockEdge.top),
      _entry('bottom', edge: DockableToolbarDockEdge.bottom),
    ]);

    expect(_bar(tester, 'left').overlaps(_bar(tester, 'top')), isFalse);
    expect(_bar(tester, 'left').overlaps(_bar(tester, 'bottom')), isFalse);
  });

  testWidgets('the child gets the room the docks leave', (
    WidgetTester tester,
  ) async {
    await _pump(tester, <DockableToolbarEntry>[
      _entry('top', edge: DockableToolbarDockEdge.top),
      _entry('left', edge: DockableToolbarDockEdge.left),
    ], child: const SizedBox.expand(key: ValueKey<String>('canvas')));

    final Rect canvas = tester.getRect(
      find.byKey(const ValueKey<String>('canvas')),
    );
    expect(canvas.top, _bar(tester, 'top').bottom);
    expect(canvas.left, _bar(tester, 'left').right);
    expect(canvas.bottomRight, const Offset(800, 600));
  });

  testWidgets('a toolbar longer than the surface fits it and scrolls', (
    WidgetTester tester,
  ) async {
    await _pump(tester, <DockableToolbarEntry>[_entry('a', length: 2000)]);

    expect(_bar(tester, 'a').width, lessThanOrEqualTo(800 - 16));
    expect(tester.takeException(), isNull);
  });

  testWidgets('dragging to an edge docks, and dragging away floats', (
    WidgetTester tester,
  ) async {
    DockableToolbarPlacement? last;
    await _pump(tester, <DockableToolbarEntry>[
      _entry('a', onPlacementChanged: (DockableToolbarPlacement p) => last = p),
    ]);

    TestGesture gesture = await tester.startGesture(
      tester.getCenter(_grip('a')),
    );
    await gesture.moveTo(const Offset(400, 300));
    await tester.pump();
    await gesture.moveTo(const Offset(10, 300));
    await tester.pump();
    await gesture.up();
    await tester.pumpAndSettle();

    expect(last!.dockEdge, DockableToolbarDockEdge.left);
    expect(last!.orientation, DockableToolbarOrientation.vertical);

    gesture = await tester.startGesture(tester.getCenter(_grip('a')));
    await gesture.moveTo(const Offset(200, 300));
    await tester.pump();
    await gesture.moveTo(const Offset(400, 300));
    await tester.pump();
    await gesture.up();
    await tester.pumpAndSettle();

    expect(last!.isDocked, isFalse);
  });

  testWidgets(
    'over a dock the toolbar takes its place and the rest make room',
    (WidgetTester tester) async {
      await _pump(tester, <DockableToolbarEntry>[
        _entry('a', edge: DockableToolbarDockEdge.top),
        _entry('b'),
      ]);
      final double floatingWidth = _bar(tester, 'b').width;

      final TestGesture gesture = await tester.startGesture(
        tester.getCenter(_grip('b')),
      );
      await gesture.moveTo(const Offset(400, 300));
      await tester.pump();
      await gesture.moveTo(Offset(20, _bar(tester, 'a').center.dy));
      await tester.pumpAndSettle();

      final DropTargetsPainter painter =
          tester
                  .widget<CustomPaint>(
                    find.descendant(
                      of: find.byKey(
                        const ValueKey<String>(
                          'dockable_toolbar_drop_targets_layer',
                        ),
                      ),
                      matching: find.byType(CustomPaint),
                    ),
                  )
                  .painter!
              as DropTargetsPainter;
      final Rect held = _bar(tester, 'b');
      expect(painter.drag.highlight, held);
      // Without the turn button it has while floating.
      expect(held.width, lessThan(floatingWidth));
      expect(held.overlaps(_bar(tester, 'a')), isFalse);

      await gesture.up();
      await tester.pumpAndSettle();

      expect(_bar(tester, 'b'), held);
      expect(_bar(tester, 'b').right, lessThan(_bar(tester, 'a').left));
    },
  );

  testWidgets('a moved toolbar glides there, unless motion is turned off', (
    WidgetTester tester,
  ) async {
    for (final bool reduced in <bool>[false, true]) {
      final DockableToolbarController controller = DockableToolbarController();
      addTearDown(controller.dispose);
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          FakeAccessibilityFeatures(disableAnimations: reduced);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await _pump(tester, <DockableToolbarEntry>[
        _entry('a$reduced'),
      ], controller: controller);

      controller.setPlacement(
        id: 'a$reduced',
        placement: const DockableToolbarPlacement(
          offset: Offset(400, 100),
          orientation: DockableToolbarOrientation.horizontal,
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));

      expect(
        _bar(tester, 'a$reduced').left,
        reduced ? 400 : inExclusiveRange(100, 400),
      );
      await tester.pumpAndSettle();
      expect(_bar(tester, 'a$reduced').left, 400);
    }
  });

  testWidgets('a drag docks only close to an edge', (
    WidgetTester tester,
  ) async {
    DockableToolbarPlacement? last;
    await _pump(tester, <DockableToolbarEntry>[
      _entry('a', onPlacementChanged: (DockableToolbarPlacement p) => last = p),
    ]);

    for (final (double x, bool docks) in <(double, bool)>[
      (60, false),
      (20, true),
    ]) {
      final TestGesture gesture = await tester.startGesture(
        tester.getCenter(_grip('a')),
      );
      await gesture.moveTo(const Offset(400, 300));
      await tester.pump();
      await gesture.moveTo(Offset(x, 300));
      await tester.pumpAndSettle();
      await gesture.up();
      await tester.pumpAndSettle();
      expect(last!.isDocked, docks, reason: 'let go at x = $x');
    }
  });

  testWidgets('all of a docked row takes a drop, not just what is filled', (
    WidgetTester tester,
  ) async {
    await _pump(tester, <DockableToolbarEntry>[
      _entry('a', edge: DockableToolbarDockEdge.top),
      _entry('b'),
    ]);

    final TestGesture gesture = await tester.startGesture(
      tester.getCenter(_grip('b')),
    );
    await gesture.moveTo(const Offset(400, 300));
    await tester.pump();
    // Low in the row, and well to the side of what is in it.
    await gesture.moveTo(Offset(600, _bar(tester, 'a').bottom - 2));
    await tester.pumpAndSettle();
    await gesture.up();
    await tester.pumpAndSettle();

    expect(_bar(tester, 'b').top, _bar(tester, 'a').top);
  });

  testWidgets('the turn button is drawn at the size in the theme', (
    WidgetTester tester,
  ) async {
    await _pump(tester, <DockableToolbarEntry>[_entry('a')]);

    final Finder drawn = find.descendant(
      of: find.byKey(
        const ValueKey<String>('dockable_toolbar_orientation_toggle_a'),
      ),
      matching: find.byType(Material),
    );
    expect(tester.getSize(drawn), const Size.square(26));
  });

  testWidgets('a command given before the surface mounts is applied', (
    WidgetTester tester,
  ) async {
    final DockableToolbarController controller = DockableToolbarController()
      ..setPlacement(
        id: 'a',
        placement: const DockableToolbarPlacement(
          offset: Offset(300, 200),
          orientation: DockableToolbarOrientation.horizontal,
        ),
      );
    addTearDown(controller.dispose);

    await _pump(tester, <DockableToolbarEntry>[
      _entry('a'),
    ], controller: controller);

    expect(_bar(tester, 'a').topLeft, const Offset(300, 200));
  });

  testWidgets('a docked style can sit flush, leaving floating ones be', (
    WidgetTester tester,
  ) async {
    await _pump(
      tester,
      <DockableToolbarEntry>[
        _entry('a', edge: DockableToolbarDockEdge.top),
        _entry('b', edge: DockableToolbarDockEdge.top),
        _entry('c'),
      ],
      theme: ThemeData().withDockableToolbarTheme(
        const DockableToolbarThemeData(
          docked: DockableToolbarDockedThemeData(
            borderRadius: BorderRadius.all(Radius.circular(4)),
            padding: EdgeInsets.zero,
            spacing: 0,
          ),
        ),
      ),
    );

    expect(_bar(tester, 'a').topLeft, Offset.zero);
    expect(_bar(tester, 'b').left, _bar(tester, 'a').right);
    expect(_bar(tester, 'c').topLeft, const Offset(100, 100));
    BorderRadius radius(String id) => tester
        .widget<ClipRRect>(
          find.descendant(
            of: find.byKey(ValueKey<String>('dockable_toolbar_positioned_$id')),
            matching: find.byType(ClipRRect),
          ),
        )
        .borderRadius
        .resolve(TextDirection.ltr);
    expect(radius('a'), BorderRadius.circular(4));
    expect(radius('c'), BorderRadius.circular(12));
  });

  testWidgets('the grip has a name for screen readers', (
    WidgetTester tester,
  ) async {
    final SemanticsHandle semantics = tester.ensureSemantics();
    await _pump(tester, <DockableToolbarEntry>[_entry('a')]);

    expect(find.bySemanticsLabel('Move a'), findsOneWidget);
    semantics.dispose();
  });

  test('a placement survives JSON, and junk is refused', () {
    const DockableToolbarPlacement placement = DockableToolbarPlacement(
      offset: Offset(12, 34),
      orientation: DockableToolbarOrientation.vertical,
      dockEdge: DockableToolbarDockEdge.right,
    );

    expect(DockableToolbarPlacement.fromJson(placement.toJson()), placement);
    expect(DockableToolbarPlacement.fromJson(null), isNull);
    expect(
      DockableToolbarPlacement.fromJson(<String, Object?>{
        'x': 1,
        'y': 2,
        'orientation': 'sideways',
      }),
      isNull,
    );
  });
}
