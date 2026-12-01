import 'dart:ui';

import '../../bim_editing/geometry/bim_polygon_geometry.dart';

/// Interior contours in the owner's coordinate space.
abstract final class ArchitectMaskRegions {
  static List<List<Offset>> fromJson(Object? value) {
    if (value is! List) return const [];
    final regions = <List<Offset>>[];
    for (final ring in value) {
      if (ring is! List || ring.length < 3 || ring.length > 2048) continue;
      final points = [
        for (final point in ring)
          if (point case [final num x, final num y])
            Offset(x.toDouble(), y.toDouble()),
      ];
      if (points.length == ring.length && BimPolygonGeometry.valid(points)) {
        regions.add(List.unmodifiable(points));
      }
    }
    return List.unmodifiable(regions);
  }

  static List<List<List<double>>> toJson(List<List<Offset>> regions) => [
    for (final ring in regions)
      [
        for (final point in ring) [point.dx, point.dy],
      ],
  ];

  static bool contains(List<List<Offset>> regions, Offset point) =>
      regions.any((ring) => BimPolygonGeometry.contains(ring, point));

  /// Union keeps overlapping exclusions hidden as a single area.
  static Path union(
    List<List<Offset>> regions,
    Offset Function(Offset) toTarget,
  ) {
    var path = Path();
    for (final ring in regions) {
      path = Path.combine(
        PathOperation.union,
        path,
        Path()..addPolygon(ring.map(toTarget).toList(), true),
      );
    }
    return path;
  }

  static Path subtract(
    Path visible,
    List<List<Offset>> regions,
    Offset Function(Offset) toTarget,
  ) => regions.isEmpty
      ? visible
      : Path.combine(
          PathOperation.difference,
          visible,
          union(regions, toTarget),
        );
}
