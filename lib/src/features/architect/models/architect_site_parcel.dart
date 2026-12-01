import 'dart:math' as math;
import 'dart:ui';

import 'package:clipper2/clipper2.dart' as clip;

import '../../bim_editing/geometry/bim_line_geometry.dart';
import '../../bim_editing/geometry/bim_polygon_geometry.dart';

typedef ArchitectSiteSegment = (Offset, Offset);

/// Nearest perpendicular clearance between one parcel side (or its setback line)
/// and the ground-floor building perimeter.
class ArchitectSiteClearance {
  final int sideIndex;
  final bool fromSetback;
  final Offset linePoint;
  final Offset buildingPoint;
  final Offset outwardNormal;

  const ArchitectSiteClearance({
    required this.sideIndex,
    required this.fromSetback,
    required this.linePoint,
    required this.buildingPoint,
    required this.outwardNormal,
  });

  double get distance => (buildingPoint - linePoint).distance;

  /// Signed perpendicular clearance from the boundary/setback line to the
  /// building: positive inside the envelope, negative when protruding outside.
  double get signedDistance =>
      BimLineGeometry.dot(buildingPoint - linePoint, -outwardNormal);

  bool get isOutside => signedDistance < -1e-5;

  /// Rigid translation vector to move the parcel (and underlay) so that this
  /// line lies at [targetDistance] on the outward side of [buildingPoint].
  Offset translationForDistance(double targetDistance) =>
      buildingPoint + outwardNormal * targetDistance - linePoint;
}

/// A single project parcel. Vertex order is retained so a setback stays
/// attached to its boundary side when vertices move or the site rotates.
class ArchitectSiteParcel {
  static const String elementId = 'site_parcel';

  final List<Offset> vertices;
  final Map<int, double> setbacks;
  /// Interior vertices of a single boundary side. Also tracks collinear CAD
  /// subdivisions using the existing field name for saved projects.
  final Set<int> arcInteriorVertices;
  late final List<({int sideIndex, ArchitectSiteSegment segment})>
  _trimmedSetbackEntries = List.unmodifiable(_trimSetbacksWithSides());
  late final List<ArchitectSiteSegment> trimmedSetbacks = List.unmodifiable([
    for (final entry in _trimmedSetbackEntries) entry.segment,
  ]);

  ArchitectSiteParcel(
    List<Offset> vertices, {
    Map<int, double> setbacks = const {},
    Set<int> arcInteriorVertices = const {},
  }) : vertices = List.unmodifiable(vertices),
       arcInteriorVertices = Set.unmodifiable(arcInteriorVertices),
       setbacks = Map.unmodifiable(setbacks);

  double get area => BimPolygonGeometry.signedArea(vertices).abs();

  ArchitectSiteSegment side(int index) =>
      (vertices[index], vertices[(index + 1) % vertices.length]);

  late final List<int> _boundarySideByEdge = _groupBoundaryEdges();

  List<int> _groupBoundaryEdges() {
    final groups = List<int>.filled(vertices.length, 0);
    if (groups.isEmpty) return groups;
    var start = 0;
    while (start < groups.length && arcInteriorVertices.contains(start)) {
      start++;
    }
    if (start == groups.length) start = 0;
    var group = start;
    for (var step = 0; step < groups.length; step++) {
      final i = (start + step) % groups.length;
      if (!arcInteriorVertices.contains(i)) group = i;
      groups[i] = group;
    }
    return groups;
  }

  List<int> boundarySideEdges(int index) {
    final group = _boundarySideByEdge[index];
    final edges = <int>[];
    var edge = group;
    do {
      edges.add(edge);
      edge = (edge + 1) % vertices.length;
    } while (edge != group && _boundarySideByEdge[edge] == group);
    return edges;
  }

  double? boundarySetback(int index) {
    final edges = boundarySideEdges(index);
    final distance = setbacks[edges.first];
    return edges.every((edge) => setbacks[edge] == distance) ? distance : null;
  }

  bool hasBoundarySetback(int index) =>
      boundarySideEdges(index).any(setbacks.containsKey);

