import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter/painting.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../bim_projects/models/bim_coordinate_frame.dart';
import '../models/architect_mask_regions.dart';
import '../models/architect_project.dart';
import '../rendering/architect_path_solid.dart';
import '../rendering/architect_vector_scene.dart';
import 'architect_drawing_publisher.dart';
import 'architect_dxf_writer.dart';
import 'architect_export_job.dart';
import 'architect_sheet_composer.dart';
import 'architect_sheet_geometry.dart';
import 'architect_sheet_layout.dart';

/// Editable, vector-only architectural DXF. Source coordinates are converted
/// once from Canvas Y-down to CAD Y-up; lengths use the project's actual units.
abstract final class ArchitectDxfExport {
  static BimCoordinateFrame? geodeticFrameFor(
    ArchitectProject project, {
    String? storeyId,
    ArchitectPublicationSources sources = const ArchitectPublicationSources(),
  }) {
    final site = project.siteStorey;
    final siteCad = site == null
        ? null
        : project.effectiveCadUnderlayForStorey(site.id);
    if (siteCad != null &&
        (storeyId == null ||
            storeyId == site?.id ||
            siteCad.hasLockedOrigin ||
            siteCad.isGeodetic)) {
      return siteCad.frame(sources.frame);
    }
    if (storeyId != null) {
      final cad = project.effectiveCadUnderlayForStorey(storeyId);
      if (cad != null) return cad.frame(sources.frame);
    }
    for (final storey in project.storeys) {
      final cad = project.effectiveCadUnderlayForStorey(storey.id);
      if (cad != null) return cad.frame(sources.frame);
    }
    final survey = project.geodeticSurvey;
    if (survey != null) {
      return BimCoordinateFrame(
        origin: Offset(survey.geodeticOriginX, survey.geodeticOriginY),
        unitsPerMeter: survey.unitsPerMeter > 0 ? survey.unitsPerMeter : 1.0,
        invertY: true,
      );
    }
    if (sources.frame.origin != Offset.zero ||
        sources.frame.rotationRadians != 0 ||
        sources.frame.unitsPerMeter != 1) {
      return sources.frame;
    }
    return null;
  }

  static bool supportsGeodeticExport(
    ArchitectProject project, {
    ArchitectPublicationSources sources = const ArchitectPublicationSources(),
  }) => geodeticFrameFor(project, sources: sources) != null;

  static Future<Map<String, Uint8List>> exportViews(
    ArchitectProject project,
    List<ArchitectSavedDrawing> drawings,
    AppLocalizations l, {
    ArchitectPublicationSources sources = const ArchitectPublicationSources(),
    bool geodeticCoordinates = false,
    void Function(double)? onProgress,
    bool Function()? isCancelled,
  }) async {
    if (drawings.isEmpty) throw ArgumentError('No drawings');
    final result = <String, Uint8List>{};
    for (var i = 0; i < drawings.length; i++) {
      final drawing = drawings[i];
      await architectExportCheckpoint(
        i / drawings.length,
        onProgress: onProgress,
        isCancelled: isCancelled,
      );
      final geodeticFrame =
          geodeticCoordinates && drawing.kind == ArchitectDrawingKind.plan
          ? geodeticFrameFor(
              project,
              storeyId: drawing.sourceId,
              sources: sources,
            )
          : null;
      final scene = ArchitectDrawingPublisher.build(
        project,
        drawing,
        drawing.scale,
        l,
        sources: sources,
      );
      final entities = await _prepare(
        scene,
        factor: drawing.scale / 1000 / project.units.scaleToMeters,
        drawingScale: drawing.scale,
        geodeticFrame: geodeticFrame,
        isPlan: drawing.kind == ArchitectDrawingKind.plan,
        isCancelled: isCancelled,
      );
      final name = _unique(
        result,
        '${project.name}_${ArchitectSheetComposer.drawingName(drawing, l)}',
      );
      final cadUnitsPerMeter =
          geodeticFrame?.unitsPerMeter ?? (1.0 / project.units.scaleToMeters);
      final bytes = await ArchitectDxfWriter.writeInWorker(<String, Object?>{
        'units': geodeticFrame == null
            ? _units(project.units)
            : _geodeticUnits(geodeticFrame.unitsPerMeter, project.units),
        'ltscale': (drawing.scale / 1000.0) * cadUnitsPerMeter,
        'views': [
          <String, Object?>{'entities': entities},
        ],
      }, isCancelled: isCancelled);
      architectCheckExportCancelled(isCancelled);
      result[name] = bytes;
    }
    await architectExportCheckpoint(
      1,
      onProgress: onProgress,
      isCancelled: isCancelled,
    );
    return result;
  }

