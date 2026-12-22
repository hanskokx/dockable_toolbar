import 'dart:ui' show PointerDeviceKind;

import 'package:dockable_toolbar/dockable_toolbar.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const DockableToolbarDockEdge _right = DockableToolbarDockEdge.right;

final Map<String, DockableToolbarPlacement> _saved =
    <String, DockableToolbarPlacement>{};

DockablePanelEntry _panel(
  String id, {
  DockableToolbarDockEdge? edge = _right,
  Offset offset = const Offset(100, 100),
  String? tabOf,
  double? contentHeight,
  VoidCallback? onClose,
  List<String>? log,
}) => DockablePanelEntry(
  onDocked: (DockableToolbarDockEdge edge) => log?.add('$id ${edge.name}'),
  onUndocked: () => log?.add('$id floats'),
  id: id,
  title: id,
  contentHeight: contentHeight,
  onClose: onClose,
  onPlacementChanged: (DockableToolbarPlacement p) => _saved[id] = p,
  initialPlacement: DockableToolbarPlacement(
    offset: offset,
    orientation: DockableToolbarOrientation.vertical,
    dockEdge: edge,
    tabOf: tabOf,
    tabIndex: tabOf == null ? 0 : 1,
  ),
  builder: (_, _) => SizedBox.expand(key: ValueKey<String>('body_$id')),
);

