import 'dart:math' as math;
import 'dart:ui';
import '../models/architect_wall.dart';
import '../models/architect_elements.dart';
import '../models/architect_grid_axis.dart';
import '../services/architect_dimension_chain.dart';

import '../models/architect_project.dart';
import 'architect_facade_opening_dimensions.dart';
import 'architect_vector_scene.dart';

class DimensionTier {
  final int tierIndex; // 1 = openings, 2 = wall sections, 3 = overall, 4 = axes
  final List<Offset> points;
  final List<(Offset, Offset)> segments;
  final (Offset, Offset) line;
  final List<(Offset, Offset)>? runs;
  Iterable<(Offset, Offset)> get strokes => runs ?? [line];
  const DimensionTier({
    required this.tierIndex,
    required this.points,
    required this.segments,
    required this.line,
    this.runs,
  });
}

class ArchitectDimensionLayout {
  static Offset outwardFor(ArchitectDimension dimension) {
    final savedSide = dimension.style == ArchitectDimensionStyle.exterior
        ? dimension.exteriorOnPositiveSide
        : null;
    final positive = savedSide ?? (dimension.offsetDistance >= 0);
    return positive ? dimension.normal : -dimension.normal;
  }

  /// Resolve the same annotation profile for painting, drafting and picking.
  /// Camera zoom only magnifies this model-space layout.
  static double rowSpacingFor(
    ArchitectDimension dimension, {
    ArchitectDimensionScale? dimensionScale,
    ArchitectDocument? document,
    String? viewKey,
  }) {
    final scope = ArchitectTextScope.current;
    final doc = document ?? scope?.document ?? const ArchitectDocument();
    final view = viewKey ?? scope?.view ?? '';
    final denominator = document == null && scope != null
        ? scope.denominator
        : doc.annotationScaleFor(view, dimensionScale?.denominator ?? 100);
    final height = doc.textMm(
      view,
      dimension.id,
      ArchitectAnnotationRole.dimension,
      denominator,
      placementMm: scope?.placementTextMm ?? const {},
    );
    final lines = dimension.customText?.split('\n').length ?? 1;
    return ArchitectDrawingScale(denominator).dimensionRowSpacing(height) *
        lines;
  }

  /// Resolve dimension picks against the structural wall core faces, without
  /// changing the saved snap point or moving the positioned dimension line.
  static Offset _wallCoreReference(
    Offset point,
    Offset direction,
    List<ArchitectWall> walls,
  ) {
    var result = point;
    var bestAlignment = 1e-6;
    for (final wall in walls) {
      if (wall.isCurved || wall.length < 1e-6) continue;
      final n = wall.exteriorNormal;
      final alignment = ArchitectDimensionChain.dot(direction, n);
      if (alignment.abs() <= bestAlignment) continue;
      final along = ArchitectDimensionChain.dot(
        point - wall.centerStart,
        wall.unitVector,
      );
      // Joined corners can extend past the individual wall rectangle.
      if (along < -wall.thickness - 1e-6 ||
          along > wall.length + wall.thickness + 1e-6) {
        continue;
      }
      for (final side in [-1.0, 1.0]) {
        final core = wall.coreCenterStart + n * (wall.coreThickness / 2 * side);
        final finish = wall.centerStart + n * (wall.thickness / 2 * side);
        final toCore = ArchitectDimensionChain.dot(core - point, n);
        final toFinish = ArchitectDimensionChain.dot(finish - point, n);
        if (math.min(toCore.abs(), toFinish.abs()) > 1e-6 &&
            toCore * toFinish > 0) {
          continue;
        }
        bestAlignment = alignment.abs();
        result = point + direction * (toCore / alignment);
      }
    }
    return result;
  }

  /// Keep vertical and rotated-view text readable from bottom/right,
  /// regardless of pick direction or active view/sheet rotation.
  static double textAngle(Offset direction) {
    final viewRot = ArchitectTextScope.current?.viewRotationRad ?? 0.0;
    var angle = math.atan2(direction.dy, direction.dx);
    var net = (angle + viewRot) % (2 * math.pi);
    if (net > math.pi) net -= 2 * math.pi;
    if (net <= -math.pi) net += 2 * math.pi;
    if (net >= math.pi / 2 - 1e-9 || net < -math.pi / 2 - 1e-9) {
      angle += math.pi;
    }
    angle %= 2 * math.pi;
    if (angle > math.pi) angle -= 2 * math.pi;
    if (angle <= -math.pi) angle += 2 * math.pi;
    return angle;
  }