  static Future<Map<String, Uint8List>> exportSheets(
    ArchitectProject project,
    List<ArchitectSheet> sheets,
    AppLocalizations l, {
    ArchitectPublicationSources sources = const ArchitectPublicationSources(),
    bool geodeticCoordinates = false,
    void Function(double)? onProgress,
    bool Function()? isCancelled,
  }) async {
    if (sheets.isEmpty) throw ArgumentError('No sheets');
    final issues = [
      for (final sheet in sheets)
        for (final issue in ArchitectSheetComposer.issues(project, sheet, l))
          '${sheet.number}: $issue',
    ];
    if (issues.isNotEmpty) throw StateError(issues.join('\n'));
    final result = <String, Uint8List>{};
    final scenes = <Object, ArchitectVectorScene>{};
    var finished = 0;
    final work = sheets.fold<int>(0, (n, s) => n + s.placements.length + 1);
    for (final sheet in sheets) {
      final views = <Map<String, Object?>>[], ports = <Map<String, Object?>>[];
      BimCoordinateFrame? sheetGeodeticFrame;
      var hasNonGeodetic = false;
      var cursorX = 0.0;
      var baselineY = 0.0;
      var prevSpan = 0.0;
      for (final raw in sheet.placements) {
        await architectExportCheckpoint(
          finished++ / work,
          onProgress: onProgress,
          isCancelled: isCancelled,
        );
        final drawing = project.document.drawings.firstWhere(
          (d) => d.id == raw.drawingId,
        );
        final isSite = ArchitectDrawingPublisher.isSitePlan(project, drawing);
        final place = isSite
            ? ArchitectSheetGeometry.resolveOrientation(raw, project)
            : raw;
        final geodeticFrame =
            geodeticCoordinates && drawing.kind == ArchitectDrawingKind.plan
            ? geodeticFrameFor(
                project,
                storeyId: drawing.sourceId,
                sources: sources,
              )
            : null;
        sheetGeodeticFrame ??= geodeticFrame;
        final effective = ArchitectDrawingPublisher.forPlacement(
          project,
          drawing,
          place.visibilityOverrides,
        );
        final rotation = isSite ? place.rotation * math.pi / 180 : 0.0;
        final bakeModelRotation =
            isSite && geodeticFrame == null && rotation.abs() > 1e-9;
        final key = ArchitectDrawingPublisher.sceneKey(
          effective,
          place.scale,
          l,
          sources: sources,
          viewRotationRad: rotation,
          placementTextMm: place.textOverridesMm,
        );
        final scene = scenes.putIfAbsent(
          key,
          () => ArchitectDrawingPublisher.build(
            project,
            effective,
            place.scale,
            l,
            sources: sources,
            viewRotationRad: rotation,
            placementTextMm: place.textOverridesMm,
          ),
        );
        final preparedEntities = await _prepare(
          scene,
          factor: place.scale / 1000 / project.units.scaleToMeters,
          drawingScale: place.scale,
          geodeticFrame: geodeticFrame,
          rotateRad: bakeModelRotation ? rotation : 0.0,
          hiddenRegions: place.hiddenRegions,
          isPlan: drawing.kind == ArchitectDrawingKind.plan,
          isCancelled: isCancelled,
        );
        var insertDx = 0.0;
        var insertDy = 0.0;
        if (geodeticFrame == null) {
          final bounds = _entitiesBounds(preparedEntities);
          final curSpan = bounds == null
              ? 0.0
              : math.max(bounds.width, bounds.height);
          if (!hasNonGeodetic) {
            hasNonGeodetic = true;
            if (bounds != null) {
              cursorX = bounds.right;
              baselineY = bounds.top;
              prevSpan = curSpan;
            }
          } else {
            final gap = math.max(
              math.max(prevSpan, curSpan) * 0.15,
              project.units.toUnit(5.0),
            );
            if (bounds != null) {
              insertDx = (cursorX + gap) - bounds.left;
              insertDy = baselineY - bounds.top;
              cursorX = cursorX + gap + bounds.width;
              prevSpan = curSpan;
            } else {
              insertDx = cursorX + gap;
              cursorX += gap;
            }
          }
        }
        views.add({
          'entities': preparedEntities,
          if (insertDx != 0.0 || insertDy != 0.0)
            'insertAt': [insertDx, insertDy],
        });
        final rawTarget = ArchitectSheetGeometry.paperToSource(
          place,
          place.frame.center,
        );
        final rotatedTarget = bakeModelRotation
            ? _rotateYDown(rawTarget, rotation)
            : rawTarget;
        final scale = geodeticFrame != null
            ? 1000 / (geodeticFrame.unitsPerMeter * place.scale)
            : 1000 * project.units.scaleToMeters / place.scale;
        final cadTarget = geodeticFrame?.toCad(rawTarget);
        final cadTwist = geodeticFrame == null
            ? 0.0
            : (geodeticFrame.invertY ? 1.0 : -1.0) *
                  geodeticFrame.rotationRadians *
                  180 /
                  math.pi;
        ports.add({
          'center': [
            place.frame.center.dx,
            sheet.heightMm - place.frame.center.dy,
          ],
          'width': place.frame.width,
          'height': place.frame.height,
          'viewHeight': place.frame.height / scale,
          'target': cadTarget != null
              ? [cadTarget.dx + insertDx, cadTarget.dy + insertDy]
              : [
                  project.units.toUnit(rotatedTarget.dx) + insertDx,
                  -project.units.toUnit(rotatedTarget.dy) + insertDy,
                ],
          'rotation': bakeModelRotation ? 0.0 : (-place.rotation - cadTwist),
          if (place.crop != null)
            'crop': [
              for (final p in ArchitectSheetGeometry.contour(place))
                [p.dx, sheet.heightMm - p.dy],
            ],
        });
      }
      // Keep full sheet context for dynamic scale fields while omitting the
      // model views themselves; native viewports display those in CAD.
      final paper = ArchitectSheetComposer.compose(
        project,
        sheet,
        l,
        sources: sources,
        excludePlacements: sheet.placements.map((p) => p.id).toSet(),
      );
      final paperOps = <ArchitectVectorOp>[
        for (var i = 0; i < paper.operations.length; i++)
          if (i != 0) paper.operations[i], // Paper background is CAD's paper.
      ];
      final paperEntities = await _prepare(
        ArchitectVectorScene(paperOps, 1),
        yOrigin: sheet.heightMm,
        isCancelled: isCancelled,
      );
      // Captions live in paper space and remain editable independently of views.
      for (final place in sheet.placements.where((p) => p.showTitle)) {
        final drawing = project.document.drawings.firstWhere(
          (d) => d.id == place.drawingId,
        );
        final title =
            '${place.number}  ${ArchitectSheetComposer.drawingName(drawing, l)}  1:${place.scale}';
        final canvas = ArchitectVectorCanvas();
        final tp = ArchitectSheetLayout.textPainter(
          title,
          2.2,
          place.frame.width,
        );
        tp.paint(canvas, place.frame.bottomLeft + const Offset(0, 1));
        paperEntities.addAll(
          await _prepare(
            ArchitectVectorScene(canvas.operations, 1),
            yOrigin: sheet.heightMm,
            isCancelled: isCancelled,
          ),
        );
      }
      final bytes = await ArchitectDxfWriter.writeInWorker(<String, Object?>{
        'units': sheetGeodeticFrame == null
            ? _units(project.units)
            : _geodeticUnits(sheetGeodeticFrame.unitsPerMeter, project.units),
        'ltscale': 1.0,
        'sheet': <String, Object?>{
          'name': _layoutName(sheet.number),
          'width': sheet.widthMm,
          'height': sheet.heightMm,
        },
        'views': views,
        'viewports': ports,
        'paperEntities': paperEntities,
      }, isCancelled: isCancelled);
      architectCheckExportCancelled(isCancelled);
      result[_unique(result, '${project.name}_${sheet.number}')] = bytes;
      await architectExportCheckpoint(
        finished++ / work,
        onProgress: onProgress,
        isCancelled: isCancelled,
      );
    }
    await architectExportCheckpoint(
      1,
      onProgress: onProgress,
      isCancelled: isCancelled,
    );
    return result;
  }