  bool hasTrimmedBoundarySetback(int index) {
    final group = _boundarySideByEdge[index];
    return _trimmedSetbackEntries.any(
      (entry) => _boundarySideByEdge[entry.sideIndex] == group,
    );
  }

  ArchitectSiteParcel withBoundarySetback(int index, double? distance) {
    final next = Map<int, double>.of(setbacks);
    for (final edge in boundarySideEdges(index)) {
      if (distance == null) {
        next.remove(edge);
      } else {
        next[edge] = distance;
      }
    }
    return ArchitectSiteParcel(
      vertices,
      setbacks: next,
      arcInteriorVertices: arcInteriorVertices,
    );
  }

  ArchitectSiteParcel withSetback(int index, double? distance) =>
      ArchitectSiteParcel(
        vertices,
        arcInteriorVertices: arcInteriorVertices,
        setbacks: Map.of(setbacks)
          ..remove(index)
          ..addAll({index: ?distance}),
      );

  ArchitectSiteParcel withVertices(List<Offset> nextVertices) =>
      ArchitectSiteParcel(
        nextVertices,
        arcInteriorVertices: nextVertices.length == vertices.length
            ? arcInteriorVertices
            : _remapArcInteriors(nextVertices),
        setbacks: nextVertices.length == vertices.length || setbacks.isEmpty
            ? {
                for (final e in setbacks.entries)
                  if (e.key >= 0 && e.key < nextVertices.length) e.key: e.value,
              }
            : _remapSetbacks(nextVertices),
      );

  Set<int> _remapArcInteriors(List<Offset> nextVertices) {
    if (arcInteriorVertices.isEmpty) return const {};
    final points = {for (final i in arcInteriorVertices) vertices[i]};
    return {
      for (final (i, point) in nextVertices.indexed)
        if (points.contains(point)) i,
    };
  }

  Map<int, double> _remapSetbacks(List<Offset> nextVertices) {
    final n = vertices.length;
    final m = nextVertices.length;
    if (n < 3 || m < 3 || setbacks.isEmpty) return const {};
    const eps = 1e-4;
    final remapped = <int, double>{};
    final matchedOld = <int>{};
    final matchedNew = <int>{};

    // Pass 1: Match each new segment that lies collinearly along an original
    // side in the same direction (covers chamfer, fillet, and straight cleans).
    for (var j = 0; j < m; j++) {
      final p = nextVertices[j];
      final q = nextVertices[(j + 1) % m];
      final newVec = q - p;
      final newLen = newVec.distance;
      if (newLen < 1e-8) continue;
      final newDir = newVec / newLen;
      var bestOld = -1;
      var bestErr = double.infinity;
      for (var i = 0; i < n; i++) {
        final a = vertices[i];
        final b = vertices[(i + 1) % n];
        final oldVec = b - a;
        final oldLen = oldVec.distance;
        if (oldLen < 1e-8) continue;
        final oldDir = oldVec / oldLen;
        if (BimLineGeometry.dot(newDir, oldDir) <= 0.999) continue;
        final pPerp = BimLineGeometry.cross(oldDir, p - a).abs();
        final qPerp = BimLineGeometry.cross(oldDir, q - a).abs();
        if (pPerp > eps || qPerp > eps) continue;
        final tp = BimLineGeometry.dot(p - a, oldDir) / oldLen;
        final tq = BimLineGeometry.dot(q - a, oldDir) / oldLen;
        if (tp < -eps || tq > 1 + eps || tp > tq + eps) continue;
        final err = pPerp + qPerp;
        if (err < bestErr) {
          bestErr = err;
          bestOld = i;
        }
      }
      if (bestOld != -1) {
        matchedOld.add(bestOld);
        matchedNew.add(j);
        final dist = setbacks[bestOld];
        if (dist != null) remapped[j] = dist;
      }
    }

    // Pass 2: When vertices were merged/removed (m < n), recover unmatched
    // edges that shrunk or pivoted because an adjacent vertex collapsed.
    if (m < n) {
      for (var j = 0; j < m; j++) {
        if (matchedNew.contains(j)) continue;
        final p = nextVertices[j];
        final q = nextVertices[(j + 1) % m];
        for (final e in setbacks.entries) {
          final i = e.key;
          if (i < 0 || i >= n || matchedOld.contains(i)) continue;
          final a = vertices[i];
          final b = vertices[(i + 1) % n];
          final startSame = (a - p).distance < eps;
          final endSame = (b - q).distance < eps;
          if (startSame || endSame) {
            matchedOld.add(i);
            matchedNew.add(j);
            remapped[j] = e.value;
            break;
          }
        }
      }
    }
    return remapped;
  }

