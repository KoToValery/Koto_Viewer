import 'dart:math' as math;
import 'dart:ui';

import '../../bim_editing/geometry/bim_polygon_geometry.dart';
import '../models/architect_landscape_models.dart';

typedef ArchitectPadSlopeSample = ({Offset crest, Offset toe});

class ArchitectPadSlopeEdge {
  final List<ArchitectPadSlopeSample> samples;
  final double? terraceElevation;

  const ArchitectPadSlopeEdge(this.samples, this.terraceElevation);

  double? terraceElevationAt(Offset point) {
    final elevation = terraceElevation;
    if (elevation == null) return null;
    for (var i = 1; i < samples.length; i++) {
      final a = samples[i - 1].toe;
      final b = samples[i].toe;
      final edge = b - a;
      if (edge.distanceSquared < 1e-10) continue;
      final t = (BimPolygonGeometry.dot(point - a, edge) / edge.distanceSquared)
          .clamp(0.0, 1.0);
      if ((a + edge * t - point).distanceSquared < 1e-8) return elevation;
    }
    return null;
  }
}

class ArchitectAutomaticPadTransitions {
  static const maxAutomaticRise = 0.80;
  static const _minRun = 0.03; // Larger than the TIN vertex merge tolerance.

  final List<Offset> footprint;
  final Map<int, ArchitectPadSlopeEdge> slopes;
  final Set<int> levelEdges;

  const ArchitectAutomaticPadTransitions(
    this.footprint,
    this.slopes, {
    this.levelEdges = const {},
  });

  double? terraceElevationAt(Offset point) {
    for (final slope in slopes.values) {
      final elevation = slope.terraceElevationAt(point);
      if (elevation != null) return elevation;
    }
    return null;
  }

  /// Resolves a single non-overlapping footprint. Reserving the other pad
  /// interiors permits an exact join at a lower terrace's edge.
  static ArchitectAutomaticPadTransitions resolve(
    ArchitectTerrainBoundary pad, {
    required List<ArchitectTerrainBoundary> otherPads,
    required List<List<Offset>> reservedFootprints,
    required double? Function(Offset) gradeAt,
  }) {
    final polygon = pad.polygon;
    if (!BimPolygonGeometry.valid(polygon)) {
      return ArchitectAutomaticPadTransitions(polygon, const {});
    }
    final ratio = pad.slopeRatio.clamp(0.1, 20.0);
    final innerPath = Path()..addPolygon(polygon, true);
    final reserved = [
      for (final outline in reservedFootprints)
        if (outline.length >= 3) Path()..addPolygon(outline, true),
    ];
    final slopes = <int, ArchitectPadSlopeEdge>{};
    final levelEdges = <int>{};
    var footprint = polygon;

    // Reserve explicitly requested slopes before assigning automatic ones.
    final edges = [
      for (var i = 0; i < polygon.length; i++)
        if (pad.edgeOverrides[i] == ArchitectTerrainEdgeTransition.slope) i,
      for (var i = 0; i < polygon.length; i++)
        if (!pad.edgeOverrides.containsKey(i)) i,
    ];
    for (final edge in edges) {
      final a = polygon[edge];
      final b = polygon[(edge + 1) % polygon.length];
      final normal = BimPolygonGeometry.normal(polygon, edge);
      final forced =
          pad.edgeOverrides[edge] == ArchitectTerrainEdgeTransition.slope;
      final slope = _slopeForEdge(
        a,
        b,
        normal,
        elevation: pad.elevation,
        ratio: ratio,
        maxRise: forced ? double.infinity : maxAutomaticRise,
        maxRun: forced ? 15 : maxAutomaticRise * ratio,
        otherPads: otherPads,
        gradeAt: gradeAt,
      );
      if (slope == null) {
        final matched = [a, (a + b) / 2, b].every((point) {
          final adjacent = _firstPadAlong(point, normal, 0.0001, otherPads);
          final grade =
              adjacent?.pad.elevation ?? gradeAt(point + normal * 1e-5);
          return grade != null && (grade - pad.elevation).abs() <= 0.001;
        });
        if (matched) levelEdges.add(edge);
        continue;
      }
      slopes[edge] = slope;
      final candidate = _outline(polygon, slopes);
      if (!_fits(candidate, innerPath, reserved, gradeAt, slopes)) {
        slopes.remove(edge);
        continue;
      }
      footprint = candidate;
    }
    return ArchitectAutomaticPadTransitions(
      List.unmodifiable(footprint),
      Map.unmodifiable(slopes),
      levelEdges: Set.unmodifiable(levelEdges),
    );
  }