  static int _units(ArchitectUnit unit) => switch (unit) {
    ArchitectUnit.meters => 6,
    ArchitectUnit.centimeters => 5,
    ArchitectUnit.millimeters => 4,
    ArchitectUnit.feet => 2,
    ArchitectUnit.inches => 1,
  };

  static int _geodeticUnits(double unitsPerMeter, ArchitectUnit fallback) {
    if ((unitsPerMeter - 1.0).abs() < 1e-4) return 6;
    if ((unitsPerMeter - 100.0).abs() < 1e-3) return 5;
    if ((unitsPerMeter - 1000.0).abs() < 1e-2) return 4;
    if ((unitsPerMeter - 3.280839895).abs() < 1e-3) return 2;
    if ((unitsPerMeter - 39.37007874).abs() < 1e-2) return 1;
    return _units(fallback);
  }
  static String _layoutName(String name) {
    final clean = name.replaceAll(RegExp(r'[\\/:*?"<>|,;=]'), '_').trim();
    return clean.isEmpty || clean.toLowerCase() == 'model' ? 'Layout1' : clean;
  }

  static String _unique(Map<String, Uint8List> files, String stem) {
    var safe = stem.replaceAll(RegExp(r'[\\/:*?"<>|\x00-\x1F]'), '_').trim();
    if (safe.isEmpty) safe = 'drawing';
    var name = '$safe.dxf', index = 2;
    while (files.keys.any((k) => k.toLowerCase() == name.toLowerCase())) {
      name = '${safe}_${index++}.dxf';
    }
    return name;
  }
}

class _Contour {
  _Contour(this.points, this.closed);
  final List<Offset> points;
  final bool closed;
}

List<_Contour> _flatten(Path path) {
  final result = <_Contour>[];
  for (final metric in path.computeMetrics()) {
    if (metric.length <= 1e-10) continue;
    final points = <Offset>[];
    Offset at(double d) => metric.getTangentForOffset(d)!.position;
    void flatten(double a, double b, int depth) {
      final p = at(a), q = at(b), delta = q - p;
      final length = delta.distance;
      double error(Offset point) => length < 1e-12
          ? (point - p).distance
          : ((point - p).dx * delta.dy - (point - p).dy * delta.dx).abs() /
                length;
      if (depth >= 20 ||
          ((b - a - length).abs() < .00001 &&
              [
                at(a + (b - a) * .25),
                at((a + b) / 2),
                at(a + (b - a) * .75),
              ].every((v) => error(v) < .00001))) {
        points.add(p);
        return;
      }
      if (depth >= 14 || (b - a <= .04 && error(at((a + b) / 2)) < .002)) {
        points.add(p);
        return;
      }
      final m = (a + b) / 2;
      flatten(a, m, depth + 1);
      flatten(m, b, depth + 1);
    }

    flatten(0, metric.length, 0);
    points.add(at(metric.length));
    final clean = <Offset>[];
    for (final p in points) {
      if (clean.isNotEmpty && (clean.last - p).distance < 1e-7) continue;
      while (clean.length > 1) {
        final a = clean[clean.length - 2],
            b = clean.last,
            ab = b - a,
            bc = p - b;
        if ((ab.dx * bc.dy - ab.dy * bc.dx).abs() >
                1e-7 * (ab.distance + bc.distance) ||
            ab.dx * bc.dx + ab.dy * bc.dy < 0) {
          break;
        }
        clean.removeLast();
      }
      clean.add(p);
    }
    if (metric.isClosed &&
        clean.length > 1 &&
        (clean.first - clean.last).distance < 1e-5) {
      clean.removeLast();
    }
    if (clean.length >= 2) result.add(_Contour(clean, metric.isClosed));
  }
  return result;
}

