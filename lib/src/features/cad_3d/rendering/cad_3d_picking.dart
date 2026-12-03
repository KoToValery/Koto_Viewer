import 'dart:math' as math;
import 'dart:ui';

import '../models/mesh_3d.dart';
import 'cad_3d_camera.dart';

/// Projection shared by picking and annotations on the frame on screen.
class Cad3DProjection {
  final Cad3DCamera camera;
  final BoundingBox3D bounds;
  final Size viewport;
  final bool filament;

  Cad3DProjection({
    required this.camera,
    required this.bounds,
    required this.viewport,
    this.filament = false,
  });

  late final double _extent = math.max(bounds.maxDimension, 1e-4);
  late final double scale = viewport.shortestSide * .55 / _extent;
  late final double near = filament ? .05 * _extent / 20 : 12 / scale;
  late final double far = filament ? 10000 * _extent / 20 : double.infinity;
  late final Vector3 _center = bounds.center;

  Cad3DPickRay? rayAt(Offset position) => Cad3DPickRay.fromScreen(
    camera: camera,
    bounds: bounds,
    viewport: viewport,
    position: position,
    filament: filament,
  );

  Vector3 viewPoint(Vector3 point) => camera.transformVertex(point - _center);

  double depth(Vector3 viewPoint) => viewPoint.y + camera.cameraDist / scale;

  Offset? project(Vector3 point) {
    final view = viewPoint(point);
    final d = depth(view);
    if (!d.isFinite || d < near || d >= far) return null;
    return projectViewPoint(view);
  }

  Offset projectViewPoint(Vector3 view) {
    final focal = camera.cameraDist * camera.zoom / depth(view);
    return viewport.center(camera.panOffset) + Offset(view.x, -view.z) * focal;
  }
}

/// A pointer ray in model coordinates. Its parameter is forward camera depth.
class Cad3DPickRay {
  final Vector3 origin;
  final Vector3 direction;
  final double near;
  final double far;

  const Cad3DPickRay(this.origin, this.direction, this.near, this.far);

  static Cad3DPickRay? fromScreen({
    required Cad3DCamera camera,
    required BoundingBox3D bounds,
    required Size viewport,
    required Offset position,
    bool filament = false,
  }) {
    final extent = math.max(bounds.maxDimension, 1e-4);
    final scale = math.min(viewport.width, viewport.height) * .55 / extent;
    if (!scale.isFinite || scale <= 0) return null;
    final forward = camera.forwardVector;
    final pixel = position - viewport.center(Offset.zero) - camera.panOffset;
    final focal = camera.cameraDist * camera.zoom;
    if (!focal.isFinite || focal <= 0) return null;
    final origin =
        bounds.center +
        (camera.isFlyMode ? camera.eyePosition : Vector3.zero) -
        forward * (camera.cameraDist / scale);
    final direction =
        forward +
        camera.rightVector * (pixel.dx / focal) -
        camera.upVector * (pixel.dy / focal);
    return Cad3DPickRay(
      origin,
      direction,
      filament ? .05 * extent / 20 : 12 / scale,
      filament ? 10000 * extent / 20 : double.infinity,
    );
  }

  ({Triangle3D triangle, Vector3 point})? firstHit(
    Iterable<Triangle3D> triangles, {
    bool twoSided = false,
  }) {
    Triangle3D? closest;
    var closestDepth = far;
    for (final triangle in triangles) {
      final edge1 = triangle.v1 - triangle.v0;
      final edge2 = triangle.v2 - triangle.v0;
      final p = direction.cross(edge2);
      final determinant = edge1.dot(p);
      final doubleSided =
          twoSided ||
          triangle.isDoubleSided ||
          triangle.material?.doubleSided == true ||
          (triangle.color?.a ?? 1) < .99;
      if (doubleSided ? determinant.abs() < 1e-12 : determinant < 1e-12) {
        continue;
      }
      final fromVertex = origin - triangle.v0;
      final u = fromVertex.dot(p) / determinant;
      if (u < -1e-9 || u > 1 + 1e-9) continue;
      final q = fromVertex.cross(edge1);
      final v = direction.dot(q) / determinant;
      if (v < -1e-9 || u + v > 1 + 1e-9) continue;
      final depth = edge2.dot(q) / determinant;
      if (!depth.isFinite || depth < near || depth >= closestDepth) continue;
      closestDepth = depth;
      closest = triangle;
    }
    return closest == null
        ? null
        : (triangle: closest, point: origin + direction * closestDepth);
  }
}
