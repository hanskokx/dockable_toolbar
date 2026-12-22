import 'package:dockable_toolbar/dockable_toolbar.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Every value set to something [DockableToolbarThemeData.fallback] is not.
const DockableToolbarThemeData _custom = DockableToolbarThemeData(
  surface: DockableToolbarSurfaceThemeData(
    canvasPadding: EdgeInsets.all(3),
    scrollIndicatorColor: Color(0xFF000001),
  ),
  frame: DockableToolbarFrameThemeData(
    backgroundColor: Color(0xFF000002),
    borderRadius: BorderRadius.all(Radius.circular(1)),
    floatingInnerInset: 7,
    chromeInset: 3,
  ),
  grip: DockableToolbarGripThemeData(
    color: Color(0xFF000003),
    railExtent: 20,
    handleExtent: 16,
    floatingHorizontalMargin: EdgeInsets.all(1),
    dockedHorizontalMargin: EdgeInsets.all(2),
    floatingVerticalMargin: EdgeInsets.all(3),
    dockedVerticalMargin: EdgeInsets.all(4),
    dotSpacing: 2,
    dotLongExtent: 5,
    dotShortExtent: 4,
  ),
  orientationToggle: DockableToolbarOrientationToggleThemeData(
    railExtent: 40,
    railPadding: EdgeInsets.all(2),
    iconSize: 12,
    buttonSize: Size.square(20),
    backgroundColor: WidgetStatePropertyAll<Color?>(Color(0xFF000004)),
    foregroundColor: WidgetStatePropertyAll<Color?>(Color(0xFF000005)),
    borderColor: WidgetStatePropertyAll<Color?>(Color(0xFF000006)),
    borderWidth: 2,
    borderRadius: BorderRadius.all(Radius.circular(2)),
  ),
  dropTarget: DockableToolbarDropTargetThemeData(
    color: WidgetStatePropertyAll<Color?>(Color(0xFF000007)),
    radius: Radius.circular(3),
    thickness: 30,
  ),
  docked: DockableToolbarDockedThemeData(
    backgroundColor: Color(0xFF000008),
    borderRadius: BorderRadius.all(Radius.circular(4)),
    border: BorderSide(color: Color(0xFF000009)),
    padding: EdgeInsets.all(1),
    spacing: 9,
    stripColor: Color(0xFF00000A),
  ),
  floating: DockableToolbarFloatingThemeData(
    backgroundColor: Color(0xFF00000B),
    borderRadius: BorderRadius.all(Radius.circular(5)),
    border: BorderSide(color: Color(0xFF00000C)),
  ),
  animationDuration: Duration(milliseconds: 50),
  animationCurve: Curves.linear,
);

/// What the values of a theme come to, to compare two by.
List<Object?> _values(DockableToolbarThemeData t) => <Object?>[
  t.surface?.canvasPadding,
  t.surface?.scrollIndicatorColor,
  t.frame?.backgroundColor,
  t.frame?.borderRadius,
  t.frame?.floatingInnerInset,
  t.frame?.chromeInset,
  t.grip?.color,
  t.grip?.railExtent,
  t.grip?.handleExtent,
  t.grip?.floatingHorizontalMargin,
  t.grip?.dockedHorizontalMargin,
  t.grip?.floatingVerticalMargin,
  t.grip?.dockedVerticalMargin,
  t.grip?.dotSpacing,
  t.grip?.dotLongExtent,
  t.grip?.dotShortExtent,
  t.orientationToggle?.railExtent,
  t.orientationToggle?.railPadding,
  t.orientationToggle?.iconSize,
  t.orientationToggle?.buttonSize,
  t.orientationToggle?.backgroundColor,
  t.orientationToggle?.foregroundColor,
  t.orientationToggle?.borderColor,
  t.orientationToggle?.borderWidth,
  t.orientationToggle?.borderRadius,
  t.dropTarget?.color,
  t.dropTarget?.radius,
  t.dropTarget?.thickness,
  t.docked?.backgroundColor,
  t.docked?.borderRadius,
  t.docked?.border,
  t.docked?.padding,
  t.docked?.spacing,
  t.docked?.stripColor,
  t.floating?.backgroundColor,
  t.floating?.borderRadius,
  t.floating?.border,
  t.animationDuration,
  t.animationCurve,
];