String _layer(String role) => switch (role.toLowerCase()) {
  'walls' || 'wall' || 'wallmaterial' => 'A-WALL',
  'wallhatch' => 'A-WALL-HATCH',
  'doors' || 'door' => 'A-DOOR',
  'windows' || 'window' => 'A-WINDOW',
  'components' => 'A-FURN',
  'vegetation' => 'A-VEG',
  'sitepathway' => 'A-SITE-PATH',
  'sitestreet' => 'A-SITE-ROAD',
  'sitefence' => 'A-SITE-FENCE',
  'terrain' => 'A-TERRAIN',
  'terraincontour' || 'contourlevel' => 'A-CONTOUR',
  'sitebuildingoutline' || 'siteentrance' => 'A-SITE-BLDG',
  'floordrain' => 'A-FDRAIN',
  'roofdrainage' => 'A-ROOF-DRAIN',
  'roofoverhead' || 'overhang' => 'A-ROOF-OVHD',
  'decorative' => 'A-DECOR',
  'underlay' => 'A-UNDERLAY',
  'slabs' || 'slab' => 'A-SLAB',
  'roof' || 'roofs' => 'A-ROOF',
  'dimensions' || 'dimension' => 'A-DIMS',
  'annotations' || 'ordinary' || 'roomname' || 'table' => 'A-TEXT',
  'leadernote' => 'A-NOTE',
  'axis' || 'axes' || 'siteaxis' => 'A-GRID',
  'projectlevel' || 'elevationmarkers' => 'A-LEVEL',
  'zone' || 'zones' => 'A-SPACE',
  'stairs' || 'stair' => 'A-STAIR',
  'column' || 'columns' => 'S-COLUMN',
  'columnhatch' => 'S-COL-HATCH',
  'beam' || 'beams' => 'S-BEAM',
  _ => 'A-${role.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_').toUpperCase()}',
};

int? _color(Color c, {required bool fill}) {
  int channel(double v) => (v * 255).round().clamp(0, 255);
  final r = channel(c.r), g = channel(c.g), b = channel(c.b);
  final brightest = math.max(r, math.max(g, b));
  final darkest = math.min(r, math.min(g, b));
  // Use AutoCAD's background-aware ink for black and near-black linework.
  if (brightest == 0 ||
      (!fill && brightest <= 0x60 && brightest - darkest <= 0x20)) {
    return null;
  }
  return (r << 16) | (g << 8) | b;
}

Offset _rotateYDown(Offset point, double radians) {
  final c = math.cos(radians), s = math.sin(radians);
  return Offset(point.dx * c - point.dy * s, point.dx * s + point.dy * c);
}

Rect? _entitiesBounds(List<Map<String, Object?>> entities) {
  var minX = double.infinity,
      minY = double.infinity,
      maxX = double.negativeInfinity,
      maxY = double.negativeInfinity;
  void include(Object? pt) {
    if (pt is! List || pt.length < 2) return;
    final x = (pt[0] as num).toDouble(), y = (pt[1] as num).toDouble();
    if (!x.isFinite || !y.isFinite) return;
    if (x < minX) minX = x;
    if (y < minY) minY = y;
    if (x > maxX) maxX = x;
    if (y > maxY) maxY = y;
  }

  for (final e in entities) {
    switch (e['type']) {
      case 'polyline':
        for (final p in (e['points'] as List? ?? const [])) {
          include(p);
        }
      case 'circle' || 'arc':
        final at = e['at'] as List?;
        final r = (e['radius'] as num?)?.toDouble() ?? 0.0;
        if (at != null && at.length >= 2) {
          final cx = (at[0] as num).toDouble(), cy = (at[1] as num).toDouble();
          include([cx - r, cy - r]);
          include([cx + r, cy + r]);
        }
      case 'insert':
        final b = e['bounds'] as List?;
        if (b != null && b.length >= 4) {
          include([b[0], b[1]]);
          include([b[2], b[3]]);
        } else {
          include(e['at']);
        }
      case 'hatch':
        for (final loop in (e['loops'] as List? ?? const [])) {
          for (final p in ((loop as Map)['points'] as List? ?? const [])) {
            include(p);
          }
        }
      case 'text':
        include(e['at']);
    }
  }
  if (!minX.isFinite || !minY.isFinite || !maxX.isFinite || !maxY.isFinite) {
    return null;
  }
  return Rect.fromLTRB(minX, minY, maxX, maxY);
}

