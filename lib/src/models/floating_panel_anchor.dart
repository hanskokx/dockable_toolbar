class FloatingAxisAnchor {
  const FloatingAxisAnchor({required this.fromEnd, required this.distance});

  final bool fromEnd;
  final double distance;
}

class FloatingPanelAnchor {
  const FloatingPanelAnchor({required this.horizontal, required this.vertical});

  final FloatingAxisAnchor horizontal;
  final FloatingAxisAnchor vertical;
}
