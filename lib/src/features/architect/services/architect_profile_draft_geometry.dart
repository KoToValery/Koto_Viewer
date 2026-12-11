import 'dart:math' as math;
import 'dart:ui';

import 'package:clipper2/clipper2.dart' as clip;

import '../models/architect_contour.dart';
import 'architect_polygon_geometry.dart';

enum ArchitectProfileShape { freeform, rectangle, circle, strip }

typedef ArchitectProfileStrip = ({
  List<Offset> outer,
  List<List<Offset>> holes,
});

class ArchitectProfileDraftGeometry {
  static List<Offset> rectangle(Offset first, Offset second) {
    final rect = Rect.fromPoints(first, second);
    return [rect.topLeft, rect.topRight, rect.bottomRight, rect.bottomLeft];
  }

  static List<Offset> circle(
    Offset center,
    Offset edge, {
    bool semicircle = false,
  }) {
    final radius = (edge - center).distance;
    final steps = semicircle ? 20 : 64;
    return [
      for (var i = 0; i < (semicircle ? steps + 1 : steps); i++)
        center +
            Offset.fromDirection(
              semicircle ? math.pi * (1 - i / steps) : 2 * math.pi * i / steps,
              radius,
            ),
    ];
  }

  /// Offsets both sides of the guide in one operation so corners do not
  /// overlap. A closed guide produces a single solid with an aperture.
  static ArchitectProfileStrip? strip(
    List<Offset> guide,
    double width, {
    required bool closed,
  }) {
    if (guide.length < (closed ? 3 : 2) ||
        !width.isFinite ||
        width <= 0 ||
        !guide.every((point) => point.isFinite)) {
      return null;
    }
    final loops = clip.Clipper.inflatePathsD(
      paths: [
        [for (final p in guide) clip.PointD(p.dx, p.dy)],
      ],
      delta: width / 2,
      joinType: clip.JoinType.miter,
      endType: closed ? clip.EndType.joined : clip.EndType.butt,
      precision: 6,
    );
    final outer = <List<Offset>>[];
    final holes = <List<Offset>>[];
    for (final loop in loops) {
      final points = [for (final p in loop) Offset(p.x, p.y)];
      final area = BimPolygonGeometry.signedArea(points);
      if (area.abs() < 1e-6) continue;
      (area > 0 ? outer : holes).add(points);
    }
    if (outer.length != 1 ||
        (closed && holes.isEmpty) ||
        !ArchitectContour.valid(outer.single, holes)) {
      return null;
    }
    return (outer: outer.single, holes: holes);
  }
}
