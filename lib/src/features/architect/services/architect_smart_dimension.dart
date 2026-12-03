import 'dart:math' as math;
import 'dart:ui';

import '../../bim_editing/geometry/bim_line_geometry.dart';
import '../models/architect_elements.dart';
import '../models/architect_project.dart';
import '../models/architect_wall.dart';
import '../rendering/architect_special_wall_geometry.dart';

typedef ArchitectSmartDimensionResult = ({
  ArchitectDimension? dimension,
  Offset? intersectionSnap,
});

typedef _StraightCut = ({Offset a, Offset b, String primId, int segIndex});
typedef _ArcCut = ({ArchitectWallArc arc, String primId, int segIndex});
typedef _CircleCut = ({Offset center, double radius, String primId});
typedef _WallFaces = ({
  String wallId,
  List<(Offset, Offset)> segments,
  List<ArchitectWallArc> arcs,
});

/// Resolves single-click smart dimensions along straight or curved walls and
/// CAD lines/arcs between their nearest intersection or endpoint boundaries.
class ArchitectSmartDimension {
  static const double _eps = 1e-5;

  /// Snap labels representing explicit endpoints or intersections where the
  /// user expects standard two-click dimensioning.
  static bool isEndpointOrIntersectionSnap(String? snapLabel) =>
      switch (snapLabel) {
        'Endpoint' ||
        'Vertex' ||
        'Point' ||
        'Axis endpoint' ||
        'Door jamb' ||
        'Window jamb' ||
        'Intersection' ||
        'Axis intersection' ||
        'Apparent intersection' => true,
        _ => false,
      };

  static double _dot(Offset a, Offset b) => a.dx * b.dx + a.dy * b.dy;

  static ArchitectWallArc? _concentricArc(
    ArchitectWallArc base,
    double leftOffset,
  ) {
    final radius = base.radius - base.bulge.sign * leftOffset;
    if (!radius.isFinite || radius <= 0.01) return null;
    return ArchitectWallArc(
      base.pointAt(0, leftOffset: leftOffset),
      base.pointAt(1, leftOffset: leftOffset),
      base.bulge,
    );
  }

  static List<ArchitectWallArc> _circleHalves(Offset center, double radius) {
    final right = center + Offset(radius, 0);
    final left = center - Offset(radius, 0);
    return [
      ArchitectWallArc(right, left, 1.0),
      ArchitectWallArc(left, right, 1.0),
    ];
  }

  static double _pointToArcDistance(Offset point, ArchitectWallArc arc) {
    final param = arc.parameter(point);
    if (param >= -0.02 && param <= 1.02) {
      return ((point - arc.center).distance - arc.radius).abs();
    }
    return math.min(
      (point - arc.start).distance,
      (point - arc.end).distance,
    );
  }

  static List<Offset> _dedupePoints(Iterable<Offset> points) {
    final result = <Offset>[];
    for (final p in points) {
      if (!p.dx.isFinite || !p.dy.isFinite) continue;
      if (!result.any((e) => (e - p).distance < 1e-4)) {
        result.add(p);
      }
    }
    return result;
  }

  static List<double> _sortedUnique(Iterable<double> values) {
    final sorted = values.toList()..sort();
    final unique = <double>[];
    for (final v in sorted) {
      if (!v.isFinite) continue;
      if (unique.isEmpty || (v - unique.last).abs() > _eps) {
        unique.add(v);
      }
    }
    return unique;
  }

  static (double, double)? _bracket(List<double> cuts, double value) {
    if (cuts.length < 2) return null;
    final clamped = value.clamp(cuts.first, cuts.last);
    for (var i = 0; i < cuts.length - 1; i++) {
      if (clamped <= cuts[i + 1] + 1e-6 || i == cuts.length - 2) {
        return (cuts[i], cuts[i + 1]);
      }
    }
    return (cuts.first, cuts.last);
  }

  static Offset? _nearestWithin(
    Offset pick,
    Iterable<Offset> points,
    double tolerance,
  ) {
    Offset? best;
    var bestDist = tolerance;
    for (final p in points) {
      final d = (p - pick).distance;
      if (d <= bestDist) {
        bestDist = d;
        best = p;
      }
    }
    return best;
  }