  ArchitectSiteParcel withInsertedVertex(int edge, Offset point) {
    final nextVertices = List<Offset>.of(vertices)..insert(edge + 1, point);
    final nextSetbacks = <int, double>{};
    for (final e in setbacks.entries) {
      if (e.key < 0 || e.key >= vertices.length) continue;
      if (e.key == edge) {
        nextSetbacks[edge] = e.value;
        nextSetbacks[edge + 1] = e.value;
      } else if (e.key > edge) {
        nextSetbacks[e.key + 1] = e.value;
      } else {
        nextSetbacks[e.key] = e.value;
      }
    }
    return ArchitectSiteParcel(
      nextVertices,
      setbacks: nextSetbacks,
      arcInteriorVertices: {
        for (final i in arcInteriorVertices) i > edge ? i + 1 : i,
        if (arcInteriorVertices.contains(edge) ||
            arcInteriorVertices.contains((edge + 1) % vertices.length))
          edge + 1,
      },
    );
  }

  ArchitectSiteParcel transformed(Offset Function(Offset) turn) =>
      ArchitectSiteParcel(
        vertices.map(turn).toList(),
        setbacks: setbacks,
        arcInteriorVertices: arcInteriorVertices,
      );

  Map<String, dynamic> toJson() => {
    'vertices': [
      for (final p in vertices) [p.dx, p.dy],
    ],
    if (setbacks.isNotEmpty)
      'setbacks': {for (final e in setbacks.entries) '${e.key}': e.value},
    if (arcInteriorVertices.isNotEmpty)
      'arcInteriorVertices': arcInteriorVertices.toList()..sort(),
  };

  static ArchitectSiteParcel? fromJson(Object? raw) {
    if (raw is! Map || raw['vertices'] is! List) return null;
    final vertices = <Offset>[];
    for (final point in raw['vertices'] as List) {
      if (point is! List ||
          point.length != 2 ||
          point[0] is! num ||
          point[1] is! num) {
        return null;
      }
      vertices.add(
        Offset((point[0] as num).toDouble(), (point[1] as num).toDouble()),
      );
    }
    if (!BimPolygonGeometry.valid(vertices)) return null;
    final setbacks = <int, double>{};
    final stored = raw['setbacks'];
    if (stored is Map) {
      for (final entry in stored.entries) {
        final index = int.tryParse(entry.key.toString());
        final value = entry.value;
        if (index != null &&
            index >= 0 &&
            index < vertices.length &&
            value is num &&
            value.isFinite &&
            value > 0) {
          setbacks[index] = value.toDouble();
        }
      }
    }
    final arcInteriors = raw['arcInteriorVertices'];
    return ArchitectSiteParcel(
      vertices,
      setbacks: setbacks,
      arcInteriorVertices: {
        if (arcInteriors is List)
          for (final i in arcInteriors.whereType<int>())
            if (i >= 0 && i < vertices.length) i,
      },
    );
  }

  bool contains(Offset point) =>
      BimPolygonGeometry.contains(vertices, point) ||
      BimLineGeometry.insertion(vertices, point, closed: true)!.distance < 1e-8;

