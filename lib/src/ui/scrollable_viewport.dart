import 'package:flutter/widgets.dart';

/// Scrolls a toolbar that is longer than the room it has, with a thumb to show
/// that there is more.
class ToolbarScrollableViewport extends StatefulWidget {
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
  State<ToolbarScrollableViewport> createState() =>
      _ToolbarScrollableViewportState();
}

class _ToolbarScrollableViewportState extends State<ToolbarScrollableViewport> {
  final ScrollController _controller = ScrollController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScrollConfiguration(
      // Desktop adds a scrollbar of its own, which would double this one.
      behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
      child: RawScrollbar(
        controller: _controller,
        thumbVisibility: true,
        thumbColor: widget.indicatorColor,
        thickness: 2,
        radius: const Radius.circular(1),
        child: SingleChildScrollView(
          controller: _controller,
          scrollDirection: widget.axis,
          physics: const ClampingScrollPhysics(),
          child: widget.child,
        ),
      ),
    );
  }
}