  /// Resolves a smart single dimension at [pick], or returns an explicit
  /// [intersectionSnap] if [pick] is within [snapTolerance] of a crossing/end.
  static ArchitectSmartDimensionResult resolve({
    required ArchitectProject project,
    required Offset pick,
    required double hitTolerance,
    required double snapTolerance,
    String? snapLabel,
  }) {
    if (isEndpointOrIntersectionSnap(snapLabel)) {
      return (dimension: null, intersectionSnap: null);
    }
    final storey = project.activeStorey;

    final wallObstacles = <_WallFaces>[];
    final visibleWalls = <ArchitectWall>[];
    for (final wall in storey.walls) {
      if (wall.isOpenRailing ||
          wall.length < 1e-4 ||
          !project.isElementVisible(wall.id, ArchitectLayer.wallLayerId)) {
        continue;
      }
      visibleWalls.add(wall);
      wallObstacles.add(_buildWallFaces(wall));
    }

    final straightCuts = <_StraightCut>[];
    final arcCuts = <_ArcCut>[];
    final circleCuts = <_CircleCut>[];
    for (final prim in storey.cadPrimitives) {
      final layerId = prim.type == CadPrimitiveType.hatch
          ? ArchitectLayer.hatchLayerId
          : ArchitectLayer.cadLayerId;
      if (!project.isElementVisible(prim.id, layerId)) continue;
      _collectCadCuts(prim, straightCuts, arcCuts, circleCuts);
    }

    // 1. Find closest CAD target within hitTolerance.
    var bestCadDist = hitTolerance;
    _StraightCut? hitStraightCad;
    CadPrimitiveType? hitStraightType;
    _ArcCut? hitArcCad;
    _CircleCut? hitCircleCad;

    for (final seg in straightCuts) {
      final d = (pick - BimLineGeometry.closest(pick, seg.a, seg.b)).distance;
      if (d < bestCadDist) {
        bestCadDist = d;
        hitStraightCad = seg;
        hitStraightType = storey.cadPrimitives
            .firstWhere((p) => p.id == seg.primId)
            .type;
        hitArcCad = null;
        hitCircleCad = null;
      }
    }
    for (final arcSeg in arcCuts) {
      final d = _pointToArcDistance(pick, arcSeg.arc);
      if (d < bestCadDist) {
        bestCadDist = d;
        hitArcCad = arcSeg;
        hitStraightCad = null;
        hitStraightType = null;
        hitCircleCad = null;
      }
    }
    for (final circle in circleCuts) {
      final d = ((pick - circle.center).distance - circle.radius).abs();
      if (d < bestCadDist) {
        bestCadDist = d;
        hitCircleCad = circle;
        hitStraightCad = null;
        hitStraightType = null;
        hitArcCad = null;
      }
    }

    // 2. Find best wall target containing pick.
    ArchitectWall? hitWall;
    var bestWallScore = double.infinity;
    final wallTol = math.max(hitTolerance, 0.05);
    for (final wall in visibleWalls) {
      if (!ArchitectSpecialWallGeometry.containsPlanPoint(
        wall,
        visibleWalls,
        pick,
        tolerance: wallTol,
      )) {
        continue;
      }
      final ratio = wall.isCurved
          ? wall.arc!.parameter(pick)
          : BimLineGeometry.parameter(
              pick,
              wall.coreCenterStart,
              wall.coreCenterEnd,
              finite: false,
            );
      final interiorPenalty = (ratio >= 0.02 && ratio <= 0.98) ? 0.0 : 1.0;
      final distToAxis = wall.isCurved
          ? _pointToArcDistance(pick, wall.arc!)
          : (pick -
                    BimLineGeometry.closest(
                      pick,
                      wall.coreCenterStart,
                      wall.coreCenterEnd,
                    ))
                .distance;
      final score = interiorPenalty + distToAxis;
      if (score < bestWallScore) {
        bestWallScore = score;
        hitWall = wall;
      }
    }

    final hasCadHit =
        hitStraightCad != null || hitArcCad != null || hitCircleCad != null;
    final preferCad =
        hasCadHit && (hitWall == null || bestCadDist <= hitTolerance * 0.65);

    if (preferCad) {
      if (hitArcCad != null) {
        return _resolveArcCad(
          arcCut: hitArcCad,
          pick: pick,
          snapTolerance: snapTolerance,
          wallObstacles: wallObstacles,
          straightCuts: straightCuts,
          arcCuts: arcCuts,
          circleCuts: circleCuts,
        );
      }
      if (hitCircleCad != null) {
        return _resolveCircleCad(
          circle: hitCircleCad,
          pick: pick,
          snapTolerance: snapTolerance,
          wallObstacles: wallObstacles,
          straightCuts: straightCuts,
          arcCuts: arcCuts,
          circleCuts: circleCuts,
        );
      }
      if (hitStraightCad != null) {
        return _resolveStraightCad(
          seg: hitStraightCad,
          primType: hitStraightType!,
          pick: pick,
          snapTolerance: snapTolerance,
          wallObstacles: wallObstacles,
          straightCuts: straightCuts,
          arcCuts: arcCuts,
          circleCuts: circleCuts,
        );
      }
    }

    if (hitWall != null) {
      if (hitWall.isCurved && hitWall.arc != null) {
        return _resolveCurvedWall(
          wall: hitWall,
          visibleWalls: visibleWalls,
          pick: pick,
          snapTolerance: snapTolerance,
          wallObstacles: wallObstacles,
          straightCuts: straightCuts,
          arcCuts: arcCuts,
          circleCuts: circleCuts,
        );
      }
      return _resolveStraightWall(
        wall: hitWall,
        visibleWalls: visibleWalls,
        pick: pick,
        snapTolerance: snapTolerance,
        wallObstacles: wallObstacles,
        straightCuts: straightCuts,
        arcCuts: arcCuts,
        circleCuts: circleCuts,
      );
    }

    return (dimension: null, intersectionSnap: null);
  }

