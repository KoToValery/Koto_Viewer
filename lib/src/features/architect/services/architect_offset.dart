import 'dart:ui';
import '../../bim_editing/geometry/bim_line_geometry.dart';
import '../../bim_editing/geometry/bim_offset_geometry.dart';
import '../../bim_editing/geometry/bim_polygon_geometry.dart';
import '../../bim_editing/operations/bim_axis_naming.dart';
import '../../bim_editing/operations/bim_axis_operations.dart';
import '../adapters/architect_element_adapters.dart';
import '../models/architect_contour.dart';
import '../models/architect_elements.dart';
import '../models/architect_grid_axis.dart';
import '../models/architect_project.dart';
import '../models/architect_wall.dart';
import 'architect_selection.dart';
import 'architect_wall_operation_axis.dart';

/// Native offsets in model metres. Groups are selection metadata, never a
/// replacement boundary: connected axes join; separate contours stay separate.
class ArchitectOffset {
  static Set<String> supportedIds(ArchitectStorey s) => {
    ...s.walls.map((e) => e.id),
    ...s.beams.map((e) => e.id),
    ...s.stairs.map((e) => e.id),
    ...s.slabs.map((e) => e.id),
    ...s.roofs.map((e) => e.id),
    ...s.openings.map((e) => e.id),
    ...s.zones.where((e) => !e.isAutoBoundary).map((e) => e.id),
    ...s.cadPrimitives.map((e) => e.id),
  };

  static bool supports(ArchitectStorey s, Set<String> ids) =>
      ids.isNotEmpty && supportedIds(s).containsAll(ids);

  static Set<String> supportedByLineIds(ArchitectStorey s) => {
    ...supportedIds(s),
    ...s.columns.map((e) => e.id),
    ...s.ceilings.map((e) => e.id),
    ...s.components.where((e) => !e.isLocked).map((e) => e.id),
    ...s.decorativeElements.map((e) => e.id),
    ...s.annotations.map((e) => e.id),
    ...s.elevationMarkers.map((e) => e.id),
  };

  static bool supportsByLine(ArchitectStorey s, Set<String> ids) =>
      ids.isNotEmpty && supportedByLineIds(s).containsAll(ids);

  static bool supportsGridAxes(ArchitectProject project, Set<String> ids) =>
      ids.isNotEmpty &&
      ids.every((id) => project.gridAxes.any((a) => a.id == id));

  static bool supportsProject(ArchitectProject project, Set<String> ids) =>
      supports(project.activeStorey, ids) || supportsGridAxes(project, ids);

  static bool supportsProjectByLine(
    ArchitectProject project,
    Set<String> ids,
  ) =>
      supportsByLine(project.activeStorey, ids) ||
      supportsGridAxes(project, ids);

  /// Representative anchor for positioning [ids] relative to a reference line.
  static Offset? selectionAnchor(ArchitectProject project, Set<String> ids) {
    if (ids.isEmpty) return null;
    final s = project.activeStorey;
    if (ids.length == 1) {
      final id = ids.single;
      final wall = s.walls.where((e) => e.id == id).firstOrNull;
      if (wall != null) {
        return ArchitectWallOperationAxis.core(wall).referencePointAt(0.5);
      }
      final beam = s.beams.where((e) => e.id == id).firstOrNull;
      if (beam != null) return (beam.startPoint + beam.endPoint) / 2;
      final stair = s.stairs.where((e) => e.id == id).firstOrNull;
      if (stair != null) return (stair.startPoint + stair.endPoint) / 2;
      final cadLine = s.cadPrimitives
          .where((e) => e.id == id && e.type == CadPrimitiveType.line)
          .firstOrNull;
      if (cadLine != null) return (cadLine.startPoint + cadLine.endPoint) / 2;
      final col = s.columns.where((e) => e.id == id).firstOrNull;
      if (col != null) return col.position;
      final comp = s.components.where((e) => e.id == id).firstOrNull;
      if (comp != null) return comp.position;
      final ann = s.annotations.where((e) => e.id == id).firstOrNull;
      if (ann != null) return ann.position;
      final marker = s.elevationMarkers.where((e) => e.id == id).firstOrNull;
      if (marker != null) return marker.position;
      final decor = s.decorativeElements.where((e) => e.id == id).firstOrNull;
      if (decor != null) return decor.origin;
      final axis = project.gridAxes.where((e) => e.id == id).firstOrNull;
      if (axis != null) return (axis.start + axis.end) / 2;
    }
    final rects = <Rect>[
      for (final id in ids) ?ArchitectSelection.bounds(project, id),
    ];
    if (rects.isEmpty) return null;
    return rects.reduce((a, b) => a.expandToInclude(b)).center;
  }

