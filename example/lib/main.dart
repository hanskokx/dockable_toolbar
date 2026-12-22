import 'package:dockable_toolbar/dockable_toolbar.dart';
import 'package:material_ui/material_ui.dart';

void main() => runApp(const ExampleApp());

/// Docked toolbars and panels sit flush, with slightly rounded corners.
/// Floating ones keep the default look.
const DockableToolbarThemeData _toolbarTheme = DockableToolbarThemeData(
  docked: DockableToolbarDockedThemeData(
    borderRadius: BorderRadius.all(Radius.circular(4)),
    padding: EdgeInsets.zero,
    spacing: 0,
    hideGripUntilHover: true,
  ),
);

class ExampleApp extends StatelessWidget {
  const ExampleApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'dockable_toolbar example',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(colorSchemeSeed: Colors.indigo)
        .withDockableToolbarTheme(_toolbarTheme),
    darkTheme: ThemeData(
      colorSchemeSeed: Colors.indigo,
      brightness: Brightness.dark,
    ).withDockableToolbarTheme(_toolbarTheme),
    home: const EditorPage(),
  );
}

/// One line drawn on the canvas.
class Stroke {
  Stroke(this.color, this.width, Offset start) : points = <Offset>[start];

  final Color color;
  final double width;
  final List<Offset> points;
}

enum Tool { brush, eraser }

const List<Color> _swatches = <Color>[
  Colors.white,
  Colors.black,
  Colors.red,
  Colors.orange,
  Colors.yellow,
  Colors.green,
  Colors.blue,
  Colors.purple,
];

const Map<String, String> _panelTitles = <String, String>{
  'preview': 'Preview',
  'color': 'Color',
  'history': 'History',
};

/// Where everything starts, and where "Reset layout" puts it back.
const Map<String, DockableToolbarPlacement> _defaultLayout =
    <String, DockableToolbarPlacement>{
      'tools': DockableToolbarPlacement(
        offset: Offset.zero,
        orientation: DockableToolbarOrientation.vertical,
        dockEdge: DockableToolbarDockEdge.left,
      ),
      'brush': DockableToolbarPlacement(
        offset: Offset.zero,
        orientation: DockableToolbarOrientation.horizontal,
        dockEdge: DockableToolbarDockEdge.top,
      ),
      'preview': DockableToolbarPlacement(
        offset: Offset.zero,
        orientation: DockableToolbarOrientation.vertical,
        dockEdge: DockableToolbarDockEdge.right,
      ),
      'history': DockableToolbarPlacement(
        offset: Offset.zero,
        orientation: DockableToolbarOrientation.vertical,
        dockEdge: DockableToolbarDockEdge.right,
      ),
      'color': DockableToolbarPlacement(
        offset: Offset(120, 100),
        orientation: DockableToolbarOrientation.vertical,
        size: Size(240, 200),
      ),
    };

class EditorPage extends StatefulWidget {
  const EditorPage({super.key});

  @override
  State<EditorPage> createState() => _EditorPageState();
}

class _EditorPageState extends State<EditorPage> {
  final DockableToolbarController _controller = DockableToolbarController();

  /// The latest placement of everything, as JSON. An app would write this to
  /// disk and read it back at startup.
  final Map<String, Map<String, Object?>> _saved =
      <String, Map<String, Object?>>{};

  final Set<String> _openPanels = _panelTitles.keys.toSet();
  final List<Stroke> _strokes = <Stroke>[];
  Tool _tool = Tool.brush;
  Color _color = Colors.orange;
  double _width = 6;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  DockableToolbarPlacement _placement(String id) =>
      DockableToolbarPlacement.fromJson(_saved[id]) ?? _defaultLayout[id]!;

  void _save(String id, DockableToolbarPlacement placement) =>
      _saved[id] = placement.toJson();

  void _resetLayout() {
    _saved.clear();
    setState(() => _openPanels.addAll(_panelTitles.keys));
    // Moves what is already on screen. A panel that was closed starts from
    // its default anyway.
    for (final MapEntry<String, DockableToolbarPlacement> entry
        in _defaultLayout.entries) {
      _controller.setPlacement(id: entry.key, placement: entry.value);
    }
  }

  void _startStroke(Offset point) => setState(() {
    final Color color = _tool == Tool.eraser ? _Paper.color : _color;
    _strokes.add(Stroke(color, _width, point));
  });

