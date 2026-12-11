import 'architect_ellipse_geometry.dart';
import 'architect_spline_geometry.dart';
import '../rendering/architect_annotation_layout.dart';
import '../rendering/architect_elements_painter_helper.dart';
import '../rendering/architect_roof_painter_helper.dart';
import '../widgets/architect_elevation_labels.dart';
import '../models/architect_contour.dart';
import 'architect_roof_drainage_geometry.dart';
import 'architect_roof_junctions.dart';
import 'dart:convert';
import '../models/architect_line_style.dart';
import '../models/architect_hatch_pattern.dart';
import '../models/architect_drawing_color.dart';
import 'dart:ui';
import 'architect_wall_arc_editing.dart';
import 'architect_wall_operation_axis.dart';
import '../models/architect_column.dart';
import '../models/architect_project.dart';
import 'architect_decorative_geometry.dart';
import '../models/architect_elements.dart';
import '../models/architect_wall.dart';
import '../models/architect_door.dart';
import '../models/architect_wall_type.dart';
import '../models/architect_zone.dart';
import '../rendering/architect_scene_geometry.dart';
import 'architect_command_controller.dart';
import '../../bim_editing/geometry/bim_line_geometry.dart';
import 'architect_stair_rules.dart';
import 'architect_panel_supports.dart';
import 'fenestration_library_service.dart';
import '../rendering/architect_special_wall_geometry.dart';
import '../rendering/architect_railing_selection.dart';
import '../../../core/l10n/l10n_extensions.dart';

/// A shared property schema for all persisted architectural element kinds.
class ArchitectSelection {
  static const numericKeys = {
    'size',
    'slopePercent',
    'angle',
    'height',
    'endHeight',
    'tiltAngle',
    'slopeDegrees',
    'thickness',
    'width',
    'depth',
    'rotationDeg',
    'stepCount',
    'sillHeight',
    'fontSize',
    'elevation',
    'offsetDistance',
    'strokeWidth',
    'hatchScale',
    'hatchAngle',
    'baseOffset',
    'clearHeight',
    'targetArea',
    'spanLength',
    'normalOffset',
    'frameWidth',
    'capSize',
    'customWidth',
    'arcBulge',
    'radiusX',
    'radiusY',
    'arrowLength',
  };
  static Iterable<Map<String, dynamic>> records(
    Map<String, dynamic> json,
    String storeyId,
  ) sync* {
    final storey = (json['storeys'] as List)
        .cast<Map<String, dynamic>>()
        .firstWhere((s) => s['id'] == storeyId);
    for (final entry in storey.entries) {
      if (entry.key == 'groups' || entry.value is! List) continue;
      final list = entry.value as List;
      for (final e in list.cast<Map<String, dynamic>>()) {
        yield e;
        for (final key in ['doors', 'windows', 'slopeArrows']) {
          for (final opening in (e[key] as List? ?? [])) {
            yield opening as Map<String, dynamic>;
          }
        }
      }
    }
    for (final axis in json['gridAxes'] as List? ?? []) {
      yield axis as Map<String, dynamic>;
    }
    for (final s in json['sections'] as List? ?? []) {
      yield s as Map<String, dynamic>;
    }
    for (final el in json['elevations'] as List? ?? []) {
      yield el as Map<String, dynamic>;
    }
    for (final key in ['existingTerrain', 'proposedTerrain']) {
      final t = json[key];
      if (t is Map) {
        for (final subKey in ['boundaries', 'contours', 'spots']) {
          for (final item in (t[subKey] as List? ?? const [])) {
            if (item is Map) yield Map<String, dynamic>.from(item);
          }
        }
      }
    }
  }

  static Map<String, dynamic>? findRecord(
    ArchitectProject project,
    String id,
  ) => records(
    project.toJson(),
    project.activeStoreyId,
  ).where((e) => e['id'] == id).firstOrNull;
  static Map<String, dynamic> record(ArchitectProject project, String id) =>
      records(
        project.toJson(),
        project.activeStoreyId,
      ).firstWhere((e) => e['id'] == id);
  static Map<String, double> fields(ArchitectProject project, String id) {
    final e = findRecord(project, id);
    if (e == null) return const {};
    final fields = <String, double>{
      for (final key in numericKeys)
        if (e[key] is num) key: (e[key] as num).toDouble(),
    };
    // Hatch pen widths are paper-space drawing rules, not model dimensions.
    if (project.activeStorey.cadPrimitives.any(
      (p) => p.id == id && p.type == CadPrimitiveType.hatch,
    )) {
      fields.remove('strokeWidth');
    }
    if (project.activeStorey.columns.any((c) => c.id == id)) {
      fields['height'] =
          (e['height'] as num?)?.toDouble() ?? project.activeStorey.height;
    }
    if (project.activeStorey.zones.any((z) => z.id == id)) {
      fields['clearHeight'] = (e['clearHeight'] as num?)?.toDouble() ?? 2.60;
      fields['targetArea'] = (e['targetArea'] as num?)?.toDouble() ?? 0;
    }
    final isWall = project.activeStorey.walls.any((w) => w.id == id);
    if (isWall ||
        project.activeStorey.columns.any((c) => c.id == id) ||
        project.activeStorey.beams.any((b) => b.id == id)) {
      fields['baseOffset'] = (e['baseOffset'] as num?)?.toDouble() ?? 0.0;
    }
    if (project.activeStorey.beams.any((b) => b.id == id)) {
      fields['slopeDegrees'] = (e['slopeDegrees'] as num?)?.toDouble() ?? 0.0;
    }
    if (isWall) {
      final wall = ArchitectWall.fromJson(e);
      if (wall.isCurved) fields['arcRadius'] = wall.arc!.radius;
      fields['coreThickness'] = wall.coreThickness;
      fields['insulationThicknessOverride'] = wall.insulationThickness;
      fields['endHeight'] = wall.endHeight ?? wall.height;
      fields['tiltAngle'] = wall.tiltAngle ?? 0.0;
    }
    return fields;
  }