  /// Translation putting [ids]' anchor at perpendicular [distance] from [referenceLine]
  /// on the side containing [side].
  static Offset byLineDelta(
    ArchitectProject project,
    Set<String> ids, {
    required (Offset, Offset) referenceLine,
    required double distance,
    required Offset side,
  }) {
    final seg = referenceLine.$2 - referenceLine.$1;
    if (!supportsProjectByLine(project, ids) ||
        !distance.isFinite ||
        distance <= 0 ||
        !side.dx.isFinite ||
        !side.dy.isFinite ||
        !seg.distance.isFinite ||
        seg.distance <= 1e-6) {
      throw ArgumentError('Invalid offset-by-line parameters');
    }
    final anchor = selectionAnchor(project, ids);
    if (anchor == null) {
      throw ArgumentError('Cannot resolve offset anchor');
    }
    final t = seg / seg.distance;
    final n = Offset(-t.dy, t.dx);
    final sign = BimPolygonGeometry.cross(t, side - referenceLine.$1) >= 0
        ? 1.0
        : -1.0;
    final u = n * sign;
    final proj =
        referenceLine.$1 +
        t * BimPolygonGeometry.dot(anchor - referenceLine.$1, t);
    return proj + u * distance - anchor;
  }

  /// Closest point on the infinite [line] to [side], used as the direction arrow origin.
  static Offset lineDirectionAnchor((Offset, Offset) line, Offset side) {
    final seg = line.$2 - line.$1;
    final len = seg.distance;
    if (len <= 1e-9) return line.$1;
    final t = seg / len;
    return line.$1 + t * BimPolygonGeometry.dot(side - line.$1, t);
  }

  /// Straight reference lines near [point] across drawing elements and underlay segments.
  static List<(Offset, Offset)> nearbyReferenceLines(
    ArchitectProject project,
    Offset point, {
    required double tolerance,
    List<(Offset, Offset)> underlaySegments = const [],
  }) {
    if (!point.dx.isFinite || !point.dy.isFinite || tolerance <= 0) {
      return const [];
    }
    final s = project.activeStorey;
    final candidates = <(double, (Offset, Offset))>[];
    final seen = <((double, double), (double, double))>{};

    void addSegment(Offset a, Offset b) {
      final delta = b - a;
      if (!delta.distance.isFinite || delta.distance <= 1e-6) return;
      final hit = BimLineGeometry.closest(point, a, b);
      final dist = (point - hit).distance;
      if (dist > tolerance) return;
      final ordered = a.dx < b.dx || (a.dx == b.dx && a.dy <= b.dy)
          ? (a, b)
          : (b, a);
      final key = (
        (
          (ordered.$1.dx * 1e5).roundToDouble(),
          (ordered.$1.dy * 1e5).roundToDouble(),
        ),
        (
          (ordered.$2.dx * 1e5).roundToDouble(),
          (ordered.$2.dy * 1e5).roundToDouble(),
        ),
      );
      if (!seen.add(key)) return;
      candidates.add((dist, ordered));
    }

    void addRing(List<Offset> pts, {bool closed = true}) {
      if (pts.length < 2) return;
      final count = closed ? pts.length : pts.length - 1;
      for (var i = 0; i < count; i++) {
        addSegment(pts[i], pts[(i + 1) % pts.length]);
      }
    }

    for (final axis in project.gridAxes) {
      addSegment(axis.start, axis.end);
    }
    for (final w in s.walls) {
      if (w.isCurved) continue;
      addSegment(w.coreCenterStart, w.coreCenterEnd);
      final corners = w.polygonCorners;
      if (corners.length >= 4) {
        addSegment(corners[0], corners[1]);
        addSegment(corners[3], corners[2]);
      }
    }
    for (final b in s.beams) {
      addSegment(b.startPoint, b.endPoint);
    }
    for (final st in s.stairs) {
      addSegment(st.startPoint, st.endPoint);
    }
    for (final sl in s.slabs) {
      addRing(sl.polygon);
      for (final hole in sl.holes) {
        addRing(hole);
      }
    }
    for (final c in s.ceilings) {
      addRing(c.polygon);
      for (final hole in c.holes) {
        addRing(hole);
      }
    }
    for (final r in s.roofs) {
      addRing(r.points);
      for (final hole in r.holes) {
        addRing(hole);
      }
    }
    for (final o in s.openings) {
      addRing(o.boundary);
    }
    for (final z in s.zones) {
      addRing(z.polygon);
    }
    for (final p in s.cadPrimitives) {
      if (p.type == CadPrimitiveType.line) {
        addSegment(p.startPoint, p.endPoint);
      } else if (p.type == CadPrimitiveType.polyline) {
        addRing(p.linePoints, closed: false);
      } else if (p.isPolygon) {
        addRing(p.polygonCorners);
        for (final hole in p.holes) {
          addRing(hole);
        }
      }
    }
    for (final path in s.pathways) {
      if (!path.isCurved) {
        addRing(path.points, closed: path.closed);
      }
    }
    if (s.siteParcel case final parcel?) {
      addRing(parcel.vertices);
    }
    for (final seg in underlaySegments) {
      addSegment(seg.$1, seg.$2);
    }
    candidates.sort((a, b) => a.$1.compareTo(b.$1));
    return [for (final (_, seg) in candidates) seg];
  }

