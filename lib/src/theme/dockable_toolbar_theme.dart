import 'package:material_ui/material_ui.dart';

import 'dockable_toolbar_drop_target_theme.dart';
import 'dockable_toolbar_frame_theme.dart';
import 'dockable_toolbar_grip_theme.dart';
import 'dockable_toolbar_orientation_toggle_theme.dart';
import 'dockable_toolbar_panel_theme.dart';
import 'dockable_toolbar_style_theme.dart';
import 'dockable_toolbar_surface_theme.dart';

export 'dockable_toolbar_drop_target_theme.dart';
export 'dockable_toolbar_frame_theme.dart';
export 'dockable_toolbar_grip_theme.dart';
export 'dockable_toolbar_orientation_toggle_theme.dart';
export 'dockable_toolbar_panel_theme.dart';
export 'dockable_toolbar_style_theme.dart';
export 'dockable_toolbar_surface_theme.dart';

/// Inherited theme that exposes [DockableToolbarThemeData] in the widget tree.
class DockableToolbarTheme extends InheritedTheme {
  const DockableToolbarTheme({
    super.key,
    required this.data,
    required super.child,
  });

  /// Theme data exposed to descendants.
  final DockableToolbarThemeData data;

  /// Returns toolbar theme data resolved against the current [ColorScheme].
  static DockableToolbarThemeData of(BuildContext context) {
    final DockableToolbarThemeData base = DockableToolbarThemeData.fallback(
      Theme.of(context).colorScheme,
    );
    final DockableToolbarThemeData? override = maybeOf(context);
    return override == null ? base : base.merge(override);
  }

  /// Returns the nearest toolbar theme data in the tree, if any.
  static DockableToolbarThemeData? maybeOf(BuildContext context) {
    final DockableToolbarTheme? inherited = context
        .dependOnInheritedWidgetOfExactType<DockableToolbarTheme>();
    return inherited?.data ??
        Theme.of(context).extension<DockableToolbarThemeData>();
  }

  @override
  bool updateShouldNotify(DockableToolbarTheme oldWidget) {
    return data != oldWidget.data;
  }

  @override
  Widget wrap(BuildContext context, Widget child) {
    return DockableToolbarTheme(data: data, child: child);
  }
}

