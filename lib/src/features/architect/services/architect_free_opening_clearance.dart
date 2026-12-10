import 'dart:ui';

import '../../bim_editing/geometry/bim_line_geometry.dart';
import '../models/architect_elements.dart';
import '../models/architect_project.dart';
import 'architect_polygon_geometry.dart';

class ArchitectFreeOpeningClearance {
  final String openingId, wallId;
  final Offset start, end;

  const ArchitectFreeOpeningClearance(
    this.openingId,
    this.wallId,
    this.start,
    this.end,
  );

  String get key => 'free-opening:$openingId:$wallId';
  double get distance => (end - start).distance;

  static List<ArchitectFreeOpeningClearance> forOpening(
    ArchitectProject project,
    ArchitectOpening opening,
  ) {
    if (opening.boundary.length < 3) return const [];
    final nearest = <(bool, bool), ArchitectFreeOpeningClearance>{};
    for (final wall in project.activeStorey.walls) {
      if (!project.isElementVisible(wall.id, ArchitectLayer.wallLayerId)) {
        continue;
      }
      final outline = wall.polygonCorners;
      if (outline.length < 3) continue;
      final (start, end) = closestPoints(opening.boundary, outline);
      var delta = end - start;
      if (delta.distance <= 1e-6) {
        // A touching wall still ranks first on its side and hides the gap.
        final center = opening.centroid;
        var best = double.infinity;
        for (var i = 0; i < outline.length; i++) {
          final direction =
              BimLineGeometry.closest(
                center,
                outline[i],
                outline[(i + 1) % outline.length],
              ) -
              center;
          if (direction.distanceSquared < best) {
            best = direction.distanceSquared;
            delta = direction;
          }
        }
      }
      final horizontal = delta.dx.abs() >= delta.dy.abs();
      final side = (horizontal, (horizontal ? delta.dx : delta.dy) > 0);
      final gap = ArchitectFreeOpeningClearance(
        opening.id,
        wall.id,
        start,
        end,
      );
      if (gap.distance < (nearest[side]?.distance ?? double.infinity)) {
        nearest[side] = gap;
      }
    }
    return nearest.values.where((gap) => gap.distance > 1e-6).toList();
  }

  /// The minimum distance between the two outlines, or zero when they meet.
  static (Offset, Offset) closestPoints(
    List<Offset> opening,
    List<Offset> wall,
  ) {
    if (opening.length < 3 || wall.length < 3)
      return (Offset.zero, Offset.zero);
    if ((Path()..addPolygon(wall, true)).contains(opening.first) ||
        (Path()..addPolygon(opening, true)).contains(wall.first)) {
      return (Offset.zero, Offset.zero);
    }
    var closest = (opening.first, wall.first);
    var best = double.infinity;
    for (var i = 0; i < opening.length; i++) {
      final a = opening[i], b = opening[(i + 1) % opening.length];
      for (var j = 0; j < wall.length; j++) {
        final c = wall[j], d = wall[(j + 1) % wall.length];
        if (ArchitectPolygonGeometry.segmentsIntersect(a, b, c, d)) {
          return (Offset.zero, Offset.zero);
        }
        for (final pair in [
          (a, BimLineGeometry.closest(a, c, d)),
          (b, BimLineGeometry.closest(b, c, d)),
          (BimLineGeometry.closest(c, a, b), c),
          (BimLineGeometry.closest(d, a, b), d),
        ]) {
          final distance = (pair.$2 - pair.$1).distanceSquared;
          if (distance < best) {
            best = distance;
            closest = pair;
          }
        }
      }
    }
    return closest;
  }
}
