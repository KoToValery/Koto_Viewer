import 'dart:math' as math;
import 'dart:ui';

import '../../bim_editing/geometry/bim_line_geometry.dart';
import '../../dxf_3d_viewer/models/mesh_3d.dart';
import '../models/architect_landscape_models.dart';
import '../models/architect_section.dart';
import '../rendering/architect_path_solid.dart';

/// A sampled longitudinal station along a pathway centerline with transversely
/// leveled top elevation ([zDeck]) and grounded low-side terrain elevation ([zLowTerrain]).
class ArchitectPathwayStation {
  final double s;
  final double ratio;
  final Offset center;
  final Offset tangent;
  final Offset normal;
  final double zHighTerrain;
  final double zLowTerrain;
  final double zDeck;

  const ArchitectPathwayStation({
    required this.s,
    required this.ratio,
    required this.center,
    required this.tangent,
    required this.normal,
    required this.zHighTerrain,
    required this.zLowTerrain,
    required this.zDeck,
  });

  ArchitectPathwayStation withDeck(double nextDeck) => ArchitectPathwayStation(
    s: s,
    ratio: ratio,
    center: center,
    tangent: tangent,
    normal: normal,
    zHighTerrain: zHighTerrain,
    zLowTerrain: zLowTerrain,
    zDeck: nextDeck,
  );
}

/// One discrete step tread & riser inside an [ArchitectPathwayStairGroup].
class ArchitectPathwayStep {
  final double s0;
  final double s1;
  final double zBottom;
  final double zTop;
  final double zLowTerrain;
  final Offset p0Center;
  final Offset p1Center;
  final Offset normal0;
  final Offset normal1;

  const ArchitectPathwayStep({
    required this.s0,
    required this.s1,
    required this.zBottom,
    required this.zTop,
    required this.zLowTerrain,
    required this.p0Center,
    required this.p1Center,
    required this.normal0,
    required this.normal1,
  });
}

/// Resolved longitudinal placement & elevation span for a pathway stair group.
class ArchitectPathwayStairFlight {
  final ArchitectPathwayStairGroup group;
  final double sStart;
  final double sEnd;
  final double zStart;
  final double zEnd;
  final double riserHeight;
  final List<ArchitectPathwayStep> steps;

  const ArchitectPathwayStairFlight({
    required this.group,
    required this.sStart,
    required this.sEnd,
    required this.zStart,
    required this.zEnd,
    required this.riserHeight,
    required this.steps,
  });

  bool get ascending => zEnd >= zStart;
  double get sCenter => (sStart + sEnd) * 0.5;
}

/// Resolved 2.5D longitudinal & transversely-leveled profile of a pathway.
class ArchitectPathwayProfile {
  final ArchitectPathway pathway;
  final double totalLength;
  final List<ArchitectPathwayStation> stations;
  final List<ArchitectPathwayStairFlight> flights;

  const ArchitectPathwayProfile({
    required this.pathway,
    required this.totalLength,
    required this.stations,
    required this.flights,
  });

  /// Evaluates the transversely-leveled deck elevation at longitudinal station [s].
  double deckZAt(double s) {
    if (stations.isEmpty) return 0.0;
    if (s <= stations.first.s) return stations.first.zDeck;
    if (s >= stations.last.s) return stations.last.zDeck;

    for (final flight in flights) {
      if (s >= flight.sStart - 1e-6 && s <= flight.sEnd + 1e-6) {
        for (final step in flight.steps) {
          if (s >= step.s0 - 1e-6 && s <= step.s1 + 1e-6) {
            return step.zTop;
          }
        }
      }
    }

    for (var i = 0; i + 1 < stations.length; i++) {
      final a = stations[i];
      final b = stations[i + 1];
      if (s >= a.s - 1e-6 && s <= b.s + 1e-6) {
        final span = b.s - a.s;
        if (span < 1e-6) return a.zDeck;
        final t = ((s - a.s) / span).clamp(0.0, 1.0);
        return a.zDeck + (b.zDeck - a.zDeck) * t;
      }
    }
    return stations.last.zDeck;
  }

  /// Evaluates the minimum terrain elevation across the pathway width at station [s].
  double lowTerrainZAt(double s) {
    if (stations.isEmpty) return 0.0;
    if (s <= stations.first.s) return stations.first.zLowTerrain;
    if (s >= stations.last.s) return stations.last.zLowTerrain;
    for (var i = 0; i + 1 < stations.length; i++) {
      final a = stations[i];
      final b = stations[i + 1];
      if (s >= a.s - 1e-6 && s <= b.s + 1e-6) {
        final span = b.s - a.s;
        if (span < 1e-6) return a.zLowTerrain;
        final t = ((s - a.s) / span).clamp(0.0, 1.0);
        return a.zLowTerrain + (b.zLowTerrain - a.zLowTerrain) * t;
      }
    }
    return stations.last.zLowTerrain;
  }
}

/// Leader handle descriptor for moving a stair group along a pathway segment.
class PathwayStairGroupHandle {
  final ArchitectPathwayStairGroup group;
  final Offset anchor;
  final Offset handle;

  const PathwayStairGroupHandle({
    required this.group,
    required this.anchor,
    required this.handle,
  });
}

/// Shared geometry engine for segment/curved/plaza pathways:
/// - Transverse cross-slope leveling (`zHigh` on terrain, `zLow` leveled horizontally)
/// - Longitudinal stair-group elevation solver & auto-generation
/// - 2D leader handles for endpoints, edge pulling, and stair group sliding
/// - 3D mesh & 2D architectural section generation
class ArchitectPathwayGeometry {
  ArchitectPathwayGeometry._();

  static const double defaultMaxComfortableSlope = 0.08; // 8%
  static const double defaultTargetRiser = 0.15;
  static const double defaultTreadDepth = 0.32;

  /// Resolves the centerline point, unit tangent, and left unit normal at
  /// normalized parameter [ratio] in `[0, 1]` for a segment [pathway].
  static ({Offset center, Offset tangent, Offset normal}) sampleAtRatio(
    ArchitectPathway pathway,
    double ratio,
  ) {
    final r = ratio.clamp(0.0, 1.0);
    final tangent = pathway.tangentAt(r);
    final normal = Offset(-tangent.dy, tangent.dx);
    final center = pathway.centerPointAt(r);
    return (center: center, tangent: tangent, normal: normal);
  }