  /// Short insulation labels sit beyond the end ticks on the same row instead
  /// of overlapping their ticks or the main core dimension text.
  static Offset segmentTextCenter({
    required DimensionTier tier,
    required int segmentIndex,
    required Offset direction,
    required double textWidth,
    required double clearance,
  }) {
    final segment = tier.segments[segmentIndex];
    final center = (segment.$1 + segment.$2) / 2;
    if (tier.tierIndex != 3 ||
        tier.segments.length < 2 ||
        (segment.$2 - segment.$1).distance >= textWidth + clearance * 2) {
      return center;
    }
    if (segmentIndex == 0) {
      return segment.$1 - direction * (textWidth / 2 + clearance);
    }
    if (segmentIndex == tier.segments.length - 1) {
      return segment.$2 + direction * (textWidth / 2 + clearance);
    }
    return center;
  }

  static List<(Offset, Offset)> witnessSegments(
    ArchitectDimension dimension,
    List<DimensionTier> tiers, {
    ArchitectDimensionScale dimensionScale = ArchitectDimensionScale.scale100,
  }) {
    final n = dimension.normal;
    final extension =
        n *
        ArchitectDrawingScale(
          ArchitectTextScope.current?.denominator ?? dimensionScale.denominator,
        ).paperToModel(1);
    // Independent short strokes at each row; never bridge back to the wall.
    return [
      for (final tier in tiers)
        for (final point in tier.points) (point - extension, point + extension),
    ];
  }

  static (Offset, Offset)? overallSegment(
    ArchitectDimension dimension,
    double scale, {
    bool hasOpenings = false,
    ArchitectDimensionScale? dimensionScale,
    ArchitectDocument? document,
    String? viewKey,
  }) {
    if (dimension.style != ArchitectDimensionStyle.exterior ||
        !dimension.showOverall ||
        dimension.dimensionPoints.length < 2) {
      return null;
    }
    final outward = outwardFor(dimension);
    final rowSpacing = rowSpacingFor(
      dimension,
      dimensionScale: dimensionScale,
      document: document,
      viewKey: viewKey,
    );
    final shift = outward * (hasOpenings ? rowSpacing * 2 : rowSpacing);
    return (dimension.lineStart + shift, dimension.lineEnd + shift);
  }

  static List<DimensionTier> layoutTiers({
    required ArchitectDimension dimension,
    required double scale,
    ArchitectStorey? storey,
    List<StructuralGridAxis> gridAxes = const [],
    ArchitectDimensionScale? dimensionScale,
    ArchitectDocument? document,
    String? viewKey,
  }) {
    if (dimension.length < 1e-4) return const [];
    final u = dimension.unitVector;
    final outward = outwardFor(dimension);
    double along(Offset p) =>
        ArchitectDimensionChain.dot(p - dimension.startPoint, u);
    final tiers = <DimensionTier>[];
    final rowSpacing = rowSpacingFor(
      dimension,
      dimensionScale: dimensionScale,
      document: document,
      viewKey: viewKey,
    );

    List<double> sortedUnique(Iterable<double> positions) {
      final values = positions.toList()..sort();
      final unique = <double>[];
      for (final value in values) {
        if (unique.isEmpty || (value - unique.last).abs() > 1e-6) {
          unique.add(value);
        }
      }
      return unique;
    }

    void rowRuns(int tier, Iterable<Iterable<double>> runs) {
      final values =
          runs.map(sortedUnique).where((run) => run.length >= 2).toList()
            ..sort((a, b) => a.first.compareTo(b.first));
      if (values.isEmpty) return;
      final origin =
          dimension.lineStart + outward * (tiers.length * rowSpacing);
      Offset point(double position) => origin + u * position;
      final points = sortedUnique(
        values.expand((run) => run),
      ).map(point).toList();
      tiers.add(
        DimensionTier(
          tierIndex: tier,
          points: points,
          line: (points.first, points.last),
          runs: values.length == 1
              ? null
              : [for (final run in values) (point(run.first), point(run.last))],
          segments: [
            for (final run in values)
              for (var i = 1; i < run.length; i++)
                (point(run[i - 1]), point(run[i])),
          ],
        ),
      );
    }

    void row(int tier, Iterable<double> positions) =>
        rowRuns(tier, [positions]);

    if (dimension.style != ArchitectDimensionStyle.exterior) {
      row(
        1,
        dimension.witnessPoints
            .map((p) => _wallCoreReference(p, u, storey?.walls ?? const []))
            .map(along),
      );
      return tiers;
    }

    final corePoints = [
      if (!dimension.isChain)
        for (final point in [dimension.startPoint, dimension.endPoint])
          _wallCoreReference(point, u, storey?.walls ?? const []),
      for (final anchor in dimension.anchors)
        if (anchor.feature != 'opening')
          _wallCoreReference(anchor.point, u, storey?.walls ?? const []),
    ];
    if (corePoints.length < 2) {
      corePoints.addAll([dimension.startPoint, dimension.endPoint]);
    }
    final corePositions = corePoints.map(along).toList()..sort();
    final low = corePositions.first, high = corePositions.last;
    bool inSpan(double t) => t >= low - 1e-6 && t <= high + 1e-6;
    final structural = List<double>.of(corePositions);

    // Look in from the facade side. Moving the paper line through a setback
    // must not change which walls mask the openings behind them.
    final candidates =
        <({ArchitectWall wall, double start, double end, double face})>[];
    for (final wall in storey?.walls ?? const <ArchitectWall>[]) {
      if (wall.isCurved ||
          ArchitectDimensionChain.dot(wall.unitVector, u).abs() <= .9999) {
        continue;
      }
      final a = along(wall.coreCenterStart), b = along(wall.coreCenterEnd);
      final start = math.min(a, b), end = math.max(a, b);
      if (end <= low + 1e-6 || start >= high - 1e-6) continue;
      candidates.add((
        wall: wall,
        start: start,
        end: end,
        face:
            ArchitectDimensionChain.dot(
              wall.coreCenterStart - dimension.startPoint,
              outward,
            ) +
            wall.coreThickness / 2,
      ));
    }
    bool visibleAt(double face, double position) => !candidates.any(
      (other) =>
          other.face > face + 1e-6 &&
          position > other.start + 1e-6 &&
          position < other.end - 1e-6,
    );
    for (final (:wall, :start, :end, :face) in candidates) {
      final probe = math.min(1e-5, (end - start) / 2);
      for (final (position, inside) in [
        (start, start + probe),
        (end, end - probe),
      ]) {
        if (!inSpan(position) || !visibleAt(face, inside)) continue;
        // Prefer a selected core face at the junction to a centerline end.
        var boundary = position;
        var distance = wall.coreThickness / 2 + 1e-6;
        for (final core in corePositions) {
          final gap = (core - position).abs();
          if (gap > distance) continue;
          boundary = core;
          distance = gap;
        }
        if (!structural.any((p) => (p - boundary).abs() <= 1e-6)) {
          structural.add(boundary);
        }
      }
    }

    rowRuns(
      1,
      ArchitectFacadeOpeningDimensions.runs(
        dimension: dimension,
        walls: storey?.walls ?? const [],
        outward: outward,
        low: low,
        high: high,
      ),
    );
    row(2, structural);
    if (dimension.showOverall) row(3, [low, high]);

    // Grid axes are infinite references; only the perpendicular family in the
    // measured span contributes to the outermost row.
    final axisPositions = <double>[];
    for (final axis in gridAxes) {
      if (axis.length < 1e-6 ||
          ArchitectDimensionChain.dot(axis.direction, u).abs() > 1e-4) {
        continue;
      }
      final position = along(axis.start);
      if (inSpan(position)) axisPositions.add(position);
    }
    row(4, axisPositions);
    return tiers;
  }

