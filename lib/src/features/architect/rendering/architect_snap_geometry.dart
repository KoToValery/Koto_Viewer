import '../services/architect_decorative_geometry.dart';
import '../services/architect_ellipse_geometry.dart';
import '../services/architect_overhang_detector.dart';
import '../services/architect_roof_junctions.dart';
import '../services/architect_roof_geometry.dart';
import 'architect_panel_roof_geometry.dart';
import 'architect_path_solid.dart';
import 'architect_roof_painter_helper.dart';
import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/widgets.dart' show Matrix4;
import '../../bim_editing/scene/bim_point_index.dart';
import '../../bim_editing/scene/bim_bounds_index.dart';
import '../models/architect_column.dart';
import '../models/architect_contour.dart';
import '../models/architect_elements.dart';
import '../models/architect_project.dart';
import '../../bim_editing/geometry/bim_line_geometry.dart';
import 'architect_wall_geometry.dart';

typedef ArchitectSnapPoint = ({Offset point, String label, String owner});
typedef ArchitectSnapEdge = ({Offset a, Offset b, String owner});
typedef ArchitectSnapCircle = ({Offset center, double radius, String owner});

/// Immutable drawing geometry shared by every placement and editing tool.
class ArchitectSnapGeometry {
  static final _cache = Expando<ArchitectSnapGeometry>();
  static final _coreCache = Expando<ArchitectSnapGeometry>();
  final _index = BimPointIndex<ArchitectSnapPoint>();
  final _edgeIndex = BimBoundsIndex<ArchitectSnapEdge>();
  final _circleIndex = BimBoundsIndex<ArchitectSnapCircle>();
  final List<ArchitectSnapEdge> edges = [];
  final List<(Offset, Offset)> roofRidges = [];

  /// Logical straight edges, excluding wall end caps and curve tessellation.
  final Set<ArchitectSnapEdge> midpointEdges = {};
  final List<ArchitectSnapCircle> circles = [];
  final List<ArchitectSnapPoint> alignmentPoints = [];

  static ArchitectSnapGeometry of(
    ArchitectProject project, {
    bool wallCoresOnly = true,
  }) => wallCoresOnly
      ? (_coreCache[project] ??= ArchitectSnapGeometry._(
          project,
          wallCoresOnly: true,
        ))
      : (_cache[project] ??= ArchitectSnapGeometry._(
          project,
          wallCoresOnly: false,
        ));

  /// Adds the visible elevation or section outlines to its 2D drawing layer.
  static ArchitectSnapGeometry forProjection(
    ArchitectProject drawing,
    Map<String, Path> paths, {
    Iterable<Path> visibleFaces = const [],
  }) => ArchitectSnapGeometry._(
    drawing,
    projectedPaths: paths,
    projectedFaces: visibleFaces,
  );

