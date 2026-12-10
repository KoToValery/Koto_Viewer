import 'dart:math' as math;
import 'dart:ui';

import 'package:clipper2/clipper2.dart' as clip;

import '../../bim_editing/geometry/bim_line_geometry.dart';
import '../../bim_editing/geometry/bim_polygon_geometry.dart';
import '../models/architect_elements.dart';
import '../models/architect_material_layer.dart';
import '../models/architect_wall.dart';
import 'architect_wall_geometry.dart';
import 'architect_wall_network.dart';

typedef _Edge = ({double start, double end, double near, double far});

/// Exterior opening chains follow uninterrupted faces of the joined wall core.
abstract final class ArchitectFacadeOpeningDimensions {
  static const _epsilon = 1e-6;
  static final _outlineCache = Expando<Map<Offset, List<(Offset, Offset)>>>();

  static List<List<double>> runs({
    required ArchitectDimension dimension,
    required List<ArchitectWall> walls,
    required Offset outward,
    required double low,
    required double high,
  }) {
    final anchors = dimension.anchors.where((a) => a.feature == 'opening');
    final u = dimension.unitVector;
    double along(Offset p) => BimLineGeometry.dot(p - dimension.startPoint, u);
    if (walls.isEmpty) {
      // Older chains can carry explicit jambs without any source walls.
      return anchors.isEmpty
          ? []
          : [
              [low, ...anchors.map((a) => along(a.point)), high],
            ];
    }
    final hosts = walls
        .where(
          (wall) =>
              wall.location != ArchitectWallLocation.interior &&
              !wall.isCurved &&
              wall.length > _epsilon &&
              BimLineGeometry.dot(wall.unitVector, u).abs() > .9999 &&
              (wall.doors.isNotEmpty || wall.windows.isNotEmpty),
        )
        .toList();
    if (hosts.isEmpty) return [];

    double depth(Offset p) =>
        BimLineGeometry.dot(p - dimension.startPoint, outward);
    final axis = u.dx < -_epsilon || (u.dx.abs() <= _epsilon && u.dy < 0)
        ? -u
        : u;
    final outline = (_outlineCache[walls] ??= {}).putIfAbsent(
      axis,
      () => _coreOutline(walls, axis),
    );
    final edges = <_Edge, (Offset, Offset)>{};
    for (final (a, b) in outline) {
      final x = along(a), y = along(b);
      if ((x - y).abs() <= _epsilon) continue;
      edges[x < y
          ? (start: x, end: y, near: depth(a), far: depth(b))
          : (start: y, end: x, near: depth(b), far: depth(a))] = (
        a,
        b,
      );
    }

    double depthAt(_Edge edge, double position) =>
        edge.near +
        (edge.far - edge.near) *
            (position - edge.start) /
            (edge.end - edge.start);
    bool visible(_Edge face, double left, double right) => !edges.keys.any((
      edge,
    ) {
      final start = math.max(left, edge.start), end = math.min(right, edge.end);
      return end - start > _epsilon &&
          (depthAt(edge, start) > depthAt(face, start) + _epsilon ||
              depthAt(edge, end) > depthAt(face, end) + _epsilon);
    });

    final selectedOpenings = anchors.map((a) => a.elementId).toSet();
    final jambs = <_Edge, List<double>>{};
    final selectedFaces = <_Edge>{};
    for (final wall in hosts) {
      final n = BimLineGeometry.dot(wall.normalVector, outward) >= 0
          ? wall.normalVector
          : -wall.normalVector;
      final faceOrigin = wall.coreCenterStart + n * (wall.coreThickness / 2);
      final faces = edges.entries
          .where(
            (edge) =>
                BimLineGeometry.dot(edge.value.$1 - faceOrigin, n).abs() <=
                    _epsilon &&
                BimLineGeometry.dot(edge.value.$2 - faceOrigin, n).abs() <=
                    _epsilon,
          )
          .map((edge) => edge.key)
          .toList();
      for (final (id, ratio, width) in [
        ...wall.doors.map((d) => (d.id, d.offsetRatio, d.width)),
        ...wall.windows.map((w) => (w.id, w.offsetRatio, w.width)),
      ]) {
        final center = along(
          wall.centerStart + wall.unitVector * (ratio * wall.length),
        );
        final half = width / 2 * BimLineGeometry.dot(wall.unitVector, u).abs();
        final left = center - half, right = center + half;
        final face = faces
            .where(
              (edge) =>
                  left >= edge.start - _epsilon && right <= edge.end + _epsilon,
            )
            .firstOrNull;
        if (face == null || !visible(face, left, right)) continue;
        (jambs[face] ??= []).addAll([left, right]);
        if (selectedOpenings.contains(id) ||
            left >= low - _epsilon && right <= high + _epsilon) {
          selectedFaces.add(face);
        }
      }
    }
    return [
      for (final face in selectedFaces) [face.start, ...jambs[face]!, face.end],
    ];
  }

  static List<(Offset, Offset)> _coreOutline(
    List<ArchitectWall> walls,
    Offset axis,
  ) {
    // Clip in facade coordinates so coplanar faces round to the same line,
    // including wall networks rotated away from the model axes.
    final origin = walls.first.startPoint;
    final normal = Offset(-axis.dy, axis.dx);
    clip.PointD local(Offset p) => clip.PointD(
      BimLineGeometry.dot(p - origin, axis),
      BimLineGeometry.dot(p - origin, normal),
    );
    Offset world(clip.PointD p) => origin + axis * p.x + normal * p.y;
    final polygons = ArchitectWallNetwork.bodyPolygons(
      walls,
      faceOffsets: {
        for (final wall in walls)
          wall.id: ArchitectWallGeometry.coreFaceOffsets(wall),
      },
    );
    final clipper = clip.ClipperD(roundingDecimalPrecision: 8)
      ..preserveCollinear = false
      ..addSubjects([
        for (final points in polygons)
          if (points.length >= 3)
            [
              for (final p
                  in BimPolygonGeometry.signedArea(points) >= 0
                      ? points
                      : points.reversed)
                local(p),
            ],
      ]);
    final contours =
        clipper.executeClosed(clip.ClipType.union, clip.FillRule.nonZero) ?? [];
    return [
      for (final contour in contours)
        for (var i = 0; i < contour.length; i++)
          (world(contour[i]), world(contour[(i + 1) % contour.length])),
    ];
  }
}
