# dockable_toolbar example

A small paint editor built on `dockable_toolbar`:

- two toolbars that dock to any edge, one of which can be turned
- preview, color and history panels that float or dock to the sides, and can be
  resized, collapsed, closed and reopened
- placements saved with `toJson` and read back with `fromJson`
- a `DockableToolbarController` that resets the layout

```bash
flutter run -d macos   # or linux, windows, chrome
```