  /// Resolves the transversely-leveled & stair-stepped 2.5D profile of [pathway].
  static ArchitectPathwayProfile resolveProfile(
    ArchitectPathway pathway, {
    required double Function(Offset p) groundZAt,
    double? Function(Offset p)? tryGroundZAt,
    double stepMeters = 0.35,
  }) {
    final len = pathway.centerlineLength;
    if (len < 1e-4 || pathway.points.length < 2) {
      return ArchitectPathwayProfile(
        pathway: pathway,
        totalLength: 0.0,
        stations: const [],
        flights: const [],
      );
    }

    if (pathway.closed) {
      // Closed plazas are modeled horizontally level across their entire pad.
      final zs = <double>[
        for (final p in pathway.points) tryGroundZAt?.call(p) ?? groundZAt(p),
      ];
      final zHigh = zs.reduce(math.max);
      final zLow = zs.reduce(math.min);
      return ArchitectPathwayProfile(
        pathway: pathway,
        totalLength: len,
        stations: [
          ArchitectPathwayStation(
            s: 0.0,
            ratio: 0.0,
            center: pathway.points.first,
            tangent: const Offset(1, 0),
            normal: const Offset(0, 1),
            zHighTerrain: zHigh,
            zLowTerrain: zLow,
            zDeck: zHigh,
          ),
        ],
        flights: const [],
      );
    }

    (double zHigh, double zLow) sampleCross(Offset center, Offset normal) {
      final leftW = pathway.width * 0.5 + (pathway.curbMode.hasLeft ? pathway.curbWidth : 0.0);
      final rightW = pathway.width * 0.5 + (pathway.curbMode.hasRight ? pathway.curbWidth : 0.0);
      final probes = <Offset>[
        center,
        center + normal * (pathway.width * 0.5),
        center - normal * (pathway.width * 0.5),
        if (leftW > pathway.width * 0.5 + 1e-4) center + normal * leftW,
        if (rightW > pathway.width * 0.5 + 1e-4) center - normal * rightW,
      ];
      final vals = <double>[];
      for (final p in probes) {
        final v = tryGroundZAt?.call(p);
        if (v != null) vals.add(v);
      }
      if (vals.isEmpty) {
        final fb = groundZAt(center);
        return (fb, fb);
      }
      return (vals.reduce(math.max), vals.reduce(math.min));
    }

    final baseCount = math.max(2, (len / stepMeters).ceil());
    final ratios = <double>{
      for (var i = 0; i <= baseCount; i++) i / baseCount,
    };

    // Resolve non-overlapping longitudinal intervals for stair groups.
    final resolvedRanges = _resolveFlightRanges(pathway.stairGroups, len);
    for (final r in resolvedRanges) {
      ratios.add((r.sStart / len).clamp(0.0, 1.0));
      ratios.add((r.sEnd / len).clamp(0.0, 1.0));
      final count = math.max(1, r.group.stepCount);
      for (var k = 1; k < count; k++) {
        final s = r.sStart + (r.sEnd - r.sStart) * (k / count);
        ratios.add((s / len).clamp(0.0, 1.0));
      }
    }

    final sortedRatios = ratios.toList()..sort();
    final rawStations = <ArchitectPathwayStation>[];
    for (final ratio in sortedRatios) {
      final sample = sampleAtRatio(pathway, ratio);
      final (zHigh, zLow) = sampleCross(sample.center, sample.normal);
      rawStations.add(
        ArchitectPathwayStation(
          s: ratio * len,
          ratio: ratio,
          center: sample.center,
          tangent: sample.tangent,
          normal: sample.normal,
          zHighTerrain: zHigh,
          zLowTerrain: zLow,
          zDeck: zHigh,
        ),
      );
    }

    if (resolvedRanges.isEmpty) {
      if (pathway.slopePercent != null) {
        final z0 = rawStations.first.zHighTerrain;
        final slope = pathway.slopePercent! / 100.0;
        return ArchitectPathwayProfile(
          pathway: pathway,
          totalLength: len,
          stations: [
            for (final st in rawStations) st.withDeck(z0 + slope * st.s),
          ],
          flights: const [],
        );
      }
      return ArchitectPathwayProfile(
        pathway: pathway,
        totalLength: len,
        stations: rawStations,
        flights: const [],
      );
    }

    // Solve longitudinal leveled approaches + stair step elevations.
    final z0 = rawStations.first.zHighTerrain;
    final zL = pathway.slopePercent != null
        ? z0 + (pathway.slopePercent! / 100.0) * len
        : rawStations.last.zHighTerrain;
    final totalRise = zL - z0;
    final totalFlightRun = resolvedRanges.fold<double>(
      0.0,
      (sum, r) => sum + (r.sEnd - r.sStart),
    );
    final remRun = math.max(0.05, len - totalFlightRun);

    // Determine how much vertical rise each flight absorbs.
    final desiredApproachSlope =
        (totalRise.abs() / len) <= 0.05 ? totalRise / len : totalRise.sign * 0.035;
    final remainingApproachRise = desiredApproachSlope * remRun;
    final totalFlightRise = totalRise - remainingApproachRise;
    final totalSteps = resolvedRanges.fold<int>(
      0,
      (sum, r) => sum + math.max(1, r.group.stepCount),
    );

    final flightRises = <double>[];
    for (final r in resolvedRanges) {
      double dh;
      if (r.group.riserHeight != null) {
        final dir = totalRise.abs() > 1e-3
            ? totalRise.sign
            : _localSlopeSign(rawStations, r.sStart, r.sEnd);
        dh = dir * r.group.stepCount * r.group.riserHeight!.abs();
      } else if (totalRise.abs() > 0.04) {
        dh = totalFlightRise * (r.group.stepCount / math.max(1, totalSteps));
      } else {
        final za = _interpHighTerrain(rawStations, r.sStart);
        final zb = _interpHighTerrain(rawStations, r.sEnd);
        dh = zb - za;
      }
      flightRises.add(dh);
    }

    // Distribute residual rise proportionally along the approach segments.
    final actualFlightSum = flightRises.fold<double>(0.0, (a, b) => a + b);
    final residualRise = totalRise - actualFlightSum;
    final approachSlope = residualRise / remRun;

    final flights = <ArchitectPathwayStairFlight>[];
    var cursorS = 0.0;
    var cursorZ = z0;

    // Anchor elevation knots across approaches and flight boundaries.
    final knots = <({double s, double z})>[(s: 0.0, z: z0)];
    for (var i = 0; i < resolvedRanges.length; i++) {
      final r = resolvedRanges[i];
      final approachLen = math.max(0.0, r.sStart - cursorS);
      final zStart = cursorZ + approachSlope * approachLen;
      final zEnd = zStart + flightRises[i];
      knots.add((s: r.sStart, z: zStart));
      knots.add((s: r.sEnd, z: zEnd));

      final count = math.max(1, r.group.stepCount);
      final riser = (zEnd - zStart) / count;
      final steps = <ArchitectPathwayStep>[];
      for (var k = 0; k < count; k++) {
        final sA = r.sStart + (r.sEnd - r.sStart) * (k / count);
        final sB = r.sStart + (r.sEnd - r.sStart) * ((k + 1) / count);
        final sampleA = sampleAtRatio(pathway, (sA / len).clamp(0.0, 1.0));
        final sampleB = sampleAtRatio(pathway, (sB / len).clamp(0.0, 1.0));
        final zStepBot = zStart + riser * k;
        final zStepTop = zStart + riser * (k + 1);
        final (_, zLowA) = sampleCross(sampleA.center, sampleA.normal);
        final (_, zLowB) = sampleCross(sampleB.center, sampleB.normal);
        steps.add(
          ArchitectPathwayStep(
            s0: sA,
            s1: sB,
            zBottom: math.min(zStepBot, zStepTop),
            zTop: riser >= 0 ? zStepTop : zStepBot,
            zLowTerrain: math.min(zLowA, zLowB),
            p0Center: sampleA.center,
            p1Center: sampleB.center,
            normal0: sampleA.normal,
            normal1: sampleB.normal,
          ),
        );
      }

      flights.add(
        ArchitectPathwayStairFlight(
          group: r.group,
          sStart: r.sStart,
          sEnd: r.sEnd,
          zStart: zStart,
          zEnd: zEnd,
          riserHeight: riser,
          steps: steps,
        ),
      );
      cursorS = r.sEnd;
      cursorZ = zEnd;
    }
    knots.add((s: len, z: zL));

    double evalDeckAt(double s) {
      for (final f in flights) {
        if (s >= f.sStart - 1e-6 && s <= f.sEnd + 1e-6) {
          for (final step in f.steps) {
            if (s >= step.s0 - 1e-6 && s <= step.s1 + 1e-6) {
              return step.zTop;
            }
          }
        }
      }
      for (var i = 0; i + 1 < knots.length; i++) {
        final a = knots[i];
        final b = knots[i + 1];
        if (s >= a.s - 1e-6 && s <= b.s + 1e-6) {
          final span = b.s - a.s;
          if (span < 1e-6) return a.z;
          final t = ((s - a.s) / span).clamp(0.0, 1.0);
          return a.z + (b.z - a.z) * t;
        }
      }
      return zL;
    }

    final solvedStations = [
      for (final st in rawStations) st.withDeck(evalDeckAt(st.s)),
    ];

    return ArchitectPathwayProfile(
      pathway: pathway,
      totalLength: len,
      stations: solvedStations,
      flights: flights,
    );
  }

