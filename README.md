# dockable_toolbar

`dockable_toolbar` is a Flutter package for hosting any number of draggable
and optionally edge-dockable toolbars.

It provides:

- `DockableToolbarSurface` to coordinate toolbar layout, dragging, and docking.
- `DockableToolbarController` for imperative toolbar movement after mount.
- `DockableToolbarEntry` descriptors so toolbars can be added/removed at
  runtime.
- `DockableToolbarPlacement` value objects for persisting toolbar position and
  orientation.

## Features

- Any number of toolbars in a single surface.
- Dynamic add/remove at runtime while preserving placement by stable `id`.
- Per-toolbar `dockable` flag.
- Edge docking for dockable toolbars (`left`, `right`, `top`, `bottom`).
- Automatic orientation alignment while docked.
- Floating orientation toggle support per toolbar.
- Surface-constrained dragging and resize-aware floating anchoring.
- Optional controller-driven placement updates for mounted toolbars.
- Docked insets callback (`onDockedInsetsChanged`) for host canvas/layout
  offsetting.
- No-op behavior when no toolbars are provided.

## Installation

Add the dependency to your `pubspec.yaml`:

```yaml
dependencies:
  dockable_toolbar:
    path: ../packages/dockable_toolbar
```

Then run:

```bash
flutter pub get
```

## Quick Start

```dart
class ToolbarHost extends StatefulWidget {
  const ToolbarHost({super.key});

  @override
  State<ToolbarHost> createState() => _ToolbarHostState();
}

class _ToolbarHostState extends State<ToolbarHost> {
  final DockableToolbarController toolbarController =
      DockableToolbarController();

  DockableToolbarPlacement mainPlacement = const DockableToolbarPlacement(
    offset: Offset(16, 16),
    orientation: DockableToolbarOrientation.horizontal,
  );

  DockableToolbarPlacement inspectPlacement = const DockableToolbarPlacement(
    offset: Offset(16, 96),
    orientation: DockableToolbarOrientation.horizontal,
  );

  bool showInspector = true;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: <Widget>[
        Positioned.fill(
          child: DockableToolbarSurface(
            controller: toolbarController,
            canvasPadding: const EdgeInsets.all(8),
            onDockedInsetsChanged: (EdgeInsets insets) {
              // Optional: offset your canvas/content using these insets.
            },
            toolbars: <DockableToolbarEntry>[
              DockableToolbarEntry(
                id: 'main_tools',
                dockable: true,
                initialPlacement: mainPlacement,
                onPlacementChanged: (DockableToolbarPlacement p) {
                  setState(() => mainPlacement = p);
                },
                orientationToggleTooltip: 'Toggle orientation',
                builder: (BuildContext context, DockableToolbarOrientation o) {
                  return _MainTools(orientation: o);
                },
              ),
              if (showInspector)
                DockableToolbarEntry(
                  id: 'inspector',
                  dockable: false,
                  initialPlacement: inspectPlacement,
                  onPlacementChanged: (DockableToolbarPlacement p) {
                    setState(() => inspectPlacement = p);
                  },
                  builder:
                      (BuildContext context, DockableToolbarOrientation o) {
                        return _InspectorPanel(orientation: o);
                      },
                ),
            ],
          ),
        ),
      ],
    );
  }
}
```

## Core API

- `DockableToolbarSurface`
  - Root layout host for toolbars.
  - Input: `toolbars`, optional `controller`, optional `canvasPadding`, optional
    `onDockedInsetsChanged`.
- `DockableToolbarController`
  - Optional imperative API for updating the live placement of a mounted
    toolbar by id.
  - `setPlacement()` can move, dock, undock, or reorient an existing toolbar.
- `DockableToolbarEntry`
  - One toolbar descriptor.
  - Required: `id`, `builder`.
  - Optional: `dockable`, `initialPlacement`, `onPlacementChanged`,
    `showOrientationToggle`, `orientationToggleTooltip`.
- `DockableToolbarPlacement`
  - Position/orientation state (`offset`, `orientation`, optional `dockEdge`,
    optional `dockLane`).
  - `copyWith()` and `isDocked` simplify persistence and state updates.
- `DockableToolbarOrientation`
  - `horizontal` or `vertical`.
- `DockableToolbarDockEdge`
  - `left`, `right`, `top`, or `bottom`.

## Public API Guarantees

The supported package contract is intentionally small:

- Hosts implement panel UI with `DockableToolbarEntry.builder`.
- Hosts provide one `DockableToolbarController` to a `DockableToolbarSurface`
  when imperative moves are needed.
- Hosts persist and restore `DockableToolbarPlacement` as layout state.

All drag lifecycle handling, docking target resolution, runtime size sync, and
state reconciliation are internal implementation details and may change between
releases without direct replacement APIs.

## Behavior Notes

- Drop targets are shown only while dragging a dockable toolbar.
- Non-dockable toolbars always float, even if seeded with a docked placement.
- If `toolbars` is empty, the surface renders as a no-op host.
- Placement is preserved by `id` across list updates.
- `initialPlacement` seeds only newly introduced ids.
- `DockableToolbarController.setPlacement()` intentionally overrides the live
  placement of an already-mounted toolbar.

## Theming

`dockable_toolbar` supports app-wide and local theming via:

- `DockableToolbarThemeData` (`ThemeExtension`)
- `DockableToolbarTheme` (`InheritedTheme`)
- `ThemeData.withDockableToolbarTheme(...)` helper

### App-Wide Theme Registration

```dart
MaterialApp(
  theme: ThemeData.light().withDockableToolbarTheme(
    const DockableToolbarThemeData(
      frame: DockableToolbarFrameThemeData(
        backgroundColor: Color(0xFFF3F7FF),
        borderRadius: BorderRadius.all(Radius.circular(16)),
      ),
      grip: DockableToolbarGripThemeData(
        color: Color(0xFF2B3954),
      ),
      dropTarget: DockableToolbarDropTargetThemeData(
        thickness: 64,
        color: WidgetStatePropertyAll(Color(0x332B6CFF)),
      ),
    ),
  ),
  home: const ToolbarHost(),
);
```

### Local Override

Use `DockableToolbarTheme` to override just a subtree:

```dart
DockableToolbarTheme(
  data: const DockableToolbarThemeData(
    frame: DockableToolbarFrameThemeData(
      backgroundColor: Color(0xFFFFF4E6),
    ),
    orientationToggle: DockableToolbarOrientationToggleThemeData(
      backgroundColor: WidgetStatePropertyAll(Color(0x1A9E5F00)),
    ),
  ),
  child: DockableToolbarSurface(
    toolbars: [...],
  ),
)
```

### Padding Precedence

`DockableToolbarSurface.canvasPadding` remains supported, but if a local or
theme-extension `DockableToolbarThemeData.surface.canvasPadding` is provided,
that theme value takes precedence.

## Restoring Layouts

Persist each toolbar's latest `DockableToolbarPlacement` from
`onPlacementChanged`, then feed that value back into `initialPlacement` when a
toolbar id is introduced again later.

Use `DockableToolbarController` when you need to move a toolbar that is already
mounted without removing and re-adding it.

## Development

```bash
flutter analyze
flutter test
```
