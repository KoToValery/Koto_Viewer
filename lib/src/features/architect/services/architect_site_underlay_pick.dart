import 'dart:math' as math;
import 'dart:ui';

import '../../bim_editing/geometry/bim_coordinate_frame.dart';
import '../../bim_editing/geometry/bim_line_geometry.dart';
import '../../bim_editing/geometry/bim_polygon_geometry.dart';
import '../../dxf_viewer/models/dxf_models.dart';
import '../../dxf_viewer/rendering/dxf_segment_snap.dart';
import '../models/architect_site_parcel.dart';
import 'architect_underlay_clip.dart';

class ArchitectSiteBoundarySide {
  final List<Offset> points;
  final Offset snapPoint;

  const ArchitectSiteBoundarySide(this.points, this.snapPoint);
}

abstract final class ArchitectSiteUnderlayPick {
  // Only absorb numerical noise introduced by CAD transforms and sampling.
  static const endpointTolerance = BimPolygonGeometry.epsilon;

  static bool sameEndpoint(Offset a, Offset b) =>
      (a - b).distanceSquared <= endpointTolerance * endpointTolerance;

  /// Follow the single continuation at each real endpoint. A branch or a gap
  /// is left for the user to resolve through side or point picks.
  static ArchitectSiteParcel? traceContour(
    ArchitectSiteBoundarySide seed,
    List<ArchitectSiteBoundarySide> Function(Offset) atEndpoint,
  ) {
    const maxPointsIncludingClosure = 2049;
    final points = [...seed.points];
    final interiors = {for (var i = 1; i < points.length - 1; i++) i};
    var previous = seed.points;
    while (!sameEndpoint(points.first, points.last)) {
      List<Offset>? continuation;
      for (final side in atEndpoint(points.last)) {
        final path = side.points;
        if (_samePath(previous, path)) continue;
        final forward = sameEndpoint(path.first, points.last);
        if (!forward && !sameEndpoint(path.last, points.last)) continue;
        if (continuation != null) return null;
        continuation = forward ? path : path.reversed.toList();
      }
      if (continuation == null ||
          points.length + continuation.length - 1 > maxPointsIncludingClosure) {
        return null;
      }
      for (var i = 1; i < continuation.length - 1; i++) {
        interiors.add(points.length + i - 1);
      }
      points.addAll(continuation.skip(1));
      previous = continuation;
    }

    if (!sameEndpoint(seed.points.first, seed.points.last) &&
        atEndpoint(points.first).any((side) {
          final path = side.points;
          return (sameEndpoint(path.first, points.first) ||
                  sameEndpoint(path.last, points.first)) &&
              !_samePath(seed.points, path) &&
              !_samePath(previous, path);
        })) {
      return null;
    }

    points.removeLast();
    return BimPolygonGeometry.valid(points)
        ? ArchitectSiteParcel(
            points,
            arcInteriorVertices: groupedInteriorVertices(points, interiors),
          )
        : null;
  }

  static bool _samePath(List<Offset> a, List<Offset> b) {
    if (a.length != b.length) return false;
    final forward = sameEndpoint(a.first, b.first);
    for (var i = 0; i < a.length; i++) {
      if (!sameEndpoint(a[i], b[forward ? i : b.length - 1 - i])) return false;
    }
    return true;
  }