  /// Computes the natural end-to-end terrain slope along [pathway] in percent.
  static double computeTerrainSlopePercent(
    ArchitectPathway pathway, {
    required double Function(Offset p) groundZAt,
    double? Function(Offset p)? tryGroundZAt,
  }) {
    if (pathway.closed || pathway.points.length < 2) return 0.0;
    final profile = resolveProfile(
      pathway.copyWith(stairGroups: const [], clearSlopePercent: true),
      groundZAt: groundZAt,
      tryGroundZAt: tryGroundZAt,
      stepMeters: 0.40,
    );
    if (profile.totalLength < 1e-4 || profile.stations.length < 2) return 0.0;
    final dz =
        profile.stations.last.zHighTerrain - profile.stations.first.zHighTerrain;
    return (dz / profile.totalLength) * 100.0;
  }

  /// Automatically detects steep slope intervals (`> [maxSlope]`) along [pathway]
  /// and creates comfortably sized stair groups to level the pathway grade.
  static List<ArchitectPathwayStairGroup> autoGenerateStairGroups(
    ArchitectPathway pathway, {
    required double Function(Offset p) groundZAt,
    double? Function(Offset p)? tryGroundZAt,
    double maxSlope = defaultMaxComfortableSlope,
    double targetRiser = defaultTargetRiser,
    double treadDepth = defaultTreadDepth,
  }) {
    if (pathway.closed || pathway.points.length < 2) return const [];
    final baseProfile = resolveProfile(
      pathway.copyWith(stairGroups: const []),
      groundZAt: groundZAt,
      tryGroundZAt: tryGroundZAt,
      stepMeters: 0.40,
    );
    final len = baseProfile.totalLength;
    final stations = baseProfile.stations;
    if (len < treadDepth * 2 || stations.length < 2) return const [];

    // Identify contiguous steep spans along the centerline.
    final steepSpans = <(double s0, double s1, double dz)>[];
    double? curStart;
    double curStartZ = 0.0;
    for (var i = 0; i + 1 < stations.length; i++) {
      final a = stations[i];
      final b = stations[i + 1];
      final ds = b.s - a.s;
      if (ds < 1e-4) continue;
      final slope = (b.zDeck - a.zDeck).abs() / ds;
      if (slope > maxSlope) {
        if (curStart == null) {
          curStart = a.s;
          curStartZ = a.zDeck;
        }
      } else if (curStart != null) {
        steepSpans.add((curStart, a.s, a.zDeck - curStartZ));
        curStart = null;
      }
    }
    if (curStart != null) {
      steepSpans.add((
        curStart,
        stations.last.s,
        stations.last.zDeck - curStartZ,
      ));
    }

    // Fallback: if overall end-to-end slope exceeds maxSlope even though local
    // intervals were noisy, place one centered group.
    if (steepSpans.isEmpty) {
      final overallRise = stations.last.zDeck - stations.first.zDeck;
      if (overallRise.abs() / len > maxSlope) {
        steepSpans.add((0.0, len, overallRise));
      }
    }
    if (steepSpans.isEmpty) return const [];

    // Merge spans separated by less than 1.2 m.
    final merged = <(double s0, double s1, double dz)>[];
    for (final span in steepSpans) {
      if (merged.isNotEmpty && span.$1 - merged.last.$2 < 1.20) {
        final prev = merged.removeLast();
        merged.add((prev.$1, span.$2, prev.$3 + span.$3));
      } else {
        merged.add(span);
      }
    }

    final now = DateTime.now().microsecondsSinceEpoch;
    final groups = <ArchitectPathwayStairGroup>[];
    var idx = 0;
    for (final (s0, s1, dz) in merged) {
      final spanLen = math.max(treadDepth * 2, s1 - s0);
      final excessRise = math.max(0.0, dz.abs() - spanLen * 0.03);
      final rawSteps = (math.max(dz.abs(), excessRise) / targetRiser).round();
      final maxFitSteps = math.max(2, ((len * 0.85) / treadDepth).floor());
      final stepCount = rawSteps.clamp(2, math.min(16, maxFitSteps)).toInt();
      final centerS = ((s0 + s1) * 0.5).clamp(
        stepCount * treadDepth * 0.5,
        math.max(stepCount * treadDepth * 0.5, len - stepCount * treadDepth * 0.5),
      );
      groups.add(
        ArchitectPathwayStairGroup(
          id: 'pstep_${now}_${idx++}',
          centerRatio: (centerS / len).clamp(0.05, 0.95),
          stepCount: stepCount,
          treadDepth: treadDepth,
        ),
      );
    }
    return clampStairGroups(groups, len);
  }

  /// Ensures stair groups stay within `[0, totalLength]` and do not overlap.
  static List<ArchitectPathwayStairGroup> clampStairGroups(
    List<ArchitectPathwayStairGroup> groups,
    double totalLength,
  ) {
    if (groups.isEmpty || totalLength <= 1e-4) return const [];
    final sorted = List<ArchitectPathwayStairGroup>.of(groups)
      ..sort((a, b) => a.centerRatio.compareTo(b.centerRatio));
    final out = <ArchitectPathwayStairGroup>[];
    const minGap = 0.25;
    var minCenter = 0.0;
    for (final g in sorted) {
      final maxSteps = math.max(1, ((totalLength - 0.1) / g.treadDepth).floor());
      final count = g.stepCount.clamp(1, maxSteps);
      final halfRun = count * g.treadDepth * 0.5;
      final lo = math.max(halfRun, minCenter + halfRun);
      final hi = math.max(lo, totalLength - halfRun);
      final center = (g.centerRatio * totalLength).clamp(lo, hi);
      out.add(
        g.copyWith(
          stepCount: count,
          centerRatio: (center / totalLength).clamp(0.01, 0.99),
        ),
      );
      minCenter = center + halfRun + minGap;
    }
    return out;
  }

  /// Computes the offset leader-line handle for moving a stair group along [pathway].
  static PathwayStairGroupHandle stairGroupHandle(
    ArchitectPathway pathway,
    ArchitectPathwayStairGroup group,
    double scale, {
    double offsetLengthPx = 50.0,
  }) {
    final len = math.max(1e-4, pathway.centerlineLength);
    final r = group.centerRatio.clamp(0.0, 1.0);
    final sample = sampleAtRatio(pathway, r);
    final clearance = (offsetLengthPx > 0 ? offsetLengthPx : 48.0) / math.max(scale, 1e-4);
    // Place stair-group handle on the right side (opposite the default left edge-pull handle)
    // clear of the pathway + right curb.
    final outDist = pathway.rightExtent + clearance;
    final anchor = sample.center - sample.normal * pathway.rightExtent;
    final handle = sample.center - sample.normal * outDist;
    final _ = len;
    return PathwayStairGroupHandle(group: group, anchor: anchor, handle: handle);
  }