  ArchitectSnapGeometry._(
    ArchitectProject project, {
    bool wallCoresOnly = true,
    Map<String, Path> projectedPaths = const {},
    Iterable<Path> projectedFaces = const [],
  }) {
    void point(Offset p, String label, String owner) {
      if (!p.dx.isFinite || !p.dy.isFinite) return;
      final value = (point: p, label: label, owner: owner);
      _index.add(p, value);
      if (label != 'Midpoint') alignmentPoints.add(value);
    }

    void edge(Offset a, Offset b, String owner, {bool includeMidpoint = true}) {
      if ((b - a).distanceSquared < 1e-16) return;
      edges.add((a: a, b: b, owner: owner));
      if (includeMidpoint) midpointEdges.add((a: a, b: b, owner: owner));
      point(a, 'Endpoint', owner);
      point(b, 'Endpoint', owner);
      if (includeMidpoint && (b - a).distance > 0.45) {
        point((a + b) / 2, 'Midpoint', owner);
      }
    }

    void polygon(List<Offset> vertices, String owner) {
      for (var i = 0; i < vertices.length; i++) {
        edge(vertices[i], vertices[(i + 1) % vertices.length], owner);
      }
    }

    void wallBox(List<Offset> corners, String owner) {
      for (var i = 0; i < corners.length; i++) {
        // Indices 1 and 3 are short wall end-caps whose center is already the wall axis Endpoint.
        final isEndCap = corners.length == 4 && (i == 1 || i == 3);
        edge(
          corners[i],
          corners[(i + 1) % corners.length],
          owner,
          includeMidpoint: !isEndCap,
        );
      }
    }

    void circle(Offset center, double radius, String owner) {
      point(center, 'Center', owner);
      if (radius <= 0) return;
      circles.add((center: center, radius: radius, owner: owner));
      for (final u in const [
        Offset(1, 0),
        Offset(0, 1),
        Offset(-1, 0),
        Offset(0, -1),
      ]) {
        point(center + u * radius, 'Quadrant', owner);
      }
    }

    void arcQuadrants(ArchitectWallArc arc, String owner) {
      final c = arc.center;
      final r = arc.radius;
      final a0 = arc.startAngle;
      final sweep = arc.sweep;
      const twoPi = 2 * math.pi;
      for (var i = 0; i < 4; i++) {
        final theta = i * math.pi / 2;
        final diff = sweep >= 0 ? (theta - a0) % twoPi : (a0 - theta) % twoPi;
        final normDiff = diff < 0 ? diff + twoPi : diff;
        if (normDiff <= sweep.abs() + 1e-6) {
          point(
            c + Offset(math.cos(theta), math.sin(theta)) * r,
            'Quadrant',
            owner,
          );
        }
      }
    }

    void polyline(
      List<Offset> points,
      String owner, {
      bool closed = false,
      bool includeMidpoint = true,
    }) {
      if (points.isEmpty) return;
      if (closed && points.length >= 3) {
        for (var i = 0; i < points.length; i++) {
          edge(
            points[i],
            points[(i + 1) % points.length],
            owner,
            includeMidpoint: includeMidpoint,
          );
        }
        return;
      }
      for (var i = 0; i < points.length; i++) {
        point(points[i], 'Vertex', owner);
        if (i > 0) {
          edge(
            points[i - 1],
            points[i],
            owner,
            includeMidpoint: includeMidpoint,
          );
        }
      }
    }

    void offsetBody(
      List<Offset> points,
      double halfWidth,
      String owner, {
      bool closed = false,
    }) {
      if (points.length < 2 || halfWidth <= 1e-4) return;
      final left = ArchitectPathway.offsetChain(
        points,
        halfWidth,
        closed: closed,
      );
      final right = ArchitectPathway.offsetChain(
        points,
        -halfWidth,
        closed: closed,
      );
      if (closed) {
        if (left.length >= 3) polygon(left, owner);
        if (right.length >= 3) polygon(right, owner);
      } else {
        final poly = [...left, ...right.reversed];
        if (poly.length >= 3) polygon(poly, owner);
      }
    }

    final floor = project.activeStorey;
    final activeIdx = project.storeys.indexWhere((s) => s.id == floor.id);
    final siteBuildingStorey = floor.isSite
        ? (project.groundBuildingStorey ??
              project.storeys
                  .where(
                    (s) =>
                        s.isBuildingStorey &&
                        s.elevation >= -0.5 - 1e-4 &&
                        (s.walls.isNotEmpty ||
                            s.slabs.isNotEmpty ||
                            s.columns.isNotEmpty ||
                            s.beams.isNotEmpty ||
                            s.stairs.isNotEmpty ||
                            s.openings.isNotEmpty ||
                            s.zones.isNotEmpty),
                  )
                  .fold<ArchitectStorey?>(
                    null,
                    (best, s) =>
                        best == null || s.elevation < best.elevation ? s : best,
                  ) ??
              project.highestWallStorey)
        : null;
    var referenceWalls = floor.walls.isNotEmpty
        ? floor.walls
        : (floor.isRoof
              ? (project.highestWallStorey?.walls ?? const [])
              : (floor.isSite
                    ? (siteBuildingStorey?.walls ?? const [])
                    : (activeIdx > 0
                          ? project.storeys[activeIdx - 1].walls
                          : floor.walls)));
    if (wallCoresOnly && !floor.isSite) {
      referenceWalls = ArchitectWallGeometry.coreWalls(referenceWalls);
    } else {
      referenceWalls = ArchitectWallGeometry.planWalls(referenceWalls);
    }

    for (final wall in referenceWalls) {
      if (wall.railing != null) {
        if (wall.isCurved) {
          final axis = wall.facePolygon(0, 0);
          final count = axis.length ~/ 2;
          for (var i = 0; i + 1 < count; i++) {
            edge(
              axis[i],
              axis[i + 1],
              '@wall-axis:${wall.id}',
              includeMidpoint: false,
            );
          }
          point(wall.arc!.center, 'Center', wall.id);
          if (wall.arc != null) arcQuadrants(wall.arc!, wall.id);
        } else {
          edge(wall.startPoint, wall.endPoint, '@wall-axis:${wall.id}');
        }
        for (final ratio in [0.0, .5, 1.0]) {
          point(
            wall.referencePointAt(ratio),
            ratio == .5 ? 'Midpoint' : 'Endpoint',
            wall.id,
          );
        }
        for (final contour in ArchitectWallGeometry.physicalPolygons(
          wall,
          referenceWalls,
        )) {
          for (var i = 0; i < contour.length; i++) {
            edge(
              contour[i],
              contour[(i + 1) % contour.length],
              wall.id,
              includeMidpoint: false,
            );
          }
        }
        continue;
      }
      if (wall.isCurved) {
        for (final ratio in [0.0, .5, 1.0]) {
          point(
            wall.referencePointAt(ratio),
            ratio == .5 ? 'Midpoint' : 'Endpoint',
            wall.id,
          );
        }
        point(wall.arc!.center, 'Center', wall.id);
        if (wall.arc != null) arcQuadrants(wall.arc!, wall.id);
        final paths = [
          (wall.facePolygon(0, 0), '@wall-axis:${wall.id}'),
          (wall.polygonCorners, wall.id),
          (wall.coreCorners, wall.id),
        ];
        for (final (points, owner) in paths) {
          for (var i = 0; i < points.length; i++) {
            edges.add((
              a: points[i],
              b: points[(i + 1) % points.length],
              owner: owner,
            ));
          }
        }
      } else {
        edge(wall.startPoint, wall.endPoint, '@wall-axis:${wall.id}');
        edge(wall.coreCenterStart, wall.coreCenterEnd, '@wall-axis:${wall.id}');
        wallBox(wall.polygonCorners, wall.id);
        wallBox(wall.coreCorners, wall.id);
      }
      for (final opening in [
        for (final d in wall.doors) (d.id, d.offsetRatio, d.width, true),
        for (final w in wall.windows) (w.id, w.offsetRatio, w.width, false),
      ]) {
        final center = wall.centerPointAt(opening.$2);
        point(center, 'Center', opening.$1);
        final along = wall.tangentAt(opening.$2) * opening.$3 / 2;
        final across = wall.normalAt(opening.$2) * wall.thickness / 2;
        final jambLeft = center - along;
        final jambRight = center + along;
        final isDoor = opening.$4;
        final jambLabel = isDoor ? 'Door jamb' : 'Window jamb';
        point(jambLeft, jambLabel, opening.$1);
        point(jambRight, jambLabel, opening.$1);
        final c0 = jambLeft - across;
        final c1 = jambRight - across;
        final c2 = jambRight + across;
        final c3 = jambLeft + across;
        wallBox([c0, c1, c2, c3], opening.$1);
        edge(c3, c0, opening.$1, includeMidpoint: true);
        edge(c1, c2, opening.$1, includeMidpoint: true);
        if (wall.hasInsulation) {
          final coreAcross = wall.normalAt(opening.$2) * wall.coreThickness / 2;
          point(jambLeft - coreAcross, 'Endpoint', opening.$1);
          point(jambLeft + coreAcross, 'Endpoint', opening.$1);
          point(jambRight - coreAcross, 'Endpoint', opening.$1);
          point(jambRight + coreAcross, 'Endpoint', opening.$1);
        }
      }
    }
    // Intersections between wall faces (outer finish lines and core lines)
    for (var i = 0; i < referenceWalls.length; i++) {
      final a = referenceWalls[i];
      if (a.length < 1e-4 || a.isOpenRailing) continue;
      for (final b in referenceWalls.skip(i + 1)) {
        if (b.length < 1e-4 || b.isOpenRailing) continue;
        if (a.isCurved || b.isCurved) {
          for (final p in a.intersections(b)) {
            point(p, 'Intersection', '@wall-face-joints');
          }
          continue;
        }
        final cross = BimLineGeometry.cross(a.unitVector, b.unitVector);
        if (cross.abs() < 1e-4) continue;

        final facesA = [
          (a.polygonCorners[0], a.polygonCorners[1]),
          (a.polygonCorners[3], a.polygonCorners[2]),
          if (a.hasInsulation) ...[
            (a.coreCorners[0], a.coreCorners[1]),
            (a.coreCorners[3], a.coreCorners[2]),
          ],
        ];
        final facesB = [
          (b.polygonCorners[0], b.polygonCorners[1]),
          (b.polygonCorners[3], b.polygonCorners[2]),
          if (b.hasInsulation) ...[
            (b.coreCorners[0], b.coreCorners[1]),
            (b.coreCorners[3], b.coreCorners[2]),
          ],
        ];

        for (final fa in facesA) {
          for (final fb in facesB) {
            final pt = BimLineGeometry.intersection(fa.$1, fa.$2, fb.$1, fb.$2);
            if (pt != null) {
              final dA = pt - a.centerStart;
              final alongA = dA.dx * a.unitVector.dx + dA.dy * a.unitVector.dy;
              final dB = pt - b.centerStart;
              final alongB = dB.dx * b.unitVector.dx + dB.dy * b.unitVector.dy;
              if (alongA >= -a.thickness &&
                  alongA <= a.length + a.thickness &&
                  alongB >= -b.thickness &&
                  alongB <= b.length + b.thickness) {
                point(pt, 'Intersection', '@wall-face-joints');
              }
            }
          }
        }
      }
    }
    // Joined material corners can extend beyond the individual rectangles.
    final joined = ArchitectWallGeometry.of(referenceWalls);
    for (final p in joined.corners) {
      point(p, 'Vertex', '@wall-joints');
    }
    for (final s in joined.edges) {
      edges.add((a: s.$1, b: s.$2, owner: '@wall-joints'));
    }
    final structuralStoreys = <ArchitectStorey>[
      floor,
      if (floor.isSite &&
          siteBuildingStorey != null &&
          siteBuildingStorey.id != floor.id)
        siteBuildingStorey,
    ];
    for (final storey in structuralStoreys) {
      for (final zone in storey.zones) {
        polygon(zone.polygon, zone.id);
      }
      for (final slab in storey.slabs) {
        polygon(slab.polygon, slab.id);
        for (final h in slab.holes) {
          polygon(h, slab.id);
        }
      }
      for (final ceiling in storey.ceilings) {
        if (!project.isElementVisible(ceiling.id, ArchitectLayer.ceilingLayerId)) {
          continue;
        }
        polygon(ceiling.polygon, ceiling.id);
        for (final h in ceiling.holes) {
          polygon(h, ceiling.id);
        }
      }
      for (final drain in storey.floorDrains) {
        if (!project.isElementVisible(drain.id, ArchitectLayer.drainageLayerId)) {
          continue;
        }
        polygon(drain.polygon, drain.id);
        for (final h in drain.holes) {
          polygon(h, drain.id);
        }
        point(drain.position, 'Center', drain.id);
      }
      for (final comp in storey.components) {
        if (!comp.isVisible ||
            !project.isElementVisible(comp.id, ArchitectLayer.furnitureLayerId)) {
          continue;
        }
        polygon(comp.worldPolygonCorners, comp.id);
        point(comp.position, 'Endpoint', comp.id);
      }
      for (final decor in storey.decorativeElements) {
        if ((!decor.showOnPlan && !project.showDecorativeOnPlan) ||
            !project.isElementVisible(decor.id, ArchitectLayer.wallLayerId)) {
          continue;
        }
        final pts = ArchitectDecorativeGeometry.planFootprint(decor);
        if (pts.length >= 3) {
          polygon(pts, decor.id);
        }
      }
    }
    final roofStoreys = <ArchitectStorey>[
      if (!floor.isSite && floor.roofs.isNotEmpty) floor,
      if (floor.isRoof)
        ...project.storeys.where(
          (s) => s.id != floor.id && s.roofs.isNotEmpty,
        )
      else if (floor.isBuildingStorey) ...() {
        final overheadElevations = project.storeys
            .where((s) => s.elevation > floor.elevation && s.roofs.isNotEmpty)
            .map((s) => s.elevation)
            .toList()
          ..sort();
        if (overheadElevations.isEmpty) return const <ArchitectStorey>[];
        return project.storeys
            .where(
              (s) =>
                  s.elevation == overheadElevations.first &&
                  s.roofs.isNotEmpty,
            )
            .toList();
      }(),
    ];
    if (floor.isSite) {
      if (siteBuildingStorey != null) {
        for (final overhang in ArchitectOverhangDetector.detectSiteOverhangs(
          project,
          siteBuildingStorey,
        )) {
          if (overhang.polygon.length >= 3) {
            polygon(overhang.polygon, overhang.id);
          }
        }
      }
      final terrainSurfaces = [
        if (project.isLayerVisible(ArchitectLayer.terrainExistingLayerId))
          project.existingTerrain,
        if (project.isLayerVisible(ArchitectLayer.terrainProposedLayerId))
          project.proposedTerrain,
      ];
      for (final surface in terrainSurfaces) {
        for (final b in surface.boundaries) {
          polygon(b.polygon, b.id);
        }
        for (final c in surface.contours) {
          if (c.isSpline && c.points.length >= 3) {
            for (final p in c.points) {
              point(p, 'Vertex', c.id);
            }
            final sampled = c.resolvedPolyline(samplesPerSpan: 8);
            final segCount = c.closed ? sampled.length : sampled.length - 1;
            for (var i = 0; i < segCount; i++) {
              final a = sampled[i];
              final b = sampled[(i + 1) % sampled.length];
              if ((b - a).distanceSquared >= 1e-16) {
                edges.add((a: a, b: b, owner: c.id));
              }
            }
          } else {
            polyline(c.points, c.id, closed: c.closed);
          }
        }
        for (final sp in surface.spots) {
          point(sp.position, 'Point', sp.id);
        }
      }
    }
    for (final pathway in floor.pathways) {
      if (pathway.points.isEmpty ||
          !project.isElementVisible(pathway.id, ArchitectLayer.pathwayLayerId)) {
        continue;
      }
      polyline(pathway.points, pathway.id, closed: pathway.closed);
      if (!pathway.closed && pathway.pavingPolygon.length >= 3) {
        polygon(pathway.pavingPolygon, pathway.id);
      }
      for (final curb in [pathway.leftCurbPolygon, pathway.rightCurbPolygon]) {
        if (curb.length >= 3) polygon(curb, pathway.id);
      }
    }
    for (final street in floor.streets) {
      if (street.points.isEmpty ||
          !project.isElementVisible(street.id, ArchitectLayer.streetLayerId)) {
        continue;
      }
      polyline(street.points, street.id, closed: street.closed);
      for (final poly in [
        street.roadwayPolygon,
        street.leftCurbPolygon,
        street.rightCurbPolygon,
        street.leftSidewalkPolygon,
        street.rightSidewalkPolygon,
      ]) {
        if (poly.length >= 3) polygon(poly, street.id);
      }
    }
    for (final fence in floor.siteFences) {
      if (fence.points.isEmpty ||
          !project.isElementVisible(fence.id, ArchitectLayer.pathwayLayerId)) {
        continue;
      }
      polyline(fence.points, fence.id, closed: fence.closed);
      offsetBody(
        fence.points,
        fence.thickness * 0.5,
        fence.id,
        closed: fence.closed,
      );
      for (final (pierCenter, _) in fence.pierPositions) {
        point(pierCenter, 'Center', fence.id);
      }
    }
    for (final veg in floor.vegetation) {
      if (!project.isElementVisible(veg.id, ArchitectLayer.vegetationLayerId)) {
        continue;
      }
      if (veg.isHedge) {
        polyline(veg.hedgePoints, veg.id);
        offsetBody(veg.hedgePoints, veg.hedgeWidth * 0.5, veg.id);
      } else {
        circle(veg.position, veg.crownDiameter * 0.5, veg.id);
      }
    }
    for (final roofStorey in roofStoreys) {
      final junctions = ArchitectRoofJunctions.of(roofStorey, project: project);
      for (final roof in roofStorey.roofs) {
        if (roof.points.length >= 3) {
          polygon(roof.points, roof.id);
        }
        final footprint = roof.assembly.panels != null
            ? ArchitectPanelRoofGeometry.panelFootprint(
                roofStorey,
                roof,
                project: project,
              )
            : junctions.footprint(roof);
        for (final contour in ArchitectPathSolid.contours(footprint)) {
          polygon(contour, roof.id);
          if (!project.isElementVisible(roof.id, ArchitectLayer.roofLayerId)) {
            continue;
          }
          for (var i = 0; i < contour.length; i++) {
            final a = contour[i], b = contour[(i + 1) % contour.length];
            final index = ArchitectRoofJunctions.originalEdge(roof, a, b);
            if (index != null &&
                ArchitectRoofGeometry.classifyEdge(roof, index, roofStorey.roofs) ==
                    ArchitectRoofEdgeKind.ridge) {
              // Keep the resolved visible extent on the original model line.
              // Path contours can differ from it at floating-point precision.
              final start = roof.points[index];
              final end = roof.points[(index + 1) % roof.points.length];
              roofRidges.add((
                BimLineGeometry.closest(a, start, end),
                BimLineGeometry.closest(b, start, end),
              ));
            }
          }
        }
        if (roof.isMansard) {
          final knuckle = roof.knuckleSegment;
          if (knuckle != null) {
            edge(knuckle.$1, knuckle.$2, roof.id);
          }
        }
      }
    }
    if (floor.isRoof) {
      final wallStorey = project.highestWallStorey;
      if (wallStorey != null && wallStorey.walls.isNotEmpty) {
        final guides = ArchitectRoofPainterHelper.supportingWallGuidesOf(
          wallStorey,
        );
        for (final (a, b) in guides.bisectors) {
          edge(a, b, '@roof-guide', includeMidpoint: false);
        }
        for (final (a, b) in guides.midPerpendiculars) {
          edge(a, b, '@roof-guide', includeMidpoint: false);
        }
        for (final pt in guides.intersections) {
          point(pt, 'Intersection', '@roof-guide');
        }
      }
    }
    for (final storey in structuralStoreys) {
      for (final opening in storey.openings) {
        polygon(opening.boundary, opening.id);
      }
      for (final beam in storey.beams) {
        edge(beam.startPoint, beam.endPoint, beam.id);
        polygon(beam.polygonCorners, beam.id);
      }
      for (final stair in storey.stairs) {
        if (stair.design == null) {
          edge(stair.startPoint, stair.endPoint, stair.id);
        }
        for (final footprint in stair.plan.footprints) {
          polygon(footprint, stair.id);
        }
      }
      for (final column in storey.columns) {
        if (column.shape == ColumnShape.circular) {
          circle(column.position, column.width / 2, column.id);
        } else {
          final angle = column.rotationDeg * math.pi / 180;
          final u = Offset(math.cos(angle), math.sin(angle)) * column.width / 2;
          final v =
              Offset(-math.sin(angle), math.cos(angle)) * column.depth / 2;
          polygon([
            column.position - u - v,
            column.position + u - v,
            column.position + u + v,
            column.position - u + v,
          ], column.id);
          point(column.position, 'Center', column.id);
        }
      }
    }
    for (final primitive in floor.cadPrimitives) {
      switch (primitive.type) {
        case CadPrimitiveType.line:
          edge(primitive.startPoint, primitive.endPoint, primitive.id);
        case CadPrimitiveType.polyline:
          final points = primitive.linePoints;
          for (var i = 1; i < points.length; i++) {
            edge(points[i - 1], points[i], primitive.id);
          }
        case CadPrimitiveType.rect:
        case CadPrimitiveType.hatch:
          polygon(primitive.polygonCorners, primitive.id);
          for (final h in primitive.holes) {
            polygon(h, primitive.id);
          }
          point(
            Rect.fromPoints(primitive.startPoint, primitive.endPoint).center,
            'Center',
            primitive.id,
          );
        case CadPrimitiveType.circle:
          circle(
            primitive.startPoint,
            (primitive.endPoint - primitive.startPoint).distance,
            primitive.id,
          );
        case CadPrimitiveType.arc:
          edge(primitive.startPoint, primitive.endPoint, primitive.id);
          final arc = primitive.arc;
          if (arc != null) {
            point(arc.center, 'Center', primitive.id);
          }
        case CadPrimitiveType.mask:
          polygon(primitive.polygonCorners, primitive.id);
        case CadPrimitiveType.spline:
          final pts = primitive.polygonCorners;
          for (var i = 0; i < pts.length; i++) {
            point(pts[i], 'Vertex', primitive.id);
            if (i > 0) edge(pts[i - 1], pts[i], primitive.id);
          }
        case CadPrimitiveType.ellipse:
          final ellipse = ArchitectEllipseGeometry.fromPrimitive(primitive);
          point(ellipse.center, 'Center', primitive.id);
          for (final p in ellipse.axisPoints) {
            point(p, 'Endpoint', primitive.id);
          }
      }
    }
    final cadSegments = <(Offset, Offset)>[];
    for (final primitive in floor.cadPrimitives) {
      if (primitive.type == CadPrimitiveType.line) {
        cadSegments.add((primitive.startPoint, primitive.endPoint));
      } else if (primitive.type == CadPrimitiveType.polyline ||
          primitive.type == CadPrimitiveType.mask) {
        final pts = primitive.linePoints;
        for (var i = 1; i < pts.length; i++) {
          cadSegments.add((pts[i - 1], pts[i]));
        }
      }
    }
    if (cadSegments.isNotEmpty) {
      for (final wall in referenceWalls) {
        if (wall.length < 1e-4) continue;
        final wallLines = [
          (wall.startPoint, wall.endPoint),
          (wall.polygonCorners[0], wall.polygonCorners[1]),
          (wall.polygonCorners[3], wall.polygonCorners[2]),
        ];
        for (final cadSeg in cadSegments) {
          for (final wLine in wallLines) {
            final pt = BimLineGeometry.intersection(
              wLine.$1,
              wLine.$2,
              cadSeg.$1,
              cadSeg.$2,
            );
            if (pt != null) {
              point(pt, 'Intersection', '@wall-cad-joint');
            }
          }
        }
      }
      for (var i = 0; i < cadSegments.length; i++) {
        for (var j = i + 1; j < cadSegments.length; j++) {
          final pt = BimLineGeometry.intersection(
            cadSegments[i].$1,
            cadSegments[i].$2,
            cadSegments[j].$1,
            cadSegments[j].$2,
          );
          if (pt != null) {
            point(pt, 'Intersection', '@cad-joint');
          }
        }
      }
    }
    for (final dimension in floor.dimensions) {
      point(dimension.startPoint, 'Endpoint', dimension.id);
      point(dimension.endPoint, 'Endpoint', dimension.id);
    }
    for (final marker in floor.elevationMarkers) {
      point(marker.position, 'Vertex', marker.id);
    }
    for (final annotation in floor.annotations) {
      point(annotation.position, 'Vertex', annotation.id);
    }
    final axes = project.gridAxes;
    for (var i = 0; i < axes.length; i++) {
      point(axes[i].start, 'Axis endpoint', axes[i].id);
      point(axes[i].end, 'Axis endpoint', axes[i].id);
      final u = axes[i].end - axes[i].start;
      for (var j = i + 1; j < axes.length; j++) {
        final v = axes[j].end - axes[j].start;
        final cross = u.dx * v.dy - u.dy * v.dx;
        if (cross.abs() <= 1e-12 * u.distance * v.distance) continue;
        final d = axes[j].start - axes[i].start;
        final t = (d.dx * v.dy - d.dy * v.dx) / cross;
        final intersection = axes[i].start + u * t;
        point(
          Offset(
            u.dx == 0
                ? axes[i].start.dx
                : v.dx == 0
                ? axes[j].start.dx
                : intersection.dx,
            u.dy == 0
                ? axes[i].start.dy
                : v.dy == 0
                ? axes[j].start.dy
                : intersection.dy,
          ),
          'Axis intersection',
          '@axes',
        );
      }
    }
    final flip = Matrix4.diagonal3Values(1, -1, 1).storage;
    Path? mask;
    if (projectedPaths.isNotEmpty || projectedFaces.isNotEmpty) {
      for (final primitive in floor.cadPrimitives) {
        if (primitive.type != CadPrimitiveType.mask ||
            !project.isElementVisible(primitive.id, ArchitectLayer.cadLayerId)) {
          continue;
        }
        final next = ArchitectContour.path(
          primitive.polygonCorners,
          primitive.holes,
          bulges: primitive.bulges,
        );
        mask = mask == null ? next : Path.combine(PathOperation.union, mask, next);
      }
    }
    void addProjectionPath(Path projection, String owner) {
      final path = projection.transform(flip);
      final visible = mask == null || !path.getBounds().overlaps(mask.getBounds())
          ? path
          : Path.combine(PathOperation.difference, path, mask);
      for (final contour in ArchitectPathSolid.contours(
        visible,
        preserveShortEdges: true,
      )) {
        polygon(contour, owner);
      }
    }
    for (final entry in projectedPaths.entries) {
      addProjectionPath(entry.value, entry.key);
    }
    for (final face in projectedFaces) {
      addProjectionPath(face, '@projection-face');
    }
    for (final edge in edges) {
      _edgeIndex.add(Rect.fromPoints(edge.a, edge.b), edge);
    }
    for (final circle in circles) {
      _circleIndex.add(
        Rect.fromCircle(center: circle.center, radius: circle.radius),
        circle,
      );
    }
    _index.seal();
  }

  Iterable<ArchitectSnapEdge> nearbyEdges(Offset raw, double radius) =>
      _edgeIndex.query(Rect.fromCircle(center: raw, radius: radius));
  Iterable<ArchitectSnapCircle> nearbyCircles(Offset raw, double radius) =>
      _circleIndex.query(Rect.fromCircle(center: raw, radius: radius));

  Iterable<ArchitectSnapPoint> query(Offset raw, double radius) =>
      _index.query(raw, radius);
}
