import 'dart:ui';

import '../models/mesh_3d.dart';
import 'cad_3d_feature_edges.dart';
import 'cad_3d_picking.dart';

typedef Cad3DPlacementPoint = ({Vector3 point, Offset position, bool onEdge});
typedef _ProjectedEdge = ({
  Vector3 start,
  Vector3 end,
  Offset from,
  Offset to,
  Rect screenBounds,
  double startDepth,
  double endDepth,
});

/// Snaps in screen pixels and returns the corresponding point in model metres.
class Cad3DEdgeSnap {
  final Mesh3D mesh;
  late final _edges = _featureEdges();
  Object? _viewKey;
  List<_ProjectedEdge> _projected = const [];

  Cad3DEdgeSnap(this.mesh);

  List<(Vector3, Vector3)> _featureEdges() {
    final masks = Cad3DFeatureEdges.masks(
      mesh.triangles,
      mesh.bounds.maxDimension,
    );
    final seen = <((double, double, double), (double, double, double))>{};
    final edges = <(Vector3, Vector3)>[];
    for (final triangle in mesh.triangles) {
      final mask = masks[triangle] ?? 0;
      if (mask == 0) continue;
      final vertices = [triangle.v0, triangle.v1, triangle.v2];
      for (var i = 0; i < 3; i++) {
        if (mask & (1 << i) == 0) continue;
        final a = vertices[i];
        final b = vertices[(i + 1) % 3];
        final start = (a.x, a.y, a.z);
        final end = (b.x, b.y, b.z);
        if (!seen.contains((end, start)) && seen.add((start, end))) {
          edges.add((a, b));
        }
      }
    }
    return edges;
  }

  void _updateProjection(Cad3DProjection view) {
    final camera = view.camera;
    final key = (
      view.viewport,
      view.filament,
      camera.yaw,
      camera.pitch,
      camera.zoom,
      camera.panOffset,
      camera.mode,
      camera.eyePosition,
    );
    if (key == _viewKey) return;
    _viewKey = key;
    _projected = [];
    for (final (start, end) in _edges) {
      final a = view.viewPoint(start);
      final b = view.viewPoint(end);
      final startDepth = view.depth(a);
      final endDepth = view.depth(b);
      if (startDepth < view.near ||
          startDepth >= view.far ||
          endDepth < view.near ||
          endDepth >= view.far) {
        continue;
      }
      final from = view.projectViewPoint(a);
      final to = view.projectViewPoint(b);
      _projected.add((
        start: start,
        end: end,
        from: from,
        to: to,
        screenBounds: Rect.fromPoints(from, to),
        startDepth: startDepth,
        endDepth: endDepth,
      ));
    }
  }

  Cad3DPlacementPoint? find(
    Cad3DProjection view,
    Offset aim, {
    required bool twoSided,
    double tolerance = 12,
  }) {
    final ray = view.rayAt(aim);
    if (ray == null) return null;
    _updateProjection(view);

    final candidates =
        <({double distance, double depth, Cad3DPlacementPoint target})>[];
    for (final edge in _projected) {
      final box = edge.screenBounds;
      if (aim.dx < box.left - tolerance ||
          aim.dx > box.right + tolerance ||
          aim.dy < box.top - tolerance ||
          aim.dy > box.bottom + tolerance) {
        continue;
      }
      final delta = edge.to - edge.from;
      final d2 = delta.distanceSquared;
      final along = d2 < 1e-10
          ? (edge.startDepth <= edge.endDepth ? 0.0 : 1.0)
          : (((aim - edge.from).dx * delta.dx +
                        (aim - edge.from).dy * delta.dy) /
                    d2)
                .clamp(0.0, 1.0);
      final position = edge.from + delta * along;
      final distance = (position - aim).distanceSquared;
      if (distance > tolerance * tolerance) continue;
      // Interpolating screen coordinates uniformly skews points on receding
      // edges. Weight each endpoint by its inverse camera depth.
      final a = (1 - along) / edge.startDepth;
      final b = along / edge.endDepth;
      final target = (
        point: edge.start + (edge.end - edge.start) * (b / (a + b)),
        position: position,
        onEdge: true,
      );
      candidates.add((distance: distance, depth: 1 / (a + b), target: target));
    }
    candidates.sort((a, b) {
      final byDistance = a.distance.compareTo(b.distance);
      return byDistance == 0 ? a.depth.compareTo(b.depth) : byDistance;
    });
    final depthTolerance = mesh.bounds.maxDimension * 1e-6 + 1e-7;
    for (final candidate in candidates) {
      final atEdge = view.rayAt(candidate.target.position);
      if (atEdge == null) continue;
      final front = atEdge.firstHit(mesh.triangles, twoSided: twoSided);
      if (front == null ||
          view.depth(view.viewPoint(front.point)) >=
              candidate.depth - depthTolerance) {
        return candidate.target;
      }
    }
    final hit = ray.firstHit(mesh.triangles, twoSided: twoSided);
    return hit == null
        ? null
        : (point: hit.point, position: aim, onEdge: false);
  }
}