Future<List<Map<String, Object?>>> _prepare(
  ArchitectVectorScene scene, {
  double factor = 1,
  double yOrigin = 0,
  int? drawingScale,
  BimCoordinateFrame? geodeticFrame,
  double rotateRad = 0.0,
  List<List<Offset>> hiddenRegions = const [],
  bool isPlan = false,
  bool Function()? isCancelled,
}) async {
  final result = <Map<String, Object?>>[];
  final patterns = <_Pattern>[];
  Object? lastPatternKey;
  _Pattern? lastPattern;
  var lastPatternIndex = -2;
  final clipContours = Map<Path, List<_Contour>>.identity();
  final viewMask = hiddenRegions.isEmpty
      ? null
      : ArchitectMaskRegions.union(
          hiddenRegions, (point) => point * (1000 / scene.denominator),
        );
  final viewMaskBounds = viewMask?.getBounds();
  final clippedByMask = Map<Path, Path>.identity();
  final knockouts = <(int, Path, Rect)>[];
  final clippedByKnockouts = Map<Path, (int, Path)>.identity();
  var passedKnockouts = 0;
  for (final (index, op) in scene.operations.indexed) {
    if (op is ArchitectVectorPath && op.knockout) {
      final path = op.clip == null
          ? op.path
          : Path.combine(PathOperation.intersect, op.path, op.clip!);
      final bounds = path.getBounds();
      if (!bounds.isEmpty) knockouts.add((index, path, bounds));
    }
  }

  Path? effectiveClip(ArchitectVectorOp op) {
    final clip = op.clip;
    final Path? original;
    if (viewMask != null &&
        (clip?.getBounds() ?? op.bounds).overlaps(viewMaskBounds!)) {
      original = clip != null
          ? clippedByMask.putIfAbsent(
              clip, () => Path.combine(PathOperation.difference, clip, viewMask),
            )
          : Path.combine(
              PathOperation.difference,
              Path()..addRect(op.bounds.inflate(.001)),
              viewMask,
            );
    } else {
      original = clip;
    }
    if (passedKnockouts == knockouts.length) return original;
    final cached = clippedByKnockouts[original];
    if (cached != null && cached.$1 == passedKnockouts) return cached.$2;
    final bounds = (original?.getBounds() ?? op.bounds).inflate(.001);
    var effective = original;
    for (var i = passedKnockouts; i < knockouts.length; i++) {
      final (_, path, area) = knockouts[i];
      if (!area.overlaps(bounds)) continue;
      effective = Path.combine(
        PathOperation.difference,
        effective ?? (Path()..addRect(bounds)),
        path,
      );
    }
    if (original != null) {
      clippedByKnockouts[original] = (passedKnockouts, effective!);
    }
    return effective;
  }

  List<_Contour> mask(Path clip) =>
      clipContours.putIfAbsent(clip, () => _flatten(clip));
  final modelPerScene = geodeticFrame != null && drawingScale != null
      ? drawingScale / 1000.0
      : null;
  final spatialFactor = geodeticFrame != null && modelPerScene != null
      ? modelPerScene * geodeticFrame.unitsPerMeter
      : factor;
  final hasRotate = geodeticFrame == null && rotateRad.abs() > 1e-9;
  final cosR = hasRotate ? math.cos(rotateRad) : 1.0;
  final sinR = hasRotate ? math.sin(rotateRad) : 0.0;
  Offset rotScene(Offset p) => hasRotate
      ? Offset(p.dx * cosR - p.dy * sinR, p.dx * sinR + p.dy * cosR)
      : p;

  List<double> point(Offset p) {
    if (geodeticFrame != null && modelPerScene != null) {
      final cad = geodeticFrame.toCad(p * modelPerScene);
      return [cad.dx, cad.dy];
    }
    final rp = rotScene(p);
    return [rp.dx * factor, yOrigin - rp.dy * factor];
  }

  Offset vectorDelta(Offset v) {
    if (geodeticFrame != null && modelPerScene != null) {
      return geodeticFrame.toCadDelta(v * modelPerScene);
    }
    final rv = rotScene(v);
    return Offset(rv.dx * factor, -rv.dy * factor);
  }
  Map<String, Object?> style(
    ArchitectVectorOp op,
    Color color,
    double weight,
  ) => {
    'layer': _layer(op.role),
    'color': _color(color, fill: op is ArchitectVectorPath && op.fill),
    'opacity': color.a,
    'weight': weight,
    'sources': op.sources.toList()..sort(),
    if (op.blockTag != null) 'blockTag': op.blockTag,
  };
  List<Map<String, Object?>> loops(Path path) {
    final contours = _flatten(
      path,
    ).where((c) => c.closed && c.points.length >= 3).toList();
    return [
      for (var i = 0; i < contours.length; i++)
        {
          'points': [for (final p in contours[i].points) point(p)],
          'outer': contours
              .where(
                (other) =>
                    !identical(other, contours[i]) &&
                    (Path()..addPolygon(other.points, true)).contains(
                      contours[i].points.first,
                    ),
              )
              .length
              .isEven,
        },
    ];
  }

  for (var index = 0; index < scene.operations.length; index++) {
    if (index % 32 == 0) {
      await architectExportCheckpoint(0, isCancelled: isCancelled);
    }
    final op = scene.operations[index];
    if (op is ArchitectVectorPath && op.knockout) {
      if (passedKnockouts < knockouts.length &&
          knockouts[passedKnockouts].$1 == index) {
        passedKnockouts++;
      }
      continue;
    }
    final clip = effectiveClip(op);
    if (clip?.getBounds().isEmpty == true) continue;
    if (op is ArchitectVectorText) {
      // Noto Sans hhea ascent 1069 and OS/2 cap height 714 per 1000 em.
      // The publisher anchors the font box; MTEXT top attachment anchors the
      // capital top. Preserve the baseline after converting that convention.
      final capOffset = op.size * (1.069 - ArchitectDrawingScale.fontCapRatio);
      final textAt =
          op.cadCenter ??
          (op.position +
              Offset(-math.sin(op.rotation), math.cos(op.rotation)) *
                  capOffset);
      final textDir = vectorDelta(
        Offset(math.cos(op.rotation), math.sin(op.rotation)),
      );
      final data = <String, Object?>{
        'type': 'text',
        ...style(op, op.color, .18),
        'at': point(textAt),
        if (op.cadCenter != null) 'attachment': 5, // MTEXT middle center.
        'height': op.size * ArchitectDrawingScale.fontCapRatio * spatialFactor,
        // The publisher already resolved line breaks and alignment. Width 0
        // is CAD's unrestricted reference width, preventing a second wrap.
        'width': 0.0,
        'rotation': math.atan2(textDir.dy, textDir.dx) * 180 / math.pi,
        'text': op.text,
        'underline': op.decoration.contains(TextDecoration.underline),
        'overline': op.decoration.contains(TextDecoration.overline),
        'strike': op.decoration.contains(TextDecoration.lineThrough),
        'style': architectUsesChineseFont(op.text)
            ? 'KOTO_CJK'
            : op.weight.value >= 600
            ? (op.fontStyle == FontStyle.italic
                  ? 'KOTO_BOLD_ITALIC'
                  : 'KOTO_BOLD')
            : (op.fontStyle == FontStyle.italic
                  ? 'KOTO_ITALIC'
                  : 'KOTO_REGULAR'),
      };
      if (clip != null) {
        final bounds = op.bounds;
        if (!clip.getBounds().overlaps(bounds)) continue;
        // Preserve real text inside native clipped blocks, never bitmap glyphs.
        final contours = mask(clip).where((c) => c.closed).toList();
        if (contours.length == 1) {
          data['clipPolygons'] = [contours.single.points.map(point).toList()];
        } else {
          final mesh = ArchitectPathSolid.extrude(
            clip,
            0,
            1,
            const Color(0xff000000),
          );
          data['clipPolygons'] = [
            for (final t in mesh)
              if ((t.v0.z - 1).abs() < 1e-7 &&
                  (t.v1.z - 1).abs() < 1e-7 &&
                  (t.v2.z - 1).abs() < 1e-7)
                [
                  point(Offset(t.v0.x, t.v0.y)),
                  point(Offset(t.v1.x, t.v1.y)),
                  point(Offset(t.v2.x, t.v2.y)),
                ],
          ];
        }
      }
      result.add(data);
    } else if (op is ArchitectVectorPath) {
      if (op.color.a <= 0) continue;
      final roleLower = op.role.toLowerCase();
      if (isPlan &&
          (roleLower == 'sitepathwayhatch' || roleLower == 'sitestreethatch')) {
        continue;
      }
      if (op.fill) {
        if (isPlan && _suppressedPlanHatchRoles.contains(roleLower)) {
          continue;
        }
        final isPaperWhite =
            op.color.r > 0.94 && op.color.g > 0.94 && op.color.b > 0.94;
        final isExplicitHatch =
            roleLower == 'cadfill' || roleLower == 'sectionhatch';
        if (!isExplicitHatch &&
            (op.color.a < 0.25 || (isPlan && isPaperWhite))) {
          continue;
        }
        final region = clip == null
            ? op.path
            : Path.combine(PathOperation.intersect, op.path, clip);
        final rings = loops(region);
        if (rings.isNotEmpty) {
          result.add({
            'type': 'hatch',
            ...style(op, op.color, op.width),
            'loops': rings,
          });
        }
      } else if ((clip, op.circle) case (null, (final center, final radius))) {
        result.add({
          'type': 'circle',
          ...style(op, op.color, op.width),
          'at': point(center),
          'radius': radius * spatialFactor,
          if (op.lineType != null) 'lineType': op.lineType,
        });
      } else if ((clip, op.arc) case (null, final arc?)) {
        final pStart =
            arc.center +
            Offset(math.cos(arc.startAngle), math.sin(arc.startAngle)) *
                arc.radius;
        final pMid =
            arc.center +
            Offset(
                  math.cos(arc.startAngle + arc.sweepAngle * .5),
                  math.sin(arc.startAngle + arc.sweepAngle * .5),
                ) *
                arc.radius;
        final pEnd =
            arc.center +
            Offset(
                  math.cos(arc.startAngle + arc.sweepAngle),
                  math.sin(arc.startAngle + arc.sweepAngle),
                ) *
                arc.radius;
        final c = point(arc.center),
            q0 = point(pStart),
            qMid = point(pMid),
            q1 = point(pEnd);
        double deg(List<double> pt) {
          var a = math.atan2(pt[1] - c[1], pt[0] - c[0]) * 180 / math.pi;
          while (a < 0) {
            a += 360.0;
          }
          while (a >= 360.0) {
            a -= 360.0;
          }
          return a;
        }

        final a0 = deg(q0), aMid = deg(qMid), a1 = deg(q1);
        final midDiff = (aMid - a0 + 360.0) % 360.0;
        final endDiff = (a1 - a0 + 360.0) % 360.0;
        final ccw = midDiff <= endDiff;
        result.add({
          'type': 'arc',
          ...style(op, op.color, op.width),
          'at': c,
          'radius': math.sqrt(
            (q0[0] - c[0]) * (q0[0] - c[0]) + (q0[1] - c[1]) * (q0[1] - c[1]),
          ),
          'startAngle': ccw ? a0 : a1,
          'endAngle': ccw ? a1 : a0,
          if (op.lineType != null) 'lineType': op.lineType,
        });
      } else {
        final contours = _flatten(op.path);
        if (clip != null &&
            op.clip != null &&
            !_clippedLineworkRoles.contains(op.role) &&
            contours.every((c) => !c.closed)) {
          final key = (clip, op.color.toARGB32(), op.width, op.role);
          if (lastPatternKey != key || lastPatternIndex != index - 1) {
            lastPattern = _Pattern(clip, style(op, op.color, op.width));
            patterns.add(lastPattern);
            result.add(lastPattern.packet);
          }
          lastPatternKey = key;
          lastPatternIndex = index;
          final group = lastPattern!;
          group.sources.addAll(op.sources);
          for (final c in contours) {
            for (var i = 1; i < c.points.length; i++) {
              group.lines.add((c.points[i - 1], c.points[i]));
            }
          }
        } else {
          for (final c in contours) {
            if (clip == null) {
              result.add({
                'type': 'polyline',
                ...style(op, op.color, op.width),
                'points': c.points.map(point).toList(),
                'closed': c.closed,
                if (op.lineType != null) 'lineType': op.lineType,
              });
            } else {
              for (final chain in _clippedContours(
                c.points,
                c.closed,
                clip,
                mask(clip),
              )) {
                result.add({
                  'type': 'polyline',
                  ...style(op, op.color, op.width),
                  'points': chain.points.map(point).toList(),
                  'closed': chain.closed,
                  if (op.lineType != null) 'lineType': op.lineType,
                });
              }
            }
          }
        }
      }
    }
  }
  for (final group in patterns) {
    final rings = loops(group.clip);
    if (rings.isEmpty) continue;
    final box = group.clip.getBounds();
    final period = math.max(
      100.0,
      math.sqrt(box.width * box.width + box.height * box.height) *
          spatialFactor *
          8,
    );
    final lines = <List<double>>[];
    var prepared = 0;
    for (final (a, b) in group.lines) {
      if (prepared++ % 64 == 0) {
        await architectExportCheckpoint(0, isCancelled: isCancelled);
      }
      for (final (p, q) in _clipLine(
        a,
        b,
        group.clip,
        rings: mask(group.clip),
      )) {
        final delta = vectorDelta(q - p);
        final dx = delta.dx, dy = delta.dy;
        final length = math.sqrt(dx * dx + dy * dy);
        if (length < 1e-9) continue;
        final origin = point(p);
        lines.add([
          math.atan2(dy, dx) * 180 / math.pi,
          origin[0],
          origin[1],
          -dy / length * period,
          dx / length * period,
          length,
          -period,
        ]);
      }
    }
    if (lines.isNotEmpty) {
      group.packet.addAll({
        'type': 'hatch',
        ...group.style,
        'sources': group.sources.toList()..sort(),
        'loops': rings,
        'pattern': lines,
      });
    }
  }
  result.removeWhere((packet) => packet.isEmpty);
  final deduped = _deduplicateEntities(result);
  return isPlan
      ? _groupIntoBlocks(deduped, drawingScale: drawingScale)
      : deduped;
}