  static Offset clearTextPosition(
    Offset preferred,
    Size pixels,
    double scale,
    Offset normal,
    Path obstacles, {
    Rect? visibleBounds,
  }) {
    bool clear(Offset center) =>
        (visibleBounds == null || visibleBounds.contains(center)) &&
        Path.combine(
          PathOperation.intersect,
          obstacles,
          Path()..addRect(
            Rect.fromCenter(
              center: center,
              width: pixels.width / scale,
              height: pixels.height / scale,
            ),
          ),
        ).computeMetrics().isEmpty;
    if (clear(preferred)) return preferred;
    final bounds = obstacles.getBounds();
    final limit =
        (math.max(bounds.width, bounds.height) * scale / 12).ceil() + 40;
    for (var step = 1; step <= limit; step++) {
      for (final sign in [1.0, -1.0]) {
        final candidate = preferred + normal * (step * 12 / scale * sign);
        if (clear(candidate)) return candidate;
      }
    }
    return visibleBounds != null
        ? preferred
        : preferred + normal * (limit * 24 / scale);
  }

  /// Axis-aligned screen text stays clear of a wall at every angle and zoom.
  static Rect wallBadge(
    ArchitectWall wall,
    Size pixels,
    double scale, {
    Path? obstacles,
  }) {
    final n = wall.exteriorNormal;
    final halfWidth = pixels.width / scale / 2,
        halfHeight = pixels.height / scale / 2;
    final support = n.dx.abs() * halfWidth + n.dy.abs() * halfHeight;
    final midpoint = wall.centerPointAt(.5);
    final path = obstacles ?? (Path()..addPolygon(wall.polygonCorners, true));
    Rect candidate(double sign, int step) => Rect.fromCenter(
      center:
          midpoint +
          n * sign * (wall.thickness / 2 + support + (8 + step * 12) / scale),
      width: pixels.width / scale,
      height: pixels.height / scale,
    );
    for (var step = 0; step < 40; step++) {
      for (final sign in [1.0, -1.0]) {
        final rect = candidate(sign, step);
        final overlap = Path.combine(
          PathOperation.intersect,
          path,
          Path()..addRect(rect),
        );
        if (overlap.computeMetrics().isEmpty) return rect;
      }
    }
    // Dense drawings: go beyond the complete network bounds.
    final bounds = path.getBounds();
    return candidate(
      1,
      (math.max(bounds.width, bounds.height) * scale / 12).ceil() + 40,
    );
  }
}