  static _WallFaces _buildWallFaces(ArchitectWall wall) {
    if (wall.isCurved && wall.arc != null) {
      final coreOffset =
          wall.centerLineOffset - wall.exteriorSign * wall.coreAsymmetry / 2;
      final half = wall.coreThickness / 2;
      final a1 = _concentricArc(wall.arc!, coreOffset - half);
      final a2 = _concentricArc(wall.arc!, coreOffset + half);
      final arcs = <ArchitectWallArc>[?a1, ?a2];
      final segs = <(Offset, Offset)>[
        if (a1 != null && a2 != null) ...[
          (a1.start, a2.start),
          (a1.end, a2.end),
        ],
      ];
      return (wallId: wall.id, segments: segs, arcs: arcs);
    }
    final n = wall.normalVector;
    final half = wall.coreThickness / 2;
    final c0 = wall.coreCenterStart;
    final c1 = wall.coreCenterEnd;
    final s0 = c0 - n * half;
    final s1 = c1 - n * half;
    final e0 = c0 + n * half;
    final e1 = c1 + n * half;
    return (
      wallId: wall.id,
      segments: [(s0, s1), (e0, e1), (s0, e0), (s1, e1)],
      arcs: const [],
    );
  }

  static void _collectCadCuts(
    ArchitectCadPrimitive prim,
    List<_StraightCut> straightCuts,
    List<_ArcCut> arcCuts,
    List<_CircleCut> circleCuts,
  ) {
    switch (prim.type) {
      case CadPrimitiveType.line:
        if (prim.isCurved && prim.arc != null) {
          arcCuts.add((arc: prim.arc!, primId: prim.id, segIndex: 0));
        } else if ((prim.endPoint - prim.startPoint).distance > 1e-4) {
          straightCuts.add((
            a: prim.startPoint,
            b: prim.endPoint,
            primId: prim.id,
            segIndex: 0,
          ));
        }
      case CadPrimitiveType.arc:
        if (prim.arc != null) {
          arcCuts.add((arc: prim.arc!, primId: prim.id, segIndex: 0));
        }
      case CadPrimitiveType.polyline:
        final pts = prim.linePoints;
        final bulges = prim.bulges;
        for (var i = 0; i + 1 < pts.length; i++) {
          final p0 = pts[i];
          final p1 = pts[i + 1];
          if ((p1 - p0).distance <= 1e-4) continue;
          final b = (bulges != null && i < bulges.length) ? bulges[i] : 0.0;
          if (b.abs() > 1e-6) {
            arcCuts.add((
              arc: ArchitectWallArc(p0, p1, b),
              primId: prim.id,
              segIndex: i,
            ));
          } else {
            straightCuts.add((a: p0, b: p1, primId: prim.id, segIndex: i));
          }
        }
      case CadPrimitiveType.rect:
        final corners = prim.polygonCorners;
        for (var i = 0; i < corners.length; i++) {
          final p0 = corners[i];
          final p1 = corners[(i + 1) % corners.length];
          if ((p1 - p0).distance > 1e-4) {
            straightCuts.add((a: p0, b: p1, primId: prim.id, segIndex: i));
          }
        }
      case CadPrimitiveType.circle:
        final r = (prim.endPoint - prim.startPoint).distance;
        if (r > 1e-4) {
          circleCuts.add((center: prim.startPoint, radius: r, primId: prim.id));
        }
      default:
        break;
    }
  }