  static ArchitectPadSlopeEdge? _slopeForEdge(
    Offset a,
    Offset b,
    Offset normal, {
    required double elevation,
    required double ratio,
    required double maxRise,
    required double maxRun,
    required List<ArchitectTerrainBoundary> otherPads,
    required double? Function(Offset) gradeAt,
  }) {
    if (normal == Offset.zero || maxRun < _minRun) return null;
    final steps = ((b - a).distance / 2).ceil().clamp(2, 12);
    final samples = <ArchitectPadSlopeSample>[];
    ArchitectTerrainBoundary? terrace;
    for (var i = 0; i <= steps; i++) {
      final crest = Offset.lerp(a, b, i / steps)!;
      final neighbor = _firstPadAlong(crest, normal, maxRun, otherPads);
      final naturalRun = _daylightRun(
        crest,
        normal,
        elevation: elevation,
        ratio: ratio,
        maxRise: maxRise,
        maxRun: neighbor?.run ?? maxRun,
        gradeAt: gradeAt,
      );
      final runToTerrace = neighbor?.run;
      final stepDown = neighbor == null
          ? 0.0
          : elevation - neighbor.pad.elevation;
      final reachesTerrace =
          naturalRun == null &&
          runToTerrace != null &&
          stepDown > 0 &&
          stepDown <= maxRise + 1e-6 &&
          runToTerrace + 1e-6 >= stepDown * ratio;
      final run = reachesTerrace ? runToTerrace : naturalRun;
      if (run == null || run < _minRun) return null;
      final target = reachesTerrace ? neighbor?.pad : null;
      if (i != 0 && !identical(target, terrace)) return null;
      terrace = target;
      samples.add((crest: crest, toe: crest + normal * run));
    }
    return ArchitectPadSlopeEdge(
      List.unmodifiable(samples),
      terrace?.elevation,
    );
  }

  static ({double run, ArchitectTerrainBoundary pad})? _firstPadAlong(
    Offset origin,
    Offset normal,
    double maxRun,
    List<ArchitectTerrainBoundary> pads,
  ) {
    ({double run, ArchitectTerrainBoundary pad})? nearest;
    var limit = maxRun + 1e-6;
    for (final pad in pads) {
      if (pad.containsPoint(origin + normal * 1e-6)) return (run: 0, pad: pad);
      for (var i = 0; i < pad.polygon.length; i++) {
        final start = pad.polygon[i];
        final edge = pad.polygon[(i + 1) % pad.polygon.length] - start;
        final denom = BimPolygonGeometry.cross(normal, edge);
        if (denom.abs() < 1e-9) continue;
        final delta = start - origin;
        final run = BimPolygonGeometry.cross(delta, edge) / denom;
        final u = BimPolygonGeometry.cross(delta, normal) / denom;
        if (run < -1e-6 || run > limit || u < -1e-6 || u > 1 + 1e-6) continue;
        limit = math.max(0.0, run);
        nearest = (run: limit, pad: pad);
      }
    }
    return nearest;
  }

  static double? _daylightRun(
    Offset crest,
    Offset normal, {
    required double elevation,
    required double ratio,
    required double maxRise,
    required double maxRun,
    required double? Function(Offset) gradeAt,
  }) {
    if (maxRun < _minRun) return null;
    final grade = gradeAt(crest + normal * 1e-5);
    if (grade == null) return null;
    final rise = elevation - grade;
    if (rise.abs() * ratio < _minRun || rise.abs() > maxRise + 1e-6) {
      return null;
    }
    double? gapAt(double run) {
      final z = gradeAt(crest + normal * run);
      return z == null ? null : (elevation - z) * rise.sign - run / ratio;
    }

    var low = 0.0;
    for (var i = 1; i <= 16; i++) {
      var high = maxRun * i / 16;
      final gap = gapAt(high);
      if (gap == null) return null;
      if (gap > 1e-6) {
        low = high;
        continue;
      }
      for (var j = 0; j < 18; j++) {
        final mid = (low + high) / 2;
        final midGap = gapAt(mid);
        if (midGap == null) return null;
        if (midGap > 0) {
          low = mid;
        } else {
          high = mid;
        }
      }
      return high;
    }
    return null;
  }

  static List<Offset> _outline(
    List<Offset> polygon,
    Map<int, ArchitectPadSlopeEdge> slopes,
  ) {
    return BimPolygonGeometry.clean([
      for (var i = 0; i < polygon.length; i++)
        if (slopes[i] case final slope?) ...[
          if (!slopes.containsKey((i - 1 + polygon.length) % polygon.length))
            polygon[i],
          for (final sample in slope.samples) sample.toe,
        ] else
          polygon[i],
    ]);
  }

  static bool _fits(
    List<Offset> candidate,
    Path inner,
    List<Path> reserved,
    double? Function(Offset) gradeAt,
    Map<int, ArchitectPadSlopeEdge> slopes,
  ) {
    if (!BimPolygonGeometry.valid(candidate)) return false;
    final outline = Path()..addPolygon(candidate, true);
    final extension = Path.combine(PathOperation.difference, outline, inner);
    if (extension.getBounds().isEmpty ||
        !Path.combine(
          PathOperation.difference,
          inner,
          outline,
        ).getBounds().isEmpty) {
      return false;
    }
    for (final other in reserved) {
      if (!extension.getBounds().overlaps(other.getBounds())) continue;
      if (!Path.combine(
        PathOperation.intersect,
        extension,
        other,
      ).getBounds().isEmpty) {
        return false;
      }
    }
    // Verify beveled joins also land on a terrain surface or a lower pad.
    for (var i = 0; i < candidate.length; i++) {
      final midpoint =
          (candidate[i] + candidate[(i + 1) % candidate.length]) / 2;
      if (gradeAt(midpoint) == null &&
          !slopes.values.any(
            (slope) => slope.terraceElevationAt(midpoint) != null,
          )) {
        return false;
      }
    }
    return true;
  }
}