  /// Creates translated copies of [ids] by [delta] using caller-supplied [idMap].
  static ArchitectStorey applyByLineCopy(
    ArchitectStorey s,
    Set<String> ids, {
    required Offset delta,
    required Map<String, String> idMap,
    String? editingGroupId,
    Map<String, String> groupIdMap = const {},
  }) {
    if (!supportsByLine(s, ids) ||
        !delta.dx.isFinite ||
        !delta.dy.isFinite ||
        idMap.length != ids.length ||
        !ids.every(idMap.containsKey) ||
        idMap.values.toSet().length != ids.length) {
      throw ArgumentError('Invalid offset-by-line copy parameters');
    }
    String id(String source) => idMap[source]!;
    final next = s.copyWith(
      walls: [
        ...s.walls,
        for (final w in s.walls.where((e) => ids.contains(e.id)))
          const ArchitectWallEditingAdapter().translate(
            w.copyWith(
              id: id(w.id),
              doors: [
                for (final d in w.doors)
                  d.copyWith(
                    id: '${id(w.id)}_door_${d.id}',
                    uuid: '${id(w.id)}_uuid_${d.id}',
                    wallId: id(w.id),
                  ),
              ],
              windows: [
                for (final win in w.windows)
                  win.copyWith(
                    id: '${id(w.id)}_window_${win.id}',
                    uuid: '${id(w.id)}_uuid_${win.id}',
                    wallId: id(w.id),
                  ),
              ],
            ),
            delta,
          ),
      ],
      columns: [
        ...s.columns,
        for (final c in s.columns.where((e) => ids.contains(e.id)))
          const ArchitectColumnEditingAdapter().translate(
            c.copyWith(id: id(c.id)),
            delta,
          ),
      ],
      beams: [
        ...s.beams,
        for (final b in s.beams.where((e) => ids.contains(e.id)))
          const ArchitectBeamEditingAdapter().translate(
            b.copyWith(id: id(b.id)),
            delta,
          ),
      ],
      stairs: [
        ...s.stairs,
        for (final st in s.stairs.where((e) => ids.contains(e.id)))
          const ArchitectStairEditingAdapter().translate(
            st.copyWith(id: id(st.id)),
            delta,
          ),
      ],
      slabs: [
        ...s.slabs,
        for (final sl in s.slabs.where((e) => ids.contains(e.id)))
          const ArchitectSlabEditingAdapter().translate(
            sl.copyWith(id: id(sl.id)),
            delta,
          ),
      ],
      ceilings: [
        ...s.ceilings,
        for (final c in s.ceilings.where((e) => ids.contains(e.id)))
          const ArchitectCeilingEditingAdapter().translate(
            c.copyWith(id: id(c.id), isAutoBoundary: false),
            delta,
          ),
      ],
      roofs: [
        ...s.roofs,
        for (final r in s.roofs.where((e) => ids.contains(e.id)))
          const ArchitectRoofEditingAdapter().translate(
            r.copyWith(
              id: id(r.id),
              roofGroupId: r.roofGroupId == null
                  ? null
                  : 'offset_roof_${id(s.roofs.firstWhere((e) => ids.contains(e.id) && e.roofGroupId == r.roofGroupId).id)}',
            ),
            delta,
          ),
      ],
      openings: [
        ...s.openings,
        for (final o in s.openings.where((e) => ids.contains(e.id)))
          const ArchitectOpeningEditingAdapter().translate(
            o.copyWith(id: id(o.id)),
            delta,
          ),
      ],
      zones: [
        ...s.zones,
        for (final z in s.zones.where((e) => ids.contains(e.id)))
          const ArchitectZoneEditingAdapter().translate(
            z.copyWith(
              id: id(z.id),
              isAutoBoundary: false,
              clearScheduleOrigin: true,
            ),
            delta,
          ),
      ],
      cadPrimitives: [
        ...s.cadPrimitives,
        for (final p in s.cadPrimitives.where((e) => ids.contains(e.id)))
          const ArchitectCadEditingAdapter().translate(
            p.copyWith(id: id(p.id)),
            delta,
          ),
      ],
      components: [
        ...s.components,
        for (final c in s.components.where((e) => ids.contains(e.id)))
          c.copyWith(id: id(c.id), position: c.position + delta),
      ],
      decorativeElements: [
        ...s.decorativeElements,
        for (final d in s.decorativeElements.where((e) => ids.contains(e.id)))
          d.copyWith(id: id(d.id), clearHostWallId: true).translatedInPlan(delta),
      ],
      annotations: [
        ...s.annotations,
        for (final a in s.annotations.where((e) => ids.contains(e.id)))
          a.copyWith(id: id(a.id), position: a.position + delta),
      ],
      elevationMarkers: [
        ...s.elevationMarkers,
        for (final m in s.elevationMarkers.where((e) => ids.contains(e.id)))
          m.copyWith(id: id(m.id), position: m.position + delta),
      ],
    );
    if (editingGroupId != null) {
      if (!s.groups.any(
        (g) => g.id == editingGroupId && g.elementIds.containsAll(ids),
      )) {
        throw ArgumentError('Offset selection escaped the edited group');
      }
      return next.copyWith(
        groups: [
          for (final g in s.groups)
            g.id == editingGroupId
                ? ArchitectElementGroup(
                    id: g.id,
                    elementIds: {...g.elementIds, ...idMap.values},
                  )
                : g,
        ],
      );
    }
    return next.copyWith(
      groups: [
        ...s.groups,
        for (final g in s.groups.where(
          (g) => g.elementIds.every(idMap.containsKey),
        ))
          ArchitectElementGroup(
            id:
                groupIdMap[g.id] ??
                (throw ArgumentError('Missing offset group ID')),
            elementIds: g.elementIds.map((e) => idMap[e]!).toSet(),
          ),
      ],
    );
  }