  void _extendStroke(Offset point) =>
      setState(() => _strokes.last.points.add(point));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('dockable_toolbar'),
        actions: <Widget>[
          for (final MapEntry<String, String> panel in _panelTitles.entries)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: FilterChip(
                label: Text(panel.value),
                selected: _openPanels.contains(panel.key),
                onSelected: (bool open) => setState(() {
                  if (open) {
                    _openPanels.add(panel.key);
                  } else {
                    _openPanels.remove(panel.key);
                  }
                }),
              ),
            ),
          IconButton(
            tooltip: 'Reset layout',
            onPressed: _resetLayout,
            icon: const Icon(Icons.restart_alt),
          ),
        ],
      ),
      body: DockableToolbarSurface(
        controller: _controller,
        tabbedPanels: true,
        resizablePanels: true,
        toolbars: <DockableToolbarEntry>[
          DockableToolbarEntry(
            id: 'tools',
            dragHandleLabel: 'Move tools',
            orientationToggleTooltip: 'Turn tools',
            initialPlacement: _placement('tools'),
            onPlacementChanged: (DockableToolbarPlacement p) =>
                _save('tools', p),
            builder: (_, DockableToolbarOrientation orientation) =>
                _ToolButtons(
                  orientation: orientation,
                  tool: _tool,
                  onSelected: (Tool tool) => setState(() => _tool = tool),
                  onUndo: _strokes.isEmpty
                      ? null
                      : () => setState(_strokes.removeLast),
                ),
          ),
          DockableToolbarEntry(
            id: 'brush',
            dragHandleLabel: 'Move brush size',
            showOrientationToggle: false,
            initialPlacement: _placement('brush'),
            onPlacementChanged: (DockableToolbarPlacement p) =>
                _save('brush', p),
            builder: (_, DockableToolbarOrientation orientation) => _BrushSize(
              orientation: orientation,
              width: _width,
              onChanged: (double width) => setState(() => _width = width),
            ),
          ),
          for (final MapEntry<String, String> panel in _panelTitles.entries)
            if (_openPanels.contains(panel.key))
              DockablePanelEntry(
                id: panel.key,
                title: panel.value,
                contentHeight: panel.key == 'color' ? 280 : null,
                dragHandleLabel: 'Move ${panel.value}',
                closeLabel: 'Close',
                collapseLabel: 'Collapse',
                expandLabel: 'Expand',
                initialPlacement: _placement(panel.key),
                onPlacementChanged: (DockableToolbarPlacement p) =>
                    _save(panel.key, p),
                onClose: () => setState(() => _openPanels.remove(panel.key)),
                builder: (_, _) => switch (panel.key) {
                  'preview' => _Preview(strokes: _strokes),
                  'color' => _Swatches(
                    selected: _color,
                    onSelected: (Color color) => setState(() {
                      _color = color;
                      _tool = Tool.brush;
                    }),
                  ),
                  _ => _History(strokes: _strokes),
                },
              ),
        ],
        child: GestureDetector(
          key: const ValueKey<String>('canvas'),
          onPanStart: (DragStartDetails d) => _startStroke(d.localPosition),
          onPanUpdate: (DragUpdateDetails d) => _extendStroke(d.localPosition),
          child: ClipRect(
            child: CustomPaint(
              painter: _Paper(_strokes),
              child: const SizedBox.expand(),
            ),
          ),
        ),
      ),
    );
  }
}

/// A toolbar's content lays itself out along the orientation it is given, and
/// takes no more room than it needs.
class _ToolButtons extends StatelessWidget {
  const _ToolButtons({
    required this.orientation,
    required this.tool,
    required this.onSelected,
    required this.onUndo,
  });

  final DockableToolbarOrientation orientation;
  final Tool tool;
  final ValueChanged<Tool> onSelected;
  final VoidCallback? onUndo;

  @override
  Widget build(BuildContext context) => Flex(
    direction: orientation == DockableToolbarOrientation.horizontal
        ? Axis.horizontal
        : Axis.vertical,
    mainAxisSize: MainAxisSize.min,
    children: <Widget>[
      IconButton(
        tooltip: 'Brush',
        isSelected: tool == Tool.brush,
        onPressed: () => onSelected(Tool.brush),
        icon: const Icon(Icons.brush),
      ),
      IconButton(
        tooltip: 'Eraser',
        isSelected: tool == Tool.eraser,
        onPressed: () => onSelected(Tool.eraser),
        icon: const Icon(Icons.cleaning_services),
      ),
      IconButton(
        tooltip: 'Undo',
        onPressed: onUndo,
        icon: const Icon(Icons.undo),
      ),
    ],
  );
}

class _BrushSize extends StatelessWidget {
  const _BrushSize({
    required this.orientation,
    required this.width,
    required this.onChanged,
  });

  final DockableToolbarOrientation orientation;
  final double width;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) => RotatedBox(
    quarterTurns: orientation == DockableToolbarOrientation.horizontal ? 0 : 3,
    child: SizedBox(
      width: 180,
      height: 40,
      child: Slider(
        min: 1,
        max: 30,
        value: width,
        label: 'Brush size',
        onChanged: onChanged,
      ),
    ),
  );
}

/// Panel content fills the box it is given.
class _Preview extends StatelessWidget {
  const _Preview({required this.strokes});

  final List<Stroke> strokes;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(8),
    child: FittedBox(
      child: SizedBox(
        width: 800,
        height: 600,
        child: ClipRect(child: CustomPaint(painter: _Paper(strokes))),
      ),
    ),
  );
}

class _Swatches extends StatelessWidget {
  const _Swatches({required this.selected, required this.onSelected});

  final Color selected;
  final ValueChanged<Color> onSelected;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.all(8),
    child: Wrap(
      spacing: 8,
      runSpacing: 8,
      children: <Widget>[
        for (final Color color in _swatches)
          InkWell(
            onTap: () => onSelected(color),
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: color,
                border: Border.all(
                  width: color == selected ? 3 : 1,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

class _History extends StatelessWidget {
  const _History({required this.strokes});

  final List<Stroke> strokes;

  @override
  Widget build(BuildContext context) => ListView.builder(
    itemCount: strokes.length,
    itemBuilder: (_, int index) => ListTile(
      dense: true,
      leading: Icon(Icons.gesture, color: strokes[index].color),
      title: Text('Stroke ${index + 1}'),
    ),
  );
}

class _Paper extends CustomPainter {
  const _Paper(this.strokes);

  static const Color color = Color(0xff303848);

  final List<Stroke> strokes;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = color);
    for (final Stroke stroke in strokes) {
      final Path path = Path()
        ..moveTo(stroke.points.first.dx, stroke.points.first.dy);
      for (final Offset point in stroke.points) {
        path.lineTo(point.dx, point.dy);
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = stroke.color
          ..strokeWidth = stroke.width
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..style = PaintingStyle.stroke,
      );
    }
  }

  // The list is edited in place, so it can't be compared with the old one.
  @override
  bool shouldRepaint(_Paper oldDelegate) => true;
}