const _suppressedPlanHatchRoles = {
  'terrain',
  'terraincontour',
  'sitepathway',
  'sitepathwayhatch',
  'sitestreet',
  'sitestreethatch',
  'sitefence',
  'vegetation',
  'sitebuildingoutline',
  'siteentrance',
  'site',
  'siteparcelboundary',
  'sitesetback',
  'siteclearance',
  'decorative',
  'floordrain',
  'zone',
  'zones',
  'zoneschedule',
  'slabs',
  'slab',
  'ceilings',
  'ceiling',
  'roof',
  'roofs',
};

const _clippedLineworkRoles = {
  'openings',
  'opening',
  'door',
  'window',
  'stair',
  'components',
  'vegetation',
  'floorDrain',
  'roofDrainage',
  'roofOverhead',
  'overhang',
  'decorative',
  'underlay',
  'sheet-title-block',
  'sitePathway',
  'siteStreet',
  'siteFence',
  'siteBuildingOutline',
  'siteEntrance',
  'terrain',
  'siteParcelBoundary',
  'siteSetback',
  'siteClearance',
  'terrainContour',
};

List<_Contour> _clippedContours(
  List<Offset> rawPoints,
  bool closed,
  Path clip,
  List<_Contour> rings,
) {
  final points = [...rawPoints, if (closed) rawPoints.first];
  final chains = <List<Offset>>[];
  for (var i = 1; i < points.length; i++) {
    for (final (a, b) in _clipLine(points[i - 1], points[i], clip, rings: rings)) {
      if ((b - a).distance < 1e-8) continue;
      if (chains.isNotEmpty && (a - chains.last.last).distance < 1e-5) {
        if ((b - chains.last.last).distance >= 1e-8) {
          chains.last.add(b);
        }
      } else {
        chains.add([a, b]);
      }
    }
  }
  if (chains.isEmpty) return const [];
  if (closed &&
      chains.length >= 2 &&
      (chains.last.last - chains.first.first).distance < 1e-5) {
    final tail = chains.removeLast();
    chains[0] = [...tail.sublist(0, tail.length - 1), ...chains[0]];
  }
  return [
    for (final c in chains)
      if (c.length >= 2)
        if (closed &&
            chains.length == 1 &&
            (c.first - c.last).distance < 1e-5 &&
            c.length >= 4)
          _Contour(c.sublist(0, c.length - 1), true)
        else
          _Contour(c, false),
  ];
}