  /// Offsets or copies selected [StructuralGridAxis] elements in [project].
  static ArchitectProject applyGridAxes(
    ArchitectProject project,
    Set<String> ids, {
    required double distance,
    required Offset side,
    (Offset, Offset)? referenceLine,
    Map<String, String> idMap = const {},
    bool isBulgarian = false,
  }) {
    if (!supportsGridAxes(project, ids) ||
        !distance.isFinite ||
        distance <= 0 ||
        !side.dx.isFinite ||
        !side.dy.isFinite) {
      throw ArgumentError('Invalid axis offset parameters');
    }
    final copy = idMap.isNotEmpty;
    if (copy &&
        (idMap.length != ids.length ||
            !ids.every(idMap.containsKey) ||
            idMap.values.toSet().length != ids.length)) {
      throw ArgumentError('Incomplete axis offset ID map');
    }
    final lineDelta = referenceLine == null
        ? null
        : byLineDelta(
            project,
            ids,
            referenceLine: referenceLine,
            distance: distance,
            side: side,
          );
    Offset axisDelta(StructuralGridAxis axis) {
      if (lineDelta != null) return lineDelta;
      final sign = BimAxisOperations.offsetSign(axis, side);
      return axis.computeOffsetVector(distance, sign);
    }

    final updatedAxes = <StructuralGridAxis>[
      if (!copy)
        for (final axis in project.gridAxes)
          if (ids.contains(axis.id))
            (() {
              final d = axisDelta(axis);
              return axis.copyWith(start: axis.start + d, end: axis.end + d);
            })()
          else
            axis
      else ...[
        ...project.gridAxes,
        for (final axis in project.gridAxes.where((a) => ids.contains(a.id)))
          (() {
            final d = axisDelta(axis);
            return axis.copyWith(
              id: idMap[axis.id]!,
              name: BimAxisNaming.getNextAxisName(axis.name, isBulgarian),
              start: axis.start + d,
              end: axis.end + d,
            );
          })(),
      ],
    ];
    return project.copyWithGridAxes(
      resequenceGridAxes(updatedAxes, isBulgarian: isBulgarian),
    );
  }

  /// Nearest selected boundary is the visual origin of the direction arrow.
  static Offset directionAnchor(
    ArchitectStorey s,
    Set<String> ids,
    Offset side, {
    List<StructuralGridAxis> gridAxes = const [],
  }) {
    var best = double.infinity;
    var anchor = side;
    void consider(Offset point) {
      final distance = (point - side).distanceSquared;
      if (distance < best) {
        best = distance;
        anchor = point;
      }
    }

    void ring(List<Offset> points, {bool closed = true}) {
      for (var i = 0; i < points.length - (closed ? 0 : 1); i++) {
        final a = points[i], d = points[(i + 1) % points.length] - a;
        if (d.distanceSquared < 1e-12) continue;
        final t = (BimPolygonGeometry.dot(side - a, d) / d.distanceSquared)
            .clamp(0.0, 1.0);
        consider(a + d * t);
      }
    }

    for (final e in _axes(s, ids)) {
      consider(e.referencePointAt(e.projectPoint(side).$1.clamp(0.0, 1.0)));
    }
    for (final a in gridAxes.where((a) => ids.contains(a.id))) {
      ring([a.start, a.end], closed: false);
    }
    for (final e in s.slabs.where((e) => ids.contains(e.id))) {
      ring(e.polygon);
    }
    for (final e in s.roofs.where((e) => ids.contains(e.id))) {
      ring(e.points);
    }
    for (final e in s.openings.where((e) => ids.contains(e.id))) {
      ring(e.boundary);
    }
    for (final e in s.zones.where((e) => ids.contains(e.id))) {
      ring(e.polygon);
    }
    for (final e in s.cadPrimitives.where((e) => ids.contains(e.id))) {
      if (e.isPolygon) ring(e.polygonCorners);
      if (e.type == CadPrimitiveType.polyline) {
        ring(e.linePoints, closed: false);
      }
      if (e.type == CadPrimitiveType.circle) {
        final d = side - e.startPoint;
        if (d.distance > 1e-12) {
          consider(
            e.startPoint +
                d / d.distance * (e.endPoint - e.startPoint).distance,
          );
        }
      }
    }
    return anchor;
  }