  /// Hit-tests stair-group leader handles (and direct stair footprints) on [pathway].
  static ({PathwayStairGroupHandle handle, bool isOffset})? hitTestStairGroup(
    ArchitectPathway pathway,
    Offset point,
    double scale, {
    double offsetLengthPx = 50.0,
  }) {
    if (pathway.closed || pathway.stairGroups.isEmpty || pathway.points.length < 2) {
      return null;
    }
    final effScale = math.max(scale, 1e-4);
    final offsetTol = math.max(28.0 / effScale, 0.35);
    var best = offsetTol;
    PathwayStairGroupHandle? hit;
    for (final g in pathway.stairGroups) {
      final h = stairGroupHandle(
        pathway,
        g,
        effScale,
        offsetLengthPx: offsetLengthPx,
      );
      final d = (point - h.handle).distance;
      if (d <= best) {
        best = d;
        hit = h;
      }
    }
    if (hit != null) {
      return (handle: hit, isOffset: true);
    }
    final len = math.max(1e-4, pathway.centerlineLength);
    final (ratio, dist) = pathway.projectPoint(point);
    if (dist <= pathway.width * 0.5 + 0.05) {
      final s = ratio.clamp(0.0, 1.0) * len;
      for (final g in pathway.stairGroups) {
        final halfRun = g.runLength * 0.5;
        final gc = g.centerRatio * len;
        if ((s - gc).abs() <= halfRun + 0.10) {
          final h = stairGroupHandle(
            pathway,
            g,
            effScale,
            offsetLengthPx: offsetLengthPx,
          );
          return (handle: h, isOffset: false);
        }
      }
    }
    return null;
  }

  /// Builds 3D solid triangles for [pathway] with transversely-leveled paving,
  /// stepped 3D stair flights, and grounded left/right curbs.
  static List<Triangle3D> buildMesh3D(
    ArchitectPathway pathway, {
    required double Function(Offset p) groundZAt,
    double? Function(Offset p)? tryGroundZAt,
  }) {
    if (pathway.points.length < 2) return const [];
    final pavColor = _paving3DColor(pathway.material);
    const pavSideColor = Color(0xFF78716C);
    const stepRiserColor = Color(0xFF8C867E);
    const curbTopColor = Color(0xFFD6D3D1);
    const curbSideColor = Color(0xFFA8A29E);

    final profile = resolveProfile(
      pathway,
      groundZAt: groundZAt,
      tryGroundZAt: tryGroundZAt,
      stepMeters: 0.35,
    );

    if (pathway.closed) {
      if (pathway.points.length < 3 || profile.stations.isEmpty) return const [];
      final st = profile.stations.first;
      final zTop = st.zDeck + pathway.elevationOffset;
      final zBot = math.min(zTop - pathway.thickness, st.zLowTerrain - 0.10);
      final tris = <Triangle3D>[];
      _addPolygonPrism(
        tris,
        pathway.points,
        zBot: zBot,
        zTop: zTop,
        topColor: pavColor,
        sideColor: pavSideColor,
      );
      if (pathway.curbMode.hasLeft && pathway.curbWidth > 1e-4) {
        final outer = ArchitectPathway.offsetChain(
          pathway.points,
          pathway.curbWidth,
          closed: true,
        );
        final zCurbTop = st.zDeck + pathway.curbHeight;
        final n = math.min(pathway.points.length, outer.length);
        for (var i = 0; i < n; i++) {
          final next = (i + 1) % n;
          _addPrismSpan(
            tris,
            bl0: pathway.points[i],
            bl1: pathway.points[next],
            br0: outer[i],
            br1: outer[next],
            zB0: zBot,
            zB1: zBot,
            zT0: zCurbTop,
            zT1: zCurbTop,
            topColor: curbTopColor,
            sideColor: curbSideColor,
            capStart: false,
            capEnd: false,
          );
        }
      }
      return tris;
    }

    final stations = profile.stations;
    if (stations.length < 2) return const [];

    final tris = <Triangle3D>[];
    final halfW = pathway.width * 0.5;
    final hasLeft = pathway.curbMode.hasLeft && pathway.curbWidth > 1e-4;
    final hasRight = pathway.curbMode.hasRight && pathway.curbWidth > 1e-4;

    ArchitectPathwayStep? stepContaining(double sMid) {
      for (final f in profile.flights) {
        if (sMid >= f.sStart - 1e-6 && sMid <= f.sEnd + 1e-6) {
          for (final st in f.steps) {
            if (sMid >= st.s0 - 1e-6 && sMid <= st.s1 + 1e-6) return st;
          }
        }
      }
      return null;
    }

    for (var i = 0; i + 1 < stations.length; i++) {
      final a = stations[i];
      final b = stations[i + 1];
      if ((b.s - a.s) < 1e-5) continue;
      final sMid = (a.s + b.s) * 0.5;
      final step = stepContaining(sMid);

      final aLeft = a.center + a.normal * halfW;
      final aRight = a.center - a.normal * halfW;
      final bLeft = b.center + b.normal * halfW;
      final bRight = b.center - b.normal * halfW;

      final zTopA = step != null
          ? step.zTop + pathway.elevationOffset
          : a.zDeck + pathway.elevationOffset;
      final zTopB = step != null
          ? step.zTop + pathway.elevationOffset
          : b.zDeck + pathway.elevationOffset;
      final zBotA = math.min(
        zTopA - pathway.thickness,
        a.zLowTerrain - 0.08,
      );
      final zBotB = math.min(
        zTopB - pathway.thickness,
        b.zLowTerrain - 0.08,
      );

      _addPrismSpan(
        tris,
        bl0: aLeft,
        bl1: bLeft,
        br0: aRight,
        br1: bRight,
        zB0: zBotA,
        zB1: zBotB,
        zT0: zTopA,
        zT1: zTopB,
        topColor: pavColor,
        sideColor: step != null ? stepRiserColor : pavSideColor,
        capStart: i == 0 || step != null,
        capEnd: i + 1 == stations.length - 1 || step != null,
      );

      if (hasLeft) {
        final aOuterL = a.center + a.normal * (halfW + pathway.curbWidth);
        final bOuterL = b.center + b.normal * (halfW + pathway.curbWidth);
        final zCTopA = a.zDeck + pathway.curbHeight;
        final zCTopB = b.zDeck + pathway.curbHeight;
        final zCBotA = math.min(
          a.zDeck + pathway.elevationOffset - pathway.thickness,
          a.zLowTerrain - 0.10,
        );
        final zCBotB = math.min(
          b.zDeck + pathway.elevationOffset - pathway.thickness,
          b.zLowTerrain - 0.10,
        );
        _addPrismSpan(
          tris,
          bl0: aOuterL,
          bl1: bOuterL,
          br0: aLeft,
          br1: bLeft,
          zB0: zCBotA,
          zB1: zCBotB,
          zT0: zCTopA,
          zT1: zCTopB,
          topColor: curbTopColor,
          sideColor: curbSideColor,
          capStart: i == 0,
          capEnd: i + 1 == stations.length - 1,
        );
      }

      if (hasRight) {
        final aOuterR = a.center - a.normal * (halfW + pathway.curbWidth);
        final bOuterR = b.center - b.normal * (halfW + pathway.curbWidth);
        final zCTopA = a.zDeck + pathway.curbHeight;
        final zCTopB = b.zDeck + pathway.curbHeight;
        final zCBotA = math.min(
          a.zDeck + pathway.elevationOffset - pathway.thickness,
          a.zLowTerrain - 0.10,
        );
        final zCBotB = math.min(
          b.zDeck + pathway.elevationOffset - pathway.thickness,
          b.zLowTerrain - 0.10,
        );
        _addPrismSpan(
          tris,
          bl0: aRight,
          bl1: bRight,
          br0: aOuterR,
          br1: bOuterR,
          zB0: zCBotA,
          zB1: zCBotB,
          zT0: zCTopA,
          zT1: zCTopB,
          topColor: curbTopColor,
          sideColor: curbSideColor,
          capStart: i == 0,
          capEnd: i + 1 == stations.length - 1,
        );
      }
    }

    return tris;
  }