  /// The intervals inside the parcel that overlap the selected side's span.
  /// Clipping works with either winding and with non-convex boundaries.
  List<ArchitectSiteSegment> setbackSegments(int index, double distance) {
    final (a, b) = side(index);
    final length = (b - a).distance;
    if (!distance.isFinite || distance <= 0 || length < 1e-8) return [];
    final direction = (b - a) / length;
    final normal = -BimPolygonGeometry.normal(vertices, index);
    final start = a + normal * distance;
    final cuts = <double>[];
    for (var i = 0; i < vertices.length; i++) {
      final (p, q) = side(i);
      final hp = BimLineGeometry.dot(p - start, normal);
      final hq = BimLineGeometry.dot(q - start, normal);
      if (hp.abs() < 1e-8) cuts.add(BimLineGeometry.dot(p - start, direction));
      if (hp * hq < 0) {
        final hit = p + (q - p) * (hp / (hp - hq));
        cuts.add(BimLineGeometry.dot(hit - start, direction));
      }
    }
    cuts.sort();
    final result = <ArchitectSiteSegment>[];
    for (var i = 1; i < cuts.length; i++) {
      final low = cuts[i - 1], high = cuts[i];
      if (math.min(length, high) - math.max(0.0, low) <= 1e-8) continue;
      final mid = start + direction * ((low + high) / 2);
      if (!BimPolygonGeometry.contains(vertices, mid) ||
          BimLineGeometry.insertion(vertices, mid, closed: true)!.distance <
              1e-8) {
        continue;
      }
      // A deep offset may enter another lobe after leaving the selected
      // side's interior. Require an uninterrupted normal from the side.
      final along = (math.max(0.0, low) + math.min(length, high)) / 2;
      final back = a + direction * along;
      final front = back + normal * distance;
      if (List.generate(vertices.length, side).asMap().entries.any((e) {
        if (e.key == index) return false;
        final hit = BimLineGeometry.intersection(
          back,
          front,
          e.value.$1,
          e.value.$2,
          firstFinite: true,
          secondFinite: true,
        );
        return hit != null && (hit - back).distance > 1e-8;
      })) {
        continue;
      }
      result.add((start + direction * low, start + direction * high));
    }
    return result;
  }