  static List<ArchitectWall> _axes(
    ArchitectStorey s,
    Set<String> ids, {
    bool joinWalls = false,
  }) => [
    ...joinWalls
        ? ArchitectWallOperationAxis.joinedCores(
            s.walls.where((e) => ids.contains(e.id)).toList(),
          )
        : s.walls
              .where((e) => ids.contains(e.id))
              .map(ArchitectWallOperationAxis.core),
    for (final e in s.beams.where((e) => ids.contains(e.id)))
      ArchitectWall(id: e.id, startPoint: e.startPoint, endPoint: e.endPoint),
    for (final e in s.stairs.where((e) => ids.contains(e.id)))
      ArchitectWall(id: e.id, startPoint: e.startPoint, endPoint: e.endPoint),
    for (final e in s.cadPrimitives.where(
      (e) => ids.contains(e.id) && e.type == CadPrimitiveType.line,
    ))
      ArchitectWall(id: e.id, startPoint: e.startPoint, endPoint: e.endPoint),
  ];

  /// New IDs are supplied by the command, keeping repeated previews stable.
  /// Openings follow the transverse offset without sliding along their host.
  static ArchitectStorey apply(
    ArchitectStorey s,
    Set<String> ids, {
    required double distance,
    required Offset side,
    Map<String, String> idMap = const {},
    String? editingGroupId,
    Map<String, String> groupIdMap = const {},
  }) {
    if (!supports(s, ids) ||
        !distance.isFinite ||
        distance <= 0 ||
        !side.dx.isFinite ||
        !side.dy.isFinite) {
      throw ArgumentError('Invalid offset selection or distance');
    }
    final copy = idMap.isNotEmpty;
    if (copy &&
        (idMap.length != ids.length ||
            !ids.every(idMap.containsKey) ||
            idMap.values.toSet().length != ids.length)) {
      throw ArgumentError('Incomplete offset ID map');
    }
    String id(String source) => idMap[source] ?? source;
    final axes = _axes(s, ids, joinWalls: true);
    final shifted = <String, ArchitectWall>{};
    final shifts = <String, double>{};
    // Different native kinds do not acquire artificial axis junctions.
    final kinds = <String, String>{
      for (final e in s.walls) e.id: 'wall',
      for (final e in s.beams) e.id: 'beam',
      for (final e in s.cadPrimitives) e.id: 'line',
      for (final e in s.stairs) e.id: e.id,
    };
    for (final kind in axes.map((e) => kinds[e.id]).toSet()) {
      final remaining = axes.where((e) => kinds[e.id] == kind).toList();
      for (final path in _chains(remaining)) {
        final closed =
            path.first.connectStart &&
            path.last.connectEnd &&
            (path.last.endPoint - path.first.startPoint).distance < 1e-7;
        final samples = _samples(path);
        _validatePath(path, closed);
        if (closed && BimPolygonGeometry.signedArea(samples).abs() < 1e-6) {
          throw ArgumentError('Invalid closed offset chain');
        }
        double left;
        if (closed) {
          left =
              distance *
              BimPolygonGeometry.signedArea(samples).sign *
              (BimPolygonGeometry.contains(samples, side) ? 1 : -1);
        } else {
          var best = double.infinity;
          left = distance;
          for (final e in path) {
            final r = e.projectPoint(side).$1.clamp(0.0, 1.0);
            final p = e.referencePointAt(r);
            final delta = side - p;
            if (delta.distance < best) {
              best = delta.distance;
              final t = e.tangentAt(r);
              left =
                  distance * (BimPolygonGeometry.cross(t, delta) >= 0 ? 1 : -1);
            }
          }
        }
        final parallels = [for (final e in path) _parallel(e, left)];
        final starts = parallels.map((e) => e.startPoint).toList();
        final ends = parallels.map((e) => e.endPoint).toList();
        for (var i = 0; i < (closed ? path.length : path.length - 1); i++) {
          final j = (i + 1) % path.length;
          final a = parallels[i], b = parallels[j];
          Offset? corner;
          if ((a.endPoint - b.startPoint).distance < 1e-7) {
            corner = (a.endPoint + b.startPoint) / 2;
          } else {
            final hits = a.intersections(b, finite: false)
              ..sort(
                (p, q) => (p - path[i].endPoint).distance.compareTo(
                  (q - path[i].endPoint).distance,
                ),
              );
            corner = hits.firstOrNull;
          }
          if (corner == null ||
              (corner - path[i].endPoint).distance > distance * 50) {
            throw ArgumentError('Offset junction is ambiguous');
          }
          ends[i] = starts[j] = corner;
        }
        final result = <ArchitectWall>[];
        for (var i = 0; i < path.length; i++) {
          final e = parallels[i].withExtendedEnds(
            start: starts[i],
            end: ends[i],
          );
          if (!e.length.isFinite ||
              e.length < .001 ||
              (!e.isCurved &&
                  BimPolygonGeometry.dot(
                        e.endPoint - e.startPoint,
                        path[i].endPoint - path[i].startPoint,
                      ) <=
                      0)) {
            throw ArgumentError('Offset segment collapsed');
          }
          result.add(e);
          final original = axes.firstWhere((p) => p.id == e.id);
          final reversed =
              (original.startPoint - path[i].startPoint).distance > 1e-7;
          shifted[e.id] = reversed
              ? e.copyWith(
                  startPoint: e.endPoint,
                  endPoint: e.startPoint,
                  arcBulge: -e.arcBulge,
                )
              : e;
          shifts[e.id] = reversed ? -left : left;
        }
        final points = _samples(result);
        _validatePath(result, closed);
        if (closed) {
          if (BimPolygonGeometry.signedArea(points).abs() < 1e-6 ||
              BimPolygonGeometry.signedArea(points) *
                      BimPolygonGeometry.signedArea(samples) <=
                  0) {
            throw ArgumentError('Offset chain intersects');
          }
        }
      }
    }

    List<Offset> contour(
      List<Offset> outer, [
      List<List<Offset>> holes = const [],
    ]) {
      final amount = BimPolygonGeometry.contains(outer, side)
          ? -distance
          : distance;
      final points = BimOffsetGeometry.ring(outer, amount);
      if (!ArchitectContour.valid(points, holes)) {
        throw ArgumentError('Offset crosses a host opening');
      }
      return points;
    }

    double openingRatio(ArchitectWall old, ArchitectWall next, double ratio) {
      final d = shifts[old.id]!;
      final core = ArchitectWallOperationAxis.core(old);
      final p =
          core.arc?.pointAt(ratio, leftOffset: d) ??
          core.referencePointAt(ratio) + core.normalVector * d;
      return next.projectPoint(p).$1;
    }

    final walls = [
      for (final e in s.walls)
        if (!ids.contains(e.id) || copy) e,
      for (final e in s.walls.where((e) => ids.contains(e.id)))
        (() {
          final axis = shifted[e.id]!;
          final geometry = ArchitectWallOperationAxis.restore(
            e.copyWith(doors: const [], windows: const []),
            axis,
          );
          final next = geometry.copyWith(
            id: id(e.id),
            doors: [
              for (final d in e.doors)
                d.copyWith(
                  id: copy ? '${id(e.id)}_door_${d.id}' : d.id,
                  uuid: copy ? '${id(e.id)}_uuid_${d.id}' : d.uuid,
                  wallId: id(e.id),
                  offsetRatio: openingRatio(e, axis, d.offsetRatio),
                ),
            ],
            windows: [
              for (final w in e.windows)
                w.copyWith(
                  id: copy ? '${id(e.id)}_window_${w.id}' : w.id,
                  uuid: copy ? '${id(e.id)}_uuid_${w.id}' : w.uuid,
                  wallId: id(e.id),
                  offsetRatio: openingRatio(e, axis, w.offsetRatio),
                ),
            ],
          );
          for (final opening in [
            ...next.doors.map((d) => (d.offsetRatio, d.width)),
            ...next.windows.map((w) => (w.offsetRatio, w.width)),
          ]) {
            if (opening.$1 * next.length < opening.$2 / 2 - 1e-8 ||
                (1 - opening.$1) * next.length < opening.$2 / 2 - 1e-8) {
              throw ArgumentError('Opening no longer fits offset wall');
            }
          }
          next.validateGeometry();
          return next;
        })(),
    ];
    final next = s.copyWith(
      walls: walls,
      beams: [
        for (final e in s.beams)
          if (!ids.contains(e.id) || copy) e,
        for (final e in s.beams.where((e) => ids.contains(e.id)))
          e.copyWith(
            id: id(e.id),
            startPoint: shifted[e.id]!.startPoint,
            endPoint: shifted[e.id]!.endPoint,
          ),
      ],
      stairs: [
        for (final e in s.stairs)
          if (!ids.contains(e.id) || copy) e,
        for (final e in s.stairs.where((e) => ids.contains(e.id)))
          e.copyWith(
            id: id(e.id),
            startPoint: shifted[e.id]!.startPoint,
            endPoint: shifted[e.id]!.endPoint,
          ),
      ],
      slabs: [
        for (final e in s.slabs)
          if (!ids.contains(e.id) || copy) e,
        for (final e in s.slabs.where((e) => ids.contains(e.id)))
          e.copyWith(id: id(e.id), polygon: contour(e.polygon, e.holes)),
      ],
      roofs: [
        for (final e in s.roofs)
          if (!ids.contains(e.id) || copy) e,
        for (final e in s.roofs.where((e) => ids.contains(e.id)))
          (() {
            final copiedRoofGroup = !copy || e.roofGroupId == null
                ? e.roofGroupId
                : 'offset_roof_${id(s.roofs.firstWhere((r) => ids.contains(r.id) && r.roofGroupId == e.roofGroupId).id)}';
            final r = e.copyWith(
              id: id(e.id),
              points: contour(e.points, e.holes),
              placementResolved: true,
              roofGroupId: copiedRoofGroup,
            );
            // Extend the existing sloped plane, preserving elevation at every
            // original world point instead of moving the whole roof vertically.
            return r.copyWith(
              baseElevationOffset:
                  r.baseElevationOffset +
                  e.undersideElevationAt(e.points.first) -
                  r.undersideElevationAt(e.points.first),
            );
          })(),
      ],
      openings: [
        for (final e in s.openings)
          if (!ids.contains(e.id) || copy) e,
        for (final e in s.openings.where((e) => ids.contains(e.id)))
          e.copyWith(id: id(e.id), boundary: contour(e.boundary)),
      ],
      zones: [
        for (final e in s.zones)
          if (!ids.contains(e.id) || copy) e,
        for (final e in s.zones.where((e) => ids.contains(e.id)))
          e.copyWith(
            id: id(e.id),
            polygon: contour(e.polygon),
            clearScheduleOrigin: copy,
            isAutoBoundary: false,
          ),
      ],
      cadPrimitives: [
        for (final e in s.cadPrimitives)
          if (!ids.contains(e.id) || copy) e,
        for (final e in s.cadPrimitives.where((e) => ids.contains(e.id)))
          (() {
            if (e.type == CadPrimitiveType.polyline) {
              // Reuse the same open-chain miter geometry as connected lines.
              final points = e.linePoints;
              final segments = [
                for (var i = 1; i < points.length; i++)
                  ArchitectCadPrimitive(
                    id: '$i',
                    type: CadPrimitiveType.line,
                    startPoint: points[i - 1],
                    endPoint: points[i],
                  ),
              ];
              final shifted = apply(
                ArchitectStorey(
                  id: s.id,
                  name: s.name,
                  cadPrimitives: segments,
                ),
                segments.map((p) => p.id).toSet(),
                distance: distance,
                side: side,
              ).cadPrimitives;
              final result = [
                shifted.first.startPoint,
                for (final p in shifted) p.endPoint,
              ];
              ArchitectCadPrimitive.validatePolyline(result);
              return e.copyWith(
                id: id(e.id),
                polygon: result,
                startPoint: result.first,
                endPoint: result.last,
              );
            }
            if (e.type == CadPrimitiveType.line) {
              return e.copyWith(
                id: id(e.id),
                startPoint: shifted[e.id]!.startPoint,
                endPoint: shifted[e.id]!.endPoint,
              );
            }
            if (e.type == CadPrimitiveType.circle) {
              final v = e.endPoint - e.startPoint;
              final radius =
                  v.distance +
                  ((side - e.startPoint).distance < v.distance
                      ? -distance
                      : distance);
              if (!v.distance.isFinite ||
                  !radius.isFinite ||
                  v.distance < .001 ||
                  radius < .001) {
                throw ArgumentError('Offset circle collapsed');
              }
              return e.copyWith(
                id: id(e.id),
                endPoint: e.startPoint + v / v.distance * radius,
              );
            }
            final p = contour(e.polygonCorners, e.holes);
            final bounds = p.fold(
              Rect.fromPoints(p.first, p.first),
              (r, v) => r.expandToInclude(Rect.fromPoints(v, v)),
            );
            return e.copyWith(
              id: id(e.id),
              polygon: p,
              startPoint: bounds.topLeft,
              endPoint: bounds.bottomRight,
            );
          })(),
      ],
    );
    if (!copy) return next;
    if (editingGroupId != null) {
      if (!s.groups.any(
        (g) => g.id == editingGroupId && g.elementIds.containsAll(ids),
      )) {
        throw ArgumentError('Offset selection escaped the edited group');
      }
      return next.copyWith(
        groups: [
          for (final g in s.groups)
            g.id == editingGroupId
                ? ArchitectElementGroup(
                    id: g.id,
                    elementIds: {...g.elementIds, ...idMap.values},
                  )
                : g,
        ],
      );
    }
    return next.copyWith(
      groups: [
        ...s.groups,
        for (final g in s.groups.where(
          (g) => g.elementIds.every(idMap.containsKey),
        ))
          ArchitectElementGroup(
            id:
                groupIdMap[g.id] ??
                (throw ArgumentError('Missing offset group ID')),
            elementIds: g.elementIds.map((e) => idMap[e]!).toSet(),
          ),
      ],
    );
  }

