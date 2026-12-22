# dockable_toolbar

![Toolbars and panels being docked and resized, and panels being tabbed, reordered and torn off](doc/demo.gif)

Toolbars and panels for Flutter that can be dragged about, docked to the edges
and put back where they were, like the ones in an image editor.

- **Toolbars** float, or dock to any edge and turn to fit it. Several on one
  edge sit side by side and wrap when it is full.
- **Panels** are titled boxes that float or dock to the left or right, and can
  be resized, collapsed and closed.
- **Your content** is laid out in the room the docks leave.
- **Layouts** convert to and from JSON, and can be changed from code.
- **Theming** through a `ThemeExtension` or an inherited theme.

Needs Flutter 3.47 or later.

The source and the issue tracker are on
[GitHub](https://github.com/hanskokx/dockable_toolbar).

## Install

```bash
flutter pub add dockable_toolbar
```

## Usage

Give `DockableToolbarSurface` a list of entries and, if you like, a `child` for
them to sit around. It needs bounded constraints, as the body of a `Scaffold`
has.

```dart
DockableToolbarSurface(
  toolbars: <DockableToolbarEntry>[
    DockableToolbarEntry(
      id: 'tools',
      dragHandleLabel: 'Move tools',
      builder: (context, orientation) => Flex(
        direction: orientation == DockableToolbarOrientation.horizontal
            ? Axis.horizontal
            : Axis.vertical,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          IconButton(onPressed: brush, icon: const Icon(Icons.brush)),
          IconButton(onPressed: undo, icon: const Icon(Icons.undo)),
        ],
      ),
    ),
    DockablePanelEntry(
      id: 'layers',
      title: 'Layers',
      initialPlacement: const DockableToolbarPlacement(
        offset: Offset.zero,
        orientation: DockableToolbarOrientation.vertical,
        dockEdge: DockableToolbarDockEdge.right,
      ),
      builder: (context, _) => const LayerList(),
    ),
  ],
  child: const EditorCanvas(),
)
```

The [example](https://github.com/hanskokx/dockable_toolbar/blob/main/example/lib/main.dart) is a small paint editor that uses all of
this.

## Toolbars

A `DockableToolbarEntry` needs an `id` and a `builder`. The surface remembers
where a toolbar is by its id, so entries can be added and removed at any time.

| Argument | What it does |
| --- | --- |
| `initialPlacement` | Where an id starts when it first appears. |
| `onPlacementChanged` | Called when the toolbar moves or changes. |
| `dockable` | `false` keeps it floating. |
| `showOrientationToggle` | A button that turns a floating toolbar. |
| `orientationToggleTooltip`, `dragHandleLabel` | Text for the button, and for screen readers on the grip. |

Size the content to what it needs (`mainAxisSize: MainAxisSize.min`). A toolbar
longer than the surface scrolls.

Held close to an edge (`dropTarget.thickness`, 24px), a toolbar takes its docked place there and the others make
room, so where you see it is where it stays.

A docked toolbar takes only the room it needs. With `expand: true` it takes
what is left of its row or column, sharing it with others that expand.

The grip shows dots. `dragHandleBuilder` builds your own widget instead, and
is given the toolbar's orientation:

```dart
dragHandleBuilder: (context, orientation) => MyGrip(
  columns: orientation == DockableToolbarOrientation.horizontal ? 2 : 4,
),
```

## Panels

A `DockablePanelEntry` goes in the same list. Its `builder` is given a box to
fill.

| Argument | What it does |
| --- | --- |
| `title` | Shown in the title bar, which is what drags the panel. |
| `initialSize`, `minSize` | Its size, and how small it can be made. |
| `contentHeight` | The room its content needs. A shorter panel scrolls it. |
| `onClose` | Adds a close button. Close the panel by leaving it out of the list. |
| `closeLabel`, `collapseLabel`, `expandLabel` | Tooltips of the buttons. |

- Panels docked to one side share its height, inside any toolbars docked there.
  With `resizablePanels: true` on the surface, drag the divider between two to
  change their shares.
- With `tabbedPanels: true`, drop a panel on another's title bar to make it a tab
  there, at the place a line marks. Anywhere else it docks or floats. Drag a tab away to make it a panel
  again.
- Over a column, a highlight shows the room a panel will take, and a line shows
  which neighbors it goes between. That order is part of the placement.
- Drag the inner edge of a docked column to change its width, or the corner of a
  floating panel to resize it.
- `builder` isn't called while a panel is collapsed, so keep state that has to
  last outside it.
- The floating panel last clicked is on top.

The package has no strings of its own: pass titles and labels in your app's
language.

## Saving a layout

Keep what `onPlacementChanged` gives you, and hand it back as
`initialPlacement` the next time:

```dart
onPlacementChanged: (placement) => store['tools'] = placement.toJson(),
initialPlacement:
    DockableToolbarPlacement.fromJson(store['tools']) ?? defaultPlacement,
```

`fromJson` returns null for anything `toJson` didn't write.

## Docking callbacks

`onDocked` is told the edge an entry has come to be docked to, and `onUndocked`
that it floats again. They say nothing about where an entry starts, and nothing
while it is being dragged.

```dart
DockableToolbarEntry(
  id: 'tools',
  onDocked: (edge) => log('docked $edge'),
  onUndocked: () => log('floating'),
  builder: (context, orientation) => MyTools(orientation: orientation),
)
```

## Moving things from code

`initialPlacement` only applies when an id first appears. To move something that
is already there, use a controller:

```dart
final controller = DockableToolbarController();

DockableToolbarSurface(controller: controller, toolbars: toolbars);

controller.setPlacement(id: 'tools', placement: defaultPlacement);
```

## Insets

The `child` already makes room for the docks. If you lay your content out
yourself, `onDockedInsetsChanged` tells you how much they take.

`canvasPadding` is the space kept from the edges of the surface. A
`canvasPadding` set in the theme takes precedence over it.

## Theming

Register a `DockableToolbarThemeData` for the whole app:

```dart
MaterialApp(
  theme: ThemeData.light().withDockableToolbarTheme(
    const DockableToolbarThemeData(
      frame: DockableToolbarFrameThemeData(
        backgroundColor: Color(0xFFF3F7FF),
        borderRadius: BorderRadius.all(Radius.circular(16)),
      ),
      grip: DockableToolbarGripThemeData(color: Color(0xFF2B3954)),
    ),
  ),
  home: const EditorPage(),
)
```

### Docked and floating

`docked` and `floating` say what differs between the two. Each takes a
`backgroundColor`, `borderRadius` and `border`, and falls back to `frame`.
`docked` also takes the `padding` between the docks and the edges of the
surface, and the `spacing` between neighbors:

```dart
const DockableToolbarThemeData(
  docked: DockableToolbarDockedThemeData(
    borderRadius: BorderRadius.all(Radius.circular(4)),
    padding: EdgeInsets.zero,
    spacing: 0,
  ),
  floating: DockableToolbarFloatingThemeData(
    border: BorderSide(color: Colors.indigo),
  ),
)
```

An edge with something docked to it is filled from end to end in the docked
background color. `DockableToolbarDockedThemeData.stripColor` changes that
color, and `Colors.transparent` turns the fill off.

With `hideGripUntilHover: true`, a docked toolbar's grip fades in while the
pointer is over the toolbar, where there is a mouse. Docked
panels and toolbars have no outline unless `docked.border` sets one.

### Panel title bars and tabs

`panel` styles a panel's title bar: `headerHeight`, `headerColor`,
`titleStyle`, `tabStyle`, `selectedTabStyle`, `indicatorColor` and `iconColor`.
To use your app's own widgets, give it builders. The package still handles
tapping and dragging the tabs.

```dart
DockableToolbarThemeData(
  panel: DockableToolbarPanelThemeData(
    tabBuilder: (context, panel, selected) =>
        MyTab(panel.title, selected: selected),
    buttonBuilder: (context, button, label, onPressed) =>
        MyIconButton(button, tooltip: label, onPressed: onPressed),
  ),
)
```

### Animation

Things glide to their new places, and blend between their docked and floating
looks. `animationDuration` and `animationCurve` set how; `Duration.zero` turns it
off, as does the system's reduced motion setting.

Or wrap a subtree in `DockableToolbarTheme(data: ..., child: ...)`.