  /// Extract the setback fronts from the boundary of the remaining region.
  /// Convex parcels use full-width cuts. Concave parcels keep local bands so
  /// a setback across an indentation cannot trim an unrelated wing.
  List<({int sideIndex, ArchitectSiteSegment segment})>
  _trimSetbacksWithSides() {
    final active = {
      for (final entry in setbacks.entries)
        if (setbackSegments(entry.key, entry.value).isNotEmpty)
          entry.key: entry.value,
    };
    if (active.isEmpty) return [];
    if (active.length == 1) {
      final entry = active.entries.single;
      return [
        for (final seg in setbackSegments(entry.key, entry.value))
          (sideIndex: entry.key, segment: seg),
      ];
    }

    final origin = vertices.first;
    List<clip.PointD> polygon(List<Offset> points) => [
      for (final p
          in BimPolygonGeometry.signedArea(points) < 0
              ? points.reversed
              : points)
        clip.PointD(p.dx - origin.dx, p.dy - origin.dy),
    ];
    Offset shift(int index) =>
        -BimPolygonGeometry.normal(vertices, index) * (active[index] ?? 0);

    const edgeTolerance = 1e-6;
    final boundaries = List.generate(vertices.length, side);
    final winding = BimPolygonGeometry.signedArea(vertices).sign;
    final convex = boundaries.indexed.every((entry) {
      final (index, (a, b)) = entry;
      final incoming = b - a;
      final outgoing = vertices[(index + 2) % vertices.length] - b;
      return winding * BimLineGeometry.cross(incoming, outgoing) >=
          -1e-10 * incoming.distance * outgoing.distance;
    });

    final cutters = <List<clip.PointD>>[];
    final fronts = <(int, Offset, Offset)>[];
    for (final entry in active.entries) {
      final index = entry.key;
      final (a, b) = boundaries[index];
      final length = (b - a).distance;
      if (length < 1e-8) continue;
      final shiftVector = shift(index);
      final start = a + shiftVector, end = b + shiftVector;
      final along = (b - a) / length;
      var minimum = 0.0, maximum = length;
      for (final vertex in vertices) {
        final t = BimLineGeometry.dot(vertex - start, along);
        minimum = math.min(minimum, t);
        maximum = math.max(maximum, t);
      }

      final previous = (index - 1 + vertices.length) % vertices.length;
      final next = (index + 1) % vertices.length;
      bool onSameBoundary(int other) {
        final (p, q) = boundaries[other];
        return BimLineGeometry.cross(along, p - a).abs() <= edgeTolerance &&
            BimLineGeometry.cross(along, q - a).abs() <= edgeTolerance;
      }

      final distance = entry.value;
      final steppedSide =
          convex &&
          active.entries.any(
            (entry) =>
                (entry.value - distance).abs() > edgeTolerance &&
                onSameBoundary(entry.key),
          );
      if (convex && !steppedSide) {
        // A tapered strip can leave an island at an acute corner. Span the
        // entire parcel projection so this cut implements the half-plane.
        final first = start + along * (minimum - edgeTolerance);
        final last = start + along * (maximum + edgeTolerance);
        final baseShift = shiftVector + shiftVector / distance * edgeTolerance;
        cutters.add(
          polygon([first - baseShift, last - baseShift, last, first]),
        );

        // Keep ownership of equal setbacks on either side of a CAD vertex.
        bool sharedFront(int other) {
          final otherDistance = active[other];
          return otherDistance != null &&
              (otherDistance - distance).abs() <= edgeTolerance &&
              onSameBoundary(other);
        }

        fronts.add((
          index,
          sharedFront(previous) ? start : first,
          sharedFront(next) ? end : last,
        ));
        continue;
      }

      double corner(int neighbour, double limit, {required bool atStart}) {
        final (p, q) = side(neighbour);
        var result = limit;
        // Cover the full inward band at the parcel edge and extend it to
        // the offset miter at a re-entrant corner. Keep crossed bands wide
        // enough to remove their overlap when the envelope collapses.
        for (final delta in [Offset.zero, shift(neighbour)]) {
          final hit = BimLineGeometry.intersection(
            start,
            end,
            p + delta,
            q + delta,
          );
          if (hit == null) continue;
          final t = BimLineGeometry.dot(
            hit - start,
            along,
          ).clamp(minimum, maximum);
          result = atStart ? math.min(result, t) : math.max(result, t);
        }
        return result;
      }

      final first = start + along * corner(previous, 0, atStart: true);
      final last = start + along * corner(next, length, atStart: false);
      cutters.add(polygon([a, b, last, first]));
      fronts.add((index, first, last));
    }

    final engine = clip.ClipperD(roundingDecimalPrecision: 7)
      ..addSubjects([polygon(vertices)])
      ..addClips(cutters);
    final loops = engine.executeClosed(
      clip.ClipType.difference,
      clip.FillRule.nonZero,
    );
    final result = <({int sideIndex, ArchitectSiteSegment segment})>[];
    for (final loop in loops ?? const <List<clip.PointD>>[]) {
      for (var i = 0; i < loop.length; i++) {
        final first = loop[i], last = loop[(i + 1) % loop.length];
        final a = origin + Offset(first.x, first.y);
        final b = origin + Offset(last.x, last.y);
        final delta = b - a;
        final length = delta.distance;
        if (length < 1e-7) continue;
        final direction = delta / length;
        (double, double)? overlap(Offset p, Offset q) {
          final span = q - p;
          final spanLength = span.distance;
          if (spanLength < 1e-7) return null;
          final spanDirection = span / spanLength;
          if (BimLineGeometry.cross(spanDirection, a - p).abs() >
                  edgeTolerance ||
              BimLineGeometry.cross(spanDirection, b - p).abs() >
                  edgeTolerance) {
            return null;
          }
          final u = BimLineGeometry.dot(p - a, direction).clamp(0.0, length);
          final v = BimLineGeometry.dot(q - a, direction).clamp(0.0, length);
          return (u - v).abs() > 1e-7 ? (math.min(u, v), math.max(u, v)) : null;
        }

        final offsets = [
          for (final (index, p, q) in fronts)
            if (overlap(p, q) case final span?) (index, span.$1, span.$2),
        ];
        if (offsets.isEmpty) continue;
        final parcelEdges = [
          for (final (p, q) in boundaries) ?overlap(p, q),
        ];
        final cuts = <double>{
          for (final (_, lo, hi) in offsets) ...[lo, hi],
          for (final (lo, hi) in parcelEdges) ...[lo, hi],
        }.toList()..sort();

        int? owner;
        var start = cuts.first;
        void addSpan(double end) {
          final index = owner;
          if (index == null || end - start <= 1e-7) return;
          result.add((
            sideIndex: index,
            segment: (
              start == 0 ? a : a + direction * start,
              end == length ? b : a + direction * end,
            ),
          ));
        }

        for (var j = 1; j < cuts.length; j++) {
          final lo = cuts[j - 1], hi = cuts[j], mid = (lo + hi) / 2;
          int? nextOwner;
          if (!parcelEdges.any((part) => mid >= part.$1 && mid <= part.$2)) {
            for (final (index, from, to) in offsets) {
              if (mid >= from && mid <= to) {
                nextOwner = index;
                break;
              }
            }
          }
          if (owner == nextOwner) continue;
          addSpan(lo);
          owner = nextOwner;
          start = lo;
        }
        addSpan(cuts.last);
      }
    }
    return result;
  }