  static ArchitectWall _parallel(ArchitectWall e, double left) {
    if (e.isCurved) {
      if (e.arc!.radius - e.arcBulge.sign * left <= .001) {
        throw ArgumentError('Offset arc collapsed');
      }
      return e.copyWith(
        startPoint: e.arc!.pointAt(0, leftOffset: left),
        endPoint: e.arc!.pointAt(1, leftOffset: left),
        doors: [],
        windows: [],
      );
    }
    final shift = e.normalVector * left;
    return e.copyWith(
      startPoint: e.startPoint + shift,
      endPoint: e.endPoint + shift,
      doors: [],
      windows: [],
    );
  }

  static List<Offset> _samples(List<ArchitectWall> path) => [
    for (final e in path)
      for (var i = 0; i < (e.isCurved ? 64 : 1); i++)
        e.referencePointAt(i / (e.isCurved ? 64 : 1)),
    if ((path.first.startPoint - path.last.endPoint).distance > 1e-7)
      path.last.endPoint,
  ];

  /// Check exact curves rather than comparing every tessellated sample pair.
  /// Full circle bounds conservatively reject distant pairs before intersection.
  static void _validatePath(List<ArchitectWall> path, bool closed) {
    const tolerance = 1e-7;
    final bounds = [
      for (final e in path)
        (e.isCurved
                ? Rect.fromCircle(center: e.arc!.center, radius: e.arc!.radius)
                : Rect.fromPoints(e.startPoint, e.endPoint))
            .inflate(tolerance),
    ];
    for (var i = 0; i < path.length; i++) {
      for (var j = i + 1; j < path.length; j++) {
        if (!bounds[i].overlaps(bounds[j])) continue;
        final a = path[i], b = path[j];
        final allowed = [
          if (j == i + 1) a.endPoint,
          if (closed && i == 0 && j == path.length - 1) a.startPoint,
        ];
        final hits = [...a.intersections(b)];
        if (!a.isCurved &&
            !b.isCurved &&
            BimPolygonGeometry.cross(a.unitVector, b.unitVector).abs() < 1e-9 &&
            BimPolygonGeometry.cross(
                  a.unitVector,
                  b.startPoint - a.startPoint,
                ).abs() <
                tolerance) {
          final x = BimPolygonGeometry.dot(
            b.startPoint - a.startPoint,
            a.unitVector,
          );
          final y = BimPolygonGeometry.dot(
            b.endPoint - a.startPoint,
            a.unitVector,
          );
          final low = (x < y ? x : y).clamp(0.0, a.length);
          final high = (x > y ? x : y).clamp(0.0, a.length);
          if (high - low > tolerance) {
            throw ArgumentError('Overlapping offset axes');
          }
          for (final p in [a.startPoint, a.endPoint]) {
            if ((p - b.startPoint).distance < tolerance ||
                (p - b.endPoint).distance < tolerance) {
              hits.add(p);
            }
          }
        }
        if (a.isCurved &&
            b.isCurved &&
            (a.arc!.center - b.arc!.center).distance < tolerance &&
            (a.arc!.radius - b.arc!.radius).abs() < tolerance) {
          bool inside(ArchitectWall owner, Offset p) {
            final r = owner.arc!.parameter(p);
            return r > 1e-8 && r < 1 - 1e-8;
          }

          for (final r in [0.0, .5, 1.0]) {
            if (inside(a, b.referencePointAt(r)) ||
                inside(b, a.referencePointAt(r))) {
              throw ArgumentError('Overlapping offset arcs');
            }
          }
          hits.addAll([
            for (final p in [a.startPoint, a.endPoint])
              if ((p - b.startPoint).distance < tolerance ||
                  (p - b.endPoint).distance < tolerance)
                p,
          ]);
        }
        if (hits.any(
          (p) => !allowed.any((q) => (p - q).distance < tolerance),
        )) {
          throw ArgumentError('Offset chain intersects');
        }
      }
    }
  }

