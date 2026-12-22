import 'package:dockable_toolbar/dockable_toolbar.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

// ---------------------------------------------------------------------------
// Helpers
// ---------------------------------------------------------------------------

Widget _harness({
  required List<DockableToolbarEntry> toolbars,
  double width = 720,
  double height = 420,
  DockableToolbarController? controller,
  ValueChanged<EdgeInsets>? onDockedInsetsChanged,
}) {
  return MaterialApp(
    theme: ThemeData(splashFactory: NoSplash.splashFactory),
    home: Scaffold(
      body: SizedBox(
        width: width,
        height: height,
        child: Stack(
          children: <Widget>[
            Positioned.fill(
              child: DockableToolbarSurface(
                toolbars: toolbars,
                controller: controller,
                onDockedInsetsChanged: onDockedInsetsChanged,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

DockableToolbarEntry _simpleEntry({
  String id = 'toolbar',
  DockableToolbarPlacement? placement,
  bool dockable = true,
  ValueChanged<DockableToolbarPlacement>? onPlacementChanged,
}) {
  return DockableToolbarEntry(
    id: id,
    dockable: dockable,
    initialPlacement:
        placement ??
        const DockableToolbarPlacement(
          offset: Offset(16, 16),
          orientation: DockableToolbarOrientation.horizontal,
        ),
    onPlacementChanged: onPlacementChanged,
    builder: (BuildContext context, DockableToolbarOrientation orientation) =>
        SizedBox(
          key: ValueKey<String>('content_$id'),
          width: 200,
          height: 48,
          child: ColoredBox(color: Colors.red.withValues(alpha: 0.3)),
        ),
  );
}

BoxDecoration _firstToolbarFrameDecoration(WidgetTester tester) {
  final Finder frame = find.byWidgetPredicate((Widget widget) {
    return widget is DecoratedBox && widget.decoration is BoxDecoration;
  }).first;
  return tester.widget<DecoratedBox>(frame).decoration as BoxDecoration;
}

// ---------------------------------------------------------------------------
// Tests
// ---------------------------------------------------------------------------

void main() {
  testWidgets('renders nothing when toolbar list is empty', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_harness(toolbars: const <DockableToolbarEntry>[]));
    await tester.pumpAndSettle();

    expect(find.byType(DockableToolbarSurface), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('content_toolbar')), findsNothing);
  });

  testWidgets('renders toolbar at initial placement offset', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      _harness(toolbars: <DockableToolbarEntry>[_simpleEntry()]),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey<String>('content_toolbar')),
      findsOneWidget,
    );
  });

  testWidgets('clamped to canvas bounds when initial offset is out of range', (
    WidgetTester tester,
  ) async {
    DockableToolbarPlacement? lastPlacement;
    await tester.pumpWidget(
      _harness(
        toolbars: <DockableToolbarEntry>[
          _simpleEntry(
            placement: const DockableToolbarPlacement(
              offset: Offset(5000, 5000),
              orientation: DockableToolbarOrientation.horizontal,
            ),
            onPlacementChanged: (DockableToolbarPlacement p) {
              lastPlacement = p;
            },
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();

    expect(lastPlacement, isNotNull);
    expect(lastPlacement!.offset.dx, greaterThanOrEqualTo(8));
    expect(lastPlacement!.offset.dy, greaterThanOrEqualTo(8));
  });

  testWidgets('drag handle is present for each toolbar', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      _harness(
        toolbars: <DockableToolbarEntry>[
          _simpleEntry(id: 'a'),
          _simpleEntry(id: 'b'),
        ],
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey<String>('dockable_toolbar_handle_a')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('dockable_toolbar_handle_b')),
      findsOneWidget,
    );
  });

  testWidgets('drag is clamped to surface bounds', (WidgetTester tester) async {
    DockableToolbarPlacement? lastPlacement;
    await tester.pumpWidget(
      _harness(
        toolbars: <DockableToolbarEntry>[
          _simpleEntry(
            onPlacementChanged: (DockableToolbarPlacement p) {
              lastPlacement = p;
            },
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();

    await tester.drag(
      find.byKey(const ValueKey<String>('dockable_toolbar_handle_toolbar')),
      const Offset(-1000, -1000),
    );
    await tester.pumpAndSettle();

    expect(lastPlacement, isNotNull);
    expect(lastPlacement!.offset.dx, closeTo(8, 0.5));
    expect(lastPlacement!.offset.dy, closeTo(8, 0.5));
  });

  testWidgets('reports docked insets when toolbar is docked to left edge', (
    WidgetTester tester,
  ) async {
    EdgeInsets? reportedInsets;
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(splashFactory: NoSplash.splashFactory),
        home: Scaffold(
          body: SizedBox(
            width: 720,
            height: 420,
            child: Stack(
              children: <Widget>[
                Positioned.fill(
                  child: DockableToolbarSurface(
                    toolbars: <DockableToolbarEntry>[
                      DockableToolbarEntry(
                        id: 'tools',
                        dockable: true,
                        initialPlacement: const DockableToolbarPlacement(
                          offset: Offset(0, 0),
                          orientation: DockableToolbarOrientation.vertical,
                          dockEdge: DockableToolbarDockEdge.left,
                        ),
                        builder:
                            (
                              BuildContext context,
                              DockableToolbarOrientation orientation,
                            ) => const SizedBox(width: 60, height: 200),
                      ),
                    ],
                    onDockedInsetsChanged: (EdgeInsets insets) {
                      reportedInsets = insets;
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(reportedInsets, isNotNull);
    expect(reportedInsets!.left, greaterThan(0));
    expect(reportedInsets!.top, equals(0));
    expect(reportedInsets!.right, equals(0));
    expect(reportedInsets!.bottom, equals(0));
  });

  testWidgets('non-dockable toolbar is forced floating even with dock seed', (
    WidgetTester tester,
  ) async {
    DockableToolbarPlacement? lastPlacement;
    await tester.pumpWidget(
      _harness(
        toolbars: <DockableToolbarEntry>[
          _simpleEntry(
            dockable: false,
            placement: const DockableToolbarPlacement(
              offset: Offset(0, 0),
              orientation: DockableToolbarOrientation.vertical,
              dockEdge: DockableToolbarDockEdge.left,
            ),
            onPlacementChanged: (DockableToolbarPlacement p) {
              lastPlacement = p;
            },
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();

    expect(lastPlacement, isNotNull);
    expect(lastPlacement!.dockEdge, isNull);
  });

  testWidgets(
    'orientation toggle appears when floating and hidden when docked',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        _harness(
          toolbars: <DockableToolbarEntry>[
            DockableToolbarEntry(
              id: 'tools',
              dockable: true,
              initialPlacement: const DockableToolbarPlacement(
                offset: Offset(0, 0),
                orientation: DockableToolbarOrientation.vertical,
                dockEdge: DockableToolbarDockEdge.left,
              ),
              showOrientationToggle: true,
              builder:
                  (
                    BuildContext context,
                    DockableToolbarOrientation orientation,
                  ) => const SizedBox(width: 60, height: 200),
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(
          const ValueKey<String>('dockable_toolbar_orientation_toggle_tools'),
        ),
        findsNothing,
      );
    },
  );

  testWidgets('drop targets are hidden when no dockable toolbars exist', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      _harness(toolbars: <DockableToolbarEntry>[_simpleEntry(dockable: false)]),
    );
    await tester.pumpAndSettle();

    // Start dragging the non-dockable toolbar.
    final Finder handle = find.byKey(
      const ValueKey<String>('dockable_toolbar_handle_toolbar'),
    );
    final TestGesture gesture = await tester.startGesture(
      tester.getCenter(handle),
    );
    await gesture.moveBy(const Offset(80, 80));
    await tester.pump();

    // No drop target CustomPaint should be visible.
    expect(
      find.byWidgetPredicate(
        (Widget w) =>
            w is CustomPaint &&
            (w.painter?.toString().contains('_DropTargetsPainter') ?? false),
      ),
      findsNothing,
    );

    await gesture.up();
    await tester.pumpAndSettle();
  });

  testWidgets('adding a toolbar at runtime initializes from initialPlacement', (
    WidgetTester tester,
  ) async {
    List<DockableToolbarEntry> toolbars = <DockableToolbarEntry>[];

    late StateSetter setStateRef;
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(splashFactory: NoSplash.splashFactory),
        home: Scaffold(
          body: StatefulBuilder(
            builder: (BuildContext context, StateSetter setState) {
              setStateRef = setState;
              return SizedBox(
                width: 720,
                height: 420,
                child: Stack(
                  children: <Widget>[
                    Positioned.fill(
                      child: DockableToolbarSurface(toolbars: toolbars),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey<String>('content_toolbar')), findsNothing);

    setStateRef(() {
      toolbars = <DockableToolbarEntry>[
        _simpleEntry(
          placement: const DockableToolbarPlacement(
            offset: Offset(100, 100),
            orientation: DockableToolbarOrientation.horizontal,
          ),
        ),
      ];
    });
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey<String>('content_toolbar')),
      findsOneWidget,
    );

    // The toolbar frame (handle) should be rendered at its initialPlacement offset.
    final Offset handlePos = tester.getTopLeft(
      find.byKey(const ValueKey<String>('dockable_toolbar_handle_toolbar')),
    );
    expect(handlePos.dx, closeTo(100, 2));
    expect(handlePos.dy, closeTo(100, 2));
  });

  testWidgets('removing a toolbar at runtime cleans up its handle', (
    WidgetTester tester,
  ) async {
    List<DockableToolbarEntry> toolbars = <DockableToolbarEntry>[
      _simpleEntry(id: 'a'),
      _simpleEntry(id: 'b'),
    ];
    late StateSetter setStateRef;

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(splashFactory: NoSplash.splashFactory),
        home: Scaffold(
          body: StatefulBuilder(
            builder: (BuildContext context, StateSetter setState) {
              setStateRef = setState;
              return SizedBox(
                width: 720,
                height: 420,
                child: Stack(
                  children: <Widget>[
                    Positioned.fill(
                      child: DockableToolbarSurface(toolbars: toolbars),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey<String>('dockable_toolbar_handle_b')),
      findsOneWidget,
    );

    setStateRef(() {
      toolbars = <DockableToolbarEntry>[_simpleEntry(id: 'a')];
    });
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey<String>('dockable_toolbar_handle_a')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('dockable_toolbar_handle_b')),
      findsNothing,
    );
  });

  testWidgets('floating toolbar remains in bounds after surface resize', (
    WidgetTester tester,
  ) async {
    DockableToolbarPlacement? lastPlacement;
    double width = 1200;
    late StateSetter setStateRef;

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(splashFactory: NoSplash.splashFactory),
        home: Scaffold(
          body: StatefulBuilder(
            builder: (BuildContext context, StateSetter setState) {
              setStateRef = setState;
              return SizedBox(
                width: width,
                height: 420,
                child: Stack(
                  children: <Widget>[
                    Positioned.fill(
                      child: DockableToolbarSurface(
                        toolbars: <DockableToolbarEntry>[
                          _simpleEntry(
                            placement: const DockableToolbarPlacement(
                              offset: Offset(900, 16),
                              orientation:
                                  DockableToolbarOrientation.horizontal,
                            ),
                            onPlacementChanged: (DockableToolbarPlacement p) {
                              lastPlacement = p;
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final double xAt1200 = lastPlacement!.offset.dx;

    setStateRef(() => width = 500);
    await tester.pumpAndSettle();
    final double xAt500 = lastPlacement!.offset.dx;

    setStateRef(() => width = 800);
    await tester.pumpAndSettle();
    final double xAt800 = lastPlacement!.offset.dx;

    expect(xAt1200, greaterThanOrEqualTo(8));
    expect(xAt500, greaterThanOrEqualTo(8));
    expect(xAt500, lessThanOrEqualTo(500 - 8));
    expect(xAt800, greaterThanOrEqualTo(8));
    expect(xAt800, lessThanOrEqualTo(800 - 8));
  });

  testWidgets('mounted toolbar ignores later initialPlacement changes', (
    WidgetTester tester,
  ) async {
    DockableToolbarPlacement placement = const DockableToolbarPlacement(
      offset: Offset(40, 40),
      orientation: DockableToolbarOrientation.horizontal,
    );
    late StateSetter setStateRef;

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(splashFactory: NoSplash.splashFactory),
        home: Scaffold(
          body: StatefulBuilder(
            builder: (BuildContext context, StateSetter setState) {
              setStateRef = setState;
              return SizedBox(
                width: 720,
                height: 420,
                child: Stack(
                  children: <Widget>[
                    Positioned.fill(
                      child: DockableToolbarSurface(
                        toolbars: <DockableToolbarEntry>[
                          _simpleEntry(placement: placement),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final Finder handle = find.byKey(
      const ValueKey<String>('dockable_toolbar_handle_toolbar'),
    );
    expect(tester.getTopLeft(handle).dx, closeTo(40, 2));

    setStateRef(() {
      placement = const DockableToolbarPlacement(
        offset: Offset(300, 180),
        orientation: DockableToolbarOrientation.horizontal,
      );
    });
    await tester.pumpAndSettle();

    expect(tester.getTopLeft(handle).dx, closeTo(40, 2));
    expect(tester.getTopLeft(handle).dy, closeTo(40, 2));
  });

  testWidgets('controller can move mounted toolbar and emit placement change', (
    WidgetTester tester,
  ) async {
    final DockableToolbarController controller = DockableToolbarController();
    DockableToolbarPlacement? lastPlacement;

    await tester.pumpWidget(
      _harness(
        controller: controller,
        toolbars: <DockableToolbarEntry>[
          _simpleEntry(
            onPlacementChanged: (DockableToolbarPlacement placement) {
              lastPlacement = placement;
            },
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();

    controller.setPlacement(
      id: 'toolbar',
      placement: const DockableToolbarPlacement(
        offset: Offset(240, 160),
        orientation: DockableToolbarOrientation.horizontal,
      ),
    );
    await tester.pumpAndSettle();

    final Offset handlePos = tester.getTopLeft(
      find.byKey(const ValueKey<String>('dockable_toolbar_handle_toolbar')),
    );
    expect(handlePos.dx, closeTo(240, 2));
    expect(handlePos.dy, closeTo(160, 2));
    expect(lastPlacement, isNotNull);
    expect(lastPlacement!.offset.dx, closeTo(240, 0.5));
    expect(lastPlacement!.offset.dy, closeTo(160, 0.5));
  });

  testWidgets('controller can dock mounted toolbar and recompute insets', (
    WidgetTester tester,
  ) async {
    final DockableToolbarController controller = DockableToolbarController();
    EdgeInsets? reportedInsets;

    await tester.pumpWidget(
      _harness(
        controller: controller,
        onDockedInsetsChanged: (EdgeInsets insets) {
          reportedInsets = insets;
        },
        toolbars: <DockableToolbarEntry>[
          _simpleEntry(
            id: 'tools',
            placement: const DockableToolbarPlacement(
              offset: Offset(16, 16),
              orientation: DockableToolbarOrientation.horizontal,
            ),
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();

    controller.setPlacement(
      id: 'tools',
      placement: const DockableToolbarPlacement(
        offset: Offset.zero,
        orientation: DockableToolbarOrientation.horizontal,
        dockEdge: DockableToolbarDockEdge.left,
      ),
    );
    await tester.pump();
    await tester.pumpAndSettle();

    expect(reportedInsets, isNotNull);
    expect(reportedInsets!.left, greaterThan(0));
    final Offset handlePos = tester.getTopLeft(
      find.byKey(const ValueKey<String>('dockable_toolbar_handle_tools')),
    );
    expect(handlePos.dx, closeTo(8, 2));
    expect(handlePos.dy, closeTo(8, 2));
  });

  testWidgets('ThemeData extension updates frame color', (
    WidgetTester tester,
  ) async {
    final ThemeData themed = ThemeData.light()
        .withDockableToolbarTheme(
          const DockableToolbarThemeData(
            frame: DockableToolbarFrameThemeData(
              backgroundColor: Colors.orange,
            ),
          ),
        )
        .copyWith(splashFactory: NoSplash.splashFactory);
    await tester.pumpWidget(
      MaterialApp(
        theme: themed,
        home: Scaffold(
          body: SizedBox(
            width: 720,
            height: 420,
            child: Stack(
              children: <Widget>[
                Positioned.fill(
                  child: DockableToolbarSurface(
                    toolbars: <DockableToolbarEntry>[_simpleEntry()],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final BoxDecoration decoration = _firstToolbarFrameDecoration(tester);
    expect(decoration.color, Colors.orange);
  });

  testWidgets('Inherited theme overrides ThemeData extension values', (
    WidgetTester tester,
  ) async {
    final ThemeData themed = ThemeData.light()
        .withDockableToolbarTheme(
          const DockableToolbarThemeData(
            frame: DockableToolbarFrameThemeData(backgroundColor: Colors.red),
          ),
        )
        .copyWith(splashFactory: NoSplash.splashFactory);
    await tester.pumpWidget(
      MaterialApp(
        theme: themed,
        home: Scaffold(
          body: DockableToolbarTheme(
            data: const DockableToolbarThemeData(
              frame: DockableToolbarFrameThemeData(
                backgroundColor: Colors.blue,
              ),
            ),
            child: SizedBox(
              width: 720,
              height: 420,
              child: Stack(
                children: <Widget>[
                  Positioned.fill(
                    child: DockableToolbarSurface(
                      toolbars: <DockableToolbarEntry>[_simpleEntry()],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final BoxDecoration decoration = _firstToolbarFrameDecoration(tester);
    expect(decoration.color, Colors.blue);
  });

  testWidgets('theme canvasPadding overrides widget canvasPadding', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(splashFactory: NoSplash.splashFactory),
        home: Scaffold(
          body: DockableToolbarTheme(
            data: const DockableToolbarThemeData(
              surface: DockableToolbarSurfaceThemeData(
                canvasPadding: EdgeInsets.all(40),
              ),
            ),
            child: SizedBox(
              width: 720,
              height: 420,
              child: Stack(
                children: <Widget>[
                  Positioned.fill(
                    child: DockableToolbarSurface(
                      canvasPadding: const EdgeInsets.all(8),
                      toolbars: <DockableToolbarEntry>[
                        _simpleEntry(
                          placement: const DockableToolbarPlacement(
                            offset: Offset(0, 0),
                            orientation: DockableToolbarOrientation.horizontal,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final Offset handlePos = tester.getTopLeft(
      find.byKey(const ValueKey<String>('dockable_toolbar_handle_toolbar')),
    );
    expect(handlePos.dx, closeTo(40, 2));
    expect(handlePos.dy, closeTo(40, 2));
  });

  test('theme data lerp transitions scalar fields', () {
    const DockableToolbarThemeData a = DockableToolbarThemeData(
      grip: DockableToolbarGripThemeData(railExtent: 10),
      dropTarget: DockableToolbarDropTargetThemeData(thickness: 20),
    );
    const DockableToolbarThemeData b = DockableToolbarThemeData(
      grip: DockableToolbarGripThemeData(railExtent: 30),
      dropTarget: DockableToolbarDropTargetThemeData(thickness: 60),
    );

    final DockableToolbarThemeData mid = a.lerp(b, 0.5);
    expect(mid.grip!.railExtent, 20);
    expect(mid.dropTarget!.thickness, 40);
  });
}