  static List<Offset> _segmentCrossings(
    Offset a,
    Offset b, {
    String? skipWallId,
    String? skipPrimId,
    int? skipSegIndex,
    required List<_WallFaces> wallObstacles,
    required List<_StraightCut> straightCuts,
    required List<_ArcCut> arcCuts,
    required List<_CircleCut> circleCuts,
  }) {
    final pts = <Offset>[];
    for (final w in wallObstacles) {
      if (w.wallId == skipWallId) continue;
      for (final seg in w.segments) {
        final pt = BimLineGeometry.intersection(
          a,
          b,
          seg.$1,
          seg.$2,
          firstFinite: true,
          secondFinite: true,
        );
        if (pt != null) pts.add(pt);
      }
      for (final arc in w.arcs) {
        pts.addAll(arc.lineIntersections(a, b, finite: true));
      }
    }
    for (final seg in straightCuts) {
      if (seg.primId == skipPrimId &&
          (skipSegIndex == null || seg.segIndex == skipSegIndex)) {
        continue;
      }
      final pt = BimLineGeometry.intersection(
        a,
        b,
        seg.a,
        seg.b,
        firstFinite: true,
        secondFinite: true,
      );
      if (pt != null) pts.add(pt);
    }
    for (final arcCut in arcCuts) {
      if (arcCut.primId == skipPrimId &&
          (skipSegIndex == null || arcCut.segIndex == skipSegIndex)) {
        continue;
      }
      pts.addAll(arcCut.arc.lineIntersections(a, b, finite: true));
    }
    for (final circle in circleCuts) {
      if (circle.primId == skipPrimId) continue;
      for (final half in _circleHalves(circle.center, circle.radius)) {
        pts.addAll(half.lineIntersections(a, b, finite: true));
      }
    }
    return _dedupePoints(pts);
  }

  static List<Offset> _arcCrossings(
    ArchitectWallArc arc, {
    String? skipWallId,
    String? skipPrimId,
    int? skipSegIndex,
    required List<_WallFaces> wallObstacles,
    required List<_StraightCut> straightCuts,
    required List<_ArcCut> arcCuts,
    required List<_CircleCut> circleCuts,
  }) {
    final pts = <Offset>[];
    for (final w in wallObstacles) {
      if (w.wallId == skipWallId) continue;
      for (final seg in w.segments) {
        pts.addAll(arc.lineIntersections(seg.$1, seg.$2, finite: true));
      }
      for (final otherArc in w.arcs) {
        pts.addAll(arc.arcIntersections(otherArc, finite: true));
      }
    }
    for (final seg in straightCuts) {
      if (seg.primId == skipPrimId &&
          (skipSegIndex == null || seg.segIndex == skipSegIndex)) {
        continue;
      }
      pts.addAll(arc.lineIntersections(seg.a, seg.b, finite: true));
    }
    for (final arcCut in arcCuts) {
      if (arcCut.primId == skipPrimId &&
          (skipSegIndex == null || arcCut.segIndex == skipSegIndex)) {
        continue;
      }
      pts.addAll(arc.arcIntersections(arcCut.arc, finite: true));
    }
    for (final circle in circleCuts) {
      if (circle.primId == skipPrimId) continue;
      for (final half in _circleHalves(circle.center, circle.radius)) {
        pts.addAll(arc.arcIntersections(half, finite: true));
      }
    }
    return _dedupePoints(pts);
  }

