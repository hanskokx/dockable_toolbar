import 'package:flutter/widgets.dart';

class ToolbarScrollableViewport extends StatelessWidget {
  const ToolbarScrollableViewport({
    super.key,
    required this.axis,
    required this.child,
    required this.indicatorColor,
  });

  final Axis axis;
  final Widget child;
  final Color indicatorColor;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: axis,
      physics: const ClampingScrollPhysics(),
      child: child,
    );
  }
}