List<Map<String, Object?>> _deduplicateEntities(
  List<Map<String, Object?>> entities,
) {
  String q(double v) => (v * 1e4).round().toString();
  final seen = <String>{};
  final output = <Map<String, Object?>>[];
  for (final e in entities) {
    final type = e['type'] as String;
    final layer = e['layer'] ?? '0';
    final ltype = e['lineType'] ?? 'Continuous';
    final sources = (e['sources'] as List?)?.join(',') ?? '';
    if (type == 'polyline') {
      final pts = (e['points'] as List).cast<List>();
      if (pts.length < 2) continue;
      if (pts.length == 2) {
        final a = pts[0], b = pts[1];
        final dx = (a[0] as num) - (b[0] as num);
        final dy = (a[1] as num) - (b[1] as num);
        if (dx * dx + dy * dy < 1e-14) continue;
        final k1 = '${q((a[0] as num).toDouble())},${q((a[1] as num).toDouble())}';
        final k2 = '${q((b[0] as num).toDouble())},${q((b[1] as num).toDouble())}';
        final ordered = k1.compareTo(k2) <= 0 ? '$k1|$k2' : '$k2|$k1';
        if (!seen.add('L|$layer|$ltype|$sources|$ordered')) continue;
      }
    } else if (type == 'circle') {
      final at = e['at'] as List;
      final r = (e['radius'] as num).toDouble();
      if (r <= 1e-8) continue;
      final key =
          'C|$layer|$ltype|$sources|${q((at[0] as num).toDouble())},${q((at[1] as num).toDouble())}|${q(r)}';
      if (!seen.add(key)) continue;
    } else if (type == 'arc') {
      final at = e['at'] as List;
      final r = (e['radius'] as num).toDouble();
      final sa = (e['startAngle'] as num).toDouble();
      final ea = (e['endAngle'] as num).toDouble();
      if (r <= 1e-8) continue;
      final key =
          'A|$layer|$ltype|$sources|${q((at[0] as num).toDouble())},${q((at[1] as num).toDouble())}|${q(r)}|${q(sa)}|${q(ea)}';
      if (!seen.add(key)) continue;
    }
    output.add(e);
  }
  return output;
}

const _blockLayerPrefixes = <String, String>{
  'A-DOOR': 'KOTO_DOOR',
  'A-WINDOW': 'KOTO_WIN',
  'A-FURN': 'KOTO_FURN',
  'A-VEG': 'KOTO_VEG',
};