  /// Resolves transversely-leveled & stepped 2D section paths for [pathway]
  /// along [cut], eliminating sideways slope and grounding downhill curbs.
  static ({List<Path> pavingBeds, List<Path> curbs}) buildSectionPaths(
    ArchitectPathway pathway,
    ArchitectSection cut, {
    required double Function(Offset p) groundZAt,
    double? Function(Offset p)? tryGroundZAt,
    required List<(double, double)> Function(List<Offset> poly, ArchitectSection cut)
        cutIntervals,
  }) {
    final pavingBeds = <Path>[];
    final curbs = <Path>[];
    if (pathway.points.length < 2) {
      return (pavingBeds: pavingBeds, curbs: curbs);
    }

    final profile = resolveProfile(
      pathway,
      groundZAt: groundZAt,
      tryGroundZAt: tryGroundZAt,
      stepMeters: 0.35,
    );
    if (profile.stations.isEmpty) {
      return (pavingBeds: pavingBeds, curbs: curbs);
    }

    double deckAtWorld(Offset w) {
      if (pathway.closed || profile.totalLength < 1e-4) {
        return profile.stations.first.zDeck;
      }
      final (ratio, _) = pathway.projectPoint(w);
      return profile.deckZAt(ratio.clamp(0.0, 1.0) * profile.totalLength);
    }

    double stationAtWorld(Offset w) {
      if (pathway.closed || profile.totalLength < 1e-4) return 0.0;
      final (ratio, _) = pathway.projectPoint(w);
      return ratio.clamp(0.0, 1.0) * profile.totalLength;
    }

    final pavIntervals = cutIntervals(pathway.pavingPolygon, cut);
    for (final (s0, s1) in pavIntervals) {
      final w0 = cut.pointAt(s0);
      final w1 = cut.pointAt(s1);
      final st0 = stationAtWorld(w0);
      final st1 = stationAtWorld(w1);

      // Transverse / closed-pad cut: horizontal flat slab!
      if (pathway.closed || (st1 - st0).abs() < 0.05) {
        final zTop = (deckAtWorld(w0) + deckAtWorld(w1)) * 0.5 +
            pathway.elevationOffset;
        final zBot = zTop - pathway.thickness;
        pavingBeds.add(
          Path()
            ..addPolygon([
              Offset(s0, zTop),
              Offset(s1, zTop),
              Offset(s1, zBot),
              Offset(s0, zBot),
            ], true),
        );
      } else {
        // Longitudinal / oblique cut: sample intermediate stations & step risers.
        final cuts = <double>{0.0, 1.0};
        final stepsCount = math.max(4, ((s1 - s0) / 0.30).ceil());
        for (var k = 1; k < stepsCount; k++) {
          cuts.add(k / stepsCount);
        }
        final dSt = st1 - st0;
        for (final f in profile.flights) {
          for (final step in f.steps) {
            for (final edgeS in [step.s0, step.s1]) {
              final u = (edgeS - st0) / dSt;
              if (u > 1e-4 && u < 1.0 - 1e-4) {
                cuts.add((u - 1e-4).clamp(0.0, 1.0));
                cuts.add(u.clamp(0.0, 1.0));
                cuts.add((u + 1e-4).clamp(0.0, 1.0));
              }
            }
          }
        }
        final sorted = cuts.toList()..sort();
        final topPts = <Offset>[];
        final botPts = <Offset>[];
        for (final u in sorted) {
          final sc = s0 + (s1 - s0) * u;
          final st = st0 + dSt * u;
          final zTop = profile.deckZAt(st) + pathway.elevationOffset;
          topPts.add(Offset(sc, zTop));
          botPts.add(Offset(sc, zTop - pathway.thickness));
        }
        pavingBeds.add(
          Path()..addPolygon([...topPts, ...botPts.reversed], true),
        );
      }
    }

    for (final curbPoly in [
      pathway.leftCurbPolygon,
      pathway.rightCurbPolygon,
    ]) {
      if (curbPoly.length < 3) continue;
      for (final (s0, s1) in cutIntervals(curbPoly, cut)) {
        final wMid = cut.pointAt((s0 + s1) * 0.5);
        final zDeck = deckAtWorld(wMid);
        final zGround = tryGroundZAt?.call(wMid) ?? groundZAt(wMid);
        final zTop = zDeck + pathway.curbHeight;
        final zBot = math.min(
          zDeck + pathway.elevationOffset - pathway.thickness,
          zGround - 0.10,
        );
        curbs.add(
          Path()
            ..addRect(Rect.fromLTRB(s0, zBot, s1, zTop)),
        );
      }
    }

    return (pavingBeds: pavingBeds, curbs: curbs);
  }

  static List<({ArchitectPathwayStairGroup group, double sStart, double sEnd})>
      _resolveFlightRanges(
    List<ArchitectPathwayStairGroup> groups,
    double totalLength,
  ) {
    if (groups.isEmpty || totalLength <= 1e-4) return const [];
    final clamped = clampStairGroups(groups, totalLength);
    return [
      for (final g in clamped)
        () {
          final halfRun = g.runLength * 0.5;
          final center = (g.centerRatio * totalLength).clamp(
            halfRun,
            math.max(halfRun, totalLength - halfRun),
          );
          return (
            group: g,
            sStart: (center - halfRun).clamp(0.0, totalLength),
            sEnd: (center + halfRun).clamp(0.0, totalLength),
          );
        }(),
    ];
  }

  static double _localSlopeSign(
    List<ArchitectPathwayStation> stations,
    double s0,
    double s1,
  ) {
    final za = _interpHighTerrain(stations, s0);
    final zb = _interpHighTerrain(stations, s1);
    return zb >= za ? 1.0 : -1.0;
  }

  static double _interpHighTerrain(
    List<ArchitectPathwayStation> stations,
    double s,
  ) {
    if (stations.isEmpty) return 0.0;
    if (s <= stations.first.s) return stations.first.zHighTerrain;
    if (s >= stations.last.s) return stations.last.zHighTerrain;
    for (var i = 0; i + 1 < stations.length; i++) {
      final a = stations[i];
      final b = stations[i + 1];
      if (s >= a.s - 1e-6 && s <= b.s + 1e-6) {
        final span = b.s - a.s;
        if (span < 1e-6) return a.zHighTerrain;
        final t = ((s - a.s) / span).clamp(0.0, 1.0);
        return a.zHighTerrain + (b.zHighTerrain - a.zHighTerrain) * t;
      }
    }
    return stations.last.zHighTerrain;
  }

  static Color _paving3DColor(ArchitectPavingMaterial mat) => switch (mat) {
    ArchitectPavingMaterial.stoneSlabs => const Color(0xFFB8C0C8),
    ArchitectPavingMaterial.cobblePavers => const Color(0xFF9E968E),
    ArchitectPavingMaterial.timberDecking => const Color(0xFFB5835A),
    ArchitectPavingMaterial.gravel => const Color(0xFFC2BDB6),
    ArchitectPavingMaterial.asphalt => const Color(0xFF525860),
    ArchitectPavingMaterial.grassGrid => const Color(0xFF6B9E62),
  };