  /// Walk an unbranched chain, independent of stored segment direction/order.
  static List<List<ArchitectWall>> _chains(List<ArchitectWall> axes) {
    bool near(Offset a, Offset b) => (a - b).distance < 1e-7;
    bool connects(ArchitectWall e, Offset p) =>
        (near(p, e.startPoint) && e.connectStart) ||
        (near(p, e.endPoint) && e.connectEnd);
    int degree(Offset p) =>
        axes.fold(0, (n, e) => n + (connects(e, p) ? 1 : 0));
    if (axes.any(
      (e) =>
          e.length < .001 || degree(e.startPoint) > 2 || degree(e.endPoint) > 2,
    )) {
      throw ArgumentError('Offset requires unbranched chains');
    }
    final remaining = [...axes];
    final result = <List<ArchitectWall>>[];
    while (remaining.isNotEmpty) {
      final endpoint =
          remaining
              .expand((e) => [e.startPoint, e.endPoint])
              .where((p) => degree(p) == 1)
              .firstOrNull ??
          remaining.first.startPoint;
      var point = endpoint;
      final chain = <ArchitectWall>[];
      while (true) {
        if (chain.isNotEmpty && !chain.last.connectEnd) break;
        final e = remaining
            .where(
              (e) => chain.isEmpty
                  ? near(e.startPoint, point) || near(e.endPoint, point)
                  : connects(e, point),
            )
            .firstOrNull;
        if (e == null) break;
        remaining.remove(e);
        final oriented = near(e.startPoint, point)
            ? e
            : e.copyWith(
                startPoint: e.endPoint,
                endPoint: e.startPoint,
                arcBulge: -e.arcBulge,
                connectStart: e.connectEnd,
                connectEnd: e.connectStart,
                doors: [],
                windows: [],
              );
        // Geometry proxies must not use a wall reference-line center offset.
        chain.add(
          ArchitectWall(
            id: e.id,
            startPoint: oriented.startPoint,
            endPoint: oriented.endPoint,
            arcBulge: oriented.arcBulge,
            thickness: .001,
            connectStart: oriented.connectStart,
            connectEnd: oriented.connectEnd,
          ),
        );
        point = oriented.endPoint;
      }
      result.add(chain);
    }
    return result;
  }
}