  static ArchitectSmartDimensionResult _resolveStraightWall({
    required ArchitectWall wall,
    required List<ArchitectWall> visibleWalls,
    required Offset pick,
    required double snapTolerance,
    required List<_WallFaces> wallObstacles,
    required List<_StraightCut> straightCuts,
    required List<_ArcCut> arcCuts,
    required List<_CircleCut> circleCuts,
  }) {
    final u = wall.unitVector;
    final n = wall.normalVector;
    final halfCore = wall.coreThickness / 2;
    final side = _dot(pick - wall.coreCenterStart, n) < 0 ? -1.0 : 1.0;
    final f0 = wall.coreCenterStart + n * (side * halfCore);
    final f1 = wall.coreCenterEnd + n * (side * halfCore);

    final crossings = _segmentCrossings(
      f0,
      f1,
      skipWallId: wall.id,
      wallObstacles: wallObstacles,
      straightCuts: straightCuts,
      arcCuts: arcCuts,
      circleCuts: circleCuts,
    );

    var tStart = 0.0;
    var tEnd = wall.length;
    final interiorTs = <double>[];
    for (final p in crossings) {
      final t = _dot(p - f0, u);
      if (t > 1e-4 && t < wall.length - 1e-4) {
        interiorTs.add(t);
      }
    }

    // Extend outer face ends to mitered L-corners when connected walls meet at an endpoint.
    for (final other in visibleWalls) {
      if (other.id == wall.id) continue;
      final maxExt = (wall.coreThickness + other.coreThickness) * 1.5;
      final otherFaces = _buildWallFaces(other);

      if ((other.startPoint - wall.startPoint).distance < 1e-3 ||
          (other.endPoint - wall.startPoint).distance < 1e-3) {
        final hasInnerCross = interiorTs.any((t) => t <= maxExt);
        if (!hasInnerCross &&
            wall.connectsAt(wall.startPoint) &&
            other.connectsAt(wall.startPoint)) {
          final miterCandidates = <double>[];
          for (final seg in otherFaces.segments.take(2)) {
            final pt = BimLineGeometry.intersection(
              f0,
              f1,
              seg.$1,
              seg.$2,
              firstFinite: false,
              secondFinite: false,
            );
            if (pt != null) {
              final t = _dot(pt - f0, u);
              if (t < -1e-5 && t >= -maxExt) miterCandidates.add(t);
            }
          }
          for (final arc in otherFaces.arcs) {
            for (final pt in arc.lineIntersections(f0, f1, finite: false)) {
              final t = _dot(pt - f0, u);
              if (t < -1e-5 && t >= -maxExt) miterCandidates.add(t);
            }
          }
          if (miterCandidates.isNotEmpty) {
            tStart = math.min(tStart, miterCandidates.reduce(math.min));
          }
        }
      }

      if ((other.startPoint - wall.endPoint).distance < 1e-3 ||
          (other.endPoint - wall.endPoint).distance < 1e-3) {
        final hasInnerCross = interiorTs.any((t) => t >= wall.length - maxExt);
        if (!hasInnerCross &&
            wall.connectsAt(wall.endPoint) &&
            other.connectsAt(wall.endPoint)) {
          final miterCandidates = <double>[];
          for (final seg in otherFaces.segments.take(2)) {
            final pt = BimLineGeometry.intersection(
              f0,
              f1,
              seg.$1,
              seg.$2,
              firstFinite: false,
              secondFinite: false,
            );
            if (pt != null) {
              final t = _dot(pt - f0, u);
              if (t > wall.length + 1e-5 && t <= wall.length + maxExt) {
                miterCandidates.add(t);
              }
            }
          }
          for (final arc in otherFaces.arcs) {
            for (final pt in arc.lineIntersections(f0, f1, finite: false)) {
              final t = _dot(pt - f0, u);
              if (t > wall.length + 1e-5 && t <= wall.length + maxExt) {
                miterCandidates.add(t);
              }
            }
          }
          if (miterCandidates.isNotEmpty) {
            tEnd = math.max(tEnd, miterCandidates.reduce(math.max));
          }
        }
      }
    }

    final cuts = _sortedUnique([tStart, ...interiorTs, tEnd]);
    final cutPoints = [for (final t in cuts) f0 + u * t];
    final nearCut = _nearestWithin(pick, cutPoints, snapTolerance);
    if (nearCut != null) {
      return (dimension: null, intersectionSnap: nearCut);
    }

    final span = _bracket(cuts, _dot(pick - f0, u));
    if (span == null || (span.$2 - span.$1) < 1e-3) {
      return (dimension: null, intersectionSnap: null);
    }

    final p1 = f0 + u * span.$1;
    final p2 = f0 + u * span.$2;
    final anchors = [
      ArchitectDimensionAnchor(
        point: p1,
        elementId: wall.id,
        feature: 'wallFace',
        ratio: span.$1 / wall.length,
        side: side * 0.5,
      ),
      ArchitectDimensionAnchor(
        point: p2,
        elementId: wall.id,
        feature: 'wallFace',
        ratio: span.$2 / wall.length,
        side: side * 0.5,
      ),
    ];
    return (
      dimension: ArchitectDimension(
        id: 'dimension-preview',
        startPoint: p1,
        endPoint: p2,
        offsetDistance: 0.50 * side,
        direction: u,
        anchors: anchors,
        style: ArchitectDimensionStyle.single,
      ),
      intersectionSnap: null,
    );
  }