Future<void> _pump(
  WidgetTester tester,
  List<DockableToolbarEntry> entries, [
  DockableToolbarThemeData? look,
  bool optedIn = true,
]) async {
  tester.view.physicalSize = const Size(800, 600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: look == null ? null : ThemeData().withDockableToolbarTheme(look),
      home: Scaffold(
        body: DockableToolbarSurface(
          tabbedPanels: optedIn,
          resizablePanels: optedIn,
          toolbars: entries,
          child: const SizedBox.expand(),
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
  await gesture.moveBy(const Offset(-40, 40));
  await tester.pump();
  await gesture.moveTo(to);
  await tester.pumpAndSettle();
  await gesture.up();
  await tester.pumpAndSettle();
}

void main() {
  setUp(_saved.clear);

  testWidgets('a panel dropped on another becomes a tab of it', (
    WidgetTester tester,
  ) async {
    await _pump(tester, <DockableToolbarEntry>[_panel('a'), _panel('b')]);

    await _drag(
      tester,
      _key('dockable_toolbar_handle_b'),
      _rect(tester, 'a').topCenter + const Offset(0, 16),
    );

    expect(_key('dockable_toolbar_positioned_b'), findsNothing);
    expect(_rect(tester, 'a').height, 584);
    expect(_key('body_b'), findsOneWidget);
    expect(_key('body_a'), findsNothing);
    expect(_saved['b']!.tabOf, 'a');
    expect(_saved['a']!.activeTab, 'b');

    await tester.tap(_key('dockable_panel_tab_a'));
    await tester.pumpAndSettle();
    expect(_key('body_a'), findsOneWidget);
  });

  testWidgets('a tab torn off is a panel again', (WidgetTester tester) async {
    await _pump(tester, <DockableToolbarEntry>[
      _panel('a'),
      _panel('b', edge: null, tabOf: 'a'),
    ]);

    await _drag(tester, _key('dockable_panel_tab_b'), const Offset(200, 200));

    expect(_key('dockable_panel_tab_b'), findsNothing);
    expect(_key('body_a'), findsOneWidget);
    expect(_key('body_b'), findsOneWidget);
    expect(_saved['b']!.tabOf, isNull);
    expect(_saved['b']!.isDocked, isFalse);
  });

  testWidgets('tearing off the first tab leaves the rest where it was', (
    WidgetTester tester,
  ) async {
    await _pump(tester, <DockableToolbarEntry>[
      _panel('a'),
      _panel('b', edge: null, tabOf: 'a'),
      _panel('c', edge: null, tabOf: 'a'),
    ]);
    final Rect before = _rect(tester, 'a');

    await _drag(tester, _key('dockable_panel_tab_a'), const Offset(200, 200));

    expect(_rect(tester, 'b'), before);
    expect(_key('dockable_panel_tab_c'), findsOneWidget);
    expect(_saved['c']!.tabOf, 'b');
    expect(_saved['a']!.isDocked, isFalse);
  });

  testWidgets('closing the first tab leaves the rest where it was', (
    WidgetTester tester,
  ) async {
    final DockablePanelEntry b = _panel('b', edge: null, tabOf: 'a');
    await _pump(tester, <DockableToolbarEntry>[_panel('a', onClose: () {}), b]);
    final Rect before = _rect(tester, 'a');
    expect(_key('dockable_panel_close_a'), findsOneWidget);

    await _pump(tester, <DockableToolbarEntry>[b]);

    expect(_rect(tester, 'b'), before);
  });

  testWidgets('dragging the divider moves height between two panels', (
    WidgetTester tester,
  ) async {
    await _pump(tester, <DockableToolbarEntry>[_panel('a'), _panel('b')]);
    final double half = _rect(tester, 'a').height;

    await tester.drag(
      _key('dockable_panel_split_a'),
      const Offset(0, 60),
      touchSlopY: 0,
    );
    await tester.pumpAndSettle();
    expect(_rect(tester, 'a').height, closeTo(half + 60, 0.1));
    expect(_rect(tester, 'b').height, closeTo(half - 60, 0.1));
    expect(_saved['a']!.flex, closeTo(half + 60, 0.1));

    // No panel goes under its smallest height.
    await tester.drag(_key('dockable_panel_split_a'), const Offset(0, 900));
    await tester.pumpAndSettle();
    expect(_rect(tester, 'b').height, closeTo(120, 0.1));
    expect(_key('dockable_panel_split_b'), findsNothing);
  });

  testWidgets('a panel gets the height its content needs, and scrolls it when '
      'there is not room', (WidgetTester tester) async {
    await _pump(tester, <DockableToolbarEntry>[
      _panel('a', contentHeight: 400),
      _panel('b'),
    ]);
    expect(_rect(tester, 'a').height, 432);
    expect(tester.getSize(_key('body_a')).height, 400);

    await _pump(tester, <DockableToolbarEntry>[
      _panel('a', contentHeight: 400),
      _panel('b', contentHeight: 400),
    ]);
    expect(_rect(tester, 'a').height, _rect(tester, 'b').height);
    expect(tester.getSize(_key('body_a')).height, 400);
    expect(
      find.descendant(
        of: _key('dockable_toolbar_positioned_a'),
        matching: find.byType(SingleChildScrollView),
      ),
      findsOneWidget,
    );
  });

  testWidgets('a docked grip shows while the pointer is over the toolbar', (
    WidgetTester tester,
  ) async {
    const DockableToolbarThemeData fading = DockableToolbarThemeData(
      docked: DockableToolbarDockedThemeData(hideGripUntilHover: true),
    );
    await _pump(tester, <DockableToolbarEntry>[
      DockableToolbarEntry(
        id: 't',
        initialPlacement: const DockableToolbarPlacement(
          offset: Offset.zero,
          orientation: DockableToolbarOrientation.horizontal,
          dockEdge: DockableToolbarDockEdge.top,
        ),
        builder: (_, _) => const SizedBox(
          key: ValueKey<String>('tool'),
          width: 100,
          height: 40,
        ),
      ),
    ], fading);
    double shown() =>
        tester.widget<AnimatedOpacity>(find.byType(AnimatedOpacity)).opacity;
    // With no mouse there is no hover to wait for.
    expect(shown(), 1);

    final TestGesture mouse = await tester.createGesture(
      kind: PointerDeviceKind.mouse,
    );
    await mouse.addPointer(location: const Offset(400, 400));
    addTearDown(mouse.removePointer);
    await tester.pumpAndSettle();
    expect(shown(), 0);

    await mouse.moveTo(tester.getCenter(_key('tool')));
    await tester.pumpAndSettle();
    expect(shown(), 1);
  });

  testWidgets('a theme can draw the tabs and buttons, which still work', (
    WidgetTester tester,
  ) async {
    int closed = 0;
    await _pump(
      tester,
      <DockableToolbarEntry>[
        _panel('a', onClose: () => closed++),
        _panel('b', edge: null, tabOf: 'a'),
      ],
      DockableToolbarThemeData(
        panel: DockableToolbarPanelThemeData(
          headerHeight: 40,
          tabBuilder: (_, DockablePanelEntry panel, bool selected) =>
              Text('${panel.title} $selected'),
          buttonBuilder:
              (_, DockablePanelButton button, _, VoidCallback onPressed) =>
                  GestureDetector(onTap: onPressed, child: Text(button.name)),
        ),
      ),
    );

    await tester.tap(find.text('b false'));
    await tester.pumpAndSettle();
    expect(find.text('b true'), findsOneWidget);
    expect(_key('body_b'), findsOneWidget);

    await tester.tap(find.text('a false'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('close'));
    expect(closed, 1);

    await tester.tap(find.text('collapse'));
    await tester.pumpAndSettle();
    expect(_rect(tester, 'a').height, 40);
    expect(find.text('expand'), findsOneWidget);
  });

  testWidgets('tabs and dividers are off unless asked for', (
    WidgetTester tester,
  ) async {
    await _pump(
      tester,
      <DockableToolbarEntry>[_panel('a'), _panel('b')],
      null,
      false,
    );
    expect(_key('dockable_panel_split_a'), findsNothing);

    await _drag(
      tester,
      _key('dockable_toolbar_handle_b'),
      _rect(tester, 'a').center,
    );

    expect(_key('dockable_toolbar_positioned_b'), findsOneWidget);
    expect(_key('dockable_panel_tab_b'), findsNothing);
    expect(_saved['b']!.tabOf, isNull);
  });

  testWidgets('a panel goes in where it is dropped among the tabs', (
    WidgetTester tester,
  ) async {
    final List<DockableToolbarEntry> panels = <DockableToolbarEntry>[
      _panel('aaaa'),
      _panel('bbbb', edge: null, tabOf: 'aaaa'),
      _panel('cccc', edge: null, offset: const Offset(100, 100)),
    ];
    for (final (String before, List<String> order) in <(String, List<String>)>[
      ('aaaa', <String>['cccc', 'aaaa', 'bbbb']),
      ('bbbb', <String>['aaaa', 'cccc', 'bbbb']),
    ]) {
      await tester.pumpWidget(const SizedBox());
      await _pump(tester, panels);
      final Rect where = tester.getRect(_key('dockable_panel_tab_$before'));
      final Rect group = _rect(tester, 'aaaa');

      final TestGesture gesture = await tester.startGesture(
        tester.getCenter(_key('dockable_toolbar_handle_cccc')),
      );
      await gesture.moveBy(const Offset(40, 40));
      await tester.pump();
      await gesture.moveTo(where.centerLeft + const Offset(4, 0));
      await tester.pump();
      await gesture.up();
      await tester.pumpAndSettle();

      final List<double> lefts = <double>[
        for (final String id in order)
          tester.getRect(_key('dockable_panel_tab_$id')).left,
      ];
      expect(lefts, <double>[...lefts]..sort(), reason: 'before $before');
      expect(_rect(tester, order.first), group);
    }
  });

  testWidgets('dropped below a title bar, a panel docks instead', (
    WidgetTester tester,
  ) async {
    await _pump(tester, <DockableToolbarEntry>[_panel('a'), _panel('b')]);

    await _drag(
      tester,
      _key('dockable_toolbar_handle_b'),
      _rect(tester, 'a').topCenter + const Offset(0, 60),
    );

    expect(_key('dockable_toolbar_positioned_b'), findsOneWidget);
    expect(_rect(tester, 'b').top, lessThan(_rect(tester, 'a').top));
  });

  testWidgets('docking and undocking are told once each', (
    WidgetTester tester,
  ) async {
    final List<String> log = <String>[];
    await _pump(tester, <DockableToolbarEntry>[
      _panel('a', log: log),
      _panel('b', edge: null, offset: const Offset(100, 100), log: log),
    ]);
    // Where things start is no news.
    expect(log, isEmpty);

    // Into the column, below the other one.
    await _drag(
      tester,
      _key('dockable_toolbar_handle_b'),
      _rect(tester, 'a').bottomCenter - const Offset(0, 60),
    );
    expect(log, <String>['b right']);

    // Put back where it was: nothing to tell.
    log.clear();
    await _drag(
      tester,
      _key('dockable_toolbar_handle_b'),
      _rect(tester, 'a').bottomCenter - const Offset(0, 60),
    );
    expect(log, isEmpty);

    await _drag(
      tester,
      _key('dockable_toolbar_handle_b'),
      const Offset(200, 200),
    );
    expect(log, <String>['b floats']);

    // A tab of a docked panel is docked with it.
    log.clear();
    await _drag(
      tester,
      _key('dockable_toolbar_handle_b'),
      _rect(tester, 'a').topCenter + const Offset(0, 16),
    );
    expect(log, <String>['b right']);
  });
}
