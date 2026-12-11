import 'dart:math' as math;
import 'dart:ui';

import '../../bim_editing/geometry/bim_line_geometry.dart';
import '../rendering/architect_snap_helper.dart';

/// Snaps contour points to actual drawn geometry in the active plane.
class ArchitectProfileSnap {
  static ArchitectSnapResult resolve({
    required Offset raw,
    required double scale,
    Iterable<Offset> anchors = const [],
    Offset? closeAt,
    Iterable<List<Offset>> rings = const [],
    Iterable<Path> paths = const [],
    bool snapToGrid = false,
  }) {
    final radius = 12 / scale;
    if (closeAt != null && (raw - closeAt).distance <= radius) {
      return ArchitectSnapResult(
        point: closeAt,
        isSnapped: true,
        snapLabel: 'Endpoint',
      );
    }

    Offset? vertex;
    Offset? edge;
    var vertexGap = radius * .65;
    var edgeGap = radius;
    void considerVertex(Offset point) {
      final gap = (point - raw).distance;
      if (gap < vertexGap) {
        vertex = point;
        vertexGap = gap;
      }
    }

    void considerEdge(Offset point) {
      final gap = (point - raw).distance;
      if (gap < edgeGap) {
        edge = point;
        edgeGap = gap;
      }
    }

    for (final ring in rings) {
      for (final point in ring) {
        considerVertex(point);
      }
      final near = BimLineGeometry.insertion(ring, raw, closed: true);
      if (near != null) considerEdge(near.point);
    }

    final search = Rect.fromCircle(center: raw, radius: radius);
    for (final path in paths) {
      if (!path.getBounds().inflate(radius + 1e-9).contains(raw)) continue;
      for (final metric in path.computeMetrics()) {
        final start = metric.getTangentForOffset(0);
        final end = metric.getTangentForOffset(metric.length);
        if (start == null || end == null) continue;
        considerVertex(start.position);
        considerVertex(end.position);
        for (final (from, to) in BimLineGeometry.visibleMetricRanges(
          metric,
          search,
        )) {
          void visit(double from, double to, Tangent a, Tangent b) {
            final chord = (b.position - a.position).distance;
            final length = to - from;
            final epsilon = math.max(length * 1e-7, 1e-9);
            if (length - chord <= epsilon || length * scale <= .25) {
              final t = BimLineGeometry.parameter(raw, a.position, b.position);
              final near = metric.getTangentForOffset(from + t * length);
              if (near != null) considerEdge(near.position);
              return;
            }
            // A corner between two straight runs is their tangent intersection.
            final turn = BimLineGeometry.cross(a.vector, b.vector);
            if (turn.abs() > 1e-8) {
              final delta = b.position - a.position;
              final before = BimLineGeometry.cross(delta, b.vector) / turn;
              final after = BimLineGeometry.cross(a.vector, delta) / turn;
              if (before >= 0 &&
                  after >= 0 &&
                  (before + after - length).abs() <= epsilon) {
                final corner = a.position + a.vector * before;
                considerVertex(corner);
                considerEdge(BimLineGeometry.closest(raw, a.position, corner));
                considerEdge(BimLineGeometry.closest(raw, corner, b.position));
                return;
              }
            }
            final mid = (from + to) / 2;
            final tangent = metric.getTangentForOffset(mid);
            if (tangent == null || mid <= from || mid >= to) return;
            visit(from, mid, a, tangent);
            visit(mid, to, tangent, b);
          }

          final a = metric.getTangentForOffset(from);
          final b = metric.getTangentForOffset(to);
          if (a != null && b != null) visit(from, to, a, b);
        }
      }
    }
    if (vertex != null || edge != null) {
      return ArchitectSnapResult(
        point: vertex ?? edge!,
        isSnapped: true,
        snapLabel: vertex != null ? 'Vertex' : 'Nearest',
      );
    }

    final matches = <ArchitectSnapResult>[];
    final tolerance = 8 / scale;
    for (final anchor in anchors.toSet()) {
      final delta = raw - anchor;
      final guide = ArchitectSnapHelper.snapDirection(
        anchor: anchor,
        delta: delta,
        scale: scale,
      );
      final point = anchor + guide.point;
      if (!guide.isSnapped || (point - raw).distance > tolerance) continue;
      matches.add(
        ArchitectSnapResult(
          point: point,
          isSnapped: true,
          snapLabel: guide.snapLabel,
          magneticGuides: guide.magneticGuides,
        ),
      );
    }
    if (matches.length == 2) {
      final (a, b) = matches.first.magneticGuides.single;
      final (c, d) = matches.last.magneticGuides.single;
      final intersection = BimLineGeometry.intersection(a, b, c, d);
      if (intersection != null && (intersection - raw).distance <= tolerance) {
        return ArchitectSnapResult(
          point: intersection,
          isSnapped: true,
          snapLabel: 'Intersection',
          magneticGuides: [(a, b), (c, d)],
        );
      }
    }
    if (matches.isNotEmpty) {
      return matches.reduce(
        (a, b) =>
            (a.point - raw).distanceSquared <= (b.point - raw).distanceSquared
            ? a
            : b,
      );
    }
    return ArchitectSnapResult(
      point: snapToGrid
          ? Offset(
              (raw.dx / .005).round() * .005,
              (raw.dy / .005).round() * .005,
            )
          : raw,
    );
  }
}