/// Visual configuration for dockable toolbar surface and chrome.
@immutable
class DockableToolbarThemeData
    extends ThemeExtension<DockableToolbarThemeData> {
  const DockableToolbarThemeData({
    this.surface,
    this.frame,
    this.grip,
    this.orientationToggle,
    this.dropTarget,
    this.docked,
    this.floating,
    this.panel,
    this.animationDuration,
    this.animationCurve,
  });

  /// Surface-level values like canvas padding and viewport indicators.
  final DockableToolbarSurfaceThemeData? surface;

  /// Frame shell values for the toolbar container.
  final DockableToolbarFrameThemeData? frame;

  /// Grip rail and dot values.
  final DockableToolbarGripThemeData? grip;

  /// Floating orientation toggle button values.
  final DockableToolbarOrientationToggleThemeData? orientationToggle;

  /// Drop target overlay values.
  final DockableToolbarDropTargetThemeData? dropTarget;

  /// What differs while docked.
  final DockableToolbarDockedThemeData? docked;

  /// What differs while floating.
  final DockableToolbarFloatingThemeData? floating;

  /// Panel title bars, tabs and buttons.
  final DockableToolbarPanelThemeData? panel;

  /// How long things take to move to a new place, and to change between their
  /// docked and floating looks. [Duration.zero] turns animation off.
  final Duration? animationDuration;
  final Curve? animationCurve;

  /// Creates defaults matching the package's current look for [scheme].
  factory DockableToolbarThemeData.fallback(ColorScheme scheme) {
    return DockableToolbarThemeData(
      surface: DockableToolbarSurfaceThemeData(
        canvasPadding: const EdgeInsets.all(8),
        scrollIndicatorColor: scheme.onSurface.withValues(alpha: 0.62),
      ),
      frame: DockableToolbarFrameThemeData(
        backgroundColor: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
        floatingInnerInset: 4,
        chromeInset: 2,
      ),
      grip: DockableToolbarGripThemeData(
        color: scheme.onSurface.withValues(alpha: 0.58),
        railExtent: 18,
        handleExtent: 14,
        floatingHorizontalMargin: const EdgeInsets.fromLTRB(4, 10, 0, 10),
        dockedHorizontalMargin: const EdgeInsets.fromLTRB(4, 6, 0, 6),
        floatingVerticalMargin: const EdgeInsets.fromLTRB(10, 4, 10, 0),
        dockedVerticalMargin: const EdgeInsets.fromLTRB(8, 4, 8, 0),
        dotSpacing: 1.5,
        dotLongExtent: 3,
        dotShortExtent: 2,
      ),
      orientationToggle: DockableToolbarOrientationToggleThemeData(
        railExtent: 38,
        railPadding: const EdgeInsets.all(6),
        iconSize: 16,
        buttonSize: const Size.square(26),
        backgroundColor: WidgetStatePropertyAll<Color?>(
          scheme.surface.withValues(alpha: 0.08),
        ),
        foregroundColor: WidgetStatePropertyAll<Color?>(
          scheme.onSurface.withValues(alpha: 0.86),
        ),
        borderColor: WidgetStatePropertyAll<Color?>(
          scheme.outline.withValues(alpha: 0.28),
        ),
        borderWidth: 1,
        borderRadius: BorderRadius.circular(5),
      ),
      animationDuration: const Duration(milliseconds: 200),
      animationCurve: Curves.easeOutCubic,
      floating: DockableToolbarFloatingThemeData(
        border: BorderSide(color: scheme.outline.withValues(alpha: 0.28)),
      ),
      dropTarget: DockableToolbarDropTargetThemeData(
        color: WidgetStatePropertyAll<Color?>(
          scheme.primary.withValues(alpha: 0.14),
        ),
        radius: const Radius.circular(10),
        thickness: 24,
      ),
    );
  }

  /// Returns the nearest toolbar theme data from context.
  static DockableToolbarThemeData of(BuildContext context) {
    return DockableToolbarTheme.of(context);
  }

  /// Returns the nearest toolbar theme data from context, if any.
  static DockableToolbarThemeData? maybeOf(BuildContext context) {
    return DockableToolbarTheme.maybeOf(context);
  }

  /// Returns a copy with selectively overridden fields.
  @override
  DockableToolbarThemeData copyWith({
    DockableToolbarSurfaceThemeData? surface,
    DockableToolbarFrameThemeData? frame,
    DockableToolbarGripThemeData? grip,
    DockableToolbarOrientationToggleThemeData? orientationToggle,
    DockableToolbarDropTargetThemeData? dropTarget,
    DockableToolbarDockedThemeData? docked,
    DockableToolbarFloatingThemeData? floating,
    DockableToolbarPanelThemeData? panel,
    Duration? animationDuration,
    Curve? animationCurve,
  }) {
    return DockableToolbarThemeData(
      surface: surface ?? this.surface,
      frame: frame ?? this.frame,
      grip: grip ?? this.grip,
      orientationToggle: orientationToggle ?? this.orientationToggle,
      dropTarget: dropTarget ?? this.dropTarget,
      docked: docked ?? this.docked,
      floating: floating ?? this.floating,
      panel: panel ?? this.panel,
      animationDuration: animationDuration ?? this.animationDuration,
      animationCurve: animationCurve ?? this.animationCurve,
    );
  }

  /// Merges non-null values from [other] into this theme data.
  DockableToolbarThemeData merge(DockableToolbarThemeData other) {
    return DockableToolbarThemeData(
      surface: (surface ?? const DockableToolbarSurfaceThemeData()).merge(
        other.surface,
      ),
      frame: (frame ?? const DockableToolbarFrameThemeData()).merge(
        other.frame,
      ),
      grip: (grip ?? const DockableToolbarGripThemeData()).merge(other.grip),
      orientationToggle:
          (orientationToggle ??
                  const DockableToolbarOrientationToggleThemeData())
              .merge(other.orientationToggle),
      dropTarget: (dropTarget ?? const DockableToolbarDropTargetThemeData())
          .merge(other.dropTarget),
      docked: (docked ?? const DockableToolbarDockedThemeData()).merge(
        other.docked,
      ),
      floating: (floating ?? const DockableToolbarFloatingThemeData()).merge(
        other.floating,
      ),
      panel: (panel ?? const DockableToolbarPanelThemeData()).merge(
        other.panel,
      ),
      animationDuration: other.animationDuration ?? animationDuration,
      animationCurve: other.animationCurve ?? animationCurve,
    );
  }

  @override
  DockableToolbarThemeData lerp(
    ThemeExtension<DockableToolbarThemeData>? other,
    double t,
  ) {
    if (other is! DockableToolbarThemeData) {
      return this;
    }
    return DockableToolbarThemeData(
      surface: DockableToolbarSurfaceThemeData.lerp(surface, other.surface, t),
      frame: DockableToolbarFrameThemeData.lerp(frame, other.frame, t),
      grip: DockableToolbarGripThemeData.lerp(grip, other.grip, t),
      orientationToggle: DockableToolbarOrientationToggleThemeData.lerp(
        orientationToggle,
        other.orientationToggle,
        t,
      ),
      dropTarget: DockableToolbarDropTargetThemeData.lerp(
        dropTarget,
        other.dropTarget,
        t,
      ),
      docked: DockableToolbarDockedThemeData.lerp(docked, other.docked, t),
      floating: DockableToolbarFloatingThemeData.lerp(
        floating,
        other.floating,
        t,
      ),
      panel: DockableToolbarPanelThemeData.lerp(panel, other.panel, t),
      animationDuration: t < 0.5 ? animationDuration : other.animationDuration,
      animationCurve: t < 0.5 ? animationCurve : other.animationCurve,
    );
  }
}

/// Helpers for wiring toolbar theme data into app [ThemeData].
extension DockableToolbarThemeDataThemeDataX on ThemeData {
  /// Returns this theme with [data] registered as a [ThemeExtension].
  ThemeData withDockableToolbarTheme(DockableToolbarThemeData data) {
    final List<ThemeExtension<dynamic>> values = extensions.values.toList(
      growable: true,
    );
    values.removeWhere(
      (ThemeExtension<dynamic> ext) => ext is DockableToolbarThemeData,
    );
    values.add(data);
    return copyWith(extensions: values);
  }

  /// Returns the registered toolbar theme extension, if present.
  DockableToolbarThemeData? get dockableToolbarTheme {
    return extension<DockableToolbarThemeData>();
  }
}