  static Rect? bounds(ArchitectProject project, String id) {
    final s = project.activeStorey;
    for (final a in s.annotations) {
      if (a.id == id)
        return ArchitectAnnotationLayout.outline(
          a,
          project: project,
        ).getBounds();
    }
    for (final r in s.roofs) {
      for (final arrow in r.slopeArrows) {
        if (arrow.id == id) {
          return ArchitectRoofPainterHelper.slopeArrowBounds(r, arrow);
        }
      }
    }
    for (final p in s.pathways) {
      for (final arrow in p.slopeArrows) {
        if (arrow.id == id) {
          return ArchitectRoofPainterHelper.pathwaySlopeArrowBounds(
            p,
            arrow,
            project: project,
          );
        }
      }
    }
    for (final axis in project.gridAxes) {
      if (axis.id == id) {
        return Rect.fromPoints(axis.start, axis.end).inflate(.02);
      }
    }
    for (final component in s.components) {
      if (component.id == id) return component.worldBoundingRect;
    }
    for (final decor in s.decorativeElements) {
      if (decor.id == id) {
        return ArchitectDecorativeGeometry.planFootprintPath(
          decor,
        ).getBounds().inflate(.01);
      }
    }
    for (final stair in s.stairs) {
      if (stair.id == id) return stair.plan.bounds;
    }
    for (final w in s.walls) {
      if (w.id == id) {
        if (w.railing != null) {
          return ArchitectRailingSelection.envelope(w, s.walls).getBounds();
        }
        return ArchitectSceneGeometry.boundsOf(
          ArchitectSpecialWallGeometry.physicalPlanCorners(w, s.walls),
        );
      }
      for (final o in [
        ...w.doors.map((d) => (d.id, d.offsetRatio, d.width)),
        ...w.windows.map((e) => (e.id, e.offsetRatio, e.width)),
      ]) {
        if (o.$1 == id) {
          final center = w.centerPointAt(o.$2);
          return ArchitectSceneGeometry.boundsOf([
            center -
                w.tangentAt(o.$2) * o.$3 / 2 -
                w.normalAt(o.$2) * w.thickness / 2,
            center +
                w.tangentAt(o.$2) * o.$3 / 2 +
                w.normalAt(o.$2) * w.thickness / 2,
          ]);
        }
      }
    }
    for (final d in s.dimensions) {
      if (d.id == id) {
        if (d.isCurved && d.arc != null) {
          return ArchitectSceneGeometry.boundsOf([
            for (var i = 0; i <= 16; i++) d.arcPointAt(i / 16),
          ]).inflate(.02);
        }
        return Rect.fromPoints(d.lineStart, d.lineEnd).inflate(.02);
      }
    }
    for (final m in s.elevationMarkers) {
      if (m.id == id) {
        return ArchitectElementsPainterHelper.elevationMarkerBounds(
          m,
          storey: s,
          project: project,
        );
      }
    }
    for (final sec in project.sections) {
      if (sec.id == id) return Rect.fromPoints(sec.start, sec.end).inflate(.02);
    }
    for (final el in project.elevations) {
      if (el.id == id) return Rect.fromPoints(el.start, el.end).inflate(.02);
    }
    final e = findRecord(project, id);
    if (e == null) return null;
    Offset point(dynamic json) =>
        Offset((json['x'] as num).toDouble(), (json['y'] as num).toDouble());
    if (e['polygon'] is List || e['boundary'] is List || e['points'] is List) {
      return ArchitectSceneGeometry.boundsOf(
        (e['polygon'] ?? e['boundary'] ?? e['points'] as List)
            .cast<dynamic>()
            .map<Offset>(point),
      );
    }
    if (e['position'] != null) {
      final p = point(e['position']);
      final width = (e['width'] as num? ?? e['fontSize'] as num? ?? .2)
          .toDouble();
      final depth = (e['depth'] as num? ?? width).toDouble();
      return Rect.fromCenter(center: p, width: width, height: depth);
    }
    if (e['startPoint'] != null || e['start'] != null) {
      final a = point(e['startPoint'] ?? e['start']),
          b = point(e['endPoint'] ?? e['end']);
      if (e['type'] == 'ellipse') {
        return ArchitectEllipseGeometry.fromPrimitive(
          ArchitectCadPrimitive.fromJson(e),
        ).bounds;
      }
      if (e['type'] == 'circle') {
        return Rect.fromCircle(center: a, radius: (a - b).distance);
      }
      return Rect.fromPoints(
        a,
        b,
      ).inflate((e['width'] as num? ?? 0).toDouble() / 2);
    }
    return null;
  }

  static Path openingOutline(ArchitectWall wall, double ratio, double width) {
    final p = wall.centerPointAt(ratio);
    final u = wall.tangentAt(ratio) * width / 2;
    final n = wall.normalAt(ratio) * wall.thickness / 2;
    return Path()
      ..addPolygon([p - u - n, p + u - n, p + u + n, p - u + n], true);
  }

  static Path columnOutline(ArchitectColumn column) => column.outlinePath();