  /// Strict perpendicular clearances from each setback line (if configured for
  /// that side) or otherwise from the parcel boundary to the nearest point on
  /// [loops]. Only orthogonal projections falling onto the finite segment are
  /// included.
  List<ArchitectSiteClearance> perpendicularClearances(
    List<List<Offset>> loops,
  ) {
    if (loops.isEmpty || vertices.length < 3) return const [];
    final result = <ArchitectSiteClearance>[];
    for (var i = 0; i < vertices.length; i++) {
      final hasSetback = setbacks.containsKey(i);
      final targets = <ArchitectSiteSegment>[
        if (hasSetback) ...[
          for (final e in _trimmedSetbackEntries)
            if (e.sideIndex == i) e.segment,
        ] else
          side(i),
      ];
      if (targets.isEmpty && hasSetback) {
        targets.addAll(setbackSegments(i, setbacks[i]!));
      }
      if (targets.isEmpty) continue;

      final outward = BimPolygonGeometry.normal(vertices, i);
      final inward = -outward;
      ArchitectSiteClearance? best;
      var bestSigned = double.infinity;
      var bestIsMidpoint = false;

      void consider(
        Offset onLine,
        Offset onBuilding, {
        bool preferMidpoint = false,
      }) {
        final signed = BimLineGeometry.dot(onBuilding - onLine, inward);
        final strictlySmaller = signed < bestSigned - 1e-6;
        final tiedPreferMid =
            preferMidpoint &&
            !bestIsMidpoint &&
            (signed - bestSigned).abs() <= 1e-6;
        if (strictlySmaller || tiedPreferMid) {
          bestSigned = signed;
          bestIsMidpoint = preferMidpoint;
          best = ArchitectSiteClearance(
            sideIndex: i,
            fromSetback: hasSetback,
            linePoint: onLine,
            buildingPoint: onBuilding,
            outwardNormal: outward,
          );
        }
      }

      for (final (s1, s2) in targets) {
        final segVec = s2 - s1;
        final segLen = segVec.distance;
        if (segLen < 1e-8) continue;
        final u = segVec / segLen;
        for (final loop in loops) {
          if (loop.length < 2) continue;
          for (var j = 0; j < loop.length; j++) {
            final p = loop[j], q = loop[(j + 1) % loop.length];
            final hit = BimLineGeometry.intersection(
              s1,
              s2,
              p,
              q,
              firstFinite: true,
              secondFinite: true,
            );
            if (hit != null) consider(hit, hit);

            final pq = q - p;
            final pqLen = pq.distance;
            final tp = BimLineGeometry.dot(p - s1, u);
            final tq = BimLineGeometry.dot(q - s1, u);
            if (pqLen > 1e-8 &&
                BimLineGeometry.cross(u, pq / pqLen).abs() < 1e-4) {
              final lo = math.max(0.0, math.min(tp, tq));
              final hi = math.min(segLen, math.max(tp, tq));
              if (hi - lo >= 1e-4) {
                final midOnLine = s1 + u * ((lo + hi) / 2);
                final orthoOffset = p - s1 - u * tp;
                consider(
                  midOnLine,
                  midOnLine + orthoOffset,
                  preferMidpoint: true,
                );
              }
            }

            final dt = tq - tp;
            if (dt.abs() <= 1e-8) {
              if (tp >= -1e-6 && tp <= segLen + 1e-6) {
                final onLine = s1 + u * tp.clamp(0.0, segLen);
                consider(onLine, p);
                consider(onLine, q);
              }
            } else {
              final s0 = (0.0 - tp) / dt;
              final s1Param = (segLen - tp) / dt;
              final sLo = math.max(0.0, math.min(s0, s1Param));
              final sHi = math.min(1.0, math.max(s0, s1Param));
              if (sLo <= sHi + 1e-8) {
                for (final s in [sLo.clamp(0.0, 1.0), sHi.clamp(0.0, 1.0)]) {
                  final pt = p + pq * s;
                  final t = BimLineGeometry.dot(
                    pt - s1,
                    u,
                  ).clamp(0.0, segLen);
                  consider(s1 + u * t, pt);
                }
              }
            }
          }
        }
      }
      if (best != null) result.add(best!);
    }
    if (arcInteriorVertices.isEmpty) return result;

    // Keep one clearance for each source side and its assigned offset.
    (int, double?) groupFor(ArchitectSiteClearance candidate) => (
      _boundarySideByEdge[candidate.sideIndex],
      candidate.fromSetback ? setbacks[candidate.sideIndex] : null,
    );
    final tightest = <(int, double?), ArchitectSiteClearance>{};
    for (final candidate in result) {
      final group = groupFor(candidate);
      final previous = tightest[group];
      if (previous == null ||
          candidate.signedDistance < previous.signedDistance) {
        tightest[group] = candidate;
      }
    }
    return [
      for (final candidate in result)
        if (identical(candidate, tightest[groupFor(candidate)]))
          candidate,
    ];
  }

