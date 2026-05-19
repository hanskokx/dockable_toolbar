import 'package:flutter/widgets.dart';

class ToolbarGripDots extends StatelessWidget {
  const ToolbarGripDots({
    super.key,
    required this.axis,
    required this.color,
    required this.spacing,
    required this.longExtent,
    required this.shortExtent,
  });

  final Axis axis;
  final Color color;
  final double spacing;
  final double longExtent;
  final double shortExtent;

  @override
  Widget build(BuildContext context) {
    final bool isHorizontal = axis == Axis.horizontal;
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Flex(
        direction: axis,
        mainAxisSize: MainAxisSize.min,
        children: List<Widget>.generate(4, (int _) {
          return Container(
            width: isHorizontal ? longExtent : shortExtent,
            height: isHorizontal ? shortExtent : longExtent,
            margin: isHorizontal
                ? EdgeInsets.symmetric(horizontal: spacing)
                : EdgeInsets.symmetric(vertical: spacing),
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(999),
            ),
          );
        }),
      ),
    );
  }
}