  static void _addPrismSpan(
    List<Triangle3D> tris, {
    required Offset bl0,
    required Offset bl1,
    required Offset br0,
    required Offset br1,
    required double zB0,
    required double zB1,
    required double zT0,
    required double zT1,
    required Color topColor,
    required Color sideColor,
    bool capStart = true,
    bool capEnd = true,
  }) {
    final vBL0 = Vector3(bl0.dx, bl0.dy, zB0);
    final vBL1 = Vector3(bl1.dx, bl1.dy, zB1);
    final vBR0 = Vector3(br0.dx, br0.dy, zB0);
    final vBR1 = Vector3(br1.dx, br1.dy, zB1);
    final vTL0 = Vector3(bl0.dx, bl0.dy, zT0);
    final vTL1 = Vector3(bl1.dx, bl1.dy, zT1);
    final vTR0 = Vector3(br0.dx, br0.dy, zT0);
    final vTR1 = Vector3(br1.dx, br1.dy, zT1);

    // Top & bottom faces
    tris.add(Triangle3D(v0: vTL0, v1: vTR0, v2: vTR1, color: topColor, isDoubleSided: true));
    tris.add(Triangle3D(v0: vTL0, v1: vTR1, v2: vTL1, color: topColor, isDoubleSided: true));
    tris.add(Triangle3D(v0: vBL0, v1: vBR1, v2: vBR0, color: sideColor, isDoubleSided: true));
    tris.add(Triangle3D(v0: vBL0, v1: vBL1, v2: vBR1, color: sideColor, isDoubleSided: true));

    // Left & right sides
    tris.add(Triangle3D(v0: vBL0, v1: vTL1, v2: vBL1, color: sideColor, isDoubleSided: true));
    tris.add(Triangle3D(v0: vBL0, v1: vTL0, v2: vTL1, color: sideColor, isDoubleSided: true));
    tris.add(Triangle3D(v0: vBR0, v1: vBR1, v2: vTR1, color: sideColor, isDoubleSided: true));
    tris.add(Triangle3D(v0: vBR0, v1: vTR1, v2: vTR0, color: sideColor, isDoubleSided: true));

    if (capStart) {
      tris.add(Triangle3D(v0: vBL0, v1: vBR0, v2: vTR0, color: sideColor, isDoubleSided: true));
      tris.add(Triangle3D(v0: vBL0, v1: vTR0, v2: vTL0, color: sideColor, isDoubleSided: true));
    }
    if (capEnd) {
      tris.add(Triangle3D(v0: vBL1, v1: vTR1, v2: vBR1, color: sideColor, isDoubleSided: true));
      tris.add(Triangle3D(v0: vBL1, v1: vTL1, v2: vTR1, color: sideColor, isDoubleSided: true));
    }
  }

  static void _addPolygonPrism(
    List<Triangle3D> tris,
    List<Offset> poly, {
    required double zBot,
    required double zTop,
    required Color topColor,
    required Color sideColor,
  }) {
    if (poly.length < 3) return;
    for (var i = 0; i < poly.length; i++) {
      final p0 = poly[i];
      final p1 = poly[(i + 1) % poly.length];
      final v00 = Vector3(p0.dx, p0.dy, zBot);
      final v10 = Vector3(p1.dx, p1.dy, zBot);
      final v11 = Vector3(p1.dx, p1.dy, zTop);
      final v01 = Vector3(p0.dx, p0.dy, zTop);
      tris.add(Triangle3D(v0: v00, v1: v10, v2: v11, color: sideColor, isDoubleSided: true));
      tris.add(Triangle3D(v0: v00, v1: v11, v2: v01, color: sideColor, isDoubleSided: true));
    }
    for (var i = 1; i < poly.length - 1; i++) {
      tris.add(
        Triangle3D(
          v0: Vector3(poly[0].dx, poly[0].dy, zTop),
          v1: Vector3(poly[i].dx, poly[i].dy, zTop),
          v2: Vector3(poly[i + 1].dx, poly[i + 1].dy, zTop),
          color: topColor,
          isDoubleSided: true,
        ),
      );
      tris.add(
        Triangle3D(
          v0: Vector3(poly[0].dx, poly[0].dy, zBot),
          v1: Vector3(poly[i + 1].dx, poly[i + 1].dy, zBot),
          v2: Vector3(poly[i].dx, poly[i].dy, zBot),
          color: sideColor,
          isDoubleSided: true,
        ),
      );
    }
  }

  /// Builds 3D corner junction triangles for all touching/intersecting [pathways]
  /// so turns have zero missing outer wedges in 3D.
  static List<({String sourceId, List<Triangle3D> tris})> buildCornerMeshes3D(
    List<ArchitectPathway> pathways, {
    required double Function(Offset p) groundZAt,
    double? Function(Offset p)? tryGroundZAt,
  }) {
    final corners = ArchitectPathwayNetwork.resolveCorners(pathways);
    if (corners.isEmpty) return const [];

    var mergedPaving = Path();
    for (final p in pathways) {
      if (p.pavingPolygon.length >= 3) {
        mergedPaving = _safeOp(
          PathOperation.union,
          mergedPaving,
          Path()..addPolygon(p.pavingPolygon, true),
        );
      }
    }
    for (final c in corners) {
      mergedPaving = _safeOp(PathOperation.union, mergedPaving, c.pavingCorner);
    }

    double? endpointDeckZ(ArchitectPathway seg, Offset node) {
      if (seg.slopePercent == null && seg.stairGroups.isEmpty) return null;
      final prof = resolveProfile(
        seg,
        groundZAt: groundZAt,
        tryGroundZAt: tryGroundZAt,
      );
      if (prof.stations.isEmpty) return null;
      return (seg.startPoint - node).distance <= (seg.endPoint - node).distance
          ? prof.stations.first.zDeck
          : prof.stations.last.zDeck;
    }

    final result = <({String sourceId, List<Triangle3D> tris})>[];
    for (final c in corners) {
      final tris = <Triangle3D>[];
      final samplePts = <Offset>[
        c.node,
        for (final loop in ArchitectPathSolid.contours(c.pavingCorner)) ...loop,
      ];
      final zs = <double>[
        for (final pt in samplePts) tryGroundZAt?.call(pt) ?? groundZAt(pt),
      ];
      final deckA = endpointDeckZ(c.a, c.node);
      final deckB = endpointDeckZ(c.b, c.node);
      final explicitDecks = [?deckA, ?deckB];
      final zHigh = explicitDecks.isNotEmpty
          ? explicitDecks.reduce(math.max)
          : (zs.isEmpty ? groundZAt(c.node) : zs.reduce(math.max));
      final zLow = zs.isEmpty ? zHigh : zs.reduce(math.min);
      final src = c.a;
      final zPavTop = zHigh + src.elevationOffset;
      final zPavBot = math.min(zPavTop - src.thickness, zLow - 0.08);
      final pavColor = _paving3DColor(src.material);
      if ((zPavTop - zPavBot) > 1e-4) {
        tris.addAll(
          ArchitectPathSolid.extrude(c.pavingCorner, zPavBot, zPavTop, pavColor),
        );
      }

      for (final curb in c.curbCorners) {
        final clipped = _safeOp(
          PathOperation.difference,
          curb.path,
          mergedPaving,
        );
        if (clipped.getBounds().isEmpty) continue;
        final zCTop = zHigh + curb.curbHeight;
        final zCBot = math.min(zPavBot, zLow - 0.10);
        if ((zCTop - zCBot) > 1e-4) {
          tris.addAll(
            ArchitectPathSolid.extrude(
              clipped,
              zCBot,
              zCTop,
              const Color(0xFFD6D3D1),
            ),
          );
        }
      }

      if (tris.isNotEmpty) {
        result.add((sourceId: src.id, tris: tris));
      }
    }
    return result;
  }

  static Path _safeOp(PathOperation op, Path a, Path b) {
    if (a.getBounds().isEmpty) return op == PathOperation.union ? b : a;
    if (b.getBounds().isEmpty) return a;
    try {
      return Path.combine(op, a, b);
    } catch (_) {
      return a;
    }
  }
}

/// Resolved corner miter geometry connecting two touching/intersecting pathway
/// segments across paving and left/right curbs.
class ArchitectPathwayCorner {
  final Offset node;
  final ArchitectPathway a;
  final ArchitectPathway b;
  final Path pavingCorner;
  final List<({Path path, double curbHeight})> curbCorners;