  /// Keep CAD vertices verbatim. Group subdivided straight sides and gradual,
  /// consistently turning runs so a setback can be assigned to a whole side.
  static Set<int> groupedInteriorVertices(
    List<Offset> vertices,
    Set<int> native,
  ) {
    final n = vertices.length;
    final turns = List<int>.filled(n, 0);
    final straight = <int>{};
    for (var i = 0; i < n; i++) {
      if (native.contains(i) ||
          native.contains((i - 1 + n) % n) ||
          native.contains((i + 1) % n)) {
        continue;
      }
      final incoming = vertices[i] - vertices[(i - 1 + n) % n];
      final outgoing = vertices[(i + 1) % n] - vertices[i];
      final angle = math.atan2(
        BimLineGeometry.cross(incoming, outgoing),
        BimLineGeometry.dot(incoming, outgoing),
      );
      if (angle.abs() <= 1e-8) {
        straight.add(i);
      } else if (angle.abs() <= math.pi / 12 &&
          math.max(incoming.distance, outgoing.distance) <=
              3 * math.min(incoming.distance, outgoing.distance)) {
        turns[i] = angle.isNegative ? -1 : 1;
      }
    }
    return {
      ...native,
      ...straight,
      for (var i = 0; i < n; i++)
        if (turns[i] != 0 &&
            (turns[i] == turns[(i - 1 + n) % n] ||
                turns[i] == turns[(i + 1) % n]))
          i,
    };
  }

  /// Query actual visible segments. Finite edges and their visible endpoints
  /// are the entire candidate set, even when drawing guides are active.
  static List<ArchitectSiteSegment> nearby({
    required DxfDocument document,
    required BimCoordinateFrame frame,
    required Offset point,
    required double tolerance,
    required Map<String, bool> visibility,
    List<Offset>? mask,
  }) => [
    for (final side in _nearby(
      document: document,
      frame: frame,
      point: point,
      tolerance: tolerance,
      visibility: visibility,
      mask: mask,
    ))
      (side.points.first, side.points.last),
  ];

  static List<ArchitectSiteBoundarySide> nearbySides({
    required DxfDocument document,
    required BimCoordinateFrame frame,
    required Offset point,
    required double tolerance,
    required Map<String, bool> visibility,
    List<Offset>? mask,
  }) => _nearby(
    document: document,
    frame: frame,
    point: point,
    tolerance: tolerance,
    visibility: visibility,
    mask: mask,
    curveTolerance: .001 * frame.unitsPerMeter,
  );

  static List<ArchitectSiteBoundarySide> _nearby({
    required DxfDocument document,
    required BimCoordinateFrame frame,
    required Offset point,
    required double tolerance,
    required Map<String, bool> visibility,
    required List<Offset>? mask,
    double? curveTolerance,
  }) {
    document.orBuildSpatialIndex;
    final candidates = <(double, ArchitectSiteBoundarySide)>[];
    final seen = <ArchitectSiteSegment>{};
    final paths = DxfSegmentSnap.nearbySides(
      document: document,
      point: frame.toCad(point),
      radius: tolerance * frame.unitsPerMeter,
      layerVisibility: visibility,
      curveTolerance: curveTolerance,
    );
    for (final path in paths) {
      for (var points in _visiblePaths(
        path.map(frame.toModel).toList(),
        mask,
      )) {
        final hit = BimLineGeometry.insertion(points, point);
        if (hit == null || hit.distance > tolerance) continue;
        if (points.length == 2) {
          final a = points.first, b = points.last;
          if ((b - a).distanceSquared < 1e-12) continue;
          if (a.dx > b.dx || (a.dx == b.dx && a.dy > b.dy)) points = [b, a];
          if (!seen.add((points.first, points.last))) continue;
        }
        candidates.add((
          hit.distance,
          ArchitectSiteBoundarySide(points, hit.point),
        ));
      }
    }
    candidates.sort((a, b) => a.$1.compareTo(b.$1));
    return [for (final (_, side) in candidates) side];
  }

  static Iterable<List<Offset>> _visiblePaths(
    List<Offset> points,
    List<Offset>? mask,
  ) sync* {
    if (mask == null || mask.length < 3) {
      yield points;
      return;
    }
    var visible = <Offset>[];
    final edges = [
      for (var i = 1; i < points.length; i++) (points[i - 1], points[i]),
    ];
    for (final (a, b) in ArchitectUnderlayClip.segments(edges, mask)) {
      if (visible.isEmpty || (visible.last - a).distanceSquared > 1e-16) {
        if (visible.isNotEmpty) yield visible;
        visible = [a];
      }
      visible.add(b);
    }
    if (visible.isNotEmpty) yield visible;
  }
}
