import 'dart:math' as math;
import 'dart:ui';

import '../../bim_editing/geometry/bim_line_geometry.dart';
import '../../dxf_3d_viewer/models/mesh_3d.dart';
import '../models/architect_landscape_models.dart';
import '../models/architect_section.dart';
import '../rendering/architect_path_solid.dart';

// Pathway geometry
// [TAG:PATHWAY_PROFILE] Approach elevations and stair risers
// [TAG:PATHWAY_STAIR_PLACEMENT] Automatic flights and stair handles
// [TAG:PATHWAY_STAIR_SOLIDS] Stair and curb meshes and section paths
// [TAG:PATHWAY_STAIR_LANDINGS] Fit stairs outside end junctions

// === SECTION: [SEC-PATHWAY-MODELS] Pathway stations, steps, and profiles ===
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
  double deckZAt(double s) => _stepAt(s)?.zTop ?? _stationDeckZAt(s);

  ArchitectPathwayStep? _stepAt(double s) {
    for (final flight in flights) {
      if (s >= flight.sStart - 1e-6 && s <= flight.sEnd + 1e-6) {
        for (final step in flight.steps) {
          if (s >= step.s0 - 1e-6 && s <= step.s1 + 1e-6) {
            return step;
          }
        }
      }
    }
    return null;
  }

  double _stationDeckZAt(double s) {
    if (stations.isEmpty) return 0.0;
    if (s <= stations.first.s) return stations.first.zDeck;
    if (s >= stations.last.s) return stations.last.zDeck;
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

  /// Evaluates longitudinal deck grade (dz / ds) along the profile at station [s].
  double stationSlopeAt(double s) {
    if (stations.length < 2) return 0.0;
    for (var i = 0; i + 1 < stations.length; i++) {
      final a = stations[i];
      final b = stations[i + 1];
      if (s <= b.s + 1e-6 || i + 2 == stations.length) {
        final span = b.s - a.s;
        if (span < 1e-6) return 0.0;
        return (b.zDeck - a.zDeck) / span;
      }
    }
    return 0.0;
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

  static const double defaultMaxComfortableSlope = 0.05; // 5%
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

  /// Resolves the longitudinal gradient (percent & degrees) and downslope unit
  /// vector along [pathway] at world [point].
  static ({
    Offset tangent,
    double slopeRatio,
    double percent,
    double degrees,
    Offset downslopeDirection,
  })
  slopeAtPoint(
    ArchitectPathway pathway,
    Offset point, {
    required double Function(Offset p) groundZAt,
    double? Function(Offset p)? tryGroundZAt,
  }) {
    if (pathway.closed || pathway.points.length < 2) {
      final pct = (pathway.slopePercent ?? 0.0).abs();
      final ratio = (pathway.slopePercent ?? 0.0) / 100.0;
      final deg = math.atan(ratio.abs()) * 180.0 / math.pi;
      const tangent = Offset(1, 0);
      return (
        tangent: tangent,
        slopeRatio: ratio,
        percent: pct,
        degrees: deg,
        downslopeDirection: ratio > 1e-6 ? -tangent : tangent,
      );
    }

    var tangent = pathway.unitVector;
    var station = 0.0;
    if (pathway.isSegment) {
      final ratio = pathway.projectPoint(point).$1.clamp(0.0, 1.0);
      tangent = pathway.tangentAt(ratio);
      station = ratio * math.max(pathway.centerlineLength, 1e-4);
    } else {
      final pts = pathway.centerlinePoints;
      var bestDistSq = double.infinity;
      var accum = 0.0;
      for (var i = 0; i + 1 < pts.length; i++) {
        final a = pts[i];
        final b = pts[i + 1];
        final ab = b - a;
        final segLen = ab.distance;
        if (segLen < 1e-6) continue;
        final u = ab / segLen;
        final t = (((point - a).dx * ab.dx + (point - a).dy * ab.dy) /
                ab.distanceSquared)
            .clamp(0.0, 1.0);
        final closest = a + ab * t;
        final dSq = (point - closest).distanceSquared;
        if (dSq < bestDistSq) {
          bestDistSq = dSq;
          tangent = u;
          station = accum + segLen * t;
        }
        accum += segLen;
      }
    }

    final double slopeRatio;
    if (pathway.slopePercent != null) {
      slopeRatio = pathway.slopePercent! / 100.0;
    } else {
      final profile = resolveProfile(
        pathway,
        groundZAt: groundZAt,
        tryGroundZAt: tryGroundZAt,
        stepMeters: 0.35,
      );
      slopeRatio = profile.stationSlopeAt(station);
    }
    final pct = slopeRatio.abs() * 100.0;
    final deg = math.atan(slopeRatio.abs()) * 180.0 / math.pi;
    final downDir = slopeRatio > 1e-6 ? -tangent : tangent;
    return (
      tangent: tangent,
      slopeRatio: slopeRatio,
      percent: pct,
      degrees: deg,
      downslopeDirection: downDir,
    );
  }

  // --- SUBSECTION: [TAG:PATHWAY_PROFILE] Approach elevations and stair risers ---
  /// Resolves the transversely-leveled & stair-stepped 2.5D profile of [pathway].
  static ArchitectPathwayProfile resolveProfile(
    ArchitectPathway pathway, {
    required double Function(Offset p) groundZAt,
    double? Function(Offset p)? tryGroundZAt,
    double stepMeters = 0.35,
    double? startDeckZ,
    double? endDeckZ,
    double startLanding = 0.0,
    double endLanding = 0.0,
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

    final hasStartAnchor = pathway.slopePercent == null && startDeckZ != null;
    final hasEndAnchor = pathway.slopePercent == null && endDeckZ != null;
    final effStartLanding = hasStartAnchor ? startLanding.clamp(0.0, len) : 0.0;
    final effEndLanding = hasEndAnchor ? endLanding.clamp(0.0, len) : 0.0;

    final baseCount = math.max(2, (len / stepMeters).ceil());
    final ratios = <double>{
      for (var i = 0; i <= baseCount; i++) i / baseCount,
    };
    if (hasStartAnchor && effStartLanding > 1e-4 && effStartLanding < len - 1e-4) {
      ratios.add((effStartLanding / len).clamp(0.0, 1.0));
    }
    if (hasEndAnchor && effEndLanding > 1e-4 && effEndLanding < len - 1e-4) {
      ratios.add(((len - effEndLanding) / len).clamp(0.0, 1.0));
    }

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

    final z0Slope = rawStations.first.zHighTerrain;
    final startDelta = hasStartAnchor
        ? startDeckZ - _interpHighTerrain(rawStations, effStartLanding)
        : 0.0;
    final endDelta = hasEndAnchor
        ? endDeckZ - _interpHighTerrain(rawStations, len - effEndLanding)
        : 0.0;
    final firstFlightStart =
        resolvedRanges.isNotEmpty ? resolvedRanges.first.sStart : len;
    final lastFlightEnd =
        resolvedRanges.isNotEmpty ? resolvedRanges.last.sEnd : 0.0;
    final startBlendEnd = hasStartAnchor
        ? (resolvedRanges.isNotEmpty
              ? math.max(
                  effStartLanding,
                  math.min(firstFlightStart, effStartLanding + 2.5),
                )
              : math.min(
                  hasEndAnchor ? math.max(effStartLanding, len * 0.5) : len,
                  effStartLanding + 2.5,
                ))
        : 0.0;
    final endBlendStart = hasEndAnchor
        ? (resolvedRanges.isNotEmpty
              ? math.min(
                  len - effEndLanding,
                  math.max(lastFlightEnd, len - effEndLanding - 2.5),
                )
              : math.max(
                  hasStartAnchor ? math.min(len - effEndLanding, len * 0.5) : 0.0,
                  len - effEndLanding - 2.5,
                ))
        : len;

    double evalTarget(double s) {
      if (pathway.slopePercent != null) {
        return z0Slope + (pathway.slopePercent! / 100.0) * s;
      }
      if (hasStartAnchor &&
          hasEndAnchor &&
          effStartLanding >= len - effEndLanding - 1e-4) {
        final t = (s / len).clamp(0.0, 1.0);
        return startDeckZ + (endDeckZ - startDeckZ) * t;
      }
      if (hasStartAnchor && s <= effStartLanding + 1e-6) {
        return startDeckZ;
      }
      if (hasEndAnchor && s >= len - effEndLanding - 1e-6) {
        return endDeckZ;
      }
      var z = _interpHighTerrain(rawStations, s);
      if (hasStartAnchor &&
          s < startBlendEnd &&
          startBlendEnd > effStartLanding + 1e-4) {
        final t = ((startBlendEnd - s) / (startBlendEnd - effStartLanding))
            .clamp(0.0, 1.0);
        z += startDelta * t;
      }
      if (hasEndAnchor &&
          s > endBlendStart &&
          (len - effEndLanding) > endBlendStart + 1e-4) {
        final t = ((s - endBlendStart) / (len - effEndLanding - endBlendStart))
            .clamp(0.0, 1.0);
        z += endDelta * t;
      }
      return z;
    }

    if (resolvedRanges.isEmpty) {
      if (pathway.slopePercent != null || hasStartAnchor || hasEndAnchor) {
        return ArchitectPathwayProfile(
          pathway: pathway,
          totalLength: len,
          stations: [
            for (final st in rawStations) st.withDeck(evalTarget(st.s)),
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

    // Solve coupled longitudinal approaches + equal-riser stair flights.
    final z0 = evalTarget(0.0);
    final zL = evalTarget(len);
    final overallDz = zL - z0;
    final flightCount = resolvedRanges.length;
    final appStarts = List<double>.filled(flightCount + 1, 0.0);
    final appEnds = List<double>.filled(flightCount + 1, 0.0);
    for (var m = 0; m <= flightCount; m++) {
      appStarts[m] = m == 0 ? 0.0 : resolvedRanges[m - 1].sEnd;
      appEnds[m] = m == flightCount ? len : resolvedRanges[m].sStart;
    }

    final signs = List<double>.filled(flightCount, 1.0);
    for (var i = 0; i < flightCount; i++) {
      final aMid = (appStarts[i] + appEnds[i]) * 0.5;
      final bMid = (appStarts[i + 1] + appEnds[i + 1]) * 0.5;
      var localDz = evalTarget(bMid) - evalTarget(aMid);
      if (localDz.abs() < 0.02) {
        localDz =
            evalTarget(resolvedRanges[i].sEnd) -
            evalTarget(resolvedRanges[i].sStart);
      }
      if (localDz.abs() < 0.01) {
        localDz = overallDz;
      }
      signs[i] = localDz >= 0 ? 1.0 : -1.0;
    }

    double findActiveStartKnee(double a, double b, double sign) {
      final startAt = hasStartAnchor ? math.max(a, effStartLanding) : a;
      final w = b - startAt;
      if (w < 0.2) return startAt;
      final n = math.max(2, (w / 0.2).ceil());
      var knee = startAt;
      for (var k = 1; k <= n; k++) {
        final sp = startAt + w * ((k - 1) / n);
        final sc = startAt + w * (k / n);
        final sl = (evalTarget(sc) - evalTarget(sp)) / (sc - sp);
        if (sl * sign > 0.015) return knee;
        knee = sc;
      }
      return b;
    }

    double findActiveEndKnee(double a, double b, double sign) {
      final endAt = hasEndAnchor ? math.min(b, len - effEndLanding) : b;
      final w = endAt - a;
      if (w < 0.2) return endAt;
      final n = math.max(2, (w / 0.2).ceil());
      var knee = endAt;
      for (var k = n - 1; k >= 0; k--) {
        final sc = a + w * (k / n);
        final sn = a + w * ((k + 1) / n);
        final sl = (evalTarget(sn) - evalTarget(sc)) / (sn - sc);
        if (sl * sign > 0.015) return knee;
        knee = sc;
      }
      return a;
    }

    // Group consecutive same-sign flights into monotonic runs.
    final runs = <({int p, int q, double sign})>[];
    var runIdx = 0;
    while (runIdx < flightCount) {
      var j = runIdx;
      while (j + 1 < flightCount && signs[j + 1] == signs[runIdx]) {
        j++;
      }
      runs.add((p: runIdx, q: j, sign: signs[runIdx]));
      runIdx = j + 1;
    }

    final appStartZ = List<double>.filled(flightCount + 1, z0);
    final appEndZ = List<double>.filled(flightCount + 1, zL);
    final risers = List<double>.filled(flightCount, 0.0);
    double? kneeStart;
    double? kneeEnd;
    final appMidSplits = List<({double s, double z})?>.filled(
      flightCount + 1,
      null,
    );

    const maxRampSlope = 0.045;
    const comfortRamp = 0.035;
    const minComfortRiser = 0.135;
    const maxComfortRiser = 0.165;

    for (final run in runs) {
      final p = run.p;
      final q = run.q;
      final sign = run.sign;

      final double sRunStart;
      if (p == 0) {
        sRunStart = findActiveStartKnee(appStarts[0], appEnds[0], sign);
        kneeStart = sRunStart;
      } else {
        sRunStart = (appStarts[p] + appEnds[p]) * 0.5;
      }
      final zRunStart = evalTarget(sRunStart);

      final double sRunEnd;
      if (q == flightCount - 1) {
        sRunEnd = findActiveEndKnee(
          appStarts[flightCount],
          appEnds[flightCount],
          sign,
        );
        kneeEnd = sRunEnd;
      } else {
        sRunEnd = (appStarts[q + 1] + appEnds[q + 1]) * 0.5;
      }
      final zRunEnd = evalTarget(sRunEnd);

      final mCount = (q - p + 1) + 1;
      final rampLens = List<double>.filled(mCount, 0.0);
      var totalRampRun = 0.0;
      for (var idxR = 0; idxR < mCount; idxR++) {
        final m = p + idxR;
        final ra = idxR == 0 ? sRunStart : appStarts[m];
        final rb = idxR == mCount - 1 ? sRunEnd : appEnds[m];
        final w = math.max(0.0, rb - ra);
        rampLens[idxR] = w;
        totalRampRun += w;
      }

      final totalDz = (zRunEnd - zRunStart) * sign;
      var fixedDz = 0.0;
      var autoSteps = 0;
      for (var k = p; k <= q; k++) {
        final g = resolvedRanges[k].group;
        final cnt = math.max(1, g.stepCount);
        if (g.riserHeight != null) {
          fixedDz += cnt * g.riserHeight!.abs();
        } else {
          autoSteps += cnt;
        }
      }
      final remDz = math.max(0.0, totalDz - fixedDz);

      var rCommon = 0.0;
      if (autoSteps > 0) {
        final rMin =
            math.max(0.0, remDz - maxRampSlope * totalRampRun) / autoSteps;
        final rMax = remDz / autoSteps;
        final rComfort =
            math.max(0.0, remDz - comfortRamp * totalRampRun) / autoSteps;
        final rDesired = rComfort.clamp(minComfortRiser, maxComfortRiser);
        rCommon = rDesired.clamp(rMin, rMax);
      }

      final flightDzs = <double>[];
      for (var k = p; k <= q; k++) {
        final g = resolvedRanges[k].group;
        final cnt = math.max(1, g.stepCount);
        final rMag = g.riserHeight != null ? g.riserHeight!.abs() : rCommon;
        risers[k] = sign * rMag;
        flightDzs.add(sign * cnt * rMag);
      }

      final c = List<double>.filled(mCount, 0.0);
      for (var idxF = 0; idxF < flightDzs.length; idxF++) {
        c[idxF + 1] = c[idxF] + flightDzs[idxF];
      }

      final uFixed0 = zRunStart;
      final uFixedM = zRunEnd - c.last;
      final uTarget = List<double>.filled(mCount + 1, uFixed0);
      for (var idxF = 0; idxF < q - p + 1; idxF++) {
        final k = p + idxF;
        final r = resolvedRanges[k];
        final t0 = evalTarget(r.sStart) - c[idxF];
        final t1 = evalTarget(r.sEnd) - c[idxF + 1];
        uTarget[idxF + 1] = 0.5 * (t0 + t1);
      }
      uTarget[mCount] = uFixedM;

      final vTarget = [for (final x in uTarget) x * sign];
      final v0 = uFixed0 * sign;
      final vM = uFixedM * sign;
      final effMinSlope = math.min(
        0.0,
        (vM - v0) / math.max(1e-6, totalRampRun),
      );
      final effMaxSlope = math.max(
        maxRampSlope,
        (vM - v0) / math.max(1e-6, totalRampRun) + 1e-6,
      );

      final lo = List<double>.filled(mCount + 1, 0.0);
      final hi = List<double>.filled(mCount + 1, 0.0);
      lo[0] = hi[0] = v0;
      for (var idxR = 1; idxR <= mCount; idxR++) {
        lo[idxR] = lo[idxR - 1] + effMinSlope * rampLens[idxR - 1];
        hi[idxR] = hi[idxR - 1] + effMaxSlope * rampLens[idxR - 1];
      }
      lo[mCount] = hi[mCount] = vM;
      for (var idxR = mCount - 1; idxR >= 1; idxR--) {
        lo[idxR] = math.max(lo[idxR], lo[idxR + 1] - effMaxSlope * rampLens[idxR]);
        hi[idxR] = math.min(hi[idxR], hi[idxR + 1] - effMinSlope * rampLens[idxR]);
      }

      final v = List<double>.filled(mCount + 1, 0.0);
      v[0] = v0;
      v[mCount] = vM;
      for (var idxR = 1; idxR < mCount; idxR++) {
        final lCur = math.max(
          lo[idxR],
          v[idxR - 1] + effMinSlope * rampLens[idxR - 1],
        );
        final hCur = math.min(
          hi[idxR],
          v[idxR - 1] + effMaxSlope * rampLens[idxR - 1],
        );
        v[idxR] = vTarget[idxR].clamp(lCur, math.max(lCur, hCur));
      }

      final u = [for (final x in v) x * sign];
      for (var idxR = 0; idxR < mCount; idxR++) {
        final m = p + idxR;
        final zA = u[idxR] + c[idxR];
        final zB = u[idxR + 1] + c[idxR];
        if (idxR == 0 && p == 0) {
          appStartZ[0] = evalTarget(0.0);
          appEndZ[0] = zB;
        } else if (idxR == mCount - 1 && q == flightCount - 1) {
          appStartZ[flightCount] = zA;
          appEndZ[flightCount] = evalTarget(len);
        } else if (idxR == 0 && p > 0) {
          // Second half of a transition approach shared with the previous run.
          appMidSplits[m] = (s: sRunStart, z: zA);
          appEndZ[m] = zB;
        } else if (idxR == mCount - 1 && q < flightCount - 1) {
          // First half of a transition approach shared with the next run.
          appStartZ[m] = zA;
          appMidSplits[m] = (s: sRunEnd, z: zB);
        } else {
          appStartZ[m] = zA;
          appEndZ[m] = zB;
        }
      }
    }

    final flights = <ArchitectPathwayStairFlight>[];
    for (var i = 0; i < flightCount; i++) {
      final r = resolvedRanges[i];
      final zStart = appEndZ[i];
      final zEnd = appStartZ[i + 1];
      final count = math.max(1, r.group.stepCount);
      final riser = risers[i];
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
    }

    double evalDeckAt(double s) {
      for (var m = 0; m <= flightCount; m++) {
        final a = appStarts[m];
        final b = appEnds[m];
        if (s >= a - 1e-6 && s <= b + 1e-6) {
          final span = b - a;
          if (span < 1e-6) return appStartZ[m];
          if (m == 0 && kneeStart != null && kneeStart > a + 1e-4) {
            if (s <= kneeStart + 1e-6) return evalTarget(s);
            final rem = b - kneeStart;
            if (rem < 1e-6) return appEndZ[0];
            final zK = evalTarget(kneeStart);
            final t = ((s - kneeStart) / rem).clamp(0.0, 1.0);
            return zK + (appEndZ[0] - zK) * t;
          }
          if (m == flightCount && kneeEnd != null && kneeEnd < b - 1e-4) {
            if (s >= kneeEnd - 1e-6) return evalTarget(s);
            final rem = kneeEnd - a;
            if (rem < 1e-6) return appStartZ[m];
            final zK = evalTarget(kneeEnd);
            final t = ((s - a) / rem).clamp(0.0, 1.0);
            return appStartZ[m] + (zK - appStartZ[m]) * t;
          }
          final split = appMidSplits[m];
          if (split != null) {
            if (s <= split.s) {
              final d = split.s - a;
              if (d < 1e-6) return appStartZ[m];
              final t = ((s - a) / d).clamp(0.0, 1.0);
              return appStartZ[m] + (split.z - appStartZ[m]) * t;
            } else {
              final d = b - split.s;
              if (d < 1e-6) return appEndZ[m];
              final t = ((s - split.s) / d).clamp(0.0, 1.0);
              return split.z + (appEndZ[m] - split.z) * t;
            }
          }
          final t = ((s - a) / span).clamp(0.0, 1.0);
          return appStartZ[m] + (appEndZ[m] - appStartZ[m]) * t;
        }
      }
      for (final flight in flights) {
        for (final step in flight.steps) {
          if (s >= step.s0 - 1e-6 && s <= step.s1 + 1e-6) {
            return step.zTop;
          }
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

  // --- SUBSECTION: [TAG:PATHWAY_STAIR_PLACEMENT] Automatic flights and stair handles ---
  /// Automatically detects steep slope intervals (`> [maxSlope]`, default 5%)
  /// along [pathway] and distributes stair groups evenly across steep grades so
  /// approach ramps stay comfortable while the pathway tracks close to terrain.
  static List<ArchitectPathwayStairGroup> autoGenerateStairGroups(
    ArchitectPathway pathway, {
    required double Function(Offset p) groundZAt,
    double? Function(Offset p)? tryGroundZAt,
    double maxSlope = defaultMaxComfortableSlope,
    double targetRiser = defaultTargetRiser,
    double treadDepth = defaultTreadDepth,
    double startLanding = 0.0,
    double endLanding = 0.0,
  }) {
    if (pathway.closed || pathway.points.length < 2) return const [];
    final baseProfile = resolveProfile(
      pathway.copyWith(stairGroups: const []),
      groundZAt: groundZAt,
      tryGroundZAt: tryGroundZAt,
      stepMeters: 0.25,
    );
    final len = baseProfile.totalLength;
    final stations = baseProfile.stations;
    if (len < treadDepth || stations.length < 2) return const [];

    final usableStart = startLanding.clamp(0.0, len);
    final usableEnd = (len - endLanding).clamp(usableStart, len);
    if (usableEnd - usableStart < treadDepth) return const [];

    // Identify contiguous same-direction steep spans along the centerline.
    final rawSpans = <({double s0, double s1, double dz, int sign})>[];
    double? curStart;
    double curStartZ = 0.0;
    var curSign = 0;
    for (var i = 0; i + 1 < stations.length; i++) {
      final a = stations[i];
      final b = stations[i + 1];
      final ds = b.s - a.s;
      if (ds < 1e-4) continue;
      final dzLocal = b.zDeck - a.zDeck;
      final slope = dzLocal / ds;
      final stepSign = slope >= 0 ? 1 : -1;
      if (slope.abs() > maxSlope) {
        if (curStart == null) {
          curStart = a.s;
          curStartZ = a.zDeck;
          curSign = stepSign;
        } else if (stepSign != curSign) {
          rawSpans.add((
            s0: curStart,
            s1: a.s,
            dz: a.zDeck - curStartZ,
            sign: curSign,
          ));
          curStart = a.s;
          curStartZ = a.zDeck;
          curSign = stepSign;
        }
      } else if (curStart != null) {
        rawSpans.add((
          s0: curStart,
          s1: a.s,
          dz: a.zDeck - curStartZ,
          sign: curSign,
        ));
        curStart = null;
        curSign = 0;
      }
    }
    if (curStart != null) {
      rawSpans.add((
        s0: curStart,
        s1: stations.last.s,
        dz: stations.last.zDeck - curStartZ,
        sign: curSign,
      ));
    }

    final steepSpans = <({double s0, double s1, double dz, int sign})>[];
    for (final sp in rawSpans) {
      final c0 = sp.s0.clamp(usableStart, usableEnd);
      final c1 = sp.s1.clamp(usableStart, usableEnd);
      if (c1 - c0 >= treadDepth) {
        steepSpans.add((
          s0: c0,
          s1: c1,
          dz: baseProfile.deckZAt(c1) - baseProfile.deckZAt(c0),
          sign: sp.sign,
        ));
      }
    }

    // Fallback: check overall end-to-end slope if local diffs fell below threshold.
    if (steepSpans.isEmpty) {
      final usableSpan = usableEnd - usableStart;
      final overallRise =
          baseProfile.deckZAt(usableEnd) - baseProfile.deckZAt(usableStart);
      if (usableSpan >= treadDepth && overallRise.abs() / usableSpan > maxSlope) {
        steepSpans.add((
          s0: usableStart,
          s1: usableEnd,
          dz: overallRise,
          sign: overallRise >= 0 ? 1 : -1,
        ));
      }
    }
    if (steepSpans.isEmpty) return const [];

    // Merge same-sign steep spans separated by a short gap or moderate saddle.
    final merged = <({double s0, double s1, double dz, int sign})>[];
    for (final span in steepSpans) {
      if (merged.isNotEmpty && merged.last.sign == span.sign) {
        final gap = span.s0 - merged.last.s1;
        final combDz =
            baseProfile.deckZAt(span.s1) - baseProfile.deckZAt(merged.last.s0);
        final combLen = span.s1 - merged.last.s0;
        if (gap < 0.80 ||
            (gap < 1.60 && combDz.abs() / math.max(1e-4, combLen) > maxSlope)) {
          final prev = merged.removeLast();
          merged.add((
            s0: prev.s0,
            s1: span.s1,
            dz: combDz,
            sign: prev.sign,
          ));
          continue;
        }
      }
      merged.add(span);
    }

    const comfortRamp = 0.035;
    const minRiser = 0.125;
    const maxDeviation = 0.11;
    final netRisePerStep = math.max(
      0.05,
      targetRiser - comfortRamp * treadDepth,
    );
    final now = DateTime.now().microsecondsSinceEpoch;
    final groups = <ArchitectPathwayStairGroup>[];
    var idx = 0;

    for (final span in merged) {
      final spanLen = span.s1 - span.s0;
      if (spanLen < treadDepth) continue;
      var excessRise = math.max(0.0, span.dz.abs() - comfortRamp * spanLen);
      if (excessRise < 0.09) {
        if (span.dz.abs() >= 0.12 && span.dz.abs() / spanLen > 0.08) {
          excessRise = span.dz.abs() - 0.02 * spanLen;
        } else {
          continue;
        }
      }

      final maxFitSteps = math.max(1, ((spanLen - 0.10) / treadDepth).floor());
      var totalSteps = (excessRise / netRisePerStep).round().clamp(
        1,
        maxFitSteps,
      );
      while (totalSteps > 1 &&
          (span.dz.abs() - 0.02 * (spanLen - totalSteps * treadDepth)) /
                  totalSteps <
              minRiser) {
        totalSteps--;
      }
      if (totalSteps == 1 && span.dz.abs() >= 0.26 && maxFitSteps >= 2) {
        totalSteps = 2;
      }

      final avgSlope = span.dz.abs() / spanLen;
      final excessSlope = math.max(0.0, avgSlope - comfortRamp);
      final rampRun = math.max(0.0, spanLen - totalSteps * treadDepth);
      final rawG = excessSlope > 1e-4 && rampRun > 1e-4
          ? (excessSlope * rampRun / (2.0 * maxDeviation)).ceil()
          : 1;
      final maxGroups = math.max(1, (spanLen / (treadDepth + 0.30)).floor());
      var groupCount = rawG
          .clamp(1, math.min(totalSteps, math.min(12, maxGroups)))
          .toInt();

      // Upgrade 1-step tails to balanced 2+ step flights when comfortable risers
      // (>= 13 cm) still hold; otherwise reduce groups to keep flights balanced.
      if (groupCount >= 2 && totalSteps < groupCount * 2) {
        final candSteps = math.min(maxFitSteps, groupCount * 2);
        final candRampRun = math.max(0.0, spanLen - candSteps * treadDepth);
        if ((span.dz.abs() - 0.02 * candRampRun) / candSteps >= 0.13) {
          totalSteps = candSteps;
        } else {
          final maxBalanced = math.max(1, totalSteps ~/ 2);
          final newDev = excessSlope * rampRun / (2.0 * maxBalanced);
          if (newDev <= 0.135) {
            groupCount = maxBalanced;
          }
        }
      }

      // Build cumulative directional elevation progress across [s0, s1] so
      // groups naturally sit where the terrain change actually happens.
      final fineCount = math.max(4, (spanLen / 0.10).ceil());
      final sSamples = <double>[];
      final cumDz = <double>[0.0];
      var prevZ = baseProfile.deckZAt(span.s0);
      sSamples.add(span.s0);
      for (var k = 1; k <= fineCount; k++) {
        final sk = span.s0 + spanLen * (k / fineCount);
        final zk = baseProfile.deckZAt(sk);
        sSamples.add(sk);
        cumDz.add(cumDz.last + math.max(0.0, (zk - prevZ) * span.sign));
        prevZ = zk;
      }
      final totalCumDz = cumDz.last;

      double stationAtFraction(double frac) {
        if (totalCumDz < 1e-4) {
          return span.s0 + spanLen * frac;
        }
        final target = frac * totalCumDz;
        for (var k = 0; k + 1 < cumDz.length; k++) {
          if (target <= cumDz[k + 1] + 1e-9) {
            final spanDz = cumDz[k + 1] - cumDz[k];
            if (spanDz < 1e-9) return sSamples[k];
            final t = ((target - cumDz[k]) / spanDz).clamp(0.0, 1.0);
            return sSamples[k] + (sSamples[k + 1] - sSamples[k]) * t;
          }
        }
        return span.s1;
      }

      final basePerGroup = totalSteps ~/ groupCount;
      final rem = totalSteps % groupCount;
      for (var j = 0; j < groupCount; j++) {
        final stepCount = basePerGroup + (j < rem ? 1 : 0);
        final halfRun = stepCount * treadDepth * 0.5;
        final rawCenter = stationAtFraction((j + 0.5) / groupCount);
        final centerS = rawCenter.clamp(
          span.s0 + halfRun,
          math.max(span.s0 + halfRun, span.s1 - halfRun),
        );
        groups.add(
          ArchitectPathwayStairGroup(
            id: 'pstep_${now}_${idx++}',
            centerRatio: (centerS / len).clamp(0.02, 0.98),
            stepCount: stepCount,
            treadDepth: treadDepth,
          ),
        );
      }
    }
    final clamped = clampStairGroups(groups, len);
    if (usableStart > 0.0 || usableEnd < len) {
      return _fitStairGroups(
        clamped,
        len,
        startLanding: usableStart,
        endLanding: len - usableEnd,
      );
    }
    return clamped;
  }

  /// Constrains the requested position and count of each saved flight.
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

  /// Fits whole treads between the end landings without overlapping flights.
  static List<ArchitectPathwayStairGroup> _fitStairGroups(
    List<ArchitectPathwayStairGroup> groups,
    double totalLength, {
    double startLanding = 0,
    double endLanding = 0,
  }) {
    final end = totalLength - endLanding;
    if (groups.isEmpty || end - startLanding <= 1e-4) return const [];
    final sorted = List<ArchitectPathwayStairGroup>.of(groups)
      ..sort((a, b) => a.centerRatio.compareTo(b.centerRatio));
    const minGap = 0.25;
    final fitting = <ArchitectPathwayStairGroup>[];
    var requiredRun = 0.0;
    for (final g in sorted) {
      final depth = g.treadDepth.clamp(0.20, 0.80);
      final gap = fitting.isEmpty ? 0.0 : minGap;
      final remaining = end - startLanding - requiredRun - gap;
      final count = math.min(
        math.max(1, g.stepCount),
        ((remaining + 1e-8) / depth).floor(),
      );
      if (count < 1) continue;
      fitting.add(g.copyWith(stepCount: count, treadDepth: depth));
      requiredRun += gap + count * depth;
    }

    final result = <ArchitectPathwayStairGroup>[];
    var minimum = startLanding;
    for (final group in fitting) {
      final halfRun = group.runLength * 0.5;
      final maximum = math.max(minimum, end - requiredRun);
      final center = (group.centerRatio * totalLength).clamp(
        minimum + halfRun,
        maximum + halfRun,
      );
      minimum = center + halfRun + minGap;
      requiredRun -= group.runLength + minGap;
      result.add(group.copyWith(centerRatio: center / totalLength));
    }
    return result;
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

  // --- SUBSECTION: [TAG:PATHWAY_STAIR_SOLIDS] Stair and curb meshes and section paths ---
  /// Builds 3D solid triangles for [pathway] with transversely-leveled paving,
  /// stepped 3D stair flights, and grounded left/right curbs.
  static List<Triangle3D> buildMesh3D(
    ArchitectPathway pathway, {
    required double Function(Offset p) groundZAt,
    double? Function(Offset p)? tryGroundZAt,
    Path? pavingClipMask,
    Path? curbClipMask,
    double? startDeckZ,
    double? endDeckZ,
    double startLanding = 0.0,
    double endLanding = 0.0,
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
      startDeckZ: startDeckZ,
      endDeckZ: endDeckZ,
      startLanding: startLanding,
      endLanding: endLanding,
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
    final pavClipBounds = pavingClipMask?.getBounds();
    final curbClipBounds = curbClipMask?.getBounds();

    final spanSteps = [
      for (var i = 0; i + 1 < stations.length; i++)
        profile._stepAt((stations[i].s + stations[i + 1].s) * 0.5),
    ];

    for (var i = 0; i + 1 < stations.length; i++) {
      final a = stations[i];
      final b = stations[i + 1];
      if (b.s - a.s < 1e-9) continue;
      final step = spanSteps[i];
      final deckA = step?.zTop ?? a.zDeck;
      final deckB = step?.zTop ?? b.zDeck;
      final atStart = i == 0;
      final atEnd = i == spanSteps.length - 1;
      final before = atStart ? deckA : spanSteps[i - 1]?.zTop ?? a.zDeck;
      final after = atEnd ? deckB : spanSteps[i + 1]?.zTop ?? b.zDeck;
      final supportA =
          math.min(deckA, before) + pathway.elevationOffset - pathway.thickness;
      final supportB =
          math.min(deckB, after) + pathway.elevationOffset - pathway.thickness;

      void addStrip(
        double left,
        double right, {
        required double topOffset,
        required double embedment,
        required Color topColor,
        required Color sideColor,
        required Color riserColor,
        Path? clipMask,
        Rect? clipBounds,
      }) {
        final aLeft = a.center + a.normal * left;
        final aRight = a.center + a.normal * right;
        final bLeft = b.center + b.normal * left;
        final bRight = b.center + b.normal * right;
        final zB0 = math.min(supportA, a.zLowTerrain - embedment);
        final zB1 = math.min(supportB, b.zLowTerrain - embedment);
        final zT0 = deckA + topOffset;
        final zT1 = deckB + topOffset;

        var emittedClipped = false;
        if (clipMask != null && clipBounds != null && !clipBounds.isEmpty) {
          final quadPath = Path()
            ..addPolygon([aLeft, bLeft, bRight, aRight], true);
          if (clipBounds.overlaps(quadPath.getBounds())) {
            emittedClipped = true;
            final clipped = _safeOp(
              PathOperation.difference,
              quadPath,
              clipMask,
            );
            if (!clipped.getBounds().isEmpty) {
              final segVec = b.center - a.center;
              final segLen2 = segVec.dx * segVec.dx + segVec.dy * segVec.dy;
              double tAt(Offset p) {
                if (segLen2 < 1e-12) return 0.5;
                return (((p.dx - a.center.dx) * segVec.dx +
                            (p.dy - a.center.dy) * segVec.dy) /
                        segLen2)
                    .clamp(0.0, 1.0);
              }

              _addClippedPrismSpan(
                tris,
                clipped,
                zBotAt: (p) => zB0 + (zB1 - zB0) * tAt(p),
                zTopAt: (p) => zT0 + (zT1 - zT0) * tAt(p),
                topColor: topColor,
                sideColor: sideColor,
              );
            }
          }
        }

        if (!emittedClipped) {
          _addPrismSpan(
            tris,
            bl0: aLeft,
            bl1: bLeft,
            br0: aRight,
            br1: bRight,
            zB0: zB0,
            zB1: zB1,
            zT0: zT0,
            zT1: zT1,
            topColor: topColor,
            sideColor: sideColor,
            capStart: atStart,
            capEnd: atEnd,
          );
        }

        if ((before - deckA).abs() > 1e-6) {
          final riserMid = (aLeft + aRight) * 0.5;
          if (clipMask == null || !clipMask.contains(riserMid)) {
            final low = math.min(before, deckA) + topOffset;
            final high = math.max(before, deckA) + topOffset;
            final (leftPt, rightPt) = deckA > before
                ? (aLeft, aRight)
                : (aRight, aLeft);
            final lowL = Vector3(leftPt.dx, leftPt.dy, low);
            final lowR = Vector3(rightPt.dx, rightPt.dy, low);
            final highL = Vector3(leftPt.dx, leftPt.dy, high);
            final highR = Vector3(rightPt.dx, rightPt.dy, high);
            tris.addAll([
              Triangle3D(
                v0: lowL,
                v1: lowR,
                v2: highR,
                color: riserColor,
                isDoubleSided: true,
              ),
              Triangle3D(
                v0: lowL,
                v1: highR,
                v2: highL,
                color: riserColor,
                isDoubleSided: true,
              ),
            ]);
          }
        }
      }

      addStrip(
        halfW,
        -halfW,
        topOffset: pathway.elevationOffset,
        embedment: 0.08,
        topColor: pavColor,
        sideColor: pavSideColor,
        riserColor: stepRiserColor,
        clipMask: pavingClipMask,
        clipBounds: pavClipBounds,
      );
      for (final (left, right) in [
        if (hasLeft) (pathway.leftExtent, halfW),
        if (hasRight) (-halfW, -pathway.rightExtent),
      ]) {
        addStrip(
          left,
          right,
          topOffset: pathway.curbHeight,
          embedment: 0.10,
          topColor: curbTopColor,
          sideColor: curbSideColor,
          riserColor: curbSideColor,
          clipMask: curbClipMask,
          clipBounds: curbClipBounds,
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
    Path? curbClipMask,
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
              if (u > 0 && u < 1) cuts.add(u);
            }
          }
        }
        final sorted = cuts.toList()..sort();
        final topPts = <Offset>[];
        final botPts = <Offset>[];
        for (var i = 0; i + 1 < sorted.length; i++) {
          final a = sorted[i], b = sorted[i + 1];
          if (b - a < 1e-9) continue;
          final tread = profile._stepAt(st0 + dSt * ((a + b) * 0.5));
          for (final u in [a, b]) {
            final sc = s0 + (s1 - s0) * u;
            final st = st0 + dSt * u;
            final zTop =
                (tread?.zTop ?? profile._stationDeckZAt(st)) +
                pathway.elevationOffset;
            final point = Offset(sc, zTop);
            if (topPts.isEmpty || (topPts.last - point).distance >= 1e-8) {
              topPts.add(point);
            }
            final zBot = zTop - pathway.thickness;
            if (botPts.isNotEmpty && (botPts.last.dx - sc).abs() < 1e-8) {
              botPts.last = Offset(sc, math.min(botPts.last.dy, zBot));
            } else {
              botPts.add(Offset(sc, zBot));
            }
          }
        }
        pavingBeds.add(
          Path()..addPolygon([...topPts, ...botPts.reversed], true),
        );
      }
    }

    final clipBounds = curbClipMask?.getBounds();
    for (final curbPoly in [
      pathway.leftCurbPolygon,
      pathway.rightCurbPolygon,
    ]) {
      if (curbPoly.length < 3) continue;
      final List<List<Offset>> curbLoops;
      if (curbClipMask != null && clipBounds != null && !clipBounds.isEmpty) {
        final rawCurb = Path()..addPolygon(curbPoly, true);
        if (clipBounds.overlaps(rawCurb.getBounds())) {
          final clipped = _safeOp(
            PathOperation.difference,
            rawCurb,
            curbClipMask,
          );
          if (clipped.getBounds().isEmpty) continue;
          curbLoops = ArchitectPathSolid.contours(
            clipped,
            preserveShortEdges: true,
          );
        } else {
          curbLoops = [curbPoly];
        }
      } else {
        curbLoops = [curbPoly];
      }
      for (final loop in curbLoops) {
        if (loop.length < 3) continue;
        for (final (s0, s1) in cutIntervals(loop, cut)) {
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
    }

    return (pavingBeds: pavingBeds, curbs: curbs);
  }

  static List<({ArchitectPathwayStairGroup group, double sStart, double sEnd})>
      _resolveFlightRanges(
    List<ArchitectPathwayStairGroup> groups,
    double totalLength,
  ) {
    if (groups.isEmpty || totalLength <= 1e-4) return const [];
    final clamped = _fitStairGroups(groups, totalLength);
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

  static void _addClippedPrismSpan(
    List<Triangle3D> tris,
    Path clipped, {
    required double Function(Offset p) zBotAt,
    required double Function(Offset p) zTopAt,
    required Color topColor,
    required Color sideColor,
  }) {
    final loops = ArchitectPathSolid.contours(
      clipped,
      preserveShortEdges: true,
    );
    if (loops.isEmpty) return;
    for (final loop in loops) {
      for (var i = 0; i < loop.length; i++) {
        final p0 = loop[i];
        final p1 = loop[(i + 1) % loop.length];
        final v00 = Vector3(p0.dx, p0.dy, zBotAt(p0));
        final v10 = Vector3(p1.dx, p1.dy, zBotAt(p1));
        final v11 = Vector3(p1.dx, p1.dy, zTopAt(p1));
        final v01 = Vector3(p0.dx, p0.dy, zTopAt(p0));
        tris.add(Triangle3D(v0: v00, v1: v10, v2: v11, color: sideColor, isDoubleSided: true));
        tris.add(Triangle3D(v0: v00, v1: v11, v2: v01, color: sideColor, isDoubleSided: true));
      }
    }
    for (final (a, b, c) in ArchitectPathSolid.triangulateContours(
      loops,
      fillType: clipped.fillType,
      compact: true,
    )) {
      tris.add(
        Triangle3D(
          v0: Vector3(a.dx, a.dy, zTopAt(a)),
          v1: Vector3(b.dx, b.dy, zTopAt(b)),
          v2: Vector3(c.dx, c.dy, zTopAt(c)),
          color: topColor,
          isDoubleSided: true,
        ),
      );
      tris.add(
        Triangle3D(
          v0: Vector3(a.dx, a.dy, zBotAt(a)),
          v1: Vector3(c.dx, c.dy, zBotAt(c)),
          v2: Vector3(b.dx, b.dy, zBotAt(b)),
          color: sideColor,
          isDoubleSided: true,
        ),
      );
    }
  }

  /// Builds boolean-clean 3D solid triangles for an interconnected [pathways]
  /// network with unified junction elevations, clipped inner curbs, and outer
  /// mitered corner wedges.
  static List<({String sourceId, List<Triangle3D> tris})> buildNetworkMeshes3D(
    List<ArchitectPathway> pathways, {
    required double Function(Offset p) groundZAt,
    double? Function(Offset p)? tryGroundZAt,
  }) {
    if (pathways.isEmpty) return const [];
    const pavSideColor = Color(0xFF78716C);
    const curbTopColor = Color(0xFFD6D3D1);
    const curbSideColor = Color(0xFFA8A29E);

    final corners = ArchitectPathwayNetwork.resolveCorners(pathways);
    final landed = [
      for (final p in pathways)
        ArchitectPathwayNetwork.withStairLandings(p, corners),
    ];

    var mergedPaving = Path();
    for (final p in landed) {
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

    final landingsById = {
      for (final p in landed)
        p.id: ArchitectPathwayNetwork.landingBounds(p, corners),
    };
    final byId = {for (final p in landed) p.id: p};

    double endpointNaturalZ(ArchitectPathway seg, bool isStart) {
      if (seg.slopePercent != null) {
        final prof = resolveProfile(
          seg,
          groundZAt: groundZAt,
          tryGroundZAt: tryGroundZAt,
        );
        if (prof.stations.isNotEmpty) {
          return isStart ? prof.stations.first.zDeck : prof.stations.last.zDeck;
        }
      }
      final sample = sampleAtRatio(seg, isStart ? 0.0 : 1.0);
      final leftW =
          seg.width * 0.5 + (seg.curbMode.hasLeft ? seg.curbWidth : 0.0);
      final rightW =
          seg.width * 0.5 + (seg.curbMode.hasRight ? seg.curbWidth : 0.0);
      final probes = <Offset>[
        sample.center,
        sample.center + sample.normal * (seg.width * 0.5),
        sample.center - sample.normal * (seg.width * 0.5),
        if (leftW > seg.width * 0.5 + 1e-4)
          sample.center + sample.normal * leftW,
        if (rightW > seg.width * 0.5 + 1e-4)
          sample.center - sample.normal * rightW,
      ];
      final vals = <double>[
        for (final pt in probes) tryGroundZAt?.call(pt) ?? groundZAt(pt),
      ];
      return vals.isEmpty ? groundZAt(sample.center) : vals.reduce(math.max);
    }

    // Cluster connected L-bend endpoints so both segments and the corner wedge
    // share the exact same junction deck elevation.
    final adjacency = <String, Set<String>>{};
    final cornerEndpointKey = <ArchitectPathwayCorner, String>{};
    final cornerClusters = <String, List<ArchitectPathwayCorner>>{};
    for (final c in corners) {
      final prox = 2.5 * math.max(c.a.totalHalfWidth, c.b.totalHalfWidth) + 0.05;
      final dA0 = (c.a.centerStart - c.node).distance;
      final dA1 = (c.a.centerEnd - c.node).distance;
      final dB0 = (c.b.centerStart - c.node).distance;
      final dB1 = (c.b.centerEnd - c.node).distance;
      final aIsStart = dA0 <= dA1;
      final bIsStart = dB0 <= dB1;
      final aConnects = aIsStart ? c.a.connectStart : c.a.connectEnd;
      final bConnects = bIsStart ? c.b.connectStart : c.b.connectEnd;
      if (!c.a.isDetached &&
          !c.b.isDetached &&
          aConnects &&
          bConnects &&
          math.min(dA0, dA1) <= prox &&
          math.min(dB0, dB1) <= prox) {
        final keyA = '${c.a.id}:${aIsStart ? 0 : 1}';
        final keyB = '${c.b.id}:${bIsStart ? 0 : 1}';
        (adjacency[keyA] ??= <String>{}).add(keyB);
        (adjacency[keyB] ??= <String>{}).add(keyA);
        cornerEndpointKey[c] = keyA;
        (cornerClusters[keyA] ??= <ArchitectPathwayCorner>[]).add(c);
      }
    }

    final visited = <String>{};
    final startDeckZ = <String, double>{};
    final endDeckZ = <String, double>{};
    final cornerZ = <ArchitectPathwayCorner, double>{};

    for (final seed in adjacency.keys) {
      if (!visited.add(seed)) continue;
      final cluster = <String>[seed];
      for (var q = 0; q < cluster.length; q++) {
        for (final nb in adjacency[cluster[q]] ?? const <String>{}) {
          if (visited.add(nb)) cluster.add(nb);
        }
      }
      final explicitZs = <double>[];
      final naturalZs = <double>[];
      for (final key in cluster) {
        final sep = key.lastIndexOf(':');
        final id = key.substring(0, sep);
        final isStart = key.endsWith(':0');
        final seg = byId[id];
        if (seg == null) continue;
        final z = endpointNaturalZ(seg, isStart);
        if (seg.slopePercent != null) {
          explicitZs.add(z);
        } else {
          naturalZs.add(z);
        }
        for (final c in cornerClusters[key] ?? const <ArchitectPathwayCorner>[]) {
          naturalZs.add(tryGroundZAt?.call(c.node) ?? groundZAt(c.node));
          for (final loop in ArchitectPathSolid.contours(c.pavingCorner)) {
            for (final pt in loop) {
              naturalZs.add(tryGroundZAt?.call(pt) ?? groundZAt(pt));
            }
          }
        }
      }
      final zJunction = explicitZs.isNotEmpty
          ? explicitZs.reduce(math.max)
          : naturalZs.reduce(math.max);
      for (final key in cluster) {
        final sep = key.lastIndexOf(':');
        final id = key.substring(0, sep);
        if (key.endsWith(':0')) {
          startDeckZ[id] = zJunction;
        } else {
          endDeckZ[id] = zJunction;
        }
      }
      for (final entry in cornerEndpointKey.entries) {
        if (cluster.contains(entry.value)) {
          cornerZ[entry.key] = zJunction;
        }
      }
    }

    final result = <({String sourceId, List<Triangle3D> tris})>[];
    var emittedPaving = Path();
    var emittedCurbs = Path();

    for (final p in landed) {
      final l = landingsById[p.id] ?? (start: 0.0, end: 0.0);
      final curbClip = _safeOp(PathOperation.union, mergedPaving, emittedCurbs);
      final tris = buildMesh3D(
        p,
        groundZAt: groundZAt,
        tryGroundZAt: tryGroundZAt,
        pavingClipMask: emittedPaving,
        curbClipMask: curbClip,
        startDeckZ: startDeckZ[p.id],
        endDeckZ: endDeckZ[p.id],
        startLanding: l.start,
        endLanding: l.end,
      );
      if (tris.isNotEmpty) {
        result.add((sourceId: p.id, tris: tris));
      }
      if (p.pavingPolygon.length >= 3) {
        emittedPaving = _safeOp(
          PathOperation.union,
          emittedPaving,
          Path()..addPolygon(p.pavingPolygon, true),
        );
      }
      for (final curbPoly in [p.leftCurbPolygon, p.rightCurbPolygon]) {
        if (curbPoly.length >= 3) {
          final clipped = _safeOp(
            PathOperation.difference,
            Path()..addPolygon(curbPoly, true),
            mergedPaving,
          );
          if (!clipped.getBounds().isEmpty) {
            emittedCurbs = _safeOp(PathOperation.union, emittedCurbs, clipped);
          }
        }
      }
    }

    double? endpointDeckZ(ArchitectPathway seg, Offset node) {
      if (seg.slopePercent == null && seg.stairGroups.isEmpty) return null;
      final l = landingsById[seg.id] ?? (start: 0.0, end: 0.0);
      final prof = resolveProfile(
        seg,
        groundZAt: groundZAt,
        tryGroundZAt: tryGroundZAt,
        startDeckZ: startDeckZ[seg.id],
        endDeckZ: endDeckZ[seg.id],
        startLanding: l.start,
        endLanding: l.end,
      );
      if (prof.stations.isEmpty) return null;
      return (seg.startPoint - node).distance <= (seg.endPoint - node).distance
          ? prof.stations.first.zDeck
          : prof.stations.last.zDeck;
    }

    for (final c in corners) {
      final tris = <Triangle3D>[];
      final samplePts = <Offset>[
        c.node,
        for (final loop in ArchitectPathSolid.contours(c.pavingCorner)) ...loop,
      ];
      final zs = <double>[
        for (final pt in samplePts) tryGroundZAt?.call(pt) ?? groundZAt(pt),
      ];
      final zHigh = cornerZ[c] ??
          () {
            final deckA = endpointDeckZ(c.a, c.node);
            final deckB = endpointDeckZ(c.b, c.node);
            final explicitDecks = [?deckA, ?deckB];
            return explicitDecks.isNotEmpty
                ? explicitDecks.reduce(math.max)
                : (zs.isEmpty ? groundZAt(c.node) : zs.reduce(math.max));
          }();
      final zLow = zs.isEmpty ? zHigh : zs.reduce(math.min);
      final src = c.a;
      final zPavTop = zHigh + src.elevationOffset;
      final zPavBot = math.min(zPavTop - src.thickness, zLow - 0.08);
      final pavColor = _paving3DColor(src.material);
      final outerWedge = _safeOp(
        PathOperation.difference,
        c.pavingCorner,
        emittedPaving,
      );
      if (!outerWedge.getBounds().isEmpty && (zPavTop - zPavBot) > 1e-4) {
        _addClippedPrismSpan(
          tris,
          outerWedge,
          zBotAt: (_) => zPavBot,
          zTopAt: (_) => zPavTop,
          topColor: pavColor,
          sideColor: pavSideColor,
        );
        emittedPaving = _safeOp(PathOperation.union, emittedPaving, outerWedge);
      }

      for (final curb in c.curbCorners) {
        final curbClipMask = _safeOp(
          PathOperation.union,
          mergedPaving,
          emittedCurbs,
        );
        final clipped = _safeOp(
          PathOperation.difference,
          curb.path,
          curbClipMask,
        );
        if (clipped.getBounds().isEmpty) continue;
        final zCTop = zHigh + curb.curbHeight;
        final zCBot = math.min(zPavBot, zLow - 0.10);
        if ((zCTop - zCBot) > 1e-4) {
          _addClippedPrismSpan(
            tris,
            clipped,
            zBotAt: (_) => zCBot,
            zTopAt: (_) => zCTop,
            topColor: curbTopColor,
            sideColor: curbSideColor,
          );
          emittedCurbs = _safeOp(PathOperation.union, emittedCurbs, clipped);
        }
      }

      if (tris.isNotEmpty) {
        result.add((sourceId: src.id, tris: tris));
      }
    }
    return result;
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

// === SECTION: [SEC-PATHWAY-JUNCTIONS] Pathway junctions and stair landings ===
/// Resolved corner miter geometry connecting two touching/intersecting pathway
/// segments across paving and left/right curbs.
class ArchitectPathwayCorner {
  final Offset node;
  final ArchitectPathway a;
  final ArchitectPathway b;
  final Path pavingCorner;
  final List<({Path path, double curbHeight})> curbCorners;
  final List<Offset> clearancePoints;

  const ArchitectPathwayCorner({
    required this.node,
    required this.a,
    required this.b,
    required this.pavingCorner,
    required this.curbCorners,
    this.clearancePoints = const [],
  });
}

/// Computes seamless mitered corner & T-junction fills between pathway segments
/// (for both 2D plan rendering, live draft preview, and 3D meshing).
class ArchitectPathwayNetwork {
  ArchitectPathwayNetwork._();

  // --- SUBSECTION: [TAG:PATHWAY_STAIR_LANDINGS] Fit stairs outside end junctions ---
  /// Returns the required start and end longitudinal landing clearances (in meters)
  /// along [pathway] so stairs sit clear of connected paving and curb corners.
  static ({double start, double end}) landingBounds(
    ArchitectPathway pathway,
    Iterable<ArchitectPathwayCorner> corners,
  ) {
    if (!pathway.isSegment) return (start: 0.0, end: 0.0);
    final len = pathway.centerlineLength;
    var start = 0.0, end = 0.0;
    const tolerance = 0.002;
    for (final corner in corners) {
      final other = corner.a.id == pathway.id
          ? corner.b
          : corner.b.id == pathway.id
          ? corner.a
          : null;
      if (other == null || other.isDetached || pathway.isDetached) continue;

      var first = len, last = 0.0;
      void consider(Offset point) {
        final (ratio, _) = pathway.projectPoint(point);
        final station = ratio.clamp(0.0, 1.0) * len;
        first = math.min(first, station);
        last = math.max(last, station);
      }

      for (final path in [
        corner.pavingCorner,
        for (final curb in corner.curbCorners) curb.path,
      ]) {
        for (final contour in ArchitectPathSolid.contours(
          path,
          preserveShortEdges: true,
        )) {
          for (final point in contour) {
            consider(point);
          }
        }
      }
      for (final point in corner.clearancePoints) {
        consider(point);
      }
      if (last - first <= tolerance) continue;
      if (pathway.connectStart && first <= tolerance) {
        start = math.max(start, last + tolerance);
      }
      if (pathway.connectEnd && last >= len - tolerance) {
        end = math.max(end, len - first + tolerance);
      }
    }
    return (start: start, end: end);
  }

  /// Positions the rendered stair flights beyond the paving and curb junctions.
  /// The original groups retain their saved placement and step count.
  static ArchitectPathway withStairLandings(
    ArchitectPathway pathway,
    Iterable<ArchitectPathwayCorner> corners,
  ) {
    if (pathway.stairGroups.isEmpty || !pathway.isSegment) {
      return pathway;
    }
    final bounds = landingBounds(pathway, corners);
    return pathway.copyWith(
      stairGroups: ArchitectPathwayGeometry._fitStairGroups(
        pathway.stairGroups,
        pathway.centerlineLength,
        startLanding: bounds.start,
        endLanding: bounds.end,
      ),
    );
  }

  static List<ArchitectPathwayCorner> resolveCorners(
    List<ArchitectPathway> pathways, {
    String? pathwayId,
  }) {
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
        if (pathwayId != null && a.id != pathwayId && b.id != pathwayId) {
          continue;
        }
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

    final aNearEnd = dA <= proximityLimit &&
        math.min((cNode - a0).distance, (cNode - a1).distance) <=
            proximityLimit;
    final bNearEnd = dB <= proximityLimit &&
        math.min((cNode - b0).distance, (cNode - b1).distance) <=
            proximityLimit;

    if (aNearEnd && bNearEnd) {
      final nearStartA = (a0 - cNode).distance < (a1 - cNode).distance;
      final nearStartB = (b0 - cNode).distance < (b1 - cNode).distance;
      final aCap = nearStartA ? a0 : a1;
      final bCap = nearStartB ? b0 : b1;
      final uAAway = nearStartA ? a.unitVector : -a.unitVector;
      final uBAway = nearStartB ? b.unitVector : -b.unitVector;
      final nA = a.normalVector;
      final nB = b.normalVector;
      final outSignA =
          (nA.dx * uBAway.dx + nA.dy * uBAway.dy) < 0.0 ? 1.0 : -1.0;
      final outSignB =
          (nB.dx * uAAway.dx + nB.dy * uAAway.dy) < 0.0 ? 1.0 : -1.0;

      final pavingCorner = _miteredBandCorner(
        a: a,
        aCap: aCap,
        uAAway: uAAway,
        inOffA: -outSignA * a.width * 0.5,
        outOffA: outSignA * a.width * 0.5,
        b: b,
        bCap: bCap,
        uBAway: uBAway,
        inOffB: -outSignB * b.width * 0.5,
        outOffB: outSignB * b.width * 0.5,
        cNode: cNode,
        maxReach: maxReach,
      );
      if (pavingCorner == null || pavingCorner.getBounds().isEmpty) return null;

      final curbCorners = <({Path path, double curbHeight})>[];
      final clearancePoints = <Offset>[];
      final curbHeight = math.max(a.curbHeight, b.curbHeight);

      final aHasOuter =
          (outSignA > 0 ? a.curbMode.hasLeft : a.curbMode.hasRight) &&
              a.curbWidth > 1e-4;
      final bHasOuter =
          (outSignB > 0 ? b.curbMode.hasLeft : b.curbMode.hasRight) &&
              b.curbWidth > 1e-4;
      if (aHasOuter && bHasOuter) {
        final outerCurb = _miteredBandCorner(
          a: a,
          aCap: aCap,
          uAAway: uAAway,
          inOffA: outSignA * a.width * 0.5,
          outOffA: outSignA * (a.width * 0.5 + a.curbWidth),
          b: b,
          bCap: bCap,
          uBAway: uBAway,
          inOffB: outSignB * b.width * 0.5,
          outOffB: outSignB * (b.width * 0.5 + b.curbWidth),
          cNode: cNode,
          maxReach: maxReach,
        );
        if (outerCurb != null && !outerCurb.getBounds().isEmpty) {
          curbCorners.add((path: outerCurb, curbHeight: curbHeight));
        }
      }

      final aHasInner =
          (outSignA > 0 ? a.curbMode.hasRight : a.curbMode.hasLeft) &&
              a.curbWidth > 1e-4;
      final bHasInner =
          (outSignB > 0 ? b.curbMode.hasRight : b.curbMode.hasLeft) &&
              b.curbWidth > 1e-4;
      if (aHasInner || bHasInner) {
        final inOffA = -outSignA * a.width * 0.5;
        final outOffA = -outSignA * (a.width * 0.5 + (aHasInner ? a.curbWidth : 0.0));
        final inOffB = -outSignB * b.width * 0.5;
        final outOffB = -outSignB * (b.width * 0.5 + (bHasInner ? b.curbWidth : 0.0));

        Offset? inter(double oA, double oB) => BimLineGeometry.intersection(
          a0 + nA * oA,
          a1 + nA * oA,
          b0 + nB * oB,
          b1 + nB * oB,
          firstFinite: false,
          secondFinite: false,
        );

        final mIn = inter(inOffA, inOffB);
        final mOut = inter(outOffA, outOffB);
        if (mIn != null && (mIn - cNode).distance <= maxReach) {
          clearancePoints.add(mIn);
        }
        if (mOut != null && (mOut - cNode).distance <= maxReach) {
          clearancePoints.add(mOut);
        }

        if (aHasInner && bHasInner && mIn != null && mOut != null) {
          double dot(Offset v, Offset u) => v.dx * u.dx + v.dy * u.dy;
          final needsBridge =
              dot(mIn - aCap, uAAway) < -1e-4 ||
              dot(mOut - aCap, uAAway) < -1e-4 ||
              dot(mIn - bCap, uBAway) < -1e-4 ||
              dot(mOut - bCap, uBAway) < -1e-4;
          if (needsBridge) {
            final innerCurb = _miteredBandCorner(
              a: a,
              aCap: aCap,
              uAAway: uAAway,
              inOffA: inOffA,
              outOffA: outOffA,
              b: b,
              bCap: bCap,
              uBAway: uBAway,
              inOffB: inOffB,
              outOffB: outOffB,
              cNode: cNode,
              maxReach: maxReach,
            );
            if (innerCurb != null && !innerCurb.getBounds().isEmpty) {
              curbCorners.add((path: innerCurb, curbHeight: curbHeight));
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
        clearancePoints: clearancePoints,
      );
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

    return ArchitectPathwayCorner(
      node: cNode,
      a: a,
      b: b,
      pavingCorner: pavingCorner,
      curbCorners: const [],
    );
  }

  static Path? _miteredBandCorner({
    required ArchitectPathway a,
    required Offset aCap,
    required Offset uAAway,
    required double inOffA,
    required double outOffA,
    required ArchitectPathway b,
    required Offset bCap,
    required Offset uBAway,
    required double inOffB,
    required double outOffB,
    required Offset cNode,
    required double maxReach,
  }) {
    final a0 = a.centerStart, a1 = a.centerEnd;
    final b0 = b.centerStart, b1 = b.centerEnd;
    final nA = a.normalVector, nB = b.normalVector;

    Offset? inter(double oA, double oB) => BimLineGeometry.intersection(
      a0 + nA * oA,
      a1 + nA * oA,
      b0 + nB * oB,
      b1 + nB * oB,
      firstFinite: false,
      secondFinite: false,
    );

    final rawIn = inter(inOffA, inOffB);
    final rawOut = inter(outOffA, outOffB);
    if (rawIn == null || rawOut == null) return null;

    final inDelta = rawIn - cNode;
    final pIn = inDelta.distance > maxReach && inDelta.distance > 1e-6
        ? cNode + inDelta * (maxReach / inDelta.distance)
        : rawIn;

    final outDelta = rawOut - cNode;
    final outDist = outDelta.distance;
    late final Offset bOutA;
    late final Offset bOutB;
    final beveled = outDist > maxReach && outDist > 1e-6;
    if (beveled) {
      final uOut = outDelta / outDist;
      final bevelAnchor = cNode + uOut * maxReach;
      final perp = Offset(-uOut.dy, uOut.dx);
      bOutA =
          BimLineGeometry.intersection(
            a0 + nA * outOffA,
            a1 + nA * outOffA,
            bevelAnchor,
            bevelAnchor + perp,
            firstFinite: false,
            secondFinite: false,
          ) ??
          bevelAnchor;
      bOutB =
          BimLineGeometry.intersection(
            b0 + nB * outOffB,
            b1 + nB * outOffB,
            bevelAnchor,
            bevelAnchor + perp,
            firstFinite: false,
            secondFinite: false,
          ) ??
          bevelAnchor;
    } else {
      bOutA = rawOut;
      bOutB = rawOut;
    }

    double dot(Offset v, Offset u) => v.dx * u.dx + v.dy * u.dy;

    final backA = math.max(
      0.0,
      math.max(dot(pIn - aCap, uAAway), dot(bOutA - aCap, uAAway)),
    );
    final backB = math.max(
      0.0,
      math.max(dot(pIn - bCap, uBAway), dot(bOutB - bCap, uBAway)),
    );
    final baseA = aCap + uAAway * backA;
    final baseB = bCap + uBAway * backB;

    Path? polyPath(List<Offset> raw) {
      final clean = <Offset>[];
      for (final p in raw) {
        if (clean.isEmpty || (p - clean.last).distance > 1e-6) {
          clean.add(p);
        }
      }
      if (clean.length > 1 && (clean.first - clean.last).distance <= 1e-6) {
        clean.removeLast();
      }
      if (clean.length < 3) return null;
      return Path()..addPolygon(clean, true);
    }

    var combined = Path();
    for (final pts in [
      [baseA + nA * inOffA, baseA + nA * outOffA, bOutA, pIn],
      [baseB + nB * inOffB, baseB + nB * outOffB, bOutB, pIn],
      if (beveled) [pIn, bOutA, bOutB],
    ]) {
      final p = polyPath(pts);
      if (p != null) {
        combined = ArchitectPathwayGeometry._safeOp(
          PathOperation.union,
          combined,
          p,
        );
      }
    }
    return combined.getBounds().isEmpty ? null : combined;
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