  const ArchitectPathwayCorner({
    required this.node,
    required this.a,
    required this.b,
    required this.pavingCorner,
    required this.curbCorners,
  });
}

/// Computes seamless mitered corner & T-junction fills between pathway segments
/// (for both 2D plan rendering, live draft preview, and 3D meshing).
class ArchitectPathwayNetwork {
  ArchitectPathwayNetwork._();

  static List<ArchitectPathwayCorner> resolveCorners(
    List<ArchitectPathway> pathways,
  ) {
    final segs = [
      for (final p in pathways)
        if (p.isSegment && p.chordLength >= 1e-4) p,
    ];
    if (segs.length < 2) return const [];

    final corners = <ArchitectPathwayCorner>[];
    for (var i = 0; i < segs.length; i++) {
      final a = segs[i];
      for (var j = i + 1; j < segs.length; j++) {
        final b = segs[j];
        final c = _cornerBetween(a, b);
        if (c != null) corners.add(c);
      }
    }
    return corners;
  }

  static ArchitectPathwayCorner? _cornerBetween(
    ArchitectPathway a,
    ArchitectPathway b,
  ) {
    if (a.isCurved || b.isCurved) {
      return _curvedCorner(a, b);
    }
    final a0 = a.centerStart, a1 = a.centerEnd;
    final b0 = b.centerStart, b1 = b.centerEnd;
    final maxReach = 6.0 * math.max(a.totalHalfWidth, b.totalHalfWidth);

    final cNode = BimLineGeometry.intersection(
      a0,
      a1,
      b0,
      b1,
      firstFinite: false,
      secondFinite: false,
    );

    final draftTouch = [
      a.startPoint,
      a.endPoint,
    ].any(
      (pa) => [b.startPoint, b.endPoint].any((pb) => (pa - pb).distance < 0.03),
    );
    final centerTouch = [
      a0,
      a1,
    ].any((pa) => [b0, b1].any((pb) => (pa - pb).distance < 0.03));

    if (cNode == null) {
      if (!draftTouch && !centerTouch) return null;
      return _parallelBridge(a, b);
    }

    final cosAngle =
        (a.unitVector.dx * b.unitVector.dx + a.unitVector.dy * b.unitVector.dy)
            .abs();
    if (cosAngle > 0.999) {
      if (!draftTouch && !centerTouch) return null;
      return _parallelBridge(a, b);
    }

    final dA = _distToSegment(cNode, a0, a1);
    final dB = _distToSegment(cNode, b0, b1);
    final proximityLimit =
        2.5 * math.max(a.totalHalfWidth, b.totalHalfWidth) + 0.05;
    final finiteCenterHit =
        BimLineGeometry.intersection(
          a0,
          a1,
          b0,
          b1,
          firstFinite: true,
          secondFinite: true,
        ) !=
        null;
    final bodyContact = [
      a.startPoint,
      a.endPoint,
    ].any((pt) => b.containsPoint(pt, tolerance: 0.02)) ||
        [
          b.startPoint,
          b.endPoint,
        ].any((pt) => a.containsPoint(pt, tolerance: 0.02));

    if (!finiteCenterHit &&
        !draftTouch &&
        !centerTouch &&
        !bodyContact &&
        (dA > proximityLimit || dB > proximityLimit)) {
      return null;
    }
    if (dA > proximityLimit * 1.5 || dB > proximityLimit * 1.5) {
      return null;
    }

    final pavingCorner = _stripCorner(
      a,
      -a.width * 0.5,
      a.width * 0.5,
      b,
      -b.width * 0.5,
      b.width * 0.5,
      cNode,
      maxReach,
    );
    if (pavingCorner == null || pavingCorner.getBounds().isEmpty) return null;

    // Pair active curbs when both segments terminate near the corner.
    final curbCorners = <({Path path, double curbHeight})>[];
    final aNearEnd = dA <= proximityLimit &&
        math.min((cNode - a0).distance, (cNode - a1).distance) <=
            proximityLimit;
    final bNearEnd = dB <= proximityLimit &&
        math.min((cNode - b0).distance, (cNode - b1).distance) <=
            proximityLimit;
    if (aNearEnd && bNearEnd) {
      final uAAway = (a0 - cNode).distance < (a1 - cNode).distance
          ? a.unitVector
          : -a.unitVector;
      final uBAway = (b0 - cNode).distance < (b1 - cNode).distance
          ? b.unitVector
          : -b.unitVector;

      final aStrips = <(double low, double high, Offset outN)>[
        if (a.curbMode.hasLeft && a.curbWidth > 1e-4)
          (a.width * 0.5, a.width * 0.5 + a.curbWidth, a.normalVector),
        if (a.curbMode.hasRight && a.curbWidth > 1e-4)
          (-(a.width * 0.5 + a.curbWidth), -a.width * 0.5, -a.normalVector),
      ];
      final bStrips = <(double low, double high, Offset outN)>[
        if (b.curbMode.hasLeft && b.curbWidth > 1e-4)
          (b.width * 0.5, b.width * 0.5 + b.curbWidth, b.normalVector),
        if (b.curbMode.hasRight && b.curbWidth > 1e-4)
          (-(b.width * 0.5 + b.curbWidth), -b.width * 0.5, -b.normalVector),
      ];

      for (final sa in aStrips) {
        final dotA = sa.$3.dx * uBAway.dx + sa.$3.dy * uBAway.dy;
        for (final sb in bStrips) {
          final dotB = sb.$3.dx * uAAway.dx + sb.$3.dy * uAAway.dy;
          if (dotA * dotB <= 0.0) continue;
          final cp = _stripCorner(
            a,
            sa.$1,
            sa.$2,
            b,
            sb.$1,
            sb.$2,
            cNode,
            maxReach,
          );
          if (cp != null && !cp.getBounds().isEmpty) {
            curbCorners.add((
              path: cp,
              curbHeight: math.max(a.curbHeight, b.curbHeight),
            ));
          }
        }
      }
    }

    return ArchitectPathwayCorner(
      node: cNode,
      a: a,
      b: b,
      pavingCorner: pavingCorner,
      curbCorners: curbCorners,
    );
  }

  static ArchitectPathwayCorner? _parallelBridge(
    ArchitectPathway a,
    ArchitectPathway b,
  ) {
    final a0 = a.centerStart, a1 = a.centerEnd;
    final b0 = b.centerStart, b1 = b.centerEnd;
    final pairs = [
      (a0, b0, true, true),
      (a0, b1, true, false),
      (a1, b0, false, true),
      (a1, b1, false, false),
    ];
    (Offset pa, Offset pb, bool aStart, bool bStart)? best;
    var bestDist = 0.05;
    for (final p in pairs) {
      final d = (p.$1 - p.$2).distance;
      if (d < bestDist) {
        bestDist = d;
        best = p;
      }
    }
    // Also bridge if drafted endpoints touch at reference line
    if (best == null) {
      final dPairs = [
        (a.startPoint, b.startPoint, a0, b0, true, true),
        (a.startPoint, b.endPoint, a0, b1, true, false),
        (a.endPoint, b.startPoint, a1, b0, false, true),
        (a.endPoint, b.endPoint, a1, b1, false, false),
      ];
      for (final dp in dPairs) {
        if ((dp.$1 - dp.$2).distance < 0.03) {
          best = (dp.$3, dp.$4, dp.$5, dp.$6);
          break;
        }
      }
    }
    if (best == null) return null;
    final capA = best.$1;
    final capB = best.$2;
    if ((capA - capB).distance < 1e-4 && (a.width - b.width).abs() < 1e-4) {
      return null;
    }
    final poly = [
      capA + a.normalVector * (a.width * 0.5),
      capA - a.normalVector * (a.width * 0.5),
      capB - b.normalVector * (b.width * 0.5),
      capB + b.normalVector * (b.width * 0.5),
    ];
    return ArchitectPathwayCorner(
      node: (capA + capB) * 0.5,
      a: a,
      b: b,
      pavingCorner: Path()..addPolygon(poly, true),
      curbCorners: const [],
    );
  }

