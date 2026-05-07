# dockable_toolbar

`dockable_toolbar` is a Flutter package for hosting any number of draggable
and optionally edge-dockable toolbars.

It provides:

- `DockableToolbarSurface` to coordinate toolbar layout, dragging, and docking.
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
  - Input: `toolbars`, optional `canvasPadding`, optional
    `onDockedInsetsChanged`.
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

## Behavior Notes

- Drop targets are shown only while dragging a dockable toolbar.
- Non-dockable toolbars always float, even if seeded with a docked placement.
- If `toolbars` is empty, the surface renders as a no-op host.
- Placement is preserved by `id` across list updates.

## Development

```bash
flutter analyze
flutter test
```