  static Path outline(
    ArchitectProject project,
    String id, {
    double renderScale = 1,
  }) {
    final s = project.activeStorey;
    for (final a in s.annotations) {
      if (a.id == id) {
        return ArchitectAnnotationLayout.outline(
          a,
          project: project,
          renderScale: renderScale,
        );
      }
    }

    final path = Path();
    for (final component in s.components) {
      if (component.id == id) {
        return path..addPolygon(component.worldPolygonCorners, true);
      }
    }
    for (final decor in s.decorativeElements) {
      if (decor.id == id) {
        return ArchitectDecorativeGeometry.planFootprintPath(decor);
      }
    }
    for (final d in s.dimensions) {
      if (d.id == id) {
        if (d.isCurved && d.arc != null) {
          final arc = d.arc!;
          return path..addArc(
            Rect.fromCircle(center: arc.center, radius: d.arcRadius),
            arc.startAngle,
            arc.sweep,
          );
        }
        return path
          ..moveTo(d.lineStart.dx, d.lineStart.dy)
          ..lineTo(d.lineEnd.dx, d.lineEnd.dy);
      }
    }
    for (final w in s.walls) {
      if (w.id == id) {
        if (w.railing != null)
          return ArchitectRailingSelection.envelope(w, s.walls);
        return path..addPolygon(
          ArchitectSpecialWallGeometry.physicalPlanCorners(w, s.walls),
          true,
        );
      }
      for (final o in [
        ...w.doors.map((d) => (d.id, d.offsetRatio, d.width)),
        ...w.windows.map((e) => (e.id, e.offsetRatio, e.width)),
      ]) {
        if (o.$1 != id) continue;
        return openingOutline(w, o.$2, o.$3);
      }
    }
    for (final c in s.columns) {
      if (c.id != id) continue;
      return columnOutline(c);
    }
    for (final b in s.beams) {
      if (b.id == id) return path..addPolygon(b.polygonCorners, true);
    }
    for (final drain in s.floorDrains) {
      if (drain.id == id) {
        return ArchitectContour.path(drain.polygon, drain.holes);
      }
    }
    for (final slab in s.slabs) {
      if (slab.id == id) return ArchitectContour.path(slab.polygon, slab.holes);
    }
    for (final roof in s.roofs) {
      for (final arrow in roof.slopeArrows) {
        if (arrow.id == id) {
          return ArchitectRoofPainterHelper.slopeArrowOutline(
            roof,
            arrow,
            scale: renderScale,
          );
        }
      }
      if (roof.id == id) {
        return Path.combine(
          PathOperation.union,
          ArchitectRoofJunctions.of(s, project: project).footprint(roof),
          ArchitectRoofDrainageGeometry.build(
            project,
            s,
            roof,
          ).planPath(roof.drainage.gutterWidth),
        );
      }
    }
    for (final zone in s.zones) {
      if (zone.id == id) return path..addPolygon(zone.polygon, true);
    }
    for (final opening in s.openings) {
      if (opening.id == id) return path..addPolygon(opening.boundary, true);
    }
    for (final stair in s.stairs) {
      if (stair.id == id) return stair.plan.path;
    }
    for (final pathway in s.pathways) {
      for (final arrow in pathway.slopeArrows) {
        if (arrow.id == id) {
          return ArchitectRoofPainterHelper.pathwaySlopeArrowOutline(
            pathway,
            arrow,
            project: project,
            scale: renderScale,
          );
        }
      }
      if (pathway.id == id && pathway.pavingPolygon.length >= 3) {
        return path..addPolygon(pathway.pavingPolygon, true);
      }
    }
    for (final street in s.streets) {
      if (street.id == id && street.roadwayPolygon.length >= 3) {
        return path..addPolygon(street.roadwayPolygon, true);
      }
    }
    for (final veg in s.vegetation) {
      if (veg.id == id) {
        if (veg.species == ArchitectPlantSpecies.trimmedHedge &&
            veg.points.length >= 2) {
          final halfW = veg.hedgeWidth * 0.5;
          final left = ArchitectPathway.offsetChain(veg.points, halfW);
          final right = ArchitectPathway.offsetChain(veg.points, -halfW);
          return path..addPolygon([...left, ...right.reversed], true);
        }
        return path..addOval(
          Rect.fromCircle(center: veg.position, radius: veg.crownDiameter / 2),
        );
      }
    }
    for (final fence in s.siteFences) {
      if (fence.id == id && fence.points.length >= 2) {
        final halfT = fence.thickness * 0.5;
        final left = ArchitectPathway.offsetChain(fence.points, halfT);
        final right = ArchitectPathway.offsetChain(fence.points, -halfT);
        return path..addPolygon([...left, ...right.reversed], true);
      }
    }
    if (s.isSite &&
        id == ArchitectSiteParcel.elementId &&
        s.siteParcel != null &&
        s.siteParcel!.vertices.length >= 3) {
      return path..addPolygon(s.siteParcel!.vertices, true);
    }
    for (final surface in [project.existingTerrain, project.proposedTerrain]) {
      for (final b in surface.boundaries) {
        if (b.id == id && b.polygon.length >= 3) {
          return path..addPolygon(b.polygon, true);
        }
      }
      for (final c in surface.contours) {
        if (c.id == id && c.points.length >= 2) {
          return path..addPolygon(c.resolvedPolyline(samplesPerSpan: 8), c.closed);
        }
      }
      for (final sp in surface.spots) {
        if (sp.id == id) {
          return path
            ..addOval(Rect.fromCircle(center: sp.position, radius: .2));
        }
      }
    }
    for (final axis in project.gridAxes) {
      if (axis.id == id) {
        return path
          ..moveTo(axis.start.dx, axis.start.dy)
          ..lineTo(axis.end.dx, axis.end.dy);
      }
    }
    for (final p in s.cadPrimitives) {
      if (p.id == id &&
          (p.type == CadPrimitiveType.line ||
              p.type == CadPrimitiveType.polyline)) {
        if (p.isCurved && p.arc != null) {
          return path..addPolygon(p.arc!.face(0, 0), false);
        }
        return path..addPolygon(p.linePoints, false);
      }
      if (p.id == id && p.type == CadPrimitiveType.arc && p.arc != null) {
        return path..addPolygon(p.arc!.face(0, 0), false);
      }
      if (p.id == id && p.type == CadPrimitiveType.spline) {
        return ArchitectSplineGeometry.generatePath(
          p.linePoints,
          closed: p.closed == true,
        );
      }
      if (p.id == id && p.type == CadPrimitiveType.circle) {
        return path..addOval(
          Rect.fromCircle(
            center: p.startPoint,
            radius: (p.endPoint - p.startPoint).distance,
          ),
        );
      }
      if (p.id == id && p.type == CadPrimitiveType.ellipse) {
        return ArchitectEllipseGeometry.fromPrimitive(p).path;
      }
      if (p.id == id && p.isPolygon) {
        return ArchitectContour.path(p.polygonCorners, p.holes, bulges: p.bulges);
      }
    }
    for (final m in s.elevationMarkers) {
      if (m.id == id) {
        return ArchitectElementsPainterHelper.elevationMarkerOutline(
          m,
          storey: s,
          project: project,
          renderScale: renderScale,
        );
      }
    }
    for (final segments in [
      for (final cut in project.sections.where((e) => e.id == id)) cut.segments,
      for (final facade in project.elevations.where((e) => e.id == id))
        facade.segments,
    ]) {
      path.moveTo(segments.first.start.dx, segments.first.start.dy);
      for (final segment in segments) {
        path.lineTo(segment.start.dx, segment.start.dy);
        path.lineTo(segment.end.dx, segment.end.dy);
      }
      return path;
    }
    final rect = bounds(project, id);
    if (rect != null) path.addRect(rect.inflate(.015));
    return path;
  }