  static ArchitectSmartDimensionResult _resolveStraightCad({
    required _StraightCut seg,
    required CadPrimitiveType primType,
    required Offset pick,
    required double snapTolerance,
    required List<_WallFaces> wallObstacles,
    required List<_StraightCut> straightCuts,
    required List<_ArcCut> arcCuts,
    required List<_CircleCut> circleCuts,
  }) {
    final segLen = (seg.b - seg.a).distance;
    if (segLen < 1e-4) return (dimension: null, intersectionSnap: null);
    final u = (seg.b - seg.a) / segLen;

    final crossings = _segmentCrossings(
      seg.a,
      seg.b,
      skipPrimId: seg.primId,
      skipSegIndex: seg.segIndex,
      wallObstacles: wallObstacles,
      straightCuts: straightCuts,
      arcCuts: arcCuts,
      circleCuts: circleCuts,
    );

    final cuts = _sortedUnique([
      0.0,
      for (final p in crossings) _dot(p - seg.a, u).clamp(0.0, segLen),
      segLen,
    ]);
    final cutPoints = [for (final t in cuts) seg.a + u * t];
    final nearCut = _nearestWithin(pick, cutPoints, snapTolerance);
    if (nearCut != null) {
      return (dimension: null, intersectionSnap: nearCut);
    }

    final span = _bracket(cuts, _dot(pick - seg.a, u));
    if (span == null || (span.$2 - span.$1) < 1e-3) {
      return (dimension: null, intersectionSnap: null);
    }

    final p1 = seg.a + u * span.$1;
    final p2 = seg.a + u * span.$2;
    final feature = primType == CadPrimitiveType.line ? 'linePoint' : 'edgePoint';
    final anchors = [
      ArchitectDimensionAnchor(
        point: p1,
        elementId: seg.primId,
        feature: feature,
        index: seg.segIndex,
        ratio: span.$1 / segLen,
      ),
      ArchitectDimensionAnchor(
        point: p2,
        elementId: seg.primId,
        feature: feature,
        index: seg.segIndex,
        ratio: span.$2 / segLen,
      ),
    ];
    return (
      dimension: ArchitectDimension(
        id: 'dimension-preview',
        startPoint: p1,
        endPoint: p2,
        offsetDistance: 0.50,
        direction: u,
        anchors: anchors,
        style: ArchitectDimensionStyle.single,
      ),
      intersectionSnap: null,
    );
  }