  /// Returns the actual nearest-point pair for each finite parcel side.
  List<ArchitectSiteSegment> clearances(List<List<Offset>> loops) {
    final result = <ArchitectSiteSegment>[];
    for (var i = 0; i < vertices.length; i++) {
      final (a, b) = side(i);
      ArchitectSiteSegment? closest;
      var best = double.infinity;
      void consider(Offset p, Offset q) {
        final distance = (p - q).distanceSquared;
        if (distance < best) {
          closest = (p, q);
          best = distance;
        }
      }

      for (final loop in loops) {
        for (var j = 0; j < loop.length; j++) {
          final p = loop[j], q = loop[(j + 1) % loop.length];
          final hit = BimLineGeometry.intersection(
            a,
            b,
            p,
            q,
            firstFinite: true,
            secondFinite: true,
          );
          if (hit != null) consider(hit, hit);
          consider(BimLineGeometry.closest(p, a, b), p);
          consider(BimLineGeometry.closest(q, a, b), q);
          consider(a, BimLineGeometry.closest(a, p, q));
          consider(b, BimLineGeometry.closest(b, p, q));
        }
      }
      if (closest != null) result.add(closest!);
    }
    return result;
  }

  bool buildingOutside(List<List<Offset>> loops) {
    for (final loop in loops) {
      for (var i = 0; i < loop.length; i++) {
        final a = loop[i], b = loop[(i + 1) % loop.length];
        if (!contains(a)) return true;
        final cuts = <double>[0, 1];
        for (var j = 0; j < vertices.length; j++) {
          final (p, q) = side(j);
          final hit = BimLineGeometry.intersection(
            a,
            b,
            p,
            q,
            firstFinite: true,
            secondFinite: true,
          );
          if (hit != null) cuts.add(BimLineGeometry.parameter(hit, a, b));
        }
        cuts.sort();
        for (var j = 1; j < cuts.length; j++) {
          if (!contains(a + (b - a) * ((cuts[j - 1] + cuts[j]) / 2))) {
            return true;
          }
        }
      }
    }
    return false;
  }
}