  static ArchitectPathwayCorner? _curvedCorner(
    ArchitectPathway a,
    ArchitectPathway b,
  ) {
    final candidates = <Offset>[
      for (final pa in [a.startPoint, a.endPoint, a.centerStart, a.centerEnd])
        for (final pb in [b.startPoint, b.endPoint, b.centerStart, b.centerEnd])
          if ((pa - pb).distance < 0.05) (pa + pb) * 0.5,
    ];
    if (candidates.isEmpty) return null;
    final node = candidates.first;
    final reach = math.max(a.totalHalfWidth, b.totalHalfWidth) * 3.0;
    Path extended(ArchitectPathway pw, double low, double high) {
      final len = math.max(0.1, pw.centerlineLength);
      final extra = math.min(reach / len, 0.35);
      final arc = pw.arc;
      if (arc != null) {
        return Path()
          ..addPolygon(
            arc.face(
              pw.centerLineOffset + low,
              pw.centerLineOffset + high,
              from: -extra,
              to: 1.0 + extra,
            ),
            true,
          );
      }
      final s = pw.centerStart - pw.unitVector * (len * extra);
      final e = pw.centerEnd + pw.unitVector * (len * extra);
      return Path()
        ..addPolygon([
          s + pw.normalVector * low,
          e + pw.normalVector * low,
          e + pw.normalVector * high,
          s + pw.normalVector * high,
        ], true);
    }

    final clipRect = Path()..addRect(Rect.fromCircle(center: node, radius: reach));
    final pav = ArchitectPathwayGeometry._safeOp(
      PathOperation.intersect,
      ArchitectPathwayGeometry._safeOp(
        PathOperation.intersect,
        extended(a, -a.width * 0.5, a.width * 0.5),
        extended(b, -b.width * 0.5, b.width * 0.5),
      ),
      clipRect,
    );
    if (pav.getBounds().isEmpty) return null;
    return ArchitectPathwayCorner(
      node: node,
      a: a,
      b: b,
      pavingCorner: pav,
      curbCorners: const [],
    );
  }

  static Path? _stripCorner(
    ArchitectPathway a,
    double lowA,
    double highA,
    ArchitectPathway b,
    double lowB,
    double highB,
    Offset cNode,
    double maxReach,
  ) {
    final a0 = a.centerStart, a1 = a.centerEnd;
    final b0 = b.centerStart, b1 = b.centerEnd;
    final uA = a.unitVector, nA = a.normalVector;
    final uB = b.unitVector, nB = b.normalVector;

    Offset? inter(double oA, double oB) => BimLineGeometry.intersection(
      a0 + nA * oA,
      a1 + nA * oA,
      b0 + nB * oB,
      b1 + nB * oB,
      firstFinite: false,
      secondFinite: false,
    );

    Offset clampPt(Offset p) {
      final d = p - cNode;
      if (d.distance <= maxReach) return p;
      return cNode + d * (maxReach / d.distance);
    }

    final pLL = inter(lowA, lowB);
    final pLH = inter(lowA, highB);
    final pHH = inter(highA, highB);
    final pHL = inter(highA, lowB);
    if (pLL == null || pLH == null || pHH == null || pHL == null) return null;

    var combined = Path()
      ..addPolygon([
        clampPt(pLL),
        clampPt(pLH),
        clampPt(pHH),
        clampPt(pHL),
      ], true);

    double along(Offset pt, Offset origin, Offset u) =>
        (pt.dx - origin.dx) * u.dx + (pt.dy - origin.dy) * u.dy;

    final lenA = (a1 - a0).distance;
    final nearStartA = (a0 - cNode).distance < (a1 - cNode).distance;
    final alA = [
      along(pLL, a0, uA),
      along(pLH, a0, uA),
      along(pHH, a0, uA),
      along(pHL, a0, uA),
    ];
    final minA = alA.reduce(math.min);
    final maxA = alA.reduce(math.max);
    if (!nearStartA && lenA < minA - 1e-4) {
      // Connect end cap of A to the nearer B face along A
      final useLowB = (along(pLL, a0, uA) + along(pHL, a0, uA)) <=
          (along(pLH, a0, uA) + along(pHH, a0, uA));
      final qLow = clampPt(useLowB ? pLL : pLH);
      final qHigh = clampPt(useLowB ? pHL : pHH);
      final bridge = Path()
        ..addPolygon([
          a1 + nA * lowA,
          a1 + nA * highA,
          qHigh,
          qLow,
        ], true);
      combined = ArchitectPathwayGeometry._safeOp(
        PathOperation.union,
        combined,
        bridge,
      );
    } else if (nearStartA && 0 > maxA + 1e-4) {
      final useLowB = (along(pLL, a0, uA) + along(pHL, a0, uA)) >=
          (along(pLH, a0, uA) + along(pHH, a0, uA));
      final qLow = clampPt(useLowB ? pLL : pLH);
      final qHigh = clampPt(useLowB ? pHL : pHH);
      final bridge = Path()
        ..addPolygon([
          a0 + nA * lowA,
          a0 + nA * highA,
          qHigh,
          qLow,
        ], true);
      combined = ArchitectPathwayGeometry._safeOp(
        PathOperation.union,
        combined,
        bridge,
      );
    }

    final lenB = (b1 - b0).distance;
    final nearStartB = (b0 - cNode).distance < (b1 - cNode).distance;
    final alB = [
      along(pLL, b0, uB),
      along(pLH, b0, uB),
      along(pHH, b0, uB),
      along(pHL, b0, uB),
    ];
    final minB = alB.reduce(math.min);
    final maxB = alB.reduce(math.max);
    if (!nearStartB && lenB < minB - 1e-4) {
      final useLowA = (along(pLL, b0, uB) + along(pLH, b0, uB)) <=
          (along(pHL, b0, uB) + along(pHH, b0, uB));
      final qLow = clampPt(useLowA ? pLL : pHL);
      final qHigh = clampPt(useLowA ? pLH : pHH);
      final bridge = Path()
        ..addPolygon([
          b1 + nB * lowB,
          b1 + nB * highB,
          qHigh,
          qLow,
        ], true);
      combined = ArchitectPathwayGeometry._safeOp(
        PathOperation.union,
        combined,
        bridge,
      );
    } else if (nearStartB && 0 > maxB + 1e-4) {
      final useLowA = (along(pLL, b0, uB) + along(pLH, b0, uB)) >=
          (along(pHL, b0, uB) + along(pHH, b0, uB));
      final qLow = clampPt(useLowA ? pLL : pHL);
      final qHigh = clampPt(useLowA ? pLH : pHH);
      final bridge = Path()
        ..addPolygon([
          b0 + nB * lowB,
          b0 + nB * highB,
          qHigh,
          qLow,
        ], true);
      combined = ArchitectPathwayGeometry._safeOp(
        PathOperation.union,
        combined,
        bridge,
      );
    }

    return combined;
  }

  static double _distToSegment(Offset p, Offset a, Offset b) {
    final ab = b - a;
    final len2 = ab.dx * ab.dx + ab.dy * ab.dy;
    if (len2 < 1e-9) return (p - a).distance;
    final t = (((p.dx - a.dx) * ab.dx + (p.dy - a.dy) * ab.dy) / len2).clamp(
      0.0,
      1.0,
    );
    return (p - (a + ab * t)).distance;
  }
}