  static String summary(
    ArchitectProject project,
    Set<String> ids,
    AppLocalizations l, {
    bool compact = false,
  }) {
    if (ids.isEmpty) return '';
    final s = project.activeStorey;
    if (s.groups.any(
      (g) => g.elementIds.length == ids.length && g.elementIds.containsAll(ids),
    )) {
      return '${l.bimGroupLabel} · ${l.architectSelectionCount(ids.length)}';
    }
    final wallCount = s.walls.where((w) => ids.contains(w.id)).length;
    final colCount = s.columns.where((c) => ids.contains(c.id)).length;
    final beamCount = s.beams.where((b) => ids.contains(b.id)).length;
    final slabCount = s.slabs.where((b) => ids.contains(b.id)).length;
    final drainCount = s.floorDrains.where((d) => ids.contains(d.id)).length;
    final roofCount = s.roofs.where((r) => ids.contains(r.id)).length;
    final zoneCount = s.zones.where((z) => ids.contains(z.id)).length;
    final doorCount = s.walls
        .expand((w) => w.doors)
        .where((d) => ids.contains(d.id))
        .length;
    final winCount = s.walls
        .expand((w) => w.windows)
        .where((win) => ids.contains(win.id))
        .length;
    final axisCount = project.gridAxes.where((a) => ids.contains(a.id)).length;
    final sectionCount = project.sections
        .where((s) => ids.contains(s.id))
        .length;
    final elevationCount = project.elevations
        .where((e) => ids.contains(e.id))
        .length;
    final cadCount = s.cadPrimitives
        .where((c) => ids.contains(c.id) && c.type != CadPrimitiveType.hatch)
        .length;
    final hatchCount = s.cadPrimitives
        .where((c) => ids.contains(c.id) && c.type == CadPrimitiveType.hatch)
        .length;
    final decorCount = s.decorativeElements
        .where((d) => ids.contains(d.id))
        .length;

    final parts = <String>[];
    if (wallCount > 0) parts.add(l.architectSelectionWallsCount(wallCount));
    if (colCount > 0) parts.add(l.architectSelectionColumnsCount(colCount));
    if (beamCount > 0) parts.add(l.architectSelectionBeamsCount(beamCount));
    if (slabCount > 0) parts.add(l.architectSelectionSlabsCount(slabCount));
    if (drainCount > 0) parts.add(l.architectSelectionDrainsCount(drainCount));
    if (roofCount > 0) parts.add('${l.architectRoofs}: $roofCount');
    if (decorCount > 0) {
      parts.add('${l.architectCategoryDecorative}: $decorCount');
    }
    if (doorCount > 0) parts.add(l.architectSelectionDoorsCount(doorCount));
    if (winCount > 0) parts.add(l.architectSelectionWindowsCount(winCount));
    if (zoneCount > 0) parts.add(l.architectSelectionZonesCount(zoneCount));
    if (axisCount > 0) parts.add(l.architectSelectionAxesCount(axisCount));
    if (cadCount > 0) parts.add(l.architectSelectionCadCount(cadCount));
    if (hatchCount > 0) parts.add(l.architectSelectionHatchesCount(hatchCount));
    if (sectionCount > 0) {
      if (sectionCount == 1 && ids.length == 1) {
        final sec = project.sections.firstWhere((s) => ids.contains(s.id));
        final idx = project.sections.indexOf(sec) + 1;
        parts.add(
          sec.name.isNotEmpty ? sec.name : l.architectSectionNumber(idx),
        );
      } else {
        parts.add('${l.buildingSections}: $sectionCount');
      }
    }
    if (elevationCount > 0) {
      if (elevationCount == 1 && ids.length == 1) {
        final el = project.elevations.firstWhere((e) => ids.contains(e.id));
        parts.add(
          architectElevationLabel(l, el, project.northSymbol?.angle ?? 0),
        );
      } else {
        parts.add('${l.architectFacades}: $elevationCount');
      }
    }

    if (parts.length == 1) {
      return parts.first;
    }
    if (compact) return l.architectSelectionCount(ids.length);
    if (parts.length > 1) {
      return l.architectSelectionMixedSummary(ids.length, parts.join(', '));
    }
    return l.architectSelectionCount(ids.length);
  }
}

