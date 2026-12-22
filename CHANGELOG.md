## 1.2.0

- Drop a panel on the middle of another to tab them together. Drag a tab away to
  make it a panel again.
- Drag the divider between two docked panels to resize them.
- `DockablePanelEntry.contentHeight` says how much room a panel's content needs.
  A shorter panel scrolls it.
- A docked toolbar's grip fades in while the pointer is over the toolbar. Set
  `DockableToolbarDockedThemeData.hideGripUntilHover` to false to keep it shown.
- `DockableToolbarPlacement` has new `flex`, `tabOf`, `tabIndex` and `activeTab`
  fields, saved with the rest.
- `DockableToolbarThemeData.panel` styles panel title bars and tabs, and can
  draw the tabs and buttons with your own widgets.

## 1.1.0

- `DockableToolbarEntry.expand` makes a docked toolbar fill its row or column.
- `DockableToolbarEntry.dragHandleBuilder` puts your own widget in place of the
  grip dots, built for the toolbar's orientation.
- A docked edge is now filled from end to end. Set
  `DockableToolbarDockedThemeData.stripColor` to change the color, or make it
  transparent to leave the edge unfilled.
- Fixed a floating toolbar being drawn under docked panels.

## 1.0.0

- Initial version