  static ArchitectSmartDimensionResult _resolveCurvedWall({
    required ArchitectWall wall,
    required List<ArchitectWall> visibleWalls,
    required Offset pick,
    required double snapTolerance,
    required List<_WallFaces> wallObstacles,
    required List<_StraightCut> straightCuts,
    required List<_ArcCut> arcCuts,
    required List<_CircleCut> circleCuts,
  }) {
    final baseArc = wall.arc!;
    final coreOffset =
        wall.centerLineOffset - wall.exteriorSign * wall.coreAsymmetry / 2;
    final paramPick = baseArc.parameter(pick).clamp(0.0, 1.0);
    final coreMid = baseArc.pointAt(paramPick, leftOffset: coreOffset);
    final side =
        _dot(pick - coreMid, wall.normalAt(paramPick)) < 0 ? -1.0 : 1.0;
    final targetArc = _concentricArc(
      baseArc,
      coreOffset + side * (wall.coreThickness / 2),
    );
    if (targetArc == null || targetArc.length < 1e-3) {
      return (dimension: null, intersectionSnap: null);
    }

    final crossings = _arcCrossings(
      targetArc,
      skipWallId: wall.id,
      wallObstacles: wallObstacles,
      straightCuts: straightCuts,
      arcCuts: arcCuts,
      circleCuts: circleCuts,
    );

    var rStart = 0.0;
    var rEnd = 1.0;
    final interiorRs = <double>[];
    for (final p in crossings) {
      final r = targetArc.parameter(p);
      if (r > 1e-4 && r < 1.0 - 1e-4) {
        interiorRs.add(r);
      }
    }

    for (final other in visibleWalls) {
      if (other.id == wall.id) continue;
      final maxExt = (wall.coreThickness + other.coreThickness) * 1.5;
      final maxParamExt = maxExt / math.max(targetArc.length, 0.01);
      final otherFaces = _buildWallFaces(other);

      if ((other.startPoint - wall.startPoint).distance < 1e-3 ||
          (other.endPoint - wall.startPoint).distance < 1e-3) {
        final hasInner = interiorRs.any((r) => r <= maxParamExt);
        if (!hasInner &&
            wall.connectsAt(wall.startPoint) &&
            other.connectsAt(wall.startPoint)) {
          final candidates = <double>[];
          for (final seg in otherFaces.segments.take(2)) {
            for (final pt in targetArc.lineIntersections(
              seg.$1,
              seg.$2,
              finite: false,
            )) {
              final r = targetArc.parameter(pt);
              if (r < -1e-5 &&
                  r >= -maxParamExt &&
                  (pt - wall.startPoint).distance <= maxExt) {
                candidates.add(r);
              }
            }
          }
          for (final arc in otherFaces.arcs) {
            for (final pt in targetArc.arcIntersections(arc, finite: false)) {
              final r = targetArc.parameter(pt);
              if (r < -1e-5 &&
                  r >= -maxParamExt &&
                  (pt - wall.startPoint).distance <= maxExt) {
                candidates.add(r);
              }
            }
          }
          if (candidates.isNotEmpty) {
            rStart = math.min(rStart, candidates.reduce(math.min));
          }
        }
      }

      if ((other.startPoint - wall.endPoint).distance < 1e-3 ||
          (other.endPoint - wall.endPoint).distance < 1e-3) {
        final hasInner = interiorRs.any((r) => r >= 1.0 - maxParamExt);
        if (!hasInner &&
            wall.connectsAt(wall.endPoint) &&
            other.connectsAt(wall.endPoint)) {
          final candidates = <double>[];
          for (final seg in otherFaces.segments.take(2)) {
            for (final pt in targetArc.lineIntersections(
              seg.$1,
              seg.$2,
              finite: false,
            )) {
              final r = targetArc.parameter(pt);
              if (r > 1.0 + 1e-5 &&
                  r <= 1.0 + maxParamExt &&
                  (pt - wall.endPoint).distance <= maxExt) {
                candidates.add(r);
              }
            }
          }
          for (final arc in otherFaces.arcs) {
            for (final pt in targetArc.arcIntersections(arc, finite: false)) {
              final r = targetArc.parameter(pt);
              if (r > 1.0 + 1e-5 &&
                  r <= 1.0 + maxParamExt &&
                  (pt - wall.endPoint).distance <= maxExt) {
                candidates.add(r);
              }
            }
          }
          if (candidates.isNotEmpty) {
            rEnd = math.max(rEnd, candidates.reduce(math.max));
          }
        }
      }
    }

    return _buildArcResult(
      targetArc: targetArc,
      cuts: _sortedUnique([rStart, ...interiorRs, rEnd]),
      pick: pick,
      snapTolerance: snapTolerance,
      preferredOffsetSign: side,
    );
  }

  static ArchitectSmartDimensionResult _resolveArcCad({
    required _ArcCut arcCut,
    required Offset pick,
    required double snapTolerance,
    required List<_WallFaces> wallObstacles,
    required List<_StraightCut> straightCuts,
    required List<_ArcCut> arcCuts,
    required List<_CircleCut> circleCuts,
  }) {
    final targetArc = arcCut.arc;
    if (targetArc.length < 1e-3) {
      return (dimension: null, intersectionSnap: null);
    }
    final crossings = _arcCrossings(
      targetArc,
      skipPrimId: arcCut.primId,
      skipSegIndex: arcCut.segIndex,
      wallObstacles: wallObstacles,
      straightCuts: straightCuts,
      arcCuts: arcCuts,
      circleCuts: circleCuts,
    );
    final cuts = _sortedUnique([
      0.0,
      for (final p in crossings) targetArc.parameter(p).clamp(0.0, 1.0),
      1.0,
    ]);
    final outwardSide = -targetArc.bulge.sign;
    return _buildArcResult(
      targetArc: targetArc,
      cuts: cuts,
      pick: pick,
      snapTolerance: snapTolerance,
      preferredOffsetSign: outwardSide,
    );
  }

