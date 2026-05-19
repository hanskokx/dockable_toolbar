import 'package:flutter/widgets.dart';

class ToolbarGripDots extends StatelessWidget {
  const ToolbarGripDots({super.key, required this.axis, required this.color});

  final Axis axis;
  final Color color;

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
            width: isHorizontal ? 3 : 2,
            height: isHorizontal ? 2 : 3,
            margin: isHorizontal
                ? const EdgeInsets.symmetric(horizontal: 1.5)
                : const EdgeInsets.symmetric(vertical: 1.5),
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