void main() {
  final DockableToolbarThemeData fallback = DockableToolbarThemeData.fallback(
    const ColorScheme.light(),
  );

  test('merging takes every value the other one sets', () {
    expect(_values(fallback.merge(_custom)), _values(_custom));
  });

  test('merging keeps every value the other one leaves out', () {
    const DockableToolbarThemeData empty = DockableToolbarThemeData(
      surface: DockableToolbarSurfaceThemeData(),
      frame: DockableToolbarFrameThemeData(),
      grip: DockableToolbarGripThemeData(),
      orientationToggle: DockableToolbarOrientationToggleThemeData(),
      dropTarget: DockableToolbarDropTargetThemeData(),
      docked: DockableToolbarDockedThemeData(),
      floating: DockableToolbarFloatingThemeData(),
    );

    expect(_values(_custom.merge(empty)), _values(_custom));
    expect(
      _values(_custom.merge(const DockableToolbarThemeData())),
      _values(_custom),
    );
  });

  test('copyWith replaces what it is given', () {
    final DockableToolbarThemeData copy = fallback.copyWith(
      surface: _custom.surface,
      frame: _custom.frame,
      grip: _custom.grip,
      orientationToggle: _custom.orientationToggle,
      dropTarget: _custom.dropTarget,
      docked: _custom.docked,
      floating: _custom.floating,
      animationDuration: _custom.animationDuration,
      animationCurve: _custom.animationCurve,
    );

    expect(_values(copy), _values(_custom));
    expect(_values(fallback.copyWith()), _values(fallback));
  });

  test('lerp goes from one theme to the other', () {
    // Both ends set everything, so each end comes back as it was.
    final DockableToolbarThemeData full = fallback.merge(
      const DockableToolbarThemeData(
        docked: DockableToolbarDockedThemeData(spacing: 1),
      ),
    );

    expect(_values(full.lerp(_custom, 1)), _values(_custom));
    expect(full.lerp(_custom, 0.5).grip!.railExtent, 19);
    expect(full.lerp(null, 0.5), same(full));
    expect(
      const DockableToolbarThemeData()
          .lerp(const DockableToolbarThemeData(), 0.5)
          .frame,
      isNull,
    );
  });

  testWidgets('a theme comes from the app, and a widget above wins', (
    WidgetTester tester,
  ) async {
    late DockableToolbarThemeData found;
    final Widget probe = Builder(
      builder: (BuildContext context) {
        found = DockableToolbarThemeData.of(context);
        return const SizedBox();
      },
    );
    final ThemeData theme = ThemeData().withDockableToolbarTheme(
      const DockableToolbarThemeData(
        grip: DockableToolbarGripThemeData(railExtent: 22),
      ),
    );

    await tester.pumpWidget(MaterialApp(theme: theme, home: probe));
    expect(found.grip!.railExtent, 22);
    expect(theme.dockableToolbarTheme, isNotNull);

    await tester.pumpWidget(
      MaterialApp(
        theme: theme,
        home: DockableToolbarTheme(data: _custom, child: probe),
      ),
    );
    expect(found.grip!.railExtent, 20);
  });

  testWidgets('a theme is carried into a route that captures it', (
    WidgetTester tester,
  ) async {
    late BuildContext inside;
    await tester.pumpWidget(
      MaterialApp(
        home: DockableToolbarTheme(
          data: _custom,
          child: Builder(
            builder: (BuildContext context) {
              inside = context;
              return const SizedBox();
            },
          ),
        ),
      ),
    );
    final CapturedThemes captured = InheritedTheme.capture(
      from: inside,
      to: null,
    );
    late DockableToolbarThemeData? found;

    await tester.pumpWidget(
      MaterialApp(
        home: captured.wrap(
          Builder(
            builder: (BuildContext context) {
              found = DockableToolbarThemeData.maybeOf(context);
              return const SizedBox();
            },
          ),
        ),
      ),
    );

    expect(found, same(_custom));
  });
}