class SetArchitectElementProperties extends ArchitectModelCommand {
  final bool preserveWallPosition;
  final String storeyId;
  final Set<String> elementIds;
  final Map<String, double> values;
  final Map<String, String> textValues;
  final Set<String> clearValues;
  const SetArchitectElementProperties({
    required this.storeyId,
    required this.elementIds,
    this.values = const {},
    this.textValues = const {},
    this.clearValues = const {},
    this.preserveWallPosition = true,
  });
  @override
  ArchitectProject apply(ArchitectProject project) {
    for (final entry in values.entries) {
      final value = entry.value;
      if (!value.isFinite) throw ArgumentError('Invalid property');
      if (!{
            'angle',
            'rotationDeg',
            'hatchAngle',
            'elevation',
            'offsetDistance',
            'baseOffset',
            'normalOffset',
            'tiltAngle',
            'slopeDegrees',
          }.contains(entry.key) &&
          value <
              (entry.key == 'sillHeight' ||
                      entry.key == 'insulationThicknessOverride' ||
                      entry.key == 'frameWidth'
                  ? 0
                  : .001)) {
        throw ArgumentError('Invalid dimension');
      }
      if (entry.key == 'tiltAngle' && (value < -80 || value > 80)) {
        throw ArgumentError('Invalid tilt angle');
      }
      if (entry.key == 'slopeDegrees' && (value < -75 || value > 75)) {
        throw ArgumentError('Invalid slope angle');
      }
      if (entry.key == 'stepCount' &&
          (value != value.roundToDouble() || value < 1 || value > 1000)) {
        throw ArgumentError('Invalid steps');
      }
      if ((entry.key == 'hatchScale' && (value < .1 || value > 20)) ||
          (entry.key == 'hatchAngle' && value.abs() > 180)) {
        throw ArgumentError('Invalid hatch transform');
      }
    }
    final json = project.toJson();
    final targetStorey = project.storeys.firstWhere(
      (s) => s.id == storeyId,
      orElse: () => project.activeStorey,
    );
    final entries = ArchitectSelection.records(
      json,
      storeyId,
    ).where((e) => elementIds.contains(e['id'])).toList();
    if (entries.length != elementIds.length) {
      throw ArgumentError('Unknown element');
    }
    for (final e in entries) {
      for (final key in clearValues) {
        if (!{'targetArea', 'endHeight', 'tiltAngle'}.contains(key)) {
          throw ArgumentError('Cannot clear property');
        }
        e.remove(key);
      }
      final fields = ArchitectSelection.fields(project, e['id'] as String);
      for (final value in values.entries) {
        if (!fields.containsKey(value.key)) {
          throw ArgumentError('Unsupported property');
        }
        if (value.key == 'arcRadius') {
          // Apply after reconstructing a changed reference, so a simultaneous
          // radius edit uses that reference's actual chord.
          continue;
        }
        if (value.key == 'elevation' && e['leaderAnchor'] != null) {
          final marker = ArchitectElevationMarker.fromJson(e);
          e.addAll(marker.moveInProjection(
            marker.elevation - value.value,
          ).toJson());
          continue;
        }
        e[value.key] = value.key == 'stepCount'
            ? value.value.toInt()
            : value.value;
        if (value.key == 'stepCount' && e['design'] is Map) {
          (e['design'] as Map)['manualRisers'] = value.value.toInt();
        }
      }
      for (final value in textValues.entries) {
        if (value.key == 'openingCasing') continue;
        if (value.key == 'preserveWallPosition') continue;
        final isText = project.activeStorey.annotations.any(
          (a) => a.id == e['id'],
        );
        final isSlopeArrow =
            project.activeStorey.roofs.any(
              (r) => r.slopeArrows.any((a) => a.id == e['id']),
            ) ||
            project.activeStorey.pathways.any(
              (p) => p.slopeArrows.any((a) => a.id == e['id']),
            );
        final isLevel = project.activeStorey.elevationMarkers.any(
          (a) => a.id == e['id'],
        );
        if (value.key == 'closed' &&
            project.activeStorey.cadPrimitives.any(
              (p) => p.id == e['id'] && p.type == CadPrimitiveType.polyline,
            )) {
          if (!{'true', 'false'}.contains(value.value))
            throw ArgumentError('Invalid closure');
          final line = ArchitectCadPrimitive.fromJson(e),
              close = value.value == 'true';
          final points = List<Offset>.of(line.linePoints);
          if (points.length > 2 && points.first == points.last)
            points.removeLast();
          if (close && !ArchitectContour.valid(points, const []))
            throw ArgumentError('Invalid contour');
          if (close) points.add(points.first);
          ArchitectCadPrimitive.validatePolyline(points);
          e.addAll(
            line
                .copyWith(
                  closed: close,
                  polygon: points,
                  startPoint: points.first,
                  endPoint: points.last,
                )
                .toJson(),
          );
          continue;
        }
        if ({
          'startCap',
          'endCap',
          'maskBorder',
          'isArc',
          'leaderArrowStyle',
        }.contains(value.key)) {
          if (value.key == 'maskBorder' || value.key == 'isArc') {
            e[value.key] = value.value == 'true';
          } else {
            e[value.key] = value.value;
          }
          continue;
        }
        if (isText &&
            {
              'alignment',
              'fontWeight',
              'italic',
              'underline',
              'bordered',
              'textColor',
            }.contains(value.key)) {
          switch (value.key) {
            case 'alignment':
              if (!{'left', 'center', 'right'}.contains(value.value))
                throw ArgumentError('Invalid alignment');
              e['alignment'] = value.value;
            case 'fontWeight':
              final n = int.tryParse(value.value);
              if (n == null || n < 100 || n > 900 || n % 100 != 0)
                throw ArgumentError('Invalid weight');
              e['fontWeight'] = n;
            case 'textColor':
              final n = int.tryParse(value.value);
              if (n == null || n < 0 || n > 0xFFFFFFFF)
                throw ArgumentError('Invalid color');
              e['colorValue'] = n;
            default:
              if (!{'true', 'false'}.contains(value.value))
                throw ArgumentError('Invalid boolean');
              e[value.key] = value.value == 'true';
          }
          continue;
        }
        if (isSlopeArrow &&
            {'direction', 'format', 'textColor'}.contains(value.key)) {
          switch (value.key) {
            case 'direction':
              if (!RoofSlopeDirection.values.any((d) => d.name == value.value))
                throw ArgumentError('Invalid slope direction');
              e['direction'] = value.value;
            case 'format':
              if (!RoofSlopeFormat.values.any((f) => f.name == value.value))
                throw ArgumentError('Invalid slope format');
              e['format'] = value.value;
            case 'textColor':
              final n = int.tryParse(value.value);
              if (n == null || n < 0 || n > 0xFFFFFFFF)
                throw ArgumentError('Invalid color');
              e['colorValue'] = n;
          }
          continue;
        }
        if (isLevel &&
            {
              'symbol',
              'levelUnits',
              'levelDecimals',
              'label',
              'showAbsoluteElevation',
            }.contains(value.key)) {
          if (value.key == 'label') {
            e['label'] = value.value.trim().isEmpty ? null : value.value;
          } else if (value.key == 'showAbsoluteElevation') {
            final enabled = bool.tryParse(value.value);
            if (enabled == null) {
              throw ArgumentError('Invalid absolute elevation visibility');
            }
            e['showAbsoluteElevation'] = enabled;
          } else if (value.key == 'symbol') {
            if (!ArchitectLevelSymbol.values.any((s) => s.name == value.value))
              throw ArgumentError('Invalid level symbol');
            e['symbol'] = value.value;
          } else if (value.value == 'inherit') {
            e.remove(value.key);
          } else if (value.key == 'levelUnits') {
            if (!ArchitectUnit.values.any((u) => u.name == value.value))
              throw ArgumentError('Invalid level unit');
            e['levelUnits'] = value.value;
          } else {
            final n = int.tryParse(value.value);
            if (n == null || n < 0 || n > 4)
              throw ArgumentError('Invalid level precision');
            e['levelDecimals'] = n;
          }
          continue;
        }

        if (value.key == 'wallPanelPlacement') {
          if (!targetStorey.walls.any((w) => w.id == e['id'])) {
            throw ArgumentError('Panel supports require a panel wall');
          }
          final wall = ArchitectWall.fromJson(e);
          if (!wall.system.isPanel) {
            throw ArgumentError('Panel supports require a panel wall');
          }
          final placement = ArchitectWallSystemPlacement.fromJson(
            Map<String, dynamic>.from(jsonDecode(value.value) as Map),
          );
          placement.validate();
          if (placement.columnIds.any(
            (id) => !project.activeStorey.columns.any((c) => c.id == id),
          )) {
            throw ArgumentError('Unknown facade column');
          }
          e['systemPlacement'] = placement.toJson();
          continue;
        }
        if (value.key == 'drawingColor') {
          if (!project.activeStorey.cadPrimitives.any(
            (p) => p.id == e['id'] && p.type == CadPrimitiveType.hatch,
          )) {
            throw ArgumentError('Drawing fill colors require hatch elements');
          }
          final color = ArchitectDrawingColor.fromJson(
            Map<String, dynamic>.from(jsonDecode(value.value) as Map),
          );
          e['colorValue'] = color.argb;
          if (color.presetId == null) {
            e.remove('colorPresetId');
          } else {
            e['colorPresetId'] = color.presetId;
          }
          continue;
        }
        if (value.key == 'hatchPattern' || value.key == 'hatchBorder') {
          if (!project.activeStorey.cadPrimitives.any(
            (p) => p.id == e['id'] && p.type == CadPrimitiveType.hatch,
          )) {
            throw ArgumentError('Hatch properties require hatch elements');
          }
          if (value.key == 'hatchBorder') {
            if (value.value != 'true' && value.value != 'false') {
              throw ArgumentError('Invalid border');
            }
            e['hatchBorder'] = value.value == 'true';
          } else {
            final pattern = ArchitectHatchPattern.fromJson(
              Map<String, dynamic>.from(jsonDecode(value.value) as Map),
            );
            e['hatchPattern'] = pattern.toJson();
            if (!pattern.isPreset) {
              final catalog = json['hatchPatterns'] as List;
              catalog.removeWhere((p) => (p as Map)['id'] == pattern.id);
              catalog.add(pattern.toJson());
            }
          }
          continue;
        }
        if (value.key == 'lineStyle') {
          if (!project.activeStorey.cadPrimitives.any(
            (p) => p.id == e['id'] && p.type != CadPrimitiveType.circle,
          )) {
            throw ArgumentError('Line styles apply to lines and rectangles');
          }
          final style = ArchitectLineStyle.fromJson(
            Map<String, dynamic>.from(jsonDecode(value.value) as Map),
          );
          style.validate();
          e['lineStyle'] = style.toJson();
          if (!style.isPreset) {
            final catalog = (json['lineStyles'] as List);
            catalog.removeWhere((s) => (s as Map)['id'] == style.id);
            catalog.add(style.toJson());
          }
          continue;
        }
        if (project.gridAxes.any((a) => a.id == e['id']) &&
            {'alignExtents', 'bubbleAtStart', 'bubbleAtEnd'}.contains(
              value.key,
            )) {
          if (value.value != 'true' && value.value != 'false') {
            throw ArgumentError('Invalid boolean');
          }
          e[value.key] = value.value == 'true';
          continue;
        }
        if ((!e.containsKey(value.key) &&
                value.key != 'styleId' &&
                value.key != 'cutDisplayMode' &&
                value.key != 'hasCasing' &&
                value.key != 'clipToRoof') ||
            !{
              'text',
              'label',
              'name',
              'specId',
              'customText',
              'referenceLine',
              'exteriorSide',
              'location',
              'locationMode',
              'exteriorSideMode',
              'styleId',
              'hasCasing',
              'followStoreyHeight',
              'coreMaterial',
              'insulationMaterial',
              'cutDisplayMode',
              'isHingeLeft',
              'openInward',
              'isFlipped',
              'number',
              'category',
              'floorFinish',
              'wallFinish',
              'ceilingFinish',
              'isAutoBoundary',
              'shape',
              'material',
              'showOnPlan',
              'clipToRoof',
            }.contains(value.key)) {
          throw ArgumentError('Unsupported property');
        }
        if (value.key == 'shape' &&
            !ColumnShape.values.any((s) => s.name == value.value)) {
          throw ArgumentError('Unsupported property');
        }
        if (value.key == 'material' &&
            !ArchitectDecorativeMaterial.values.any(
              (m) => m.name == value.value,
            )) {
          throw ArgumentError('Invalid decorative material');
        }
        if (value.key == 'showOnPlan') {
          if (!{'true', 'false'}.contains(value.value)) {
            throw ArgumentError('Invalid boolean value');
          }
          e['showOnPlan'] = value.value == 'true';
          continue;
        }
        if (value.key == 'category' &&
            !ArchitectZoneCategory.values.any((c) => c.name == value.value)) {
          throw ArgumentError('Invalid zone category');
        }
        if (value.key == 'cutDisplayMode' &&
            !ArchitectCutDisplayMode.values.any((m) => m.name == value.value)) {
          throw ArgumentError('Invalid cut display mode');
        }
        if (value.key == 'location' &&
                !ArchitectWallLocation.values.any(
                  (v) => v.name == value.value,
                ) ||
            {'locationMode', 'exteriorSideMode'}.contains(value.key) &&
                !WallResolutionMode.values.any((v) => v.name == value.value)) {
          throw ArgumentError('Invalid wall resolution mode');
        }
        if (value.key == 'isAutoBoundary') {
          if (!{'true', 'false'}.contains(value.value)) {
            throw ArgumentError('Invalid boolean value');
          }
          e[value.key] = value.value == 'true';
        } else if (value.key == 'isHingeLeft' ||
            value.key == 'openInward' ||
            value.key == 'isFlipped' ||
            value.key == 'hasCasing') {
          if (!{'true', 'false'}.contains(value.value)) {
            throw ArgumentError('Invalid boolean value');
          }
          e[value.key] = value.value == 'true';
        } else if (value.key == 'followStoreyHeight' ||
            value.key == 'clipToRoof') {
          if (!{'true', 'false'}.contains(value.value)) {
            throw ArgumentError('Invalid boolean mode');
          }
          e[value.key] = value.value == 'true';
        } else {
          e[value.key] = value.value;
          if (value.key == 'styleId') {
            final newStyle = FenestrationLibraryService.instance.getStyleById(
              value.value,
            );
            if (newStyle != null) {
              e['style'] = newStyle.toJson();
            } else {
              e.remove('style');
            }
          }
        }
        if (value.key == 'coreMaterial' &&
                !WallCoreMaterial.values.any((m) => m.name == value.value) ||
            value.key == 'insulationMaterial' &&
                !WallInsulationMaterial.values.any(
                  (m) => m.name == value.value,
                )) {
          throw ArgumentError('Invalid wall material');
        }
        final isWall = targetStorey.walls.any((w) => w.id == e['id']);
        if (value.key == 'referenceLine' &&
                (!isWall ||
                    !WallReferenceLine.values.any(
                      (r) => r.name == value.value,
                    )) ||
            value.key == 'exteriorSide' &&
                (!isWall ||
                    !WallExteriorSide.values.any(
                      (side) => side.name == value.value,
                    ))) {
          throw ArgumentError('Invalid side or reference');
        }
      }
      if ((textValues.containsKey('isHingeLeft') ||
              textValues.containsKey('openInward')) &&
          !textValues.containsKey('specId')) {
        final updatedSpec = ArchitectDoor.updateSpecIdHanding(
          specId: e['specId'] as String?,
          isHingeLeft: e['isHingeLeft'] as bool? ?? true,
          openInward: e['openInward'] as bool? ?? true,
        );
        if (updatedSpec != null) {
          e['specId'] = updatedSpec;
        }
      }
      final casing = textValues['openingCasing'];
      if (casing != null) {
        if (!e.containsKey('isHingeLeft') && !e.containsKey('panesCount')) {
          throw ArgumentError('Trim applies to doors and windows');
        }
        final settings = jsonDecode(casing);
        if (settings is! Map<String, dynamic>) {
          throw ArgumentError('Invalid trim settings');
        }
        final style = FenestrationLibraryService.instance.styleForOpening(e);
        e['style'] = style.withCasingDimensions(settings).toJson();
      }
      if (targetStorey.walls.any((w) => w.id == e['id'])) {
        if (textValues.containsKey('location') &&
            !textValues.containsKey('locationMode')) {
          e['locationMode'] = 'manual';
        }
        if (textValues.containsKey('exteriorSide') &&
            !textValues.containsKey('exteriorSideMode')) {
          e['exteriorSideMode'] = 'manual';
        }
        final old = targetStorey.walls.firstWhere(
          (w) => w.id == e['id'],
        );
        if (values.containsKey('height') &&
            !textValues.containsKey('followStoreyHeight')) {
          e['followStoreyHeight'] = false;
        }
        if (e['followStoreyHeight'] == true && !old.isParapet) {
          e['height'] = targetStorey.height;
        }
        final insulation =
            values['insulationThicknessOverride'] ?? old.insulationThickness;
        final core =
            values['coreThickness'] ??
            (values.containsKey('thickness')
                ? values['thickness']! - insulation
                : old.coreThickness);
        if (core < .001) throw ArgumentError('Core too thin');
        if (values.containsKey('coreThickness') ||
            values.containsKey('insulationThicknessOverride')) {
          e['thickness'] = core + insulation;
        }
        if (old.layers.isNotEmpty &&
            (values.containsKey('coreThickness') ||
                values.containsKey('insulationThicknessOverride') ||
                values.containsKey('thickness'))) {
          final list = [...old.layers];
          if (values.containsKey('thickness') &&
              !values.containsKey('coreThickness') &&
              list.length != 1) {
            throw ArgumentError('Edit composition layers explicitly');
          }
          for (final role in [
            ArchitectLayerRole.core,
            ArchitectLayerRole.insulation,
          ]) {
            final update = role == ArchitectLayerRole.core
                ? values['coreThickness'] ??
                      (list.length == 1 ? values['thickness'] : null)
                : values['insulationThicknessOverride'];
            if (update == null) continue;
            final indices = [
              for (var i = 0; i < list.length; i++)
                if (list[i].role == role) i,
            ];
            if (indices.length != 1) {
              throw ArgumentError('Edit composition layers explicitly');
            }
            if (update == 0) {
              list.removeAt(indices.single);
            } else {
              list[indices.single] = list[indices.single].copyWith(
                thickness: update,
              );
            }
          }
          ArchitectMaterialLayer.validate(list);
          e['layers'] = list.map((l) => l.toJson()).toList();
          e['thickness'] = list.fold(0.0, (v, l) => v + l.thickness);
          e['insulationThicknessOverride'] = list
              .where((l) => l.role == ArchitectLayerRole.insulation)
              .fold(0.0, (v, l) => v + l.thickness);
        }
        e.remove('coreThickness');
      }
    }
    final next = ArchitectPanelSupports.resolve(
      ArchitectProject.fromJson(json),
      previous: project,
    );
    for (final stair in next.activeStorey.stairs.where(
      (s) => elementIds.contains(s.id),
    )) {
      if (stair.design != null &&
          !stair.design!.isDraft &&
          ArchitectStairRules.check(
            stair,
          ).any((c) => c.state == StairCheckState.error)) {
        throw ArgumentError('Stair violates selected geometric rules');
      }
    }
    for (final wall in next.activeStorey.walls) {
      if (wall.insulationThicknessOverride != null &&
          wall.thickness <= wall.insulationThicknessOverride!) {
        throw ArgumentError('Insulation too thick');
      }
      final previousWall = project.activeStorey.walls
          .where((w) => w.id == wall.id)
          .firstOrNull;
      final previousOpenings = {
        if (previousWall != null) ...{
          for (final d in previousWall.doors) d.id: (d.offsetRatio, d.width),
          for (final w in previousWall.windows) w.id: (w.offsetRatio, w.width),
        },
      };
      for (final opening in [
        ...wall.doors.map((d) => (d.id, d.offsetRatio, d.width)),
        ...wall.windows.map((w) => (w.id, w.offsetRatio, w.width)),
      ]) {
        final previous = previousOpenings[opening.$1];
        final span = wall.openingArcSpan(opening.$3);
        // Hinge, swing and height edits leave the horizontal footprint alone.
        // Existing openings elsewhere on the floor must not veto those edits.
        if (previousWall != null &&
            previous != null &&
            previous.$1 == opening.$2 &&
            previous.$2 == opening.$3 &&
            previousWall.length == wall.length &&
            previousWall.openingArcSpan(previous.$2) == span) {
          continue;
        }
        if (!BimLineGeometry.hostedFits(
          length: wall.length,
          width: span,
          ratio: opening.$2,
        )) {
          throw ArgumentError('Opening outside host');
        }
      }
    }
    var result = project;
    for (final wall in next.activeStorey.walls.where(
      (w) => elementIds.contains(w.id),
    )) {
      final old = project.activeStorey.walls.firstWhere((w) => w.id == wall.id);
      var updated = wall;
      final referenceChanged = old.referenceLine != wall.referenceLine;
      final keepPosition =
          referenceChanged &&
          preserveWallPosition &&
          textValues['preserveWallPosition'] != 'false';
      if (keepPosition) {
        updated = ArchitectWallOperationAxis.restore(
          wall,
          ArchitectWallOperationAxis.core(old),
          keepOpeningPositions: true,
        );
      }
      final flipped = old.exteriorSide != wall.exteriorSide;
      if (flipped && !keepPosition && wall.isCurved) {
        updated = wall
            .copyWith(exteriorSide: old.exteriorSide)
            .mirroredAroundCore();
      } else if (flipped && !keepPosition) {
        final shift = old.coreCenterStart - wall.coreCenterStart;
        updated = wall.copyWith(
          startPoint: wall.startPoint + shift,
          endPoint: wall.endPoint + shift,
        );
      }
      if (values['arcRadius'] case final radius?) {
        updated = updated.copyWith(
          arcBulge: updated.arc!.withRadius(radius).bulge,
        );
        ArchitectWallArcEditing.validateOpenings(updated);
      }
      result = UpdateArchitectWall(
        storeyId: storeyId,
        wall: updated,
        reattachAfterMove: false,
        carryConnections:
            !flipped && !referenceChanged && !values.containsKey('arcRadius'),
      ).apply(result);
    }
    // Non-wall fields come from the same validated transaction.
    return ArchitectModelCommand.replace(
      next,
      next.activeStorey.copyWith(
        walls: [
          for (final wall in result.activeStorey.walls)
            elementIds.contains(wall.id) ||
                    !wall.doors.any((d) => elementIds.contains(d.id)) &&
                        !wall.windows.any((e) => elementIds.contains(e.id))
                ? wall
                : next.activeStorey.walls.firstWhere((w) => w.id == wall.id),
        ],
      ),
    );
  }
}
