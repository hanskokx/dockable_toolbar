import 'package:flutter/widgets.dart';

/// Fills the edges toolbars are docked to from end to end, however much of them
/// the toolbars take.
class DockStripsPainter extends CustomPainter {
  const DockStripsPainter({required this.strips, required this.color});

  /// Read when painting, which comes after the layout that fills it.
  final List<Rect> strips;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()..color = color;
    for (final Rect strip in strips) {
      if (!strip.isEmpty) canvas.drawRect(strip, paint);
    }
  }

  @override
  bool shouldRepaint(DockStripsPainter oldDelegate) => true;
}