  static ArchitectSmartDimensionResult _resolveCircleCad({
    required _CircleCut circle,
    required Offset pick,
    required double snapTolerance,
    required List<_WallFaces> wallObstacles,
    required List<_StraightCut> straightCuts,
    required List<_ArcCut> arcCuts,
    required List<_CircleCut> circleCuts,
  }) {
    final crossings = <Offset>[];
    for (final half in _circleHalves(circle.center, circle.radius)) {
      crossings.addAll(
        _arcCrossings(
          half,
          skipPrimId: circle.primId,
          wallObstacles: wallObstacles,
          straightCuts: straightCuts,
          arcCuts: arcCuts,
          circleCuts: circleCuts,
        ),
      );
    }
    final uniquePts = _dedupePoints(crossings);
    if (uniquePts.length < 2) {
      return (dimension: null, intersectionSnap: null);
    }
    final nearCut = _nearestWithin(pick, uniquePts, snapTolerance);
    if (nearCut != null) {
      return (dimension: null, intersectionSnap: nearCut);
    }

    const twoPi = 2 * math.pi;
    final angles =
        uniquePts
            .map(
              (p) =>
                  (math.atan2(p.dy - circle.center.dy, p.dx - circle.center.dx)) %
                  twoPi,
            )
            .toList()
          ..sort();
    final pickAngle =
        math.atan2(pick.dy - circle.center.dy, pick.dx - circle.center.dx) %
        twoPi;

    var startAngle = angles.last;
    var endAngle = angles.first + twoPi;
    for (var i = 0; i < angles.length - 1; i++) {
      if (pickAngle >= angles[i] && pickAngle <= angles[i + 1]) {
        startAngle = angles[i];
        endAngle = angles[i + 1];
        break;
      }
    }
    final sweep = endAngle - startAngle;
    if (sweep < 1e-4 || sweep >= twoPi - 1e-4) {
      return (dimension: null, intersectionSnap: null);
    }
    final subStart =
        circle.center +
        Offset(math.cos(startAngle), math.sin(startAngle)) * circle.radius;
    final subEnd =
        circle.center +
        Offset(math.cos(endAngle), math.sin(endAngle)) * circle.radius;
    if ((subEnd - subStart).distance < 1e-3) {
      return (dimension: null, intersectionSnap: null);
    }
    final subBulge = math.tan(sweep / 4);
    final offset = -0.50 * subBulge.sign;
    return (
      dimension: ArchitectDimension(
        id: 'dimension-preview',
        startPoint: subStart,
        endPoint: subEnd,
        offsetDistance: offset,
        direction: subEnd - subStart,
        anchors: [
          ArchitectDimensionAnchor(point: subStart),
          ArchitectDimensionAnchor(point: subEnd),
        ],
        style: ArchitectDimensionStyle.single,
        arcBulge: subBulge,
      ),
      intersectionSnap: null,
    );
  }

  static ArchitectSmartDimensionResult _buildArcResult({
    required ArchitectWallArc targetArc,
    required List<double> cuts,
    required Offset pick,
    required double snapTolerance,
    required double preferredOffsetSign,
  }) {
    final cutPoints = [for (final r in cuts) targetArc.pointAt(r)];
    final nearCut = _nearestWithin(pick, cutPoints, snapTolerance);
    if (nearCut != null) {
      return (dimension: null, intersectionSnap: nearCut);
    }

    final span = _bracket(cuts, targetArc.parameter(pick));
    if (span == null || (span.$2 - span.$1) < 1e-4) {
      return (dimension: null, intersectionSnap: null);
    }

    final subStart = targetArc.pointAt(span.$1);
    final subEnd = targetArc.pointAt(span.$2);
    final subSweep = targetArc.sweep * (span.$2 - span.$1);
    if ((subEnd - subStart).distance < 1e-3 || subSweep.abs() < 1e-4) {
      return (dimension: null, intersectionSnap: null);
    }
    final subBulge = math.tan(subSweep / 4);
    var offset = 0.50 * preferredOffsetSign;
    final r = targetArc.radius - subBulge.sign * offset;
    if (r < 0.10) {
      offset = (targetArc.radius - 0.10) * subBulge.sign;
    }
    return (
      dimension: ArchitectDimension(
        id: 'dimension-preview',
        startPoint: subStart,
        endPoint: subEnd,
        offsetDistance: offset,
        direction: subEnd - subStart,
        anchors: [
          ArchitectDimensionAnchor(point: subStart),
          ArchitectDimensionAnchor(point: subEnd),
        ],
        style: ArchitectDimensionStyle.single,
        arcBulge: subBulge,
      ),
      intersectionSnap: null,
    );
  }
}