List<Map<String, Object?>> _groupIntoBlocks(
  List<Map<String, Object?>> entities, {
  int? drawingScale,
}) {
  final groups = <(String, String), List<Map<String, Object?>>>{};
  final order = <(String, String)>[];
  final inserted = <(String, String)>{};
  final groupedIndexes = <int, (String, String)>{};
  for (var i = 0; i < entities.length; i++) {
    final e = entities[i];
    final layer = e['layer'] as String?;
    final prefix = layer == null ? null : _blockLayerPrefixes[layer];
    final sources = e['sources'] as List?;
    if (prefix == null ||
        sources == null ||
        sources.length != 1 ||
        e['clipPolygons'] != null) {
      continue;
    }
    final key = (layer!, sources.single as String);
    if (!groups.containsKey(key)) order.add(key);
    groups.putIfAbsent(key, () => []).add(e);
    groupedIndexes[i] = key;
  }
  if (groups.isEmpty) return entities;

  Map<String, Object?> shiftLocal(
    Map<String, Object?> e,
    double dx,
    double dy,
  ) {
    List<double> shiftPt(Object? pt) {
      final list = pt as List;
      return [
        (list[0] as num).toDouble() - dx,
        (list[1] as num).toDouble() - dy,
        if (list.length > 2) (list[2] as num).toDouble(),
      ];
    }

    final copy = <String, Object?>{...e};
    copy.remove('sources');
    copy.remove('blockTag');
    if (e['at'] != null) copy['at'] = shiftPt(e['at']);
    if (e['points'] is List) {
      copy['points'] = [for (final p in e['points'] as List) shiftPt(p)];
    }
    if (e['loops'] is List) {
      copy['loops'] = [
        for (final loop in (e['loops'] as List).cast<Map<String, Object?>>())
          {
            ...loop,
            'points': [for (final p in loop['points'] as List) shiftPt(p)],
          },
      ];
    }
    return copy;
  }

  Object normalizeValue(Object? value) {
    if (value is num) return (value * 997).round();
    if (value is List) return [for (final v in value) normalizeValue(v)];
    if (value is Map) {
      final keys = value.keys.map((k) => k.toString()).toList()..sort();
      return {
        for (final k in keys) k: normalizeValue(value[k]),
      };
    }
    return value ?? '';
  }

  final blockPackets = <(String, String), Map<String, Object?>>{};
  for (final key in order) {
    final members = groups[key]!;
    final bounds = _entitiesBounds(members);
    if (bounds == null) continue;
    final cx = bounds.center.dx, cy = bounds.center.dy;
    final explicitTag = members
        .map((m) => m['blockTag'] as String?)
        .whereType<String>()
        .firstOrNull;
    final localEntities = [for (final m in members) shiftLocal(m, cx, cy)];
    final blockKey = explicitTag != null
        ? '${key.$1}|${drawingScale ?? 0}|$explicitTag'
        : jsonEncode(normalizeValue(localEntities));
    blockPackets[key] = {
      'type': 'insert',
      'layer': key.$1,
      'blockPrefix': _blockLayerPrefixes[key.$1]!,
      'blockKey': blockKey,
      'blockEntities': localEntities,
      'at': [cx, cy],
      'bounds': [bounds.left, bounds.top, bounds.right, bounds.bottom],
      'sources': [key.$2],
    };
  }

  final output = <Map<String, Object?>>[];
  for (var i = 0; i < entities.length; i++) {
    final key = groupedIndexes[i];
    if (key == null) {
      output.add(entities[i]);
    } else {
      final packet = blockPackets[key];
      if (packet == null) {
        output.add(entities[i]);
      } else if (inserted.add(key)) {
        output.add(packet);
      }
    }
  }
  return output;
}

class _Pattern {
  _Pattern(this.clip, this.style);
  final Path clip;
  final Map<String, Object?> style;
  final packet = <String, Object?>{};
  final lines = <(Offset, Offset)>[];
  final sources = <String>{};
}

Iterable<(Offset, Offset)> _clipLine(
  Offset a,
  Offset b,
  Path clip, {
  List<_Contour>? rings,
}) sync* {
  final delta = b - a;
  if (delta.distanceSquared < 1e-18) return;
  final contours = rings ?? _flatten(clip);
  final ts = <double>[0, 1];
  bool boundary(Offset p) {
    for (final ring in contours) {
      for (var i = 0; i < ring.points.length; i++) {
        final c = ring.points[i],
            d = ring.points[(i + 1) % ring.points.length] - c;
        final t =
            ((p - c).dx * d.dx + (p - c).dy * d.dy) /
            math.max(1e-20, d.distanceSquared);
        if (t >= -1e-7 && t <= 1 + 1e-7 && (p - c - d * t).distance < 1e-5) {
          return true;
        }
      }
    }
    return false;
  }

  for (final ring in contours) {
    for (var i = 0; i < ring.points.length; i++) {
      final c = ring.points[i],
          s = ring.points[(i + 1) % ring.points.length] - c;
      final cross = delta.dx * s.dy - delta.dy * s.dx;
      if (cross.abs() < 1e-14) continue;
      final d = c - a;
      final t = (d.dx * s.dy - d.dy * s.dx) / cross,
          u = (d.dx * delta.dy - d.dy * delta.dx) / cross;
      if (t > 0 && t < 1 && u >= -1e-8 && u <= 1 + 1e-8) ts.add(t);
    }
  }
  ts.sort();
  for (var i = 1; i < ts.length; i++) {
    if (ts[i] - ts[i - 1] < 1e-10) continue;
    final mid = a + delta * ((ts[i] + ts[i - 1]) / 2);
    if (clip.contains(mid) || boundary(mid)) {
      yield (a + delta * ts[i - 1], a + delta * ts[i]);
    }
  }
}
